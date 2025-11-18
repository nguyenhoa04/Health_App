from fastapi import APIRouter

from app.api.routes import health_metrics, notifications, profiles, users

api_router = APIRouter()
api_router.include_router(users.router, prefix="/users", tags=["users"])
api_router.include_router(health_metrics.router, prefix="/metrics", tags=["metrics"])
api_router.include_router(profiles.router, prefix="/profiles", tags=["profiles"])
api_router.include_router(notifications.router)
