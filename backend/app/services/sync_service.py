"""Two-way sync (docs/API.md §Sync): last-write-wins push and cursor pull."""

from datetime import UTC, datetime
from typing import Any

from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models import SyncRecord, User
from app.sync_schemas import SYNC_TABLES

PULL_LIMIT = 500


def _aware(dt: datetime) -> datetime:
    return dt if dt.tzinfo else dt.replace(tzinfo=UTC)


def _next_seq(db: Session, user: User) -> int:
    user.sync_seq = (user.sync_seq or 0) + 1
    return user.sync_seq


def _lock_user(db: Session, user: User) -> User:
    """Serialises pushes per user so sequence numbers never collide."""
    locked = db.scalar(select(User).where(User.id == user.id).with_for_update())
    return locked or user


def push(db: Session, user: User, changes: dict[str, list[dict]]) -> dict:
    accepted: list[dict] = []
    rejected: list[dict] = []
    user = _lock_user(db, user)
    for table, rows in changes.items():
        schema = SYNC_TABLES.get(table)
        if schema is None:
            for r in rows:
                rejected.append({"table": table, "id": str(r.get("id")), "reason": "unknown_table"})
            continue
        for raw in rows:
            try:
                row = schema.model_validate(raw)
            except ValidationError as e:
                rejected.append(
                    {
                        "table": table,
                        "id": str(raw.get("id")),
                        "reason": "invalid",
                        "details": [
                            {"loc": list(err["loc"]), "msg": err["msg"]} for err in e.errors()
                        ],
                    }
                )
                continue
            existing = db.scalar(
                select(SyncRecord).where(
                    SyncRecord.user_id == user.id,
                    SyncRecord.table_name == table,
                    SyncRecord.record_id == row.id,
                )
            )
            incoming_at = _aware(row.updated_at)
            if existing is not None and _aware(existing.updated_at) > incoming_at:
                rejected.append(
                    {
                        "table": table,
                        "id": row.id,
                        "reason": "stale",
                        "server_row": existing.data,
                    }
                )
                continue
            data = row.model_dump(mode="json")
            seq = _next_seq(db, user)
            if existing is None:
                db.add(
                    SyncRecord(
                        user_id=user.id,
                        table_name=table,
                        record_id=row.id,
                        data=data,
                        updated_at=incoming_at,
                        deleted=row.deleted_at is not None,
                        seq=seq,
                    )
                )
            else:
                existing.data = data
                existing.updated_at = incoming_at
                existing.deleted = row.deleted_at is not None
                existing.seq = seq
            accepted.append({"table": table, "id": row.id, "updated_at": data["updated_at"]})
    db.commit()
    return {"accepted": accepted, "rejected": rejected}


def pull(
    db: Session,
    user: User,
    since: int = 0,
    tables: list[str] | None = None,
) -> dict:
    q = (
        select(SyncRecord)
        .where(SyncRecord.user_id == user.id, SyncRecord.seq > since)
        .order_by(SyncRecord.seq)
        .limit(PULL_LIMIT + 1)
    )
    if tables:
        q = q.where(SyncRecord.table_name.in_(tables))
    rows = list(db.scalars(q))
    has_more = len(rows) > PULL_LIMIT
    rows = rows[:PULL_LIMIT]
    changes: dict[str, list[dict]] = {}
    deleted: dict[str, list[str]] = {}
    for r in rows:
        if r.deleted:
            deleted.setdefault(r.table_name, []).append(r.record_id)
        # Tombstones are sent as rows too, so the device can apply deleted_at.
        changes.setdefault(r.table_name, []).append(r.data)
    cursor = rows[-1].seq if rows else since
    return {
        "changes": changes,
        "deleted": deleted,
        "cursor": str(cursor),
        "has_more": has_more,
    }


def export_rows(db: Session, user: User) -> dict[str, list[dict[str, Any]]]:
    out: dict[str, list[dict[str, Any]]] = {}
    for r in db.scalars(
        select(SyncRecord)
        .where(SyncRecord.user_id == user.id, SyncRecord.deleted.is_(False))
        .order_by(SyncRecord.table_name, SyncRecord.seq)
    ):
        out.setdefault(r.table_name, []).append(r.data)
    return out


def count_rows(db: Session, user: User) -> int:
    return (
        db.scalar(select(func.count()).select_from(SyncRecord).where(SyncRecord.user_id == user.id))
        or 0
    )


def latest_row(db: Session, user: User, table: str) -> dict | None:
    r = db.scalar(
        select(SyncRecord)
        .where(
            SyncRecord.user_id == user.id,
            SyncRecord.table_name == table,
            SyncRecord.deleted.is_(False),
        )
        .order_by(SyncRecord.updated_at.desc())
        .limit(1)
    )
    return r.data if r else None


def live_rows(db: Session, user: User, table: str) -> list[dict]:
    return [
        r.data
        for r in db.scalars(
            select(SyncRecord)
            .where(
                SyncRecord.user_id == user.id,
                SyncRecord.table_name == table,
                SyncRecord.deleted.is_(False),
            )
            .order_by(SyncRecord.seq)
        )
    ]
