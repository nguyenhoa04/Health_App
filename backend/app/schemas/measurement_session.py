from datetime import datetime, timedelta, timezone
from enum import Enum

from pydantic import BaseModel, Field, field_validator


class MeasurementSessionStatus(str, Enum):
    active = "active"
    completed = "completed"
    timeout = "timeout"


class MeasurementSessionCreate(BaseModel):
    user_id: int
    profile_id: str
    profile_name: str
    device_id: str | None = None
    duration_seconds: int = Field(default=10, ge=1, le=300)
    notes: str | None = None

    @field_validator("duration_seconds")
    @classmethod
    def _default_duration(cls, value: int) -> int:
        return value if value else 10


class MeasurementSessionRead(BaseModel):
    id: str
    user_id: int
    profile_id: str
    profile_name: str
    device_id: str | None
    status: MeasurementSessionStatus
    expires_at: datetime
    created_at: datetime
    stopped_at: datetime | None = None
    notes: str | None = None

    class Config:
        from_attributes = True


def compute_expiry(duration_seconds: int) -> datetime:
    return datetime.now(timezone.utc) + timedelta(seconds=duration_seconds)
