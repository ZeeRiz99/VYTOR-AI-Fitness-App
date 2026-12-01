"""VYTOR AI API (FastAPI). Run: uvicorn app.main:app --reload"""

import asyncio
import logging
import time
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import APIRouter, FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import get_settings
from app.db import get_engine
from app.errors import ApiError, install_error_handlers
from app.logging_setup import setup_logging
from app.routers import account, ai, auth, content, sync
from app.services import account_service

log = logging.getLogger("api")


async def _purge_loop() -> None:
    """Hard-deletes accounts past their grace period, hourly."""
    while True:
        try:
            with Session(get_engine()) as db:
                account_service.purge_due_deletions(db)
        except Exception:
            log.exception("account purge failed")
        await asyncio.sleep(3600)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    task = None
    if get_settings().env != "test":
        task = asyncio.create_task(_purge_loop())
    yield
    if task:
        task.cancel()


def create_app() -> FastAPI:
    settings = get_settings()
    setup_logging()
    app = FastAPI(
        title="VYTOR AI API",
        version=settings.version,
        lifespan=lifespan,
        docs_url="/docs" if settings.env != "prod" else None,
        redoc_url=None,
    )
    install_error_handlers(app)
    if settings.cors_origins:
        app.add_middleware(
            CORSMiddleware,
            allow_origins=settings.cors_origins,
            allow_methods=["*"],
            allow_headers=["*"],
        )

    @app.middleware("http")
    async def access_log(request: Request, call_next):  # noqa: ANN001, ANN202
        start = time.perf_counter()
        response = await call_next(request)
        log.info(
            "%s %s %s %.0fms",
            request.method,
            request.url.path,
            response.status_code,
            (time.perf_counter() - start) * 1000,
        )
        return response

    @app.get("/health", tags=["health"])
    def health() -> dict:
        try:
            with get_engine().connect() as conn:
                conn.execute(text("SELECT 1"))
        except Exception as e:
            raise ApiError(503, "unavailable", "Database unavailable") from e
        return {"status": "ok", "version": settings.version}

    v1 = APIRouter(prefix="/v1")
    v1.include_router(auth.router)
    v1.include_router(account.users)
    v1.include_router(account.profiles)
    v1.include_router(sync.router)
    v1.include_router(content.router)
    v1.include_router(ai.router)
    app.include_router(v1)
    return app


app = create_app()
