# VYTOR AI API

FastAPI + PostgreSQL 16 + SQLAlchemy 2 + Alembic. Optional for the app: the phone works fully
offline; the API adds accounts, sync across devices and (Phase 9) the AI assistant.

## Run locally (Windows, no Docker: portable Postgres)

```powershell
# One-time: Postgres 16 binaries in D:\dev\pgsql, data in D:\dev\pgdata
D:\dev\pgsql\bin\pg_ctl.exe -D D:\dev\pgdata -l D:\dev\pgdata\server.log start

# API (venv at D:\dev\venvs\vytor-api)
cd backend
copy .env.example .env        # then set JWT_SECRET
D:\dev\venvs\vytor-api\Scripts\alembic.exe upgrade head
D:\dev\venvs\vytor-api\Scripts\uvicorn.exe app.main:app --host 0.0.0.0 --port 8000
# http://localhost:8000/docs (dev only)

# Stop Postgres when done
D:\dev\pgsql\bin\pg_ctl.exe -D D:\dev\pgdata stop
```

On a phone: in the dev app open **Profile → Account and sync**, set the API address to
`http://<laptop's Wi-Fi IP>:8000`, then create an account.

## Run with Docker

```bash
cp .env.example .env   # set JWT_SECRET
docker compose up --build
```

## Tests

```powershell
D:\dev\venvs\vytor-api\Scripts\ruff.exe check .
D:\dev\venvs\vytor-api\Scripts\python.exe -m pytest -q     # uses TEST_DATABASE_URL (vytor_test)
```

End-to-end with the Flutter app (two simulated phones against this server):

```powershell
cd ..\app
$env:VYTOR_E2E_API = 'http://127.0.0.1:8000'; flutter test test/e2e
```

## Design

| Topic | Choice |
|---|---|
| Passwords | argon2id (argon2-cffi), ≥ 10 chars, common-password list |
| Tokens | 15-min JWT access; 30-day opaque refresh tokens stored as SHA-256, rotated on every use; reusing a rotated token revokes its whole family |
| Rate limits | 10/min per IP on auth routes, 100/min per user (in-memory; Redis for multi-instance) |
| Logs | Method, path, status, time only; emails, tokens, JWTs and passwords are masked by a logging filter |
| Sync | `POST /v1/sync/push`, `GET /v1/sync/pull?since=`; every row validated by a per-table schema mirroring the device's CHECKs; last-write-wins on `updated_at`; per-user change sequence as the cursor; deletes travel as tombstones |
| Storage | Identity tables are relational; synced rows are JSONB documents keyed by (user, table, id) |
| Deletion | `DELETE /v1/users/me` revokes tokens at once; data is hard-deleted after 24 h by an hourly job |
| Content | `app/content/*.json` exported from the app's Dart seed data (one source of truth) |
