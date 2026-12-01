"""AI provider interface. The rest of the backend never talks to a model
directly: it asks a provider for JSON matching a schema."""

from typing import Any, Protocol


class AIError(Exception):
    """Any provider failure (timeout, HTTP error, unparsable output)."""


class AITimeoutError(AIError):
    pass


class AIProvider(Protocol):
    name: str

    async def generate(
        self,
        system: str,
        prompt: str,
        schema: dict[str, Any],
    ) -> dict[str, Any]:
        """Returns a JSON object that should match [schema]. May raise
        AIError. Output is untrusted and always validated by the caller."""
        ...
