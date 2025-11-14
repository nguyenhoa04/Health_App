from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.api_v1 import api_router
from app.core.config import settings
from app.db.base import Base, init_models
from app.db.session import engine


def create_tables() -> None:
    """Optionally bootstrap tables for local/dev environments.

    Production setups should rely on Alembic migrations; automatic table creation
    is disabled unless `AUTO_CREATE_TABLES=true` is provided in the environment.
    """
    if not settings.auto_create_tables:
        return

    init_models()
    Base.metadata.create_all(bind=engine, checkfirst=True)


app = FastAPI(title=settings.project_name, version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.on_event("startup")
async def startup_event():
    create_tables()



@app.get("/health", tags=["health"])
async def health_check():
    return {"status": "ok"}


@app.get("/", tags=["health"])
async def root():
    return {
        "message": "Health API is running",
        "docs": "/docs",
        "openapi": "/openapi.json",
        "health": "/health",
    }


app.include_router(api_router, prefix=settings.api_v1_prefix)

if __name__ == "__main__":
    import uvicorn

    uvicorn.run("app.main:app", host="0.0.0.0")
