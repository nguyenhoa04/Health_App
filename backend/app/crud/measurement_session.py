from datetime import datetime, timezone
from typing import Sequence

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.measurement_session import MeasurementSession
from app.schemas.measurement_session import (
    MeasurementSessionCreate,
    MeasurementSessionRead,
    MeasurementSessionStatus,
)


def create_session(
    db: Session,
    session_in: MeasurementSessionCreate,
    session_id: str,
    expires_at: datetime,
) -> MeasurementSession:
    session = MeasurementSession(
        id=session_id,
        user_id=session_in.user_id,
        profile_id=session_in.profile_id,
        profile_name=session_in.profile_name,
        device_id=session_in.device_id,
        status=MeasurementSessionStatus.active.value,
        expires_at=expires_at,
        notes=session_in.notes,
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    return session


def get_active_for_device(db: Session, device_id: str) -> MeasurementSession | None:
    query = select(MeasurementSession).where(
        MeasurementSession.device_id == device_id,
        MeasurementSession.status == MeasurementSessionStatus.active.value,
    ).order_by(MeasurementSession.created_at.desc())
    session = db.scalars(query).first()
    if not session:
        return None
    if session.expires_at < datetime.now(timezone.utc):
        mark_timeout(db, session)
        return None
    return session


def get_session(db: Session, session_id: str) -> MeasurementSession | None:
    session = db.get(MeasurementSession, session_id)
    if session and session.status == MeasurementSessionStatus.active.value and session.expires_at < datetime.now(timezone.utc):
        mark_timeout(db, session)
        return None
    return session


def stop_session(db: Session, session: MeasurementSession, status: MeasurementSessionStatus) -> MeasurementSession:
    session.status = status.value
    session.stopped_at = datetime.now(timezone.utc)
    db.add(session)
    db.commit()
    db.refresh(session)
    return session


def mark_timeout(db: Session, session: MeasurementSession) -> MeasurementSession:
    return stop_session(db, session, MeasurementSessionStatus.timeout)


def find_expired(db: Session) -> Sequence[MeasurementSession]:
    return db.scalars(
        select(MeasurementSession).where(
            MeasurementSession.status == MeasurementSessionStatus.active.value,
            MeasurementSession.expires_at < datetime.now(timezone.utc),
        )
    ).all()
