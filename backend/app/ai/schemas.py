"""What the model must return (Pydantic). Parsed strictly; anything else
is a failure and triggers one corrective retry, then the fallback."""

from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field

Short = Annotated[str, Field(min_length=1, max_length=160)]


class _Strict(BaseModel):
    model_config = ConfigDict(extra="ignore")


class ChatOut(_Strict):
    reply: Annotated[str, Field(min_length=1, max_length=2000)]
    suggestions: list[Short] = Field(default_factory=list, max_length=4)


class MealItemOut(_Strict):
    food_id: Annotated[str, Field(min_length=1, max_length=60)]
    grams: Annotated[float, Field(gt=0, le=800)]


class MealIdeaOut(_Strict):
    name: Short
    items: list[MealItemOut] = Field(min_length=1, max_length=10)
    steps: list[Short] = Field(default_factory=list, max_length=8)
    prep_minutes: Annotated[int, Field(ge=0, le=180)] = 20


class MealIdeasOut(_Strict):
    meals: list[MealIdeaOut] = Field(min_length=1, max_length=5)


class AlternativeOut(_Strict):
    exercise_id: Annotated[str, Field(min_length=1, max_length=60)]
    note: Short


class AlternativesOut(_Strict):
    alternatives: list[AlternativeOut] = Field(min_length=1, max_length=5)


class ExplainOut(_Strict):
    explanation: Annotated[str, Field(min_length=1, max_length=1200)]
    cues: list[Short] = Field(default_factory=list, max_length=6)
    mistakes: list[Short] = Field(default_factory=list, max_length=6)


Slot = Literal["breakfast", "morning_snack", "lunch", "evening_snack", "dinner"]
