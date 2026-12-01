"""Passwords (argon2id), JWT access tokens and opaque refresh tokens."""

import hashlib
import secrets
import uuid
from datetime import UTC, datetime, timedelta

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError

from app.config import get_settings

# argon2-cffi's PasswordHasher defaults to argon2id with OWASP-level params.
_hasher = PasswordHasher()

# A short list of very common passwords (the full check list would be
# larger; this blocks the obvious ones). Compared case-insensitively.
COMMON_PASSWORDS = frozenset(
    p.lower()
    for p in [
        "password",
        "password1",
        "password123",
        "1234567890",
        "12345678910",
        "qwertyuiop",
        "qwerty1234",
        "iloveyou12",
        "letmein123",
        "welcome123",
        "abc1234567",
        "admin12345",
        "football12",
        "baseball12",
        "sunshine12",
        "princess12",
        "dragon1234",
        "monkey1234",
        "passw0rd12",
        "trustno1234",
        "pakistan123",
        "india12345",
        "fitness123",
        "workout123",
        "vytorai123",
    ]
)


def password_problem(password: str) -> str | None:
    """User-facing reason a password is rejected, or None if acceptable."""
    if len(password) < 10:
        return "Password must be at least 10 characters"
    if len(password) > 200:
        return "Password is too long"
    if password.lower() in COMMON_PASSWORDS:
        return "That password is too common; choose another"
    return None


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def verify_password(password_hash: str, password: str) -> bool:
    try:
        return _hasher.verify(password_hash, password)
    except (VerificationError, InvalidHashError):
        return False


def needs_rehash(password_hash: str) -> bool:
    return _hasher.check_needs_rehash(password_hash)


def new_id() -> str:
    return str(uuid.uuid4())


def sha256(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def new_opaque_token() -> str:
    return secrets.token_urlsafe(32)


def create_access_token(user_id: str) -> tuple[str, int]:
    s = get_settings()
    now = datetime.now(UTC)
    payload = {
        "sub": user_id,
        "iat": now,
        "exp": now + timedelta(seconds=s.access_ttl_seconds),
        "typ": "access",
    }
    token = jwt.encode(payload, s.jwt_secret, algorithm=s.jwt_algorithm)
    return token, s.access_ttl_seconds


def decode_access_token(token: str) -> str | None:
    """User id from a valid access token, else None."""
    s = get_settings()
    try:
        payload = jwt.decode(token, s.jwt_secret, algorithms=[s.jwt_algorithm])
    except jwt.PyJWTError:
        return None
    if payload.get("typ") != "access":
        return None
    return payload.get("sub")
