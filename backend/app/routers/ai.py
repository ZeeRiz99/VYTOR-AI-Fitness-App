"""/v1/ai: the coach. Every call needs the `ai_profile_use` consent and is
limited per user per hour. Answers are validated and labelled estimates."""

import uuid
from datetime import UTC, datetime
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import delete, select

from app.ai import context, service
from app.ai.provider import AIProvider
from app.config import get_settings
from app.deps import CurrentUser, DbSession
from app.errors import ApiError
from app.models import AIConversation, AIMessage, User
from app.ratelimit import limiter

router = APIRouter(prefix="/ai", tags=["ai"])
Provider = Annotated[AIProvider, Depends(service.get_provider)]


class ChatIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    message: Annotated[str, Field(min_length=1, max_length=1000)]
    conversation_id: str | None = Field(None, max_length=36)


class MealIdeasIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    slot: Literal["breakfast", "morning_snack", "lunch", "evening_snack", "dinner"]


class AlternativesIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    exercise_id: Annotated[str, Field(min_length=1, max_length=60)]
    reason: Literal["no_equipment", "too_hard", "discomfort", "variety", "busy_gym"] = "variety"


class ExplainIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    exercise_id: Annotated[str, Field(min_length=1, max_length=60)]


def _gate(db: DbSession, user: User) -> context.UserContext:
    if not context.has_ai_consent(db, user):
        raise ApiError(
            403,
            "consent_required",
            "Allow the coach to use your profile in Settings first",
        )
    limiter.hit(f"ai:{user.id}", get_settings().ai_rate_per_hour, window_s=3600)
    return context.build(db, user)


def _meta(provider: AIProvider, result: dict) -> dict:
    return {
        "provider": provider.name,
        "demo": provider.name == "demo",
        "fallback": result["fallback"],
        "estimate": True,
    }


def _conversation(db: DbSession, user: User, conversation_id: str) -> AIConversation:
    c = db.get(AIConversation, conversation_id)
    if c is None or c.user_id != user.id:
        raise ApiError(404, "not_found", "Conversation not found")
    return c


@router.post("/chat")
async def chat(body: ChatIn, user: CurrentUser, db: DbSession, provider: Provider) -> dict:
    ctx = _gate(db, user)
    if body.conversation_id:
        convo = _conversation(db, user, body.conversation_id)
        history = [
            (m.role, m.content)
            for m in db.scalars(
                select(AIMessage)
                .where(AIMessage.conversation_id == convo.id)
                .order_by(AIMessage.id.desc())
                .limit(6)
            )
        ][::-1]
    else:
        convo = AIConversation(
            id=str(uuid.uuid4()), user_id=user.id, title=body.message.strip()[:80]
        )
        db.add(convo)
        history = []
    result = await service.chat(provider, ctx, body.message.strip(), history)
    meta = _meta(provider, result) | {"removed": len(result["removed"])}
    db.add(AIMessage(conversation_id=convo.id, role="user", content=body.message.strip()))
    db.add(
        AIMessage(conversation_id=convo.id, role="assistant", content=result["reply"], meta=meta)
    )
    convo.updated_at = datetime.now(UTC)
    db.commit()
    return {
        "conversation_id": convo.id,
        "reply": result["reply"],
        "suggestions": result["suggestions"],
        **meta,
    }


@router.get("/conversations")
def conversations(user: CurrentUser, db: DbSession) -> dict:
    rows = db.scalars(
        select(AIConversation)
        .where(AIConversation.user_id == user.id)
        .order_by(AIConversation.updated_at.desc())
        .limit(50)
    )
    return {
        "items": [
            {"id": c.id, "title": c.title, "updated_at": c.updated_at.isoformat()} for c in rows
        ]
    }


@router.get("/conversations/{conversation_id}")
def conversation(conversation_id: str, user: CurrentUser, db: DbSession) -> dict:
    c = _conversation(db, user, conversation_id)
    msgs = db.scalars(
        select(AIMessage).where(AIMessage.conversation_id == c.id).order_by(AIMessage.id)
    )
    return {
        "id": c.id,
        "title": c.title,
        "messages": [
            {
                "role": m.role,
                "content": m.content,
                "meta": m.meta or {},
                "created_at": m.created_at.isoformat(),
            }
            for m in msgs
        ],
    }


@router.delete("/conversations/{conversation_id}", status_code=204)
def delete_conversation(conversation_id: str, user: CurrentUser, db: DbSession) -> Response:
    c = _conversation(db, user, conversation_id)
    db.execute(delete(AIMessage).where(AIMessage.conversation_id == c.id))
    db.delete(c)
    db.commit()
    return Response(status_code=204)


@router.post("/meal-ideas")
async def meal_ideas(
    body: MealIdeasIn, user: CurrentUser, db: DbSession, provider: Provider
) -> dict:
    ctx = _gate(db, user)
    result = await service.meal_ideas(provider, ctx, body.slot)
    return result | _meta(provider, result)


@router.post("/exercise-alternatives")
async def exercise_alternatives(
    body: AlternativesIn, user: CurrentUser, db: DbSession, provider: Provider
) -> dict:
    ctx = _gate(db, user)
    result = await service.alternatives(provider, ctx, body.exercise_id, body.reason)
    return result | _meta(provider, result)


@router.post("/exercise-explain")
async def exercise_explain(
    body: ExplainIn, user: CurrentUser, db: DbSession, provider: Provider
) -> dict:
    _gate(db, user)
    result = await service.explain(provider, body.exercise_id)
    return result | _meta(provider, result)
