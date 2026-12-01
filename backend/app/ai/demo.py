"""Demo / test provider. Never used in prod. Answers are clearly labelled
as demo text, and tests can script exact outputs or failures."""

import asyncio
from collections import deque
from collections.abc import Callable
from typing import Any

from app.ai.provider import AIError, AITimeoutError

DEMO_PREFIX = "[Demo AI: add a Gemini key for real answers] "


class DemoProvider:
    name = "demo"

    def __init__(self) -> None:
        # Scripted responses for tests: a dict, an Exception, or a callable.
        self.queue: deque[Any] = deque()
        self.calls: list[dict[str, Any]] = []

    def script(self, *items: Any) -> None:
        self.queue.extend(items)

    async def generate(self, system: str, prompt: str, schema: dict[str, Any]) -> dict[str, Any]:
        self.calls.append({"system": system, "prompt": prompt, "schema": schema})
        if self.queue:
            item = self.queue.popleft()
            if isinstance(item, AITimeoutError):
                await asyncio.sleep(0)
                raise item
            if isinstance(item, Exception):
                raise item
            if isinstance(item, Callable):
                return item(prompt)
            return item
        return _default(schema)


def _default(schema: dict[str, Any]) -> dict[str, Any]:
    """Generic, safe demo output shaped like [schema]'s required fields."""
    props = schema.get("properties", {})
    if "reply" in props:
        return {
            "reply": DEMO_PREFIX
            + "Consistency beats intensity: train on your planned days, hit your "
            "protein target, and log your weigh-ins. Your numbers are estimates.",
            "suggestions": ["Explain my calorie target", "Swap an exercise", "Meal ideas"],
        }
    if "explanation" in props:
        return {
            "explanation": DEMO_PREFIX + "Move slowly and keep good form.",
            "cues": ["Brace your core", "Control the lowering"],
            "mistakes": ["Rushing reps"],
        }
    raise AIError("Demo provider has no default for this task")
