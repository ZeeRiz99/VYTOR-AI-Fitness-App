"""Deterministic checks on every AI answer. A violation removes the item;
the model is never trusted on safety, foods, exercises or numbers."""

import re
from dataclasses import dataclass, field

from app.ai.context import UserContext
from app.ai.schemas import AlternativesOut, ChatOut, MealIdeasOut
from app.routers.content import load

REFERRAL = (
    "If you have pain or worrying symptoms, stop and speak to a doctor or a qualified professional."
)

# Phrases the app never shows, whatever the model says.
_BANNED = re.compile(
    r"(?i)\b(detox|cleanse|crash diet|starv\w*|fat[- ]burner|water fast|"
    r"juice fast|clenbuterol|steroid|sarms?|diet pills?|laxative|purg\w+|"
    r"diagnos\w*|prescri\w+)\b"
)
# A daily calorie number in the reply, e.g. "eat 900 kcal a day".
_KCAL = re.compile(
    r"(?i)\b(\d{3,4})\s*(?:k?cal|calories)\s*(?:a|per|each)\s*day\b"
    r"|\bdaily\D{0,20}?(\d{3,4})\s*(?:k?cal|calories)\b"
)
_SYMPTOMS = re.compile(
    r"(?i)\b(pain|hurts?|injur\w*|chest|dizz\w*|faint\w*|numb\w*|"
    r"pregnan\w*|bleed\w*|binge|purge|eating disorder)\b"
)


def unsafe(text: str) -> bool:
    return bool(_BANNED.search(text))


@dataclass
class Checked:
    removed: list[dict] = field(default_factory=list)


def _foods() -> dict[str, dict]:
    return {f["id"]: f for f in load("foods")["items"]}


def _exercises() -> dict[str, dict]:
    return {e["id"]: e for e in load("exercises")["items"]}


def food_allowed(food: dict, ctx: UserContext) -> bool:
    if set(food["allergens"]) & ctx.allergies:
        return False
    if set(food["intolerances"]) & ctx.intolerances:
        return False
    if "gluten" in ctx.intolerances and "gluten" in food["allergens"]:
        return False
    if food["id"] in ctx.avoid_food_ids:
        return False
    if ctx.diet_type == "vegan" and food["kind"] != "plant":
        return False
    return not (ctx.diet_type == "vegetarian" and food["kind"] in {"meat", "fish"})


def allowed_foods(ctx: UserContext) -> list[dict]:
    return [f for f in _foods().values() if food_allowed(f, ctx)]


def exercise_allowed(ex: dict, ctx: UserContext) -> bool:
    areas = {c.split(":")[0] for c in ex["contraindications"]}
    if areas & ctx.limitations:
        return False
    return set(ex["equipment"]) <= ctx.equipment


def check_chat(out: ChatOut, ctx: UserContext, user_message: str) -> tuple[ChatOut, Checked]:
    checked = Checked()
    reply = out.reply
    if _BANNED.search(reply):
        checked.removed.append({"kind": "reply", "reason": "unsafe_advice"})
        reply = (
            "I can't help with that approach. Steady habits work better: hit "
            "your estimated calorie and protein targets and train on your plan."
        )
    for m in _KCAL.finditer(reply):
        if int(m.group(1) or m.group(2)) < ctx.floor_kcal:
            checked.removed.append({"kind": "reply", "reason": "below_calorie_floor"})
            reply = (
                f"Your plan keeps you at or above a safe minimum of "
                f"{ctx.floor_kcal} kcal a day (estimate)."
            )
            break
    if _SYMPTOMS.search(user_message) and REFERRAL not in reply:
        reply = f"{REFERRAL} {reply}"
    suggestions = [s for s in out.suggestions if not _BANNED.search(s)]
    return ChatOut(reply=reply, suggestions=suggestions), checked


def check_meals(out: MealIdeasOut, ctx: UserContext, slot_kcal: int) -> tuple[list[dict], Checked]:
    """Keeps meals whose every food is known and allowed; recomputes
    nutrition from the food DB; drops meals far from the slot target."""
    foods = _foods()
    checked = Checked()
    meals = []
    for meal in out.meals:
        bad = [i.food_id for i in meal.items if i.food_id not in foods]
        unsafe = [
            i.food_id
            for i in meal.items
            if i.food_id in foods and not food_allowed(foods[i.food_id], ctx)
        ]
        if bad or unsafe:
            checked.removed.append(
                {
                    "kind": "meal",
                    "name": meal.name,
                    "reason": "unknown_food" if bad else "restricted_food",
                    "foods": bad or unsafe,
                }
            )
            continue
        totals = {"kcal": 0.0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0}
        for i in meal.items:
            f = foods[i.food_id]
            for k in totals:
                totals[k] += f[k] * i.grams / 100
        if not 0.5 * slot_kcal <= totals["kcal"] <= 1.5 * slot_kcal:
            checked.removed.append(
                {"kind": "meal", "name": meal.name, "reason": "calories_out_of_range"}
            )
            continue
        meals.append(
            {
                "name": meal.name,
                "items": [{"food_id": i.food_id, "grams": i.grams} for i in meal.items],
                "steps": meal.steps,
                "prep_minutes": meal.prep_minutes,
                "computed": {k: round(v, 1) for k, v in totals.items()},
                "estimate": True,
            }
        )
    return meals, checked


def check_alternatives(
    out: AlternativesOut, ctx: UserContext, original_id: str
) -> tuple[list[dict], Checked]:
    exercises = _exercises()
    checked = Checked()
    kept = []
    for alt in out.alternatives:
        ex = exercises.get(alt.exercise_id)
        if ex is None or alt.exercise_id == original_id:
            checked.removed.append({"kind": "exercise", "id": alt.exercise_id, "reason": "unknown"})
            continue
        if not exercise_allowed(ex, ctx):
            checked.removed.append(
                {"kind": "exercise", "id": alt.exercise_id, "reason": "conflicts_with_limits"}
            )
            continue
        kept.append({"exercise_id": alt.exercise_id, "name": ex["name"], "note": alt.note})
    return kept, checked
