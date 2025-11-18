import uuid

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.profile import Profile
from app.schemas.profile import ProfileCreate, ProfileUpdate


def get_profile(db: Session, profile_id: str) -> Profile | None:
    return db.get(Profile, profile_id)


def list_profiles(db: Session, user_id: int) -> list[Profile]:
    query = (
        select(Profile)
        .where(Profile.user_id == user_id)
        .order_by(Profile.created_at.desc())
    )
    return db.scalars(query).all()


def create_profile(db: Session, profile_in: ProfileCreate) -> Profile:
    payload = profile_in.model_dump()
    if not payload.get("id"):
        payload["id"] = uuid.uuid4().hex
    profile = Profile(**payload)
    db.add(profile)
    db.commit()
    db.refresh(profile)
    return profile


def update_profile(db: Session, profile: Profile, profile_in: ProfileUpdate) -> Profile:
    update_data = profile_in.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(profile, field, value)
    db.add(profile)
    db.commit()
    db.refresh(profile)
    return profile


def delete_profile(db: Session, profile: Profile) -> None:
    db.delete(profile)
    db.commit()
