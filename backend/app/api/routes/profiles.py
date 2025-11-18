from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.crud import profile as profile_crud
from app.db.session import get_db
from app.schemas.profile import ProfileCreate, ProfileRead, ProfileUpdate

router = APIRouter()


@router.get("", response_model=list[ProfileRead])
def list_profiles(
    user_id: int = Query(..., description="User id to filter profiles"),
    db: Session = Depends(get_db),
):
    return profile_crud.list_profiles(db, user_id=user_id)


@router.post("", response_model=ProfileRead, status_code=status.HTTP_201_CREATED)
def create_profile(payload: ProfileCreate, db: Session = Depends(get_db)):
    return profile_crud.create_profile(db, payload)


@router.put("/{profile_id}", response_model=ProfileRead)
def update_profile(profile_id: str, payload: ProfileUpdate, db: Session = Depends(get_db)):
    profile = profile_crud.get_profile(db, profile_id)
    if not profile:
        raise HTTPException(status_code=404, detail="Profile not found")
    return profile_crud.update_profile(db, profile, payload)


@router.delete("/{profile_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_profile(profile_id: str, db: Session = Depends(get_db)):
    profile = profile_crud.get_profile(db, profile_id)
    if not profile:
        raise HTTPException(status_code=404, detail="Profile not found")
    profile_crud.delete_profile(db, profile)
    return None
