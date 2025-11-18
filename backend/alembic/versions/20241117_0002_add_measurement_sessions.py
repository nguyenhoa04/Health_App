"""Add measurement sessions and session_id on health metrics.

Revision ID: 20241117_0002
Revises: 20240910_0001
Create Date: 2024-11-17 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa


revision = "20241117_0002"
down_revision = "20240910_0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "measurement_sessions",
        sa.Column("id", sa.String(length=64), primary_key=True),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("profile_id", sa.String(length=64), nullable=False),
        sa.Column("profile_name", sa.String(length=255), nullable=False),
        sa.Column("device_id", sa.String(length=255), nullable=True),
        sa.Column("status", sa.String(length=32), nullable=False, server_default="active"),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("stopped_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
    )
    op.create_index("ix_measurement_sessions_profile_id", "measurement_sessions", ["profile_id"])
    op.create_index("ix_measurement_sessions_device_id", "measurement_sessions", ["device_id"])

    op.add_column("health_metrics", sa.Column("session_id", sa.String(length=64), nullable=True))
    op.create_index("ix_health_metrics_session_id", "health_metrics", ["session_id"])


def downgrade() -> None:
    op.drop_index("ix_health_metrics_session_id", table_name="health_metrics")
    op.drop_column("health_metrics", "session_id")
    op.drop_index("ix_measurement_sessions_device_id", table_name="measurement_sessions")
    op.drop_index("ix_measurement_sessions_profile_id", table_name="measurement_sessions")
    op.drop_table("measurement_sessions")
