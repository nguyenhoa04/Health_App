from functools import lru_cache
import socket
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy.engine import make_url
from sqlalchemy.exc import ArgumentError


class Settings(BaseSettings):
    """Application-wide settings loaded from environment variables."""

    api_v1_prefix: str = "/api/v1"
    project_name: str = "ui-healthapp-backend"
    auto_create_tables: bool = False

    postgres_host: str = "localhost"
    postgres_port: int = 5432
    postgres_db: str = "ui_healthapp"
    postgres_user: str = "ui_user"
    postgres_password: str = "change_me"
    database_url: str | None = None

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    @property
    def sync_database_uri(self) -> str:
        """Build the SQLAlchemy connection string."""
        candidates = self._candidate_database_uris()
        for uri in candidates:
            if self._host_is_resolvable(uri):
                return uri
        return candidates[0]

    def _candidate_database_uris(self) -> list[str]:
        """Return ordered database URIs to try, avoiding duplicates."""
        candidates: list[str] = []
        seen: set[str] = set()

        def add(uri: str | None) -> None:
            if uri and uri not in seen:
                candidates.append(uri)
                seen.add(uri)

        add(self.database_url)
        add(self._build_uri(self.postgres_host))
        if not self._running_inside_container():
            add(self._build_uri("localhost"))
        return candidates

    def _build_uri(self, host: str) -> str:
        return (
            f"postgresql+psycopg://{self.postgres_user}:{self.postgres_password}"
            f"@{host}:{self.postgres_port}/{self.postgres_db}"
        )

    @staticmethod
    def _host_is_resolvable(uri: str) -> bool:
        """Check whether we can resolve the host part of the given URI."""
        try:
            url = make_url(uri)
            host = url.host
        except ArgumentError:
            return True

        if not host:
            return True

        try:
            socket.getaddrinfo(host, None)
        except OSError:
            return False
        return True

    @staticmethod
    def _running_inside_container() -> bool:
        """Detect Docker/Container runtime via /.dockerenv marker."""
        return Path("/.dockerenv").exists()


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
