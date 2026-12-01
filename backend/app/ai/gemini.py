"""Gemini over its REST API (no extra SDK). Model and key from settings."""

import json
from typing import Any

import httpx

from app.ai.provider import AIError, AITimeoutError

_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"


def _clean_schema(schema: dict[str, Any]) -> dict[str, Any]:
    """Gemini's responseSchema accepts an OpenAPI subset: drop keywords it
    rejects (titles, defaults, additionalProperties, $defs refs inlined)."""
    defs = schema.get("$defs", {})

    def walk(node: Any) -> Any:
        if isinstance(node, dict):
            if "$ref" in node:
                return walk(defs[node["$ref"].split("/")[-1]])
            return {
                k: walk(v)
                for k, v in node.items()
                if k not in {"title", "default", "additionalProperties", "$defs"}
            }
        if isinstance(node, list):
            return [walk(n) for n in node]
        return node

    return walk(schema)


class GeminiProvider:
    name = "gemini"

    def __init__(self, api_key: str, model: str, timeout: float) -> None:
        self._key = api_key
        self._model = model
        self._timeout = timeout

    async def generate(self, system: str, prompt: str, schema: dict[str, Any]) -> dict[str, Any]:
        body = {
            "systemInstruction": {"parts": [{"text": system}]},
            "contents": [{"role": "user", "parts": [{"text": prompt}]}],
            "generationConfig": {
                "temperature": 0.4,
                "responseMimeType": "application/json",
                "responseSchema": _clean_schema(schema),
            },
        }
        try:
            async with httpx.AsyncClient(timeout=self._timeout) as client:
                r = await client.post(
                    _URL.format(model=self._model),
                    # Key in a header, never in the URL (URLs end up in logs).
                    headers={"x-goog-api-key": self._key},
                    json=body,
                )
        except httpx.TimeoutException as e:
            raise AITimeoutError("Gemini timed out") from e
        except httpx.HTTPError as e:
            raise AIError("Gemini request failed") from e
        if r.status_code != 200:
            raise AIError(f"Gemini HTTP {r.status_code}")
        try:
            text = r.json()["candidates"][0]["content"]["parts"][0]["text"]
            return json.loads(text)
        except (KeyError, IndexError, ValueError) as e:
            raise AIError("Gemini returned no usable JSON") from e
