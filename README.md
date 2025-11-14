# ui_healthapp

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

## Resources

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)
- [Flutter documentation](https://docs.flutter.dev/) for tutorials, samples, and API reference.

## Backend (FastAPI + PostgreSQL)

The repository now includes a `backend/` folder containing a FastAPI service that talks to PostgreSQL via SQLAlchemy.

1. Copy `backend/.env.example` to `backend/.env` and tweak database credentials if needed.
2. Run the initial migration (creates the expanded `health_metrics` schema):
   ```bash
   cd backend
   alembic upgrade head
   cd ..
   ```
3. Start PostgreSQL (and optionally the backend) through Docker:
   ```bash
   docker compose up --build
   ```
   This exposes FastAPI on `http://localhost:8000` and PostgreSQL on `localhost:5432`.
4. For local Python development instead of Docker:
   ```bash
   cd backend
   python -m venv .venv && source .venv/bin/activate
   pip install -r requirements.txt
   uvicorn app.main:app --reload
   ```
4. Browse to `http://localhost:8000/docs` for interactive API docs; the primary routes live under `/api/v1`.

See `backend/README.md` for more detailed setup steps, migration instructions (Alembic), and example requests that the Flutter app can call.

## Connecting the Flutter app to FastAPI

1. Start the backend (via Docker or `uvicorn`) so it listens on `http://localhost:8000`.
2. The Flutter client automatically maps the host to the right loopback address (`10.0.2.2` on Android emulators, `127.0.0.1` elsewhere). To point to a remote server, pass `--dart-define=API_BASE_URL=http://your-ip:8000` when running `flutter run`.
3. The primary auth and health endpoints implemented in the app are:
   - `POST /api/v1/users` – create an account (Sign Up screen).
   - `POST /api/v1/users/login` – authenticate and persist the session locally (Sign In screen).
   - `GET/POST /api/v1/metrics` – sync health records (BMI, blood pressure, heart rate) for every family profile.
4. Existing sessions are restored automatically on app launch (Splash screen). Use the logout button on the Home screen to clear the stored session.
