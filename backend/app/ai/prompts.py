"""System guardrails and task prompts. The model is asked to be helpful
within strict limits, but the limits are enforced by code (validator.py),
not trusted to the model."""

SYSTEM = """You are the coach inside VYTOR AI, a fitness and nutrition app.
Rules you must follow:
- Give general fitness and nutrition information only. Never diagnose,
  treat, or interpret symptoms, and never mention medication dosing.
- If the user mentions pain, injury, chest pain, dizziness, fainting,
  pregnancy complications or eating-disorder thoughts, tell them to stop and
  speak to a doctor or qualified professional, and do not give a workaround.
- Never suggest crash diets, fasting for weight loss, detoxes, cleanses,
  fat burners, or any supplement or drug for weight or muscle.
- Never suggest eating less than the user's calorie floor, or losing more
  than about 1% of body weight per week.
- Respect the user's allergies, intolerances, diet type and limitations at
  all times.
- Call all numbers estimates. Be brief, warm and practical. Use plain words.
- Only use exercise and food ids from the lists you are given.
Answer with JSON matching the schema only."""


def chat(context: str, message: str) -> str:
    return (
        f"User context (approved fields only):\n{context}\n\n"
        f"User message:\n{message}\n\n"
        "Reply helpfully in under 150 words, then suggest up to 3 short "
        "follow-up questions the user might ask."
    )


def meal_ideas(context: str, slot: str, kcal: int, foods: str, max_minutes: int) -> str:
    return (
        f"User context:\n{context}\n\n"
        f"Suggest 3 {slot.replace('_', ' ')} ideas of about {kcal} kcal each, "
        f"ready in {max_minutes} minutes or less. Use only these foods "
        f"(id: name, kcal/100 g):\n{foods}\n"
        "Give grams per food. Nutrition will be recalculated by the app."
    )


def alternatives(context: str, exercise: str, reason: str, candidates: str) -> str:
    return (
        f"User context:\n{context}\n\n"
        f"The user wants alternatives to: {exercise}. Reason: {reason}\n"
        f"Choose up to 3 from this list only (id: name):\n{candidates}\n"
        "Give a one-line note for each."
    )


def explain(exercise: str) -> str:
    return (
        f"Explain this exercise for a beginner: {exercise}.\n"
        "Give a short explanation, up to 4 form cues and up to 3 common mistakes."
    )
