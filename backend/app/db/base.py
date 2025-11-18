"""SQLAlchemy Base metadata helpers."""

from app.db.base_class import Base


def init_models() -> None:
    """Import models so that metadata is populated."""
    import app.models.user  # noqa: F401
    import app.models.health_metric  # noqa: F401
    import app.models.measurement_session  # noqa: F401
    import app.models.profile  # noqa: F401
