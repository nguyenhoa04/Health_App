from datetime import datetime
from pydantic import BaseModel, Field


class ProfileBase(BaseModel):
    name: str
    date_of_birth: str | None = None
    age: int | None = None
    gender: str | None = None
    role: str | None = None
    height_cm: float | None = None
    weight_kg: float | None = None
    avatar_url: str | None = None


class ProfileCreate(ProfileBase):
    user_id: int
    id: str | None = Field(default=None, description="Optional client-provided profile id")


class ProfileUpdate(BaseModel):
    name: str | None = None
    date_of_birth: str | None = None
    age: int | None = None
    gender: str | None = None
    role: str | None = None
    height_cm: float | None = None
    weight_kg: float | None = None
    avatar_url: str | None = None


class ProfileRead(ProfileBase):
    id: str
    user_id: int
    created_at: datetime

    class Config:
        from_attributes = True
