"""/v1/auth: register, login, refresh (rotation), logout, password reset."""

import logging

from fastapi import APIRouter, Request, Response
from pydantic import BaseModel, EmailStr, Field

from app.config import get_settings
from app.deps import DbSession, client_ip
from app.ratelimit import limiter
from app.services import account_service, auth_service

router = APIRouter(prefix="/auth", tags=["auth"])
log = logging.getLogger("auth")


class Credentials(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=200)


class RefreshBody(BaseModel):
    refresh_token: str = Field(min_length=10, max_length=200)


class ForgotBody(BaseModel):
    email: EmailStr


class ResetBody(BaseModel):
    token: str = Field(min_length=10, max_length=200)
    new_password: str = Field(min_length=1, max_length=200)


def _limit(request: Request) -> None:
    limiter.hit(f"auth:{client_ip(request)}", get_settings().rate_auth_per_min)


@router.post("/register", status_code=201)
def register(body: Credentials, request: Request, db: DbSession) -> dict:
    _limit(request)
    user, tokens = auth_service.register(db, body.email, body.password)
    return {"user": account_service.summary(user), **tokens}


@router.post("/login")
def login(body: Credentials, request: Request, db: DbSession) -> dict:
    _limit(request)
    return auth_service.login(db, body.email, body.password)


@router.post("/refresh")
def refresh(body: RefreshBody, request: Request, db: DbSession) -> dict:
    _limit(request)
    return auth_service.refresh(db, body.refresh_token)


@router.post("/logout", status_code=204)
def logout(body: RefreshBody, db: DbSession) -> Response:
    auth_service.logout(db, body.refresh_token)
    return Response(status_code=204)


@router.post("/password/forgot", status_code=202)
def forgot(body: ForgotBody, request: Request, db: DbSession) -> dict:
    """Always 202 so the response never reveals whether an email exists.
    Mail delivery is not wired yet (docs/BACKLOG.md); the token is only
    ever handed to the mail sender, never returned here."""
    _limit(request)
    auth_service.start_password_reset(db, body.email)
    return {"status": "accepted"}


@router.post("/password/reset", status_code=204)
def reset(body: ResetBody, request: Request, db: DbSession) -> Response:
    _limit(request)
    auth_service.reset_password(db, body.token, body.new_password)
    return Response(status_code=204)
