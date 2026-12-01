"""Account export and deletion (SET-5 / SET-6 server side)."""

import logging
from datetime import UTC, datetime, timedelta

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.config import get_settings
from app.models import (
    AIConversation,
    AIMessage,
    PasswordReset,
    RefreshToken,
    SyncRecord,
    User,
)
from app.services import auth_service, sync_service

log = logging.getLogger("account")


def summary(user: User) -> dict:
    return {
        "id": user.id,
        "email": user.email,
        "status": user.status,
        "created_at": user.created_at.isoformat(),
    }


def export(db: Session, user: User) -> dict:
    return {
        "app": "VYTOR AI",
        "format": 1,
        "exported_at": datetime.now(UTC).isoformat(),
        "account": summary(user),
        "note": "Safety-screen answers are never stored, so they are not here.",
        "tables": sync_service.export_rows(db, user),
        "ai_conversations": _ai_export(db, user),
    }


def _ai_export(db: Session, user: User) -> list[dict]:
    out = []
    for c in db.scalars(
        select(AIConversation)
        .where(AIConversation.user_id == user.id)
        .order_by(AIConversation.created_at)
    ):
        msgs = db.scalars(
            select(AIMessage).where(AIMessage.conversation_id == c.id).order_by(AIMessage.id)
        )
        out.append(
            {
                "id": c.id,
                "title": c.title,
                "messages": [
                    {"role": m.role, "content": m.content, "created_at": m.created_at.isoformat()}
                    for m in msgs
                ],
            }
        )
    return out


def request_deletion(db: Session, user: User) -> None:
    """Marks the account, revokes every token now; data is hard-deleted by
    purge_due_deletions within the grace period."""
    user.status = "pending_deletion"
    user.deleted_at = datetime.now(UTC)
    auth_service.revoke_all(db, user.id)
    db.commit()
    log.info("deletion requested for %s", user.id)


def purge_due_deletions(db: Session, now: datetime | None = None) -> int:
    """Hard-deletes accounts whose grace period has passed. Returns count."""
    cutoff = (now or datetime.now(UTC)) - timedelta(hours=get_settings().deletion_grace_hours)
    due = list(
        db.scalars(select(User).where(User.status == "pending_deletion", User.deleted_at <= cutoff))
    )
    for user in due:
        convos = select(AIConversation.id).where(AIConversation.user_id == user.id)
        db.execute(delete(AIMessage).where(AIMessage.conversation_id.in_(convos)))
        db.execute(delete(AIConversation).where(AIConversation.user_id == user.id))
        db.execute(delete(SyncRecord).where(SyncRecord.user_id == user.id))
        db.execute(delete(RefreshToken).where(RefreshToken.user_id == user.id))
        db.execute(delete(PasswordReset).where(PasswordReset.user_id == user.id))
        db.delete(user)
        log.info("account purged %s", user.id)
    db.commit()
    return len(due)
