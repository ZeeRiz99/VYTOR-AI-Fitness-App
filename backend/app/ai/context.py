"""The minimum context sent to the model, built from the user's synced
profile. Never includes names, emails, safety-screen answers or free text."""

from dataclasses import dataclass, field
from datetime import UTC, datetime

from sqlalchemy.orm import Session

from app.models import User
from app.services import sync_service

ACTIVITY = {"sedentary": 1.2, "light": 1.375, "moderate": 1.55, "very": 1.725, "extra": 1.9}
LOSS = {"weight_loss", "fat_loss"}


@dataclass
class UserContext:
    goal: str | None = None
    secondary_goal: str | None = None
    experience: str | None = None
    calories: int | None = None
    floor_kcal: int = 1200
    protein_g: int | None = None
    conservative: bool = False
    diet_type: str = "balanced"
    allergies: set[str] = field(default_factory=set)
    intolerances: set[str] = field(default_factory=set)
    avoid_food_ids: set[str] = field(default_factory=set)
    limitations: set[str] = field(default_factory=set)
    equipment: set[str] = field(default_factory=set)
    meals_per_day: int = 4
    max_cook_minutes: int = 30

    def as_prompt(self) -> str:
        """Plain lines for the model. Approved fields only."""
        lines = [
            f"goal: {self.goal or 'general_fitness'}",
            f"secondary goal: {self.secondary_goal or 'none'}",
            f"experience: {self.experience or 'beginner'}",
            f"daily calories (estimate): {self.calories or 'unknown'}",
            f"calorie floor: {self.floor_kcal}",
            f"protein target g (estimate): {self.protein_g or 'unknown'}",
            f"diet: {self.diet_type}",
            f"allergies: {', '.join(sorted(self.allergies)) or 'none'}",
            f"intolerances: {', '.join(sorted(self.intolerances)) or 'none'}",
            f"limitations: {', '.join(sorted(self.limitations)) or 'none'}",
            f"equipment: {', '.join(sorted(self.equipment)) or 'bodyweight'}",
        ]
        if self.conservative:
            lines.append("plan mode: maintenance only, no calorie deficit")
        return "\n".join(lines)


def targets(profile: dict, goal: str | None) -> tuple[int, int, int]:
    """(calories, floor, protein) with the app's safety rules (Mifflin-St Jeor,
    deficit ≤ 20 %, ≤ 1 %/week, floors 1500/1200, conservative = TDEE)."""
    male = profile.get("bmr_formula") == "male"
    age = datetime.now(UTC).year - int(profile["birth_year"])
    w, h = float(profile["weight_kg"]), float(profile["height_cm"])
    bmr = 10 * w + 6.25 * h - 5 * age + (5 if male else -161)
    tdee = bmr * ACTIVITY.get(profile.get("activity_level", "light"), 1.375)
    floor = 1500 if male else 1200
    kcal = tdee
    if not profile.get("conservative_mode") and goal in LOSS:
        deficit = min(tdee * (0.20 if goal == "weight_loss" else 0.15), w * 0.01 * 7700 / 7)
        kcal = max(tdee - deficit, floor) if tdee > floor else tdee
    elif goal == "muscle_building":
        kcal = tdee * 1.10
    protein = round(w * (1.8 if goal in LOSS | {"muscle_building", "strength"} else 1.4))
    return round(kcal / 10) * 10, floor, protein


def build(db: Session, user: User) -> UserContext:
    ctx = UserContext()
    profile = sync_service.latest_row(db, user, "user_profiles")
    goals = sync_service.live_rows(db, user, "fitness_goals")
    primary = next((g for g in goals if g.get("priority") == "primary"), None)
    secondary = next((g for g in goals if g.get("priority") == "secondary"), None)
    ctx.goal = primary["goal"] if primary else None
    ctx.secondary_goal = secondary["goal"] if secondary else None
    if profile:
        ctx.experience = profile.get("experience_level")
        ctx.conservative = bool(profile.get("conservative_mode"))
        ctx.calories, ctx.floor_kcal, ctx.protein_g = targets(profile, ctx.goal)
    diet = sync_service.latest_row(db, user, "dietary_preferences")
    if diet:
        ctx.diet_type = diet.get("diet_type", "balanced")
        ctx.allergies = set(diet.get("allergies", []))
        ctx.intolerances = set(diet.get("intolerances", []))
        ctx.avoid_food_ids = set(diet.get("avoid_food_ids", []))
        ctx.meals_per_day = diet.get("meals_per_day", 4)
        ctx.max_cook_minutes = diet.get("max_cook_minutes", 30)
    prefs = sync_service.latest_row(db, user, "fitness_preferences")
    if prefs:
        ctx.equipment = set(prefs.get("equipment", [])) - {"none"}
    ctx.limitations = {r["area"] for r in sync_service.live_rows(db, user, "physical_limitations")}
    return ctx


def has_ai_consent(db: Session, user: User) -> bool:
    return any(
        r["type"] == "ai_profile_use" and r.get("revoked_at") is None
        for r in sync_service.live_rows(db, user, "consents")
    )
