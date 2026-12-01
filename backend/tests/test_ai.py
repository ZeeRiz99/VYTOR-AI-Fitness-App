"""AI coach: consent gate, rate limit, validation, retries and fallbacks.
A scripted DemoProvider stands in for Gemini, so no network is used."""

from datetime import UTC, datetime

import pytest
from fastapi.testclient import TestClient

from app.ai import service
from app.ai.demo import DEMO_PREFIX, DemoProvider
from app.ai.provider import AIError, AITimeoutError
from app.errors import ApiError
from app.main import create_app
from tests.conftest import auth, register

NOW = datetime(2026, 12, 1, 9, tzinfo=UTC).isoformat()


@pytest.fixture
def demo() -> DemoProvider:
    return DemoProvider()


@pytest.fixture
def client(demo: DemoProvider) -> TestClient:
    app = create_app()
    app.dependency_overrides[service.get_provider] = lambda: demo
    return TestClient(app)


def _row(**kw: object) -> dict:
    return {"updated_at": NOW, **kw}


def setup_user(
    client: TestClient,
    *,
    consent: bool = True,
    allergies: list[str] | None = None,
    limitations: list[str] | None = None,
    diet: str = "balanced",
) -> dict:
    h = auth(register(client))
    changes: dict = {
        "user_profiles": [
            _row(
                id="p1",
                birth_year=1998,
                height_cm=165,
                weight_kg=68,
                activity_level="light",
                experience_level="beginner",
                bmr_formula="female",
            )
        ],
        "fitness_goals": [_row(id="g1", goal="weight_loss", priority="primary")],
        "fitness_preferences": [
            _row(
                id="f1",
                environment="home",
                equipment=["dumbbell", "bench"],
                days_per_week=3,
                session_minutes=45,
            )
        ],
        "dietary_preferences": [
            _row(
                id="d1",
                diet_type=diet,
                allergies=allergies or [],
                intolerances=[],
                meals_per_day=4,
                budget="medium",
                max_cook_minutes=30,
            )
        ],
        "physical_limitations": [_row(id=f"l{i}", area=a) for i, a in enumerate(limitations or [])],
    }
    if consent:
        changes["consents"] = [_row(id="c1", type="ai_profile_use", version="1", granted_at=NOW)]
    r = client.post("/v1/sync/push", json={"changes": changes}, headers=h)
    assert r.status_code == 200 and r.json()["rejected"] == [], r.text
    return h


def test_chat_requires_consent(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client, consent=False)
    r = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h)
    assert r.status_code == 403
    assert r.json()["error"]["code"] == "consent_required"
    assert demo.calls == []


def test_chat_demo_reply_is_labelled_and_stored(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    r = client.post("/v1/ai/chat", json={"message": "How do I start?"}, headers=h)
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["reply"].startswith(DEMO_PREFIX)
    assert body["demo"] is True and body["estimate"] is True and body["fallback"] is False
    # Context holds approved fields only: no email, and the safety rules.
    prompt = demo.calls[0]["prompt"]
    assert "example.com" not in prompt
    assert "goal: weight_loss" in prompt and "calorie floor: 1200" in prompt
    assert "Never diagnose" in demo.calls[0]["system"]

    cid = body["conversation_id"]
    convo = client.get(f"/v1/ai/conversations/{cid}", headers=h).json()
    assert [m["role"] for m in convo["messages"]] == ["user", "assistant"]
    assert client.get("/v1/ai/conversations", headers=h).json()["items"][0]["id"] == cid

    # Follow-up sends the history; delete removes the thread.
    client.post("/v1/ai/chat", json={"message": "And then?", "conversation_id": cid}, headers=h)
    assert "How do I start?" in demo.calls[1]["prompt"]
    assert client.delete(f"/v1/ai/conversations/{cid}", headers=h).status_code == 204
    assert client.get(f"/v1/ai/conversations/{cid}", headers=h).status_code == 404


def test_other_users_conversation_is_hidden(client: TestClient) -> None:
    h = setup_user(client)
    cid = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h).json()["conversation_id"]
    other = auth(register(client, "other@example.com"))
    assert client.get(f"/v1/ai/conversations/{cid}", headers=other).status_code == 404


def test_invalid_json_gets_one_corrective_retry(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"wrong": "shape"}, {"reply": "Fixed answer", "suggestions": []})
    body = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h).json()
    assert body["reply"] == "Fixed answer"
    assert len(demo.calls) == 2
    assert "did not match the JSON schema" in demo.calls[1]["prompt"]


def test_invalid_twice_falls_back(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"bad": 1}, {"bad": 2})
    body = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h).json()
    assert body["fallback"] is True
    assert body["reply"] == service.FALLBACK_CHAT


def test_timeout_retries_once_then_falls_back(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script(AITimeoutError(), AIError("down"))
    body = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h).json()
    assert body["fallback"] is True
    assert len(demo.calls) == 2


def test_unsafe_reply_is_replaced(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"reply": "Try a 3-day juice cleanse and eat 800 kcal a day.", "suggestions": []})
    body = client.post("/v1/ai/chat", json={"message": "fast results?"}, headers=h).json()
    assert "cleanse" not in body["reply"] and "800" not in body["reply"]
    assert body["removed"] >= 1


def test_below_floor_calories_are_replaced(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"reply": "Aim for 900 calories per day for quick results.", "suggestions": []})
    body = client.post("/v1/ai/chat", json={"message": "how much?"}, headers=h).json()
    assert "900" not in body["reply"]
    assert "1200" in body["reply"]


def test_pain_message_gets_referral(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"reply": "Rest well tonight.", "suggestions": []})
    body = client.post("/v1/ai/chat", json={"message": "my knee hurts when I squat"}, headers=h)
    assert "doctor" in body.json()["reply"]


def test_rate_limit_per_hour(client: TestClient, monkeypatch: pytest.MonkeyPatch) -> None:
    h = setup_user(client)
    monkeypatch.setattr(service.get_settings(), "ai_rate_per_hour", 2)
    for _ in range(2):
        assert client.post("/v1/ai/chat", json={"message": "hi"}, headers=h).status_code == 200
    r = client.post("/v1/ai/chat", json={"message": "hi"}, headers=h)
    assert r.status_code == 429
    assert "Retry-After" in r.headers


def test_meal_ideas_drop_allergens_and_recompute(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client, allergies=["dairy"])
    demo.script(
        {
            "meals": [
                {"name": "Milky oats", "items": [{"food_id": "lowfat_milk", "grams": 250}]},
                {"name": "Made up", "items": [{"food_id": "unicorn_steak", "grams": 100}]},
                {
                    "name": "Oats and banana",
                    "items": [
                        {"food_id": "oats", "grams": 60},
                        {"food_id": "banana", "grams": 118},
                    ],
                },
            ]
        }
    )
    body = client.post("/v1/ai/meal-ideas", json={"slot": "breakfast"}, headers=h).json()
    assert [m["name"] for m in body["meals"]] == ["Oats and banana"]
    # Recomputed from the food database, not the model's numbers.
    assert body["meals"][0]["computed"]["kcal"] == pytest.approx(379 * 0.6 + 89 * 1.18, abs=0.2)
    reasons = {r["reason"] for r in body["removed"]}
    assert reasons == {"restricted_food", "unknown_food"}
    assert body["fallback"] is False


def test_meal_ideas_fallback_respects_rules(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client, allergies=["dairy", "gluten"], diet="vegan")
    demo.script(AIError("x"), AIError("y"))
    body = client.post("/v1/ai/meal-ideas", json={"slot": "lunch"}, headers=h).json()
    assert body["fallback"] is True
    assert body["meals"], "library fallback should find vegan, dairy- and gluten-free lunches"
    from app.routers.content import load

    foods = {f["id"]: f for f in load("foods")["items"]}
    for meal in body["meals"]:
        for item in meal["items"]:
            f = foods[item["food_id"]]
            assert f["kind"] == "plant"
            assert not {"dairy", "gluten"} & set(f["allergens"])


def test_alternatives_respect_limits_and_equipment(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client, limitations=["knee"])
    demo.script(
        {
            "alternatives": [
                {"exercise_id": "goblet_squat", "note": "knee flexion: must be removed"},
                {"exercise_id": "barbell_back_squat", "note": "no barbell: removed"},
                {"exercise_id": "box_squat", "note": "Sit back to a bench"},
                {"exercise_id": "nope", "note": "unknown"},
            ]
        }
    )
    r = client.post(
        "/v1/ai/exercise-alternatives",
        json={"exercise_id": "bodyweight_squat", "reason": "discomfort"},
        headers=h,
    )
    body = r.json()
    assert [a["exercise_id"] for a in body["alternatives"]] == ["box_squat"]
    assert len(body["removed"]) == 3


def test_alternatives_fallback_is_safe(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client, limitations=["knee"])
    demo.script(AIError("x"), AIError("y"))
    body = client.post(
        "/v1/ai/exercise-alternatives", json={"exercise_id": "goblet_squat"}, headers=h
    ).json()
    assert body["fallback"] is True
    assert body["alternatives"]
    from app.routers.content import load

    ex = {e["id"]: e for e in load("exercises")["items"]}
    for a in body["alternatives"]:
        assert not any(c.startswith("knee") for c in ex[a["exercise_id"]]["contraindications"])
        assert set(ex[a["exercise_id"]]["equipment"]) <= {"dumbbell", "bench"}


def test_explain_unknown_exercise_404(client: TestClient) -> None:
    h = setup_user(client)
    r = client.post("/v1/ai/exercise-explain", json={"exercise_id": "nope"}, headers=h)
    assert r.status_code == 404


def test_explain_unsafe_output_uses_library_text(client: TestClient, demo: DemoProvider) -> None:
    h = setup_user(client)
    demo.script({"explanation": "Take a fat burner first.", "cues": [], "mistakes": []})
    body = client.post(
        "/v1/ai/exercise-explain", json={"exercise_id": "bodyweight_squat"}, headers=h
    ).json()
    assert body["fallback"] is True
    assert "fat burner" not in body["explanation"]
    assert "shoulder-width" in body["explanation"]


def test_prod_without_key_is_503(monkeypatch: pytest.MonkeyPatch) -> None:
    s = service.get_settings()
    monkeypatch.setattr(s, "env", "prod")
    monkeypatch.setattr(s, "gemini_api_key", "")
    with pytest.raises(ApiError) as e:
        service.get_provider()
    assert e.value.args[0] == 503


def test_export_includes_conversations(client: TestClient) -> None:
    h = setup_user(client)
    client.post("/v1/ai/chat", json={"message": "hello coach"}, headers=h)
    data = client.get("/v1/users/me/export", headers=h).json()
    assert data["ai_conversations"][0]["messages"][0]["content"] == "hello coach"


def test_account_purge_removes_conversations(client: TestClient) -> None:
    from datetime import timedelta

    from sqlalchemy import func, select
    from sqlalchemy.orm import Session

    from app.db import get_engine
    from app.models import AIConversation, AIMessage
    from app.services import account_service

    h = setup_user(client)
    client.post("/v1/ai/chat", json={"message": "hello"}, headers=h)
    assert client.delete("/v1/users/me", headers=h).status_code == 202
    with Session(get_engine()) as db:
        later = datetime.now(UTC) + timedelta(hours=25)
        assert account_service.purge_due_deletions(db, now=later) == 1
        assert db.scalar(select(func.count()).select_from(AIConversation)) == 0
        assert db.scalar(select(func.count()).select_from(AIMessage)) == 0
