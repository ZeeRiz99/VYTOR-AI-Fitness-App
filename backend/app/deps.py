"""Shared dependencies: the signed-in user and per-user rate limiting."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_db
from app.errors import ApiError
from app.models import User
from app.ratelimit import limiter
from app.security import decode_access_token

DbSession = Annotated[Session, Depends(get_db)]


def current_user(request: Request, db: DbSession) -> User:
    header = request.headers.get("authorization", "")
    scheme, _, token = header.partition(" ")
    user_id = decode_access_token(token) if scheme.lower() == "bearer" else None
    if not user_id:
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    user = db.get(User, user_id)
    if user is None or user.status != "active":
        raise ApiError(401, "unauthorized", "Sign in again to continue")
    limiter.hit(f"user:{user.id}", get_settings().rate_user_per_min)
    return user


CurrentUser = Annotated[User, Depends(current_user)]


def client_ip(request: Request) -> str:
    return request.client.host if request.client else "unknown"
