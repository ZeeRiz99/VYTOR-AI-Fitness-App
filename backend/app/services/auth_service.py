"""Accounts and tokens. Routes stay thin; all rules live here."""

import logging
from datetime import UTC, datetime, timedelta

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.config import get_settings
from app.errors import ApiError
from app.models import PasswordReset, RefreshToken, User
from app.security import (
    create_access_token,
    hash_password,
    needs_rehash,
    new_id,
    new_opaque_token,
    password_problem,
    sha256,
    verify_password,
)

log = logging.getLogger("auth")

# Verified against when the email is unknown, so timing doesn't reveal it.
_DUMMY_HASH = hash_password("timing-equaliser-not-a-password")


def _now() -> datetime:
    return datetime.now(UTC)


def _aware(dt: datetime) -> datetime:
    """SQLite returns naive datetimes; treat them as UTC."""
    return dt if dt.tzinfo else dt.replace(tzinfo=UTC)


def normalise_email(email: str) -> str:
    return email.strip().lower()


def issue_tokens(db: Session, user: User, family_id: str | None = None) -> dict:
    s = get_settings()
    access, expires_in = create_access_token(user.id)
    refresh = new_opaque_token()
    db.add(
        RefreshToken(
            id=new_id(),
            user_id=user.id,
            family_id=family_id or new_id(),
            token_hash=sha256(refresh),
            expires_at=_now() + timedelta(days=s.refresh_ttl_days),
        )
    )
    return {
        "access_token": access,
        "refresh_token": refresh,
        "token_type": "bearer",
        "expires_in": expires_in,
    }


def register(db: Session, email: str, password: str) -> tuple[User, dict]:
    if problem := password_problem(password):
        raise ApiError(422, "validation_error", problem, [{"loc": ["password"]}])
    email = normalise_email(email)
    if db.scalar(select(User).where(User.email == email)) is not None:
        raise ApiError(409, "conflict", "An account with this email already exists")
    user = User(id=new_id(), email=email, password_hash=hash_password(password))
    db.add(user)
    db.flush()
    tokens = issue_tokens(db, user)
    db.commit()
    log.info("account created %s", user.id)
    return user, tokens


def login(db: Session, email: str, password: str) -> dict:
    user = db.scalar(select(User).where(User.email == normalise_email(email)))
    if user is None:
        verify_password(_DUMMY_HASH, password)
        raise ApiError(401, "unauthorized", "Email or password is incorrect")
    if not verify_password(user.password_hash, password):
        raise ApiError(401, "unauthorized", "Email or password is incorrect")
    if user.status != "active":
        raise ApiError(401, "unauthorized", "This account is being deleted")
    if needs_rehash(user.password_hash):
        user.password_hash = hash_password(password)
    tokens = issue_tokens(db, user)
    db.commit()
    return tokens


def refresh(db: Session, refresh_token: str) -> dict:
    """Rotation: the old token is revoked and replaced. Presenting a token
    that was already rotated means it leaked, so its family is revoked."""
    row = db.scalar(select(RefreshToken).where(RefreshToken.token_hash == sha256(refresh_token)))
    if row is None:
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    if row.revoked_at is not None:
        db.execute(
            update(RefreshToken)
            .where(
                RefreshToken.family_id == row.family_id,
                RefreshToken.revoked_at.is_(None),
            )
            .values(revoked_at=_now())
        )
        db.commit()
        log.warning("refresh token reuse detected; family revoked for %s", row.user_id)
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    if _aware(row.expires_at) <= _now():
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    user = db.get(User, row.user_id)
    if user is None or user.status != "active":
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    row.revoked_at = _now()
    tokens = issue_tokens(db, user, family_id=row.family_id)
    db.commit()
    return tokens


def logout(db: Session, refresh_token: str) -> None:
    row = db.scalar(select(RefreshToken).where(RefreshToken.token_hash == sha256(refresh_token)))
    if row is not None and row.revoked_at is None:
        row.revoked_at = _now()
        db.commit()


def revoke_all(db: Session, user_id: str) -> None:
    db.execute(
        update(RefreshToken)
        .where(RefreshToken.user_id == user_id, RefreshToken.revoked_at.is_(None))
        .values(revoked_at=_now())
    )


def start_password_reset(db: Session, email: str) -> str | None:
    """Creates a reset token if the account exists. Returns the raw token
    for the mail sender (never to the HTTP caller)."""
    user = db.scalar(select(User).where(User.email == normalise_email(email)))
    if user is None or user.status != "active":
        return None
    token = new_opaque_token()
    db.add(
        PasswordReset(
            id=new_id(),
            user_id=user.id,
            token_hash=sha256(token),
            expires_at=_now() + timedelta(minutes=get_settings().reset_ttl_minutes),
        )
    )
    db.commit()
    log.info("password reset requested for %s", user.id)
    return token


def reset_password(db: Session, token: str, new_password: str) -> None:
    if problem := password_problem(new_password):
        raise ApiError(422, "validation_error", problem, [{"loc": ["new_password"]}])
    row = db.scalar(select(PasswordReset).where(PasswordReset.token_hash == sha256(token)))
    if row is None or row.used_at is not None or _aware(row.expires_at) <= _now():
        raise ApiError(400, "bad_request", "This reset link is invalid or has expired")
    user = db.get(User, row.user_id)
    if user is None:
        raise ApiError(400, "bad_request", "This reset link is invalid or has expired")
    user.password_hash = hash_password(new_password)
    row.used_at = _now()
    revoke_all(db, user.id)
    db.commit()
