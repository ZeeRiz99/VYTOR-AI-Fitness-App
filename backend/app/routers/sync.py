"""/v1/sync: push and pull (last-write-wins, cursor = change sequence)."""

from fastapi import APIRouter, Query
from pydantic import BaseModel, Field

from app.deps import CurrentUser, DbSession
from app.errors import ApiError
from app.services import sync_service

router = APIRouter(prefix="/sync", tags=["sync"])

MAX_ROWS_PER_PUSH = 2000


class PushBody(BaseModel):
    changes: dict[str, list[dict]] = Field(default_factory=dict)


@router.post("/push")
def push(body: PushBody, user: CurrentUser, db: DbSession) -> dict:
    total = sum(len(rows) for rows in body.changes.values())
    if total > MAX_ROWS_PER_PUSH:
        raise ApiError(
            413,
            "payload_too_large",
            f"Send at most {MAX_ROWS_PER_PUSH} rows per push",
        )
    return sync_service.push(db, user, body.changes)


@router.get("/pull")
def pull(
    user: CurrentUser,
    db: DbSession,
    since: str = Query("0", max_length=20),
    tables: str | None = Query(None, max_length=1000),
) -> dict:
    try:
        cursor = int(since)
    except ValueError as e:
        raise ApiError(422, "validation_error", "Invalid cursor") from e
    table_list = [t for t in (tables or "").split(",") if t] or None
    return sync_service.pull(db, user, since=cursor, tables=table_list)
