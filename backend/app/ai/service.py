"""AI orchestration: provider choice, timeout, one transient retry, one
corrective retry on invalid output, validation, and a deterministic
fallback so the app always gets a safe, useful answer."""

import asyncio
import logging
from functools import lru_cache

from pydantic import BaseModel, ValidationError

from app.ai import prompts, validator
from app.ai.context import UserContext
from app.ai.demo import DemoProvider
from app.ai.gemini import GeminiProvider
from app.ai.provider import AIError, AIProvider, AITimeoutError
from app.ai.schemas import AlternativesOut, ChatOut, ExplainOut, MealIdeasOut
from app.config import get_settings
from app.errors import ApiError
from app.routers.content import load

log = logging.getLogger("ai")

FALLBACK_CHAT = (
    "The coach can't answer right now. Your plan, tracking and meal swaps "
    "all still work, so keep going and try again in a little while."
)


@lru_cache
def _demo() -> DemoProvider:
    return DemoProvider()


def get_provider() -> AIProvider:
    """Gemini when a key is set; the labelled demo provider in dev/test;
    in prod without a key the AI endpoints answer 503."""
    s = get_settings()
    if s.gemini_api_key:
        return GeminiProvider(s.gemini_api_key, s.gemini_model, s.ai_timeout_seconds)
    if s.env in {"dev", "test"}:
        return _demo()
    raise ApiError(503, "ai_unavailable", "The AI coach is not configured")


async def ask[T: BaseModel](provider: AIProvider, prompt: str, model: type[T]) -> T | None:
    """Returns a parsed answer or None (caller falls back). At most three
    provider calls: first try, one retry after a transient error, and one
    corrective retry after invalid output."""
    schema = model.model_json_schema()
    timeout = get_settings().ai_timeout_seconds
    transient_left, corrective_left = 1, 1
    current = prompt
    while True:
        try:
            raw = await asyncio.wait_for(
                provider.generate(prompts.SYSTEM, current, schema), timeout
            )
        except (TimeoutError, AITimeoutError, AIError) as e:
            log.warning("ai provider error: %s", type(e).__name__)
            if transient_left:
                transient_left -= 1
                continue
            return None
        try:
            return model.model_validate(raw)
        except ValidationError as e:
            log.warning("ai output invalid (%d errors)", e.error_count())
            if not corrective_left:
                return None
            corrective_left -= 1
            fields = ", ".join(
                ".".join(str(p) for p in err["loc"]) or "root" for err in e.errors()[:5]
            )
            current = (
                f"{prompt}\n\nYour previous answer did not match the JSON schema "
                f"(problems at: {fields}). Answer again with valid JSON only."
            )


# ── Tasks ───────────────────────────────────────────────────────────────


async def chat(
    provider: AIProvider, ctx: UserContext, message: str, history: list[tuple[str, str]]
) -> dict:
    convo = "\n".join(f"{role}: {text}" for role, text in history[-6:])
    text = f"{convo}\nuser: {message}" if convo else message
    out = await ask(provider, prompts.chat(ctx.as_prompt(), text), ChatOut)
    if out is None:
        return {"reply": FALLBACK_CHAT, "suggestions": [], "fallback": True, "removed": []}
    checked_out, checked = validator.check_chat(out, ctx, message)
    return {
        "reply": checked_out.reply,
        "suggestions": checked_out.suggestions,
        "fallback": False,
        "removed": checked.removed,
    }


def slot_kcal(ctx: UserContext, slot: str) -> int:
    """Share of the day for a slot, matching the app's meal engine."""
    share = {
        "breakfast": 0.25,
        "morning_snack": 0.10,
        "lunch": 0.30,
        "evening_snack": 0.10,
        "dinner": 0.25,
    }[slot]
    return round((ctx.calories or 2000) * share)


def _fallback_meals(ctx: UserContext, slot: str, kcal: int) -> list[dict]:
    """Up to 3 library recipes for the slot that pass every food rule,
    scaled (0.5–2.0) to the slot's calories."""
    foods = {f["id"]: f for f in load("foods")["items"]}
    meals = []
    for r in load("recipes")["items"]:
        if slot not in r["slots"] or r["prep_minutes"] > max(ctx.max_cook_minutes, 10):
            continue
        if not all(validator.food_allowed(foods[i["food_id"]], ctx) for i in r["items"]):
            continue
        base = sum(foods[i["food_id"]]["kcal"] * i["grams"] / 100 for i in r["items"])
        factor = min(max(kcal / base, 0.5), 2.0) if base else 1.0
        items = [{"food_id": i["food_id"], "grams": round(i["grams"] * factor)} for i in r["items"]]
        totals = {
            k: round(sum(foods[i["food_id"]][k] * i["grams"] / 100 for i in items), 1)
            for k in ("kcal", "protein_g", "carbs_g", "fat_g")
        }
        meals.append(
            {
                "name": r["name"],
                "items": items,
                "steps": r["steps"],
                "prep_minutes": r["prep_minutes"],
                "computed": totals,
                "estimate": True,
            }
        )
        if len(meals) == 3:
            break
    return meals


async def meal_ideas(provider: AIProvider, ctx: UserContext, slot: str) -> dict:
    kcal = slot_kcal(ctx, slot)
    allowed = validator.allowed_foods(ctx)
    food_list = "\n".join(f"{f['id']}: {f['name']}, {round(f['kcal'])}" for f in allowed)
    out = await ask(
        provider,
        prompts.meal_ideas(ctx.as_prompt(), slot, kcal, food_list, ctx.max_cook_minutes),
        MealIdeasOut,
    )
    removed: list[dict] = []
    meals: list[dict] = []
    if out is not None:
        meals, checked = validator.check_meals(out, ctx, kcal)
        removed = checked.removed
    fallback = not meals
    if fallback:
        meals = _fallback_meals(ctx, slot, kcal)
    return {
        "slot": slot,
        "target_kcal": kcal,
        "meals": meals,
        "fallback": fallback,
        "removed": removed,
    }


def _exercise(exercise_id: str) -> dict:
    ex = next((e for e in load("exercises")["items"] if e["id"] == exercise_id), None)
    if ex is None:
        raise ApiError(404, "not_found", "Exercise not found")
    return ex


def _fallback_alternatives(ctx: UserContext, ex: dict) -> list[dict]:
    """Same movement pattern first, then same main muscle; all allowed."""
    pool = [
        e
        for e in load("exercises")["items"]
        if e["id"] != ex["id"] and validator.exercise_allowed(e, ctx)
    ]

    def score(e: dict) -> tuple[int, int, str]:
        return (
            e["pattern"] != ex["pattern"],
            not set(e["primary_muscles"]) & set(ex["primary_muscles"]),
            e["id"],
        )

    picks = [
        e
        for e in sorted(pool, key=score)
        if e["pattern"] == ex["pattern"] or set(e["primary_muscles"]) & set(ex["primary_muscles"])
    ][:3]
    return [
        {"exercise_id": e["id"], "name": e["name"], "note": "Works the same area"} for e in picks
    ]


async def alternatives(
    provider: AIProvider, ctx: UserContext, exercise_id: str, reason: str
) -> dict:
    ex = _exercise(exercise_id)
    candidates = [
        e
        for e in load("exercises")["items"]
        if e["id"] != ex["id"] and validator.exercise_allowed(e, ctx)
    ]
    cand_text = "\n".join(f"{e['id']}: {e['name']} ({e['pattern']})" for e in candidates)
    out = await ask(
        provider,
        prompts.alternatives(ctx.as_prompt(), ex["name"], reason, cand_text),
        AlternativesOut,
    )
    kept: list[dict] = []
    removed: list[dict] = []
    if out is not None:
        kept, checked = validator.check_alternatives(out, ctx, ex["id"])
        removed = checked.removed
    fallback = not kept
    if fallback:
        kept = _fallback_alternatives(ctx, ex)
    return {
        "exercise_id": ex["id"],
        "alternatives": kept,
        "fallback": fallback,
        "removed": removed,
    }


async def explain(provider: AIProvider, exercise_id: str) -> dict:
    ex = _exercise(exercise_id)
    out = await ask(provider, prompts.explain(ex["name"]), ExplainOut)
    unsafe = out is not None and any(
        validator.unsafe(t) for t in [out.explanation, *out.cues, *out.mistakes]
    )
    if out is None or unsafe:
        return {
            "exercise_id": ex["id"],
            "explanation": " ".join(ex["instructions"]),
            "cues": ex["safety_notes"],
            "mistakes": ex["common_mistakes"],
            "fallback": True,
        }
    return {
        "exercise_id": ex["id"],
        "explanation": out.explanation,
        "cues": out.cues,
        "mistakes": out.mistakes,
        "fallback": False,
    }
