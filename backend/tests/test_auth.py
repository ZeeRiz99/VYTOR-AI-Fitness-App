from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.db import get_engine
from app.logging_setup import redact
from app.services import auth_service
from tests.conftest import PASSWORD, auth, register


def test_health(client: TestClient) -> None:
    r = client.get("/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"


def test_register_returns_tokens_and_user(client: TestClient) -> None:
    body = register(client, "  Ayesha@Example.com ")
    assert body["user"]["email"] == "ayesha@example.com"
    assert body["access_token"] and body["refresh_token"]
    me = client.get("/v1/users/me", headers=auth(body))
    assert me.status_code == 200
    assert me.json()["email"] == "ayesha@example.com"


def test_register_rejects_duplicates_and_weak_passwords(client: TestClient) -> None:
    register(client)
    dup = client.post(
        "/v1/auth/register", json={"email": "AYESHA@example.com", "password": PASSWORD}
    )
    assert dup.status_code == 409
    assert dup.json()["error"]["code"] == "conflict"
    short = client.post("/v1/auth/register", json={"email": "b@example.com", "password": "short"})
    assert short.status_code == 422
    common = client.post(
        "/v1/auth/register", json={"email": "c@example.com", "password": "Password123"}
    )
    assert common.status_code == 422
    assert "common" in common.json()["error"]["message"]


def test_login_errors_do_not_reveal_which_part_was_wrong(client: TestClient) -> None:
    register(client)
    wrong_pw = client.post(
        "/v1/auth/login", json={"email": "ayesha@example.com", "password": "nope-nope-nope"}
    )
    no_user = client.post(
        "/v1/auth/login", json={"email": "nobody@example.com", "password": PASSWORD}
    )
    assert wrong_pw.status_code == no_user.status_code == 401
    assert wrong_pw.json() == no_user.json()
    ok = client.post("/v1/auth/login", json={"email": "ayesha@example.com", "password": PASSWORD})
    assert ok.status_code == 200
    assert ok.json()["expires_in"] == 900


def test_refresh_rotates_and_reuse_revokes_the_family(client: TestClient) -> None:
    first = register(client)
    second = client.post("/v1/auth/refresh", json={"refresh_token": first["refresh_token"]})
    assert second.status_code == 200
    new = second.json()
    assert new["refresh_token"] != first["refresh_token"]

    # The old token was rotated: presenting it again is treated as theft.
    reuse = client.post("/v1/auth/refresh", json={"refresh_token": first["refresh_token"]})
    assert reuse.status_code == 401
    # ...and the whole family is gone, including the newest token.
    after = client.post("/v1/auth/refresh", json={"refresh_token": new["refresh_token"]})
    assert after.status_code == 401


def test_logout_revokes_the_refresh_token(client: TestClient) -> None:
    tokens = register(client)
    assert client.post("/v1/auth/logout", json=tokens).status_code == 204
    r = client.post("/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert r.status_code == 401


def test_auth_routes_are_rate_limited(client: TestClient) -> None:
    register(client)
    codes = [
        client.post(
            "/v1/auth/login", json={"email": "ayesha@example.com", "password": "wrong-wrong-1"}
        ).status_code
        for _ in range(12)
    ]
    assert 429 in codes
    limited = client.post(
        "/v1/auth/login", json={"email": "ayesha@example.com", "password": PASSWORD}
    )
    assert limited.status_code == 429
    assert int(limited.headers["Retry-After"]) >= 1


def test_password_reset_flow(client: TestClient) -> None:
    tokens = register(client)
    # The endpoint always answers 202 (no email enumeration).
    assert (
        client.post("/v1/auth/password/forgot", json={"email": "x@example.com"}).status_code == 202
    )
    assert (
        client.post("/v1/auth/password/forgot", json={"email": "ayesha@example.com"}).status_code
        == 202
    )
    with Session(get_engine()) as db:
        token = auth_service.start_password_reset(db, "ayesha@example.com")
    assert token
    new_pw = "a brand new passphrase"
    r = client.post("/v1/auth/password/reset", json={"token": token, "new_password": new_pw})
    assert r.status_code == 204
    # Single use; old sessions revoked; new password works.
    again = client.post("/v1/auth/password/reset", json={"token": token, "new_password": new_pw})
    assert again.status_code == 400
    old = client.post("/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert old.status_code == 401
    login = client.post("/v1/auth/login", json={"email": "ayesha@example.com", "password": new_pw})
    assert login.status_code == 200


def test_bad_or_missing_token_is_401(client: TestClient) -> None:
    assert client.get("/v1/users/me").status_code == 401
    r = client.get("/v1/users/me", headers={"Authorization": "Bearer not-a-jwt"})
    assert r.status_code == 401
    assert r.json()["error"]["code"] == "unauthorized"


def test_logs_never_contain_secrets() -> None:
    line = redact(
        "login ayesha@example.com Authorization: Bearer abc.def.ghi "
        '{"password": "hunter2hunter2", "refresh_token": "r3fr3sh"} eyJhbGc.eyJzdWI.sig'
    )
    assert "ayesha@example.com" not in line
    assert "hunter2" not in line
    assert "r3fr3sh" not in line
    assert "eyJhbGc" not in line
    assert "abc.def.ghi" not in line
