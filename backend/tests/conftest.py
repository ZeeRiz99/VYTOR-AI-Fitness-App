"""Test setup: a real Postgres test database (TEST_DATABASE_URL, default the
local portable server), fresh tables per test session, truncated per test."""

import os

os.environ.setdefault(
    "TEST_DATABASE_URL", "postgresql+psycopg://vytor:vytor@localhost:5432/vytor_test"
)
os.environ["DATABASE_URL"] = os.environ["TEST_DATABASE_URL"]
os.environ["ENV"] = "test"
os.environ["JWT_SECRET"] = "test-secret-" + "x" * 40

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import text

from app.db import Base, get_engine
from app.main import create_app
from app.ratelimit import limiter

PASSWORD = "correct horse battery"


@pytest.fixture(scope="session", autouse=True)
def _schema() -> None:
    engine = get_engine()
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    yield
    Base.metadata.drop_all(engine)


@pytest.fixture(autouse=True)
def _clean() -> None:
    limiter.reset()
    with get_engine().begin() as conn:
        names = ", ".join(t.name for t in reversed(Base.metadata.sorted_tables))
        if conn.dialect.name == "postgresql":
            conn.execute(text(f"TRUNCATE {names} RESTART IDENTITY CASCADE"))
        else:
            for t in reversed(Base.metadata.sorted_tables):
                conn.execute(t.delete())


@pytest.fixture
def client() -> TestClient:
    return TestClient(create_app())


def register(client: TestClient, email: str = "ayesha@example.com") -> dict:
    r = client.post("/v1/auth/register", json={"email": email, "password": PASSWORD})
    assert r.status_code == 201, r.text
    return r.json()


def auth(tokens: dict) -> dict:
    return {"Authorization": f"Bearer {tokens['access_token']}"}
