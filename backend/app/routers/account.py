"""/v1/users/me (account, export, delete) and /v1/profiles/me/* (the
profile tables, read and written through the same validated sync store)."""

from collections.abc import Callable
from datetime import UTC, datetime
from typing import Literal

from fastapi import APIRouter, Response
from pydantic import BaseModel, Field, ValidationError
from sqlalchemy.orm import Session

from app.deps import CurrentUser, DbSession
from app.errors import ApiError
from app.models import User
from app.security import new_id
from app.services import account_service, sync_service

users = APIRouter(prefix="/users", tags=["users"])
profiles = APIRouter(prefix="/profiles/me", tags=["profiles"])


@users.get("/me")
def me(user: CurrentUser) -> dict:
    return account_service.summary(user)


@users.delete("/me", status_code=202)
def delete_me(user: CurrentUser, db: DbSession) -> dict:
    account_service.request_deletion(db, user)
    return {"status": "pending_deletion", "hard_delete_within_hours": 24}


@users.get("/me/export")
def export_me(user: CurrentUser, db: DbSession) -> dict:
    return account_service.export(db, user)


def _put_one(db: Session, user: User, table: str, body: dict) -> dict:
    result = sync_service.push(db, user, {table: [body]})
    if result["rejected"]:
        r = result["rejected"][0]
        if r["reason"] == "stale":
            raise ApiError(409, "conflict", "A newer version exists", [r["server_row"]])
        raise ApiError(422, "validation_error", "Some fields are invalid", r.get("details"))
    return sync_service.latest_row(db, user, table) or {}


# Single-row tables: GET returns the row (404 before onboarding), PUT upserts.
for _path, _table in [
    ("", "user_profiles"),
    ("/settings", "user_settings"),
    ("/fitness-preferences", "fitness_preferences"),
    ("/dietary-preferences", "dietary_preferences"),
]:

    def _make(table: str) -> tuple[Callable[..., dict], Callable[..., dict]]:
        def get_row(user: CurrentUser, db: DbSession) -> dict:
            row = sync_service.latest_row(db, user, table)
            if row is None:
                raise ApiError(404, "not_found", "Nothing saved yet")
            return row

        def put_row(body: dict, user: CurrentUser, db: DbSession) -> dict:
            return _put_one(db, user, table, body)

        return get_row, put_row

    _get, _put = _make(_table)
    profiles.add_api_route(_path, _get, methods=["GET"])
    profiles.add_api_route(_path, _put, methods=["PUT"])


@profiles.get("/goals")
def get_goals(user: CurrentUser, db: DbSession) -> list[dict]:
    return sync_service.live_rows(db, user, "fitness_goals")


@profiles.get("/limitations")
def get_limitations(user: CurrentUser, db: DbSession) -> list[dict]:
    return sync_service.live_rows(db, user, "physical_limitations")


@profiles.get("/consents")
def get_consents(user: CurrentUser, db: DbSession) -> dict:
    """Current state per consent type (latest row wins)."""
    state: dict[str, dict] = {}
    for row in sync_service.live_rows(db, user, "consents"):
        state[row["type"]] = {
            "granted": row.get("revoked_at") is None,
            "version": row["version"],
            "granted_at": row["granted_at"],
            "revoked_at": row.get("revoked_at"),
        }
    return state


class ConsentBody(BaseModel):
    type: Literal[
        "terms",
        "progress_photos",
        "cycle_insights",
        "health_connect",
        "ai_profile_use",
        "cloud_photo_upload",
    ]
    version: str = Field(min_length=1, max_length=20)
    granted: bool


@profiles.post("/consents", status_code=201)
def post_consent(body: ConsentBody, user: CurrentUser, db: DbSession) -> Response:
    """Appends a consent record (grant), or revokes the active ones."""
    now = datetime.now(UTC).isoformat()
    if body.granted:
        row = {
            "id": new_id(),
            "updated_at": now,
            "type": body.type,
            "version": body.version,
            "granted_at": now,
        }
        _put_one(db, user, "consents", row)
    else:
        for row in sync_service.live_rows(db, user, "consents"):
            if row["type"] == body.type and row.get("revoked_at") is None:
                try:
                    _put_one(db, user, "consents", {**row, "revoked_at": now, "updated_at": now})
                except ValidationError as e:  # pragma: no cover
                    raise ApiError(422, "validation_error", str(e)) from e
    return Response(status_code=201)
