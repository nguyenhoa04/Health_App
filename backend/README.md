# Backend (FastAPI + PostgreSQL)

This directory hosts a small FastAPI service that exposes REST endpoints for managing users and their health metrics.

## 1. Prerequisites

- Python 3.11+
- Docker (optional but recommended for PostgreSQL)
- `pip` or `uv` for installing dependencies

## 2. Local environment setup

```bash
cd backend
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\\Scripts\\activate
pip install --upgrade pip
pip install -r requirements.txt
cp .env.example .env  # then edit credentials if needed
```

## 3. Start PostgreSQL using Docker Compose

From the project root:

```bash
docker compose up db -d
```

This creates a PostgreSQL instance reachable at `postgresql://ui_user:ui_secret@localhost:5432/ui_healthapp`.

## 4. Run database migrations

Alembic is configured against SQLAlchemy models and ships with an initial migration
that sets up the `users` and `health_metrics` tables (including the extended health
record fields required by the Flutter app). Run the migration anytime you bootstrap
or reset the database:

```bash
cd backend
alembic upgrade head
```

> **Heads-up:** If you previously started the backend before this migration existed,
> drop the `ui_healthapp` database (or run `alembic downgrade base && alembic upgrade head`)
> to ensure the schema matches the new structure.

## 5. Launch the FastAPI server

From `backend/` after activating the virtualenv and ensuring `.env` points to the running database:

```bash
uvicorn app.main:app --reload
```

The API will be available at <http://127.0.0.1:8000>. Interactive docs live at <http://127.0.0.1:8000/docs>.

> **Note:** Automatic `Base.metadata.create_all()` calls are disabled to avoid
> conflicts with Alembic. If you still need SQLAlchemy to create tables for a
> throwaway environment, set `AUTO_CREATE_TABLES=true` in `backend/.env` before
> starting the app.

## 6. Dockerized backend + database

To run both PostgreSQL and the FastAPI backend in containers:

```bash
docker compose up --build
```

Services that start:

- `backend`: FastAPI app exposed on port `8000`.
- `db`: PostgreSQL exposed on port `5432` with persistent volume `postgres_data`.

## 7. Environment variables

`app/core/config.py` loads configuration from `.env`. The most relevant variables are:

| Key | Description |
| --- | --- |
| `DATABASE_URL` | Full SQLAlchemy URL. Overrides individual Postgres fields when set. |
| `POSTGRES_HOST/PORT/DB/USER/PASSWORD` | Used to build the fallback connection string. |
| `API_V1_PREFIX` | Defaults to `/api/v1`, adjusts the router prefix. |

## 8. Example requests

- `GET /api/v1/users` – list all users
- `POST /api/v1/users` – create a user `{ "email": "test@example.com", "password": "secret" }`
- `POST /api/v1/users/login` – authenticate `{ "email": "test@example.com", "password": "secret" }`
- `GET /api/v1/metrics/recent` – latest health metrics for a user (accepts `user_id`, optional `profile_id`, `limit`)
- `GET /api/v1/metrics/aggregates` – aggregated BMI/BP/heart-rate stats for a user (averages, min/max, counts)
- `GET /api/v1/metrics/alerts` – server-evaluated alerts for the latest metrics (accepts `user_id`, optional `profile_id`, `limit`)
- `POST /api/v1/metrics` – add a health record. Example body for a BMI entry:

```json
{
  "user_id": 1,
  "profile_id": "child_01",
  "profile_name": "Bé Na",
  "metric_type": "bmi",
  "recorded_at": "2024-08-17T09:30:00Z",
  "height_cm": 120.0,
  "weight_kg": 25.0,
  "bmi": 17.4,
  "notes": "Đo buổi sáng"
}
```

Blood pressure entries must include `systolic` and `diastolic`, while heart rate entries
must include `heart_rate`. See `app/schemas/health_metric.py` for the full contract.

These endpoints provide a baseline for integrating the Flutter app. Extend the models/routers to cover the remainder of the product requirements.

> Quick note for simple scripts/devices: the same routes are also available without the version prefix, e.g. `POST /api/metrics` or `POST /metrics` will hit the same handler as `POST /api/v1/metrics`.

### Measurement sessions (for ESP32 heart-rate flow)
- `POST /api/v1/metrics/measurement-sessions` body: `{ "user_id": 1, "profile_id": "child_01", "profile_name": "Bé Na", "device_id": "esp32-demo", "duration_seconds": 10 }` → returns `session_id`, `expires_at` (default 10s).
- `GET /api/v1/metrics/devices/{device_id}/active-session` → returns the active session for that device or 404 when expired/none.
- `POST /api/v1/metrics/measurement-sessions/{session_id}/stop` → marks the session completed so devices stop streaming.
- `POST /api/v1/metrics/measurement-sessions/{session_id}/metrics` body: `{ "heart_rate": 85 }` (or `{ "metric_value": 85 }`) → records a heart-rate metric for the active session/user/profile.
- Device-friendly post: `POST /api/v1/metrics` with payload from ESP32 example (keys like `userId`, `metricType: "hr"`, `metricValue`, `profileId`, `profileName`, `sessionId`). When `sessionId` is present, the backend ties the reading to that session/user/profile and requires the session to still be active.
