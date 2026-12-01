"""Validation for every synced device table (docs/DATABASE.md, marked D).

Rows arrive in snake_case. Each schema mirrors the device CHECK constraints
so the server never stores a row the app itself would reject. Unknown
fields are refused (extra="forbid")."""

from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

Id = Annotated[str, Field(min_length=1, max_length=80)]
DateStr = Annotated[str, Field(pattern=r"^\d{4}-\d{2}-\d{2}$")]
Kcal = Annotated[float, Field(ge=0, le=10000)]
Grams = Annotated[float, Field(ge=0, le=5000)]


class SyncRow(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: Id
    created_at: datetime | None = None
    updated_at: datetime
    deleted_at: datetime | None = None


# ── Profile ─────────────────────────────────────────────────────────────


class UserSettingsRow(SyncRow):
    split_mode: Literal["men", "women"]
    theme_mode: Literal["dark", "light", "system"]
    weight_unit: Literal["kg", "lb"] = "kg"
    length_unit: Literal["cm", "ft_in"] = "cm"
    locale: Annotated[str, Field(max_length=10)] = "en"


class UserProfileRow(SyncRow):
    display_name: Annotated[str, Field(max_length=40)] | None = None
    birth_year: Annotated[int, Field(ge=1900, le=2100)]
    height_cm: Annotated[float, Field(ge=100, le=250)]
    weight_kg: Annotated[float, Field(ge=30, le=300)]
    target_weight_kg: Annotated[float, Field(ge=30, le=300)] | None = None
    activity_level: Literal["sedentary", "light", "moderate", "very", "extra"]
    experience_level: Literal["beginner", "intermediate", "advanced"]
    bmr_formula: Literal["male", "female"]
    conservative_mode: bool = False
    onboarding_completed_at: datetime | None = None


Goal = Literal[
    "weight_loss",
    "fat_loss",
    "muscle_building",
    "strength",
    "general_fitness",
    "endurance",
    "flexibility",
    "healthy_lifestyle",
]


class FitnessGoalRow(SyncRow):
    goal: Goal
    priority: Literal["primary", "secondary"]
    deficit_pct: Annotated[int, Field(ge=0, le=20)] | None = None
    active: bool = True


class FitnessPreferencesRow(SyncRow):
    environment: Literal["gym", "home", "bodyweight", "dumbbells", "bands", "mixed"]
    equipment: list[
        Literal[
            "barbell",
            "dumbbell",
            "kettlebell",
            "band",
            "bench",
            "pullup_bar",
            "cable",
            "machine",
            "mat",
            "none",
        ]
    ]
    days_per_week: Annotated[int, Field(ge=2, le=6)]
    session_minutes: Literal[20, 30, 45, 60]
    preferred_days: list[str] | None = None


class DietaryPreferencesRow(SyncRow):
    diet_type: Literal["balanced", "vegetarian", "vegan", "high_protein", "mediterranean"]
    allergies: list[
        Literal[
            "gluten",
            "dairy",
            "egg",
            "peanut",
            "tree_nut",
            "soy",
            "fish",
            "shellfish",
            "sesame",
            "mustard",
        ]
    ]
    intolerances: list[Literal["lactose", "gluten", "fructose", "caffeine"]]
    avoid_food_ids: list[Id] = []
    meals_per_day: Annotated[int, Field(ge=3, le=5)]
    budget: Literal["low", "medium", "high"]
    max_cook_minutes: Literal[10, 20, 30, 45, 60]
    cuisines: list[
        Literal["south_asian", "mediterranean", "western", "east_asian", "middle_eastern"]
    ] = []


class PhysicalLimitationRow(SyncRow):
    area: Literal["knee", "lower_back", "shoulder", "wrist", "hip", "neck", "ankle", "elbow"]
    severity: Literal["mild", "avoid"] = "avoid"


class ConsentRow(SyncRow):
    type: Literal[
        "terms",
        "progress_photos",
        "cycle_insights",
        "health_connect",
        "ai_profile_use",
        "cloud_photo_upload",
    ]
    version: Annotated[str, Field(min_length=1, max_length=20)]
    granted_at: datetime
    revoked_at: datetime | None = None


# ── Tracking ────────────────────────────────────────────────────────────


class WaterLogRow(SyncRow):
    logged_at: datetime
    ml: Annotated[int, Field(ge=50, le=2000)]


class BodyMeasurementRow(SyncRow):
    measured_on: DateStr
    weight_kg: Annotated[float, Field(ge=30, le=300)] | None = None
    # Phase 10: tape measurements (cm), all optional.
    waist_cm: Annotated[float, Field(ge=30, le=250)] | None = None
    hip_cm: Annotated[float, Field(ge=30, le=250)] | None = None
    chest_cm: Annotated[float, Field(ge=30, le=250)] | None = None
    arm_cm: Annotated[float, Field(ge=10, le=100)] | None = None
    thigh_cm: Annotated[float, Field(ge=20, le=150)] | None = None
    source: Literal["manual", "health_connect", "apple_health"] = "manual"


# ── Workouts ────────────────────────────────────────────────────────────


class WorkoutPlanRow(SyncRow):
    template_id: Id
    week_start: DateStr
    week_index: Annotated[int, Field(ge=0)]
    status: Literal["active", "completed", "archived"] = "active"
    generator_version: Annotated[str, Field(max_length=20)]
    notes: list[Annotated[str, Field(max_length=300)]] = []
    user_chose_template: bool = False


class WorkoutDayRow(SyncRow):
    plan_id: Id
    weekday: Annotated[int, Field(ge=1, le=7)]
    kind: Literal["training", "rest", "recovery"]
    focus: Annotated[str, Field(max_length=100)]
    est_minutes: Annotated[int, Field(ge=0, le=300)]
    completed_at: datetime | None = None


class WorkoutExerciseRow(SyncRow):
    day_id: Id
    exercise_id: Id
    slot_id: Id
    order_index: Annotated[int, Field(ge=0)]
    priority: Annotated[int, Field(ge=1, le=9)]
    sets: Annotated[int, Field(ge=1, le=10)]
    reps_min: Annotated[int, Field(ge=1, le=600)]
    reps_max: Annotated[int, Field(ge=1, le=600)]
    target_weight_kg: Annotated[float, Field(ge=0, le=1000)] | None = None
    rest_s: Annotated[int, Field(ge=0, le=600)]
    missed_weeks: Annotated[int, Field(ge=0)] = 0
    swapped_from_exercise_id: Id | None = None

    @model_validator(mode="after")
    def _range(self) -> "WorkoutExerciseRow":
        if self.reps_min > self.reps_max:
            raise ValueError("reps_min must be ≤ reps_max")
        return self


class WorkoutSessionRow(SyncRow):
    day_id: Id | None = None
    title: Annotated[str, Field(max_length=100)]
    started_at: datetime
    ended_at: datetime | None = None
    paused_seconds: Annotated[int, Field(ge=0)] = 0
    paused_at: datetime | None = None
    current_index: Annotated[int, Field(ge=0)] = 0
    total_sets: Annotated[int, Field(ge=0)] = 0
    total_volume_kg: Annotated[float, Field(ge=0)] = 0
    rating: Literal["easy", "right", "hard"] | None = None


class SetLogRow(SyncRow):
    session_id: Id
    exercise_id: Id
    workout_exercise_id: Id | None = None
    set_index: Annotated[int, Field(ge=0)]
    reps: Annotated[int, Field(ge=0, le=1000)]
    weight_kg: Annotated[float, Field(ge=0, le=1000)] | None = None
    completed: bool = True
    pain_flag: bool = False
    logged_at: datetime


class PersonalRecordRow(SyncRow):
    exercise_id: Id
    type: Literal["max_weight", "max_reps", "est_1rm", "max_volume"]
    value: Annotated[float, Field(ge=0, le=100000)]
    session_id: Id | None = None
    achieved_at: datetime


# ── Nutrition ───────────────────────────────────────────────────────────

Slot = Literal["breakfast", "morning_snack", "lunch", "evening_snack", "dinner"]


class NutritionPlanRow(SyncRow):
    week_start: DateStr
    target_kcal: Annotated[int, Field(ge=800, le=6000)]
    protein_g: Annotated[int, Field(ge=0, le=500)]
    meals_per_day: Annotated[int, Field(ge=3, le=5)]
    generator_version: Annotated[str, Field(max_length=20)]


class MealRow(SyncRow):
    plan_id: Id
    day_date: DateStr
    slot: Slot
    recipe_id: Id
    scale: Annotated[float, Field(ge=0.5, le=2.0)]
    kcal: Kcal
    protein_g: Grams
    carbs_g: Grams
    fat_g: Grams
    swapped_from_recipe_id: Id | None = None


class FoodLogRow(SyncRow):
    logged_on: DateStr
    slot: Slot | None = None
    meal_id: Id | None = None
    food_id: Id | None = None
    name: Annotated[str, Field(min_length=1, max_length=100)]
    grams: Grams
    kcal: Kcal
    protein_g: Grams
    carbs_g: Grams
    fat_g: Grams

    @model_validator(mode="after")
    def _source(self) -> "FoodLogRow":
        if self.meal_id is None and self.food_id is None:
            raise ValueError("A log needs a meal_id or a food_id")
        return self


class CustomFoodRow(SyncRow):
    name: Annotated[str, Field(min_length=1, max_length=60)]
    kcal: Annotated[float, Field(ge=0, le=900)]
    protein_g: Annotated[float, Field(ge=0, le=100)]
    carbs_g: Annotated[float, Field(ge=0, le=100)]
    fat_g: Annotated[float, Field(ge=0, le=100)]
    serving_g: Annotated[float, Field(gt=0, le=2000)] = 100

    @model_validator(mode="after")
    def _sanity(self) -> "CustomFoodRow":
        # docs/DATABASE.md: kcal ≈ 4P + 4C + 9F within 15 % (typo guard).
        est = 4 * self.protein_g + 4 * self.carbs_g + 9 * self.fat_g
        if abs(self.kcal - est) > self.kcal * 0.15 + 10:
            raise ValueError("Calories don't match protein, carbs and fat")
        return self


class GroceryCheckRow(SyncRow):
    """Composite key on the device; id is "<week_start>|<food_id>"."""

    week_start: DateStr
    food_id: Id
    checked: bool = True

    @model_validator(mode="after")
    def _key(self) -> "GroceryCheckRow":
        if self.id != f"{self.week_start}|{self.food_id}":
            raise ValueError('id must be "<week_start>|<food_id>"')
        return self


SYNC_TABLES: dict[str, type[SyncRow]] = {
    "user_settings": UserSettingsRow,
    "user_profiles": UserProfileRow,
    "fitness_goals": FitnessGoalRow,
    "fitness_preferences": FitnessPreferencesRow,
    "dietary_preferences": DietaryPreferencesRow,
    "physical_limitations": PhysicalLimitationRow,
    "consents": ConsentRow,
    "water_logs": WaterLogRow,
    "body_measurements": BodyMeasurementRow,
    "workout_plans": WorkoutPlanRow,
    "workout_days": WorkoutDayRow,
    "workout_exercises": WorkoutExerciseRow,
    "workout_sessions": WorkoutSessionRow,
    "set_logs": SetLogRow,
    "personal_records": PersonalRecordRow,
    "nutrition_plans": NutritionPlanRow,
    "meals": MealRow,
    "food_logs": FoodLogRow,
    "custom_foods": CustomFoodRow,
    "grocery_checks": GroceryCheckRow,
}
