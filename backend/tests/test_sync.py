from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.db import get_engine
from app.services import account_service
from tests.conftest import auth, register

T0 = datetime(2026, 12, 1, 9, tzinfo=UTC)


def iso(dt: datetime) -> str:
    return dt.isoformat()


def profile(updated: datetime, weight: float = 68.0) -> dict:
    return {
        "id": "p1",
        "updated_at": iso(updated),
        "birth_year": 1998,
        "height_cm": 165,
        "weight_kg": weight,
        "activity_level": "light",
        "experience_level": "beginner",
        "bmr_formula": "female",
    }


def water(i: int, updated: datetime = T0) -> dict:
    return {"id": f"w{i}", "updated_at": iso(updated), "logged_at": iso(updated), "ml": 250}


def push(client: TestClient, h: dict, changes: dict) -> dict:
    r = client.post("/v1/sync/push", json={"changes": changes}, headers=h)
    assert r.status_code == 200, r.text
    return r.json()


def test_push_then_pull_round_trip(client: TestClient) -> None:
    h = auth(register(client))
    res = push(client, h, {"user_profiles": [profile(T0)], "water_logs": [water(1), water(2)]})
    assert len(res["accepted"]) == 3
    assert res["rejected"] == []

    pulled = client.get("/v1/sync/pull", headers=h).json()
    assert {r["id"] for r in pulled["changes"]["water_logs"]} == {"w1", "w2"}
    assert pulled["changes"]["user_profiles"][0]["weight_kg"] == 68
    assert pulled["cursor"] == "3"
    assert pulled["has_more"] is False

    # Incremental: only rows changed after the cursor.
    push(client, h, {"water_logs": [water(3)]})
    newer = client.get("/v1/sync/pull", params={"since": pulled["cursor"]}, headers=h).json()
    assert [r["id"] for r in newer["changes"]["water_logs"]] == ["w3"]


def test_last_write_wins_rejects_stale_rows(client: TestClient) -> None:
    h = auth(register(client))
    push(client, h, {"user_profiles": [profile(T0 + timedelta(minutes=5), weight=67)]})
    res = push(client, h, {"user_profiles": [profile(T0, weight=70)]})
    assert res["accepted"] == []
    stale = res["rejected"][0]
    assert stale["reason"] == "stale"
    assert stale["server_row"]["weight_kg"] == 67
    # A newer write wins.
    res = push(client, h, {"user_profiles": [profile(T0 + timedelta(minutes=9), weight=66)]})
    assert len(res["accepted"]) == 1


def test_invalid_rows_and_unknown_tables_are_rejected_with_reasons(client: TestClient) -> None:
    h = auth(register(client))
    bad_profile = profile(T0) | {"height_cm": 20}
    res = push(
        client,
        h,
        {
            "user_profiles": [bad_profile],
            "water_logs": [water(1) | {"ml": 5}],
            "food_logs": [
                {
                    "id": "f1",
                    "updated_at": iso(T0),
                    "logged_on": "2026-12-01",
                    "name": "Mystery",
                    "grams": 100,
                    "kcal": 100,
                    "protein_g": 1,
                    "carbs_g": 1,
                    "fat_g": 1,
                }
            ],
            "secret_admin_table": [{"id": "x"}],
            "custom_foods": [
                {
                    "id": "c1",
                    "updated_at": iso(T0),
                    "name": "Typo bar",
                    "kcal": 900,
                    "protein_g": 1,
                    "carbs_g": 1,
                    "fat_g": 1,
                }
            ],
        },
    )
    assert res["accepted"] == []
    reasons = {(r["table"], r["reason"]) for r in res["rejected"]}
    assert ("user_profiles", "invalid") in reasons
    assert ("water_logs", "invalid") in reasons
    assert ("food_logs", "invalid") in reasons, "needs meal_id or food_id"
    assert ("secret_admin_table", "unknown_table") in reasons
    assert ("custom_foods", "invalid") in reasons, "kcal sanity check"
    assert any(r.get("details") for r in res["rejected"] if r["reason"] == "invalid")


def test_extra_fields_are_refused(client: TestClient) -> None:
    h = auth(register(client))
    res = push(client, h, {"water_logs": [water(1) | {"user_id": "someone-else"}]})
    assert res["rejected"][0]["reason"] == "invalid"


def test_deletes_travel_as_tombstones(client: TestClient) -> None:
    h = auth(register(client))
    push(client, h, {"water_logs": [water(1)]})
    later = T0 + timedelta(minutes=1)
    push(client, h, {"water_logs": [water(1, later) | {"deleted_at": iso(later)}]})
    pulled = client.get("/v1/sync/pull", headers=h).json()
    assert pulled["deleted"]["water_logs"] == ["w1"]
    assert pulled["changes"]["water_logs"][0]["deleted_at"] is not None


def test_users_never_see_each_others_rows(client: TestClient) -> None:
    a = auth(register(client, "a@example.com"))
    b = auth(register(client, "b@example.com"))
    push(client, a, {"water_logs": [water(1)]})
    # Same record id from another user is a separate row.
    push(client, b, {"water_logs": [water(1) | {"ml": 500}]})
    pa = client.get("/v1/sync/pull", headers=a).json()
    pb = client.get("/v1/sync/pull", headers=b).json()
    assert pa["changes"]["water_logs"][0]["ml"] == 250
    assert pb["changes"]["water_logs"][0]["ml"] == 500


def test_grocery_check_id_rule_and_push_size_limit(client: TestClient) -> None:
    h = auth(register(client))
    good = {
        "id": "2026-11-30|onion",
        "updated_at": iso(T0),
        "week_start": "2026-11-30",
        "food_id": "onion",
    }
    bad = good | {"id": "whatever"}
    res = push(client, h, {"grocery_checks": [good, bad]})
    assert len(res["accepted"]) == 1
    assert res["rejected"][0]["id"] == "whatever"
    too_many = client.post(
        "/v1/sync/push",
        json={"changes": {"water_logs": [water(i) for i in range(2001)]}},
        headers=h,
    )
    assert too_many.status_code == 413


def test_pull_pages_large_histories(client: TestClient) -> None:
    h = auth(register(client))
    push(client, h, {"water_logs": [water(i) for i in range(1200)]})
    first = client.get("/v1/sync/pull", headers=h).json()
    assert first["has_more"] is True
    assert len(first["changes"]["water_logs"]) == 500
    seen = {r["id"] for r in first["changes"]["water_logs"]}
    cursor = first["cursor"]
    while True:
        page = client.get("/v1/sync/pull", params={"since": cursor}, headers=h).json()
        seen |= {r["id"] for r in page["changes"].get("water_logs", [])}
        cursor = page["cursor"]
        if not page["has_more"]:
            break
    assert len(seen) == 1200


def test_export_and_delete_account(client: TestClient) -> None:
    tokens = register(client)
    h = auth(tokens)
    other = auth(register(client, "other@example.com"))
    push(client, h, {"user_profiles": [profile(T0)], "water_logs": [water(1)]})
    push(client, other, {"water_logs": [water(9)]})

    export = client.get("/v1/users/me/export", headers=h).json()
    assert export["account"]["email"] == "ayesha@example.com"
    assert {r["id"] for r in export["tables"]["water_logs"]} == {"w1"}
    assert "pregnant" not in str(export)

    r = client.delete("/v1/users/me", headers=h)
    assert r.status_code == 202
    # Access and refresh stop working immediately.
    assert client.get("/v1/users/me", headers=h).status_code == 401
    refresh = client.post("/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert refresh.status_code == 401

    with Session(get_engine()) as db:
        assert account_service.purge_due_deletions(db) == 0, "grace period"
        purged = account_service.purge_due_deletions(
            db, now=datetime.now(UTC) + timedelta(hours=25)
        )
        assert purged == 1
    # The other account is untouched.
    assert client.get("/v1/sync/pull", headers=other).json()["changes"]["water_logs"]
    login = client.post(
        "/v1/auth/login", json={"email": "ayesha@example.com", "password": "correct horse battery"}
    )
    assert login.status_code == 401


def test_profile_endpoints_and_consents(client: TestClient) -> None:
    h = auth(register(client))
    assert client.get("/v1/profiles/me", headers=h).status_code == 404
    put = client.put("/v1/profiles/me", json=profile(T0), headers=h)
    assert put.status_code == 200
    assert client.get("/v1/profiles/me", headers=h).json()["height_cm"] == 165
    bad = client.put("/v1/profiles/me", json=profile(T0) | {"bmr_formula": "x"}, headers=h)
    assert bad.status_code == 422

    assert (
        client.post(
            "/v1/profiles/me/consents",
            json={"type": "ai_profile_use", "version": "2026-11", "granted": True},
            headers=h,
        ).status_code
        == 201
    )
    state = client.get("/v1/profiles/me/consents", headers=h).json()
    assert state["ai_profile_use"]["granted"] is True
    client.post(
        "/v1/profiles/me/consents",
        json={"type": "ai_profile_use", "version": "2026-11", "granted": False},
        headers=h,
    )
    state = client.get("/v1/profiles/me/consents", headers=h).json()
    assert state["ai_profile_use"]["granted"] is False


def test_content_routes(client: TestClient) -> None:
    h = auth(register(client))
    v = client.get("/v1/content/version", headers=h).json()
    assert set(v) == {"exercises", "programs", "foods", "recipes"}
    ex = client.get("/v1/exercises", params={"muscle": "glutes", "limit": 5}, headers=h).json()
    assert len(ex["items"]) == 5
    assert all("glutes" in e["primary_muscles"] for e in ex["items"])
    assert ex["next_cursor"] == "5"
    assert client.get("/v1/exercises/goblet_squat", headers=h).json()["name"] == "Goblet Squat"
    assert client.get("/v1/exercises/nope", headers=h).status_code == 404
    foods = client.get("/v1/nutrition/foods", params={"q": "lentil"}, headers=h).json()
    assert any(f["source_id"] for f in foods["items"])
    assert len(client.get("/v1/programs", headers=h).json()) == 8


def test_tape_measurements_sync_and_are_range_checked(client: TestClient) -> None:
    h = auth(register(client))
    row = {
        "id": "m1",
        "updated_at": iso(T0),
        "measured_on": "2026-12-01",
        "weight_kg": 68,
        "waist_cm": 79.5,
        "hip_cm": 99,
    }
    bad = {**row, "id": "m2", "waist_cm": 5}
    res = push(client, h, {"body_measurements": [row, bad]})
    assert [a["id"] for a in res["accepted"]] == ["m1"]
    assert res["rejected"][0]["id"] == "m2"
    pulled = client.get("/v1/sync/pull", headers=h).json()
    assert pulled["changes"]["body_measurements"][0]["waist_cm"] == 79.5
