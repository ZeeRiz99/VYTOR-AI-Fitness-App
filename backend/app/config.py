"""Settings from environment variables (12-factor). See .env.example."""

from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    env: str = Field(default="dev", pattern="^(dev|test|prod)$")
    version: str = "0.10.0"
    database_url: str = "postgresql+psycopg://vytor:vytor@localhost:5432/vytor"

    # Must be set (≥ 32 chars) outside dev/test; never commit a real one.
    jwt_secret: str = "dev-only-secret-change-me-dev-only-secret"  # noqa: S105 - dev default, refused in prod
    jwt_algorithm: str = "HS256"
    access_ttl_seconds: int = 15 * 60
    refresh_ttl_days: int = 30
    reset_ttl_minutes: int = 30

    # Rate limits (per minute unless noted).
    rate_user_per_min: int = 100
    rate_auth_per_min: int = 10

    # Hard delete accounts this long after the user asks.
    deletion_grace_hours: int = 24

    cors_origins: list[str] = []

    # AI (Phase 9). Without a key, dev/test use the labelled demo provider
    # and prod answers 503 ai_unavailable.
    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.5-flash"
    ai_timeout_seconds: float = 30.0
    ai_rate_per_hour: int = 30

    def validate_for_prod(self) -> None:
        if self.env == "prod" and (
            len(self.jwt_secret) < 32 or self.jwt_secret.startswith("dev-only")
        ):
            raise RuntimeError("JWT_SECRET must be a real secret of 32+ chars")


@lru_cache
def get_settings() -> Settings:
    s = Settings()
    s.validate_for_prod()
    return s
