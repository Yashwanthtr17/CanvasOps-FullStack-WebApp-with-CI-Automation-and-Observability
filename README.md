# CanvasOps — Full-Stack Web App with CI & Observability

CanvasOps is a small painting gallery built to demonstrate end-to-end delivery: a containerized PHP app, PostgreSQL, automated smoke tests, a Jenkins pipeline, and Grafana dashboards provisioned as code.

**Stack:** Docker Compose · PHP 8.2 + Apache · PostgreSQL 15 · Grafana OSS · Bash · Jenkins

> Local learning project, not production-ready. It has no authentication or TLS.

---

## Architecture

```text
Browser :8081 ──> PHP/Apache (app) ──> PostgreSQL (db)
                        ▲                    ▲
                        └── Grafana :3000 ───┘

Jenkins ──> scripts/ci.sh ──> build ──> lint ──> isolated stack ──> 18 smoke tests ──> cleanup
```

| Service | URL | Notes |
|---|---|---|
| Gallery | <http://localhost:8081> | Main app |
| JSON API | <http://localhost:8081/paintings.php> | `GET`, `POST`, `DELETE` |
| Grafana | <http://localhost:3000> | Admin credentials from `.env` |

---

## Quick start

**Requirements:** Docker Desktop or Docker Engine + Compose, Git, and Bash (Git Bash on Windows).

```bash
git clone https://github.com/Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability.git
cd CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability
cp .env.example .env
```

Generate two passwords and put them in `.env`:

```bash
openssl rand -hex 24
openssl rand -hex 24
```

```env
DB_PASSWORD=<first value>
GRAFANA_ADMIN_PASSWORD=<second value>
```

Start the stack:

```bash
docker compose up -d --build
docker compose ps
```

All three services should show `Up (healthy)`.

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8081/
curl -s http://localhost:8081/paintings.php
curl -s http://localhost:3000/api/health
```

Expected: `200`, `"success":true`, and `"database":"ok"`.

Stop or reset:

```bash
docker compose down      # keep the database volume
docker compose down -v   # delete the database volume (destructive)
```

> Renamed from `paintings-hall`: the old Compose project and volume are no longer used. To remove the old stack, run `docker compose -p paintings-hall down -v`. Back up any data first.

---

## Environment variables

| Variable | Required | Default | Purpose |
|---|---|---|---|
| `APP_PORT` | No | `8081` | Host port for the app |
| `GRAFANA_PORT` | No | `3000` | Host port for Grafana |
| `DB_PORT` | No | `5432` | Host port for PostgreSQL (localhost only) |
| `DB_NAME` | No | `canvasops-db` | Database name |
| `DB_USER` | No | `yashu` | Database user |
| `DB_PASSWORD` | **Yes** | — | Database password |
| `DB_SSLMODE` | No | `disable` | Use `require` for managed PostgreSQL |
| `GRAFANA_ADMIN_USER` | No | `yashu` | Grafana admin user |
| `GRAFANA_ADMIN_PASSWORD` | **Yes** | — | Grafana admin password |

CI ports can be overridden with `CI_APP_PORT`, `CI_GRAFANA_PORT`, `CI_DB_PORT`, and `CI_READY_TIMEOUT`.

---

## API

Served by `src/paintings.php`. Requests and responses are JSON.

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/paintings.php` | List paintings, newest first |
| `POST` | `/paintings.php` | Create a painting |
| `DELETE` | `/paintings.php?id={id}` | Delete a painting |

```bash
curl -X POST http://localhost:8081/paintings.php \
  -H 'Content-Type: application/json' \
  -d '{"title":"The Starry Night","artist":"Vincent van Gogh","year":1889}'
```

| Field | Required | Rules |
|---|---|---|
| `title` | Yes | Non-empty, at most 255 characters |
| `artist` | Yes | Non-empty, at most 255 characters |
| `year` | No | Integer from `0` to `9999` |
| `image_url` | No | Valid `http://` or `https://` URL |
| `description` | No | Text; blank becomes `NULL` |

Status codes: `200` success, `400` invalid input, `404` unknown id, `405` unsupported method, `500` server/database error.

---

## Database

`init-db/01-schema.sql` creates the `paintings` table, constraints, and the `created_at` index. PostgreSQL runs it **only when the volume is first created**.

To apply it manually to an existing database:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < init-db/01-schema.sql
```

Railway does not run `init-db` automatically; use the SQL in its query console. See [deploy/railway/README.md](deploy/railway/README.md).

---

## CI pipeline

`Jenkinsfile` has six stages. Each stage calls one reusable `scripts/ci.sh` phase, so local CI and Jenkins stay identical.

| # | Stage | Command |
|---|---|---|
| 1 | Check Docker | `bash scripts/ci.sh check` |
| 2 | Prepare Test Environment | `bash scripts/ci.sh prepare` |
| 3 | Build App Image | `bash scripts/ci.sh build` |
| 4 | Check PHP Syntax | `bash scripts/ci.sh lint` |
| 5 | Start Test Stack | `bash scripts/ci.sh start` |
| 6 | Run 18 Smoke Tests | `bash scripts/ci.sh test` |

Run the complete pipeline locally:

```bash
bash scripts/ci.sh
```

CI is isolated: project `canvasops-ci`, ports `18081`/`13000`/`15432`, its own volume, temporary `.env.ci`, and automatic cleanup. Logs are saved to `compose-logs.txt`.

**Jenkins setup:** create a Pipeline job named `canvasops`, choose **Pipeline script from SCM**, use this repository and branch `*/master`, and set the script path to `Jenkinsfile`.

The 18 smoke tests cover the home page, API CRUD, validation (400/404/405), Grafana health, datasource connectivity, dashboard provisioning, and a real SQL query. They are end-to-end tests, not unit tests.

---

## Grafana

Grafana starts with:

- PostgreSQL datasource `canvasops-postgres`
- **CanvasOps Overview** dashboard (`canvasops-overview`), set as the home dashboard
- 20 panels covering collection analytics and PostgreSQL health: totals, artists, years, growth, recent/oldest paintings, database size, cache hit ratio, connections, table activity, transactions, and uptime

Dashboard and datasource configuration live in `monitoring/grafana/` and are versioned in Git.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `DB_PASSWORD` or `GRAFANA_ADMIN_PASSWORD` must be set | Copy `.env.example` to `.env` and fill in both values |
| Port already allocated | Change `APP_PORT`, `GRAFANA_PORT`, or `DB_PORT` in `.env` |
| App returns 500 | Check `docker compose logs --tail=50 app db`; verify credentials and schema |
| Database auth fails after changing credentials | Recreate the volume with `docker compose down -v`, or update the role manually |
| Grafana cannot connect to the database | Check `DB_*` values and `DB_SSLMODE` |
| Old `paintings-hall` containers still exist | Remove once with `docker compose -p paintings-hall down -v` |
| Windows scripts fail with `\r` errors | Run them with Git Bash; `.gitattributes` enforces LF for scripts |
| Localhost fails from Bash on Windows | Use Git Bash, not WSL Bash, so `localhost` reaches Docker Desktop |

Useful diagnostics:

```bash
docker compose ps
docker compose logs --tail=50 app db grafana
docker compose config --quiet
```

Use `config --quiet` because plain `docker compose config` prints passwords.

---

## Documentation

- [OPTIMIZATION-REPORT.md](OPTIMIZATION-REPORT.md) — audit, measurements, and limitations
- [deploy/railway/README.md](deploy/railway/README.md) — optional Railway deployment
- [RESUME-PROJECT.md](RESUME-PROJECT.md) — resume and interview notes
- [.env.example](.env.example) — configuration template
