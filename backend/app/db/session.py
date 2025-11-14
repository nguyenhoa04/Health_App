from fastapi import HTTPException
from sqlalchemy import create_engine, text
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, sessionmaker

from app.core.config import settings

engine = create_engine(settings.sync_database_uri, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)


def get_db():
    """FastAPI dependency that provides a scoped database session."""
    db = SessionLocal()
    try:
        _ensure_connection(db)
        yield db
    finally:
        db.close()


def _ensure_connection(db: Session) -> None:
    """Eagerly verify that the database connection is alive."""
    try:
        db.execute(text("SELECT 1"))
    except OperationalError as exc:
        raise HTTPException(
            status_code=503,
            detail="Database connection failed. Make sure PostgreSQL is running and reachable.",
        ) from exc
