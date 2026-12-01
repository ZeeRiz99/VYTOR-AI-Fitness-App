"""Read-only training and food content (/v1/exercises, /programs, foods,
/content/version). The JSON files are exported from the app's Dart seed
data (app/test/tool/export_content_test.dart): one source of truth."""

import json
from functools import lru_cache
from pathlib import Path

from fastapi import APIRouter, Query

from app.deps import CurrentUser
from app.errors import ApiError

router = APIRouter(tags=["content"])

CONTENT_DIR = Path(__file__).resolve().parent.parent / "content"


@lru_cache
def load(name: str) -> dict:
    return json.loads((CONTENT_DIR / f"{name}.json").read_text(encoding="utf-8"))


def _page(items: list[dict], limit: int, cursor: str | None) -> dict:
    start = int(cursor) if cursor and cursor.isdigit() else 0
    chunk = items[start : start + limit]
    nxt = start + limit if start + limit < len(items) else None
    return {"items": chunk, "next_cursor": str(nxt) if nxt is not None else None}


@router.get("/content/version")
def version(_: CurrentUser) -> dict:
    return {n: load(n)["content_version"] for n in ("exercises", "programs", "foods", "recipes")}


@router.get("/exercises")
def exercises(
    _: CurrentUser,
    q: str | None = Query(None, max_length=60),
    muscle: str | None = Query(None, max_length=30),
    equipment: str | None = Query(None, max_length=30),
    difficulty: str | None = Query(None, max_length=20),
    pattern: str | None = Query(None, max_length=30),
    limit: int = Query(50, ge=1, le=200),
    cursor: str | None = Query(None, max_length=10),
) -> dict:
    items = load("exercises")["items"]
    if q:
        items = [e for e in items if q.lower() in e["name"].lower()]
    if muscle:
        items = [e for e in items if muscle in e["primary_muscles"]]
    if equipment:
        items = [
            e
            for e in items
            if (equipment == "none" and not e["equipment"]) or equipment in e["equipment"]
        ]
    if difficulty:
        items = [e for e in items if e["difficulty"] == difficulty]
    if pattern:
        items = [e for e in items if e["pattern"] == pattern]
    return _page(items, limit, cursor)


@router.get("/exercises/{exercise_id}")
def exercise(exercise_id: str, _: CurrentUser) -> dict:
    for e in load("exercises")["items"]:
        if e["id"] == exercise_id:
            return e
    raise ApiError(404, "not_found", "Exercise not found")


@router.get("/programs")
def programs(_: CurrentUser) -> list[dict]:
    return load("programs")["items"]


@router.get("/nutrition/foods")
def foods(
    _: CurrentUser,
    q: str | None = Query(None, max_length=60),
    category: str | None = Query(None, max_length=20),
    limit: int = Query(50, ge=1, le=200),
    cursor: str | None = Query(None, max_length=10),
) -> dict:
    items = load("foods")["items"]
    if q:
        items = [f for f in items if q.lower() in f["name"].lower()]
    if category:
        items = [f for f in items if f["category"] == category]
    return _page(items, limit, cursor)
