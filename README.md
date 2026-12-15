# CanvasOps — Full-Stack Web App with CI Automation & Observability

CanvasOps is a small painting gallery built to demonstrate **end-to-end delivery**: a real web app, a database, automated tests, a CI pipeline, and monitoring provisioned as code.

The app is intentionally simple — add a painting, browse the collection, delete a painting. The engineering around it is the point.

**Stack:** Docker Compose · PHP 8.2 + Apache · PostgreSQL 15 · Grafana OSS · Bash · Jenkins

**Verified locally:** 18/18 smoke tests pass; see [Measured results](#measured-results).

> **Scope:** this is a local, single-host learning project. It is not a production deployment, has no application authentication or TLS, and does not claim high availability.

---

## 1. What the project demonstrates

- **Three healthchecked containers** with dependency-aware startup and one-command local setup.
- **Automatic database initialization** on first start, including constraints and a query index.
- **A six-stage Jenkins pipeline** that builds, lints, starts an isolated stack, runs 18 smoke tests, archives logs, and always cleans up.
- **Observability as code:** a provisioned Grafana datasource and a 20-panel PostgreSQL/collection dashboard.
- **Security hygiene:** prepared SQL statements, output escaping, validation, security headers, hidden version banners, localhost-only database port, and temporary CI credentials.

---

## 2. Architecture

```mermaid
flowchart LR
    Browser[Browser] -->|HTTP :8081| App["PHP 8.2 + Apache<br/>app container"]
    App -->|"PDO prepared SQL<br/>:5432"| DB[("PostgreSQL 15<br/>db container")]
    Grafana["Grafana OSS<br/>grafana container"] -->|"SQL :5432"| DB

    Jenkins["Jenkins<br/>6 stages"] --> CI["scripts/ci.sh"]
    CI -->|"isolated project + ports<br/>18081 / 13000 / 15432"| TestStack["Temporary Compose stack"]
    TestStack --> Smoke["18 smoke tests"]
    Smoke --> Logs["compose-logs.txt"]
    Logs --> Cleanup["Always: remove stack<br/>and temporary credentials"]
```

```text
Browser ──────────────► PHP/Apache app ──────► PostgreSQL
                              ▲                    ▲
                              │                    │
                        Grafana dashboard ─────────┘

Jenkins ──► ci.sh ──► build ──► lint ──► isolated stack ──► 18 tests ──► logs + cleanup
```

### Request and data flow

1. A browser requests `/`. `src/index.php` queries PostgreSQL for the newest paintings and renders the page as HTML.
2. `src/public/js/app.js` calls `GET /paintings.php` only when the server-rendered page is in an error state. It also submits new paintings with `POST` and deletes them with `DELETE`.
3. PostgreSQL stores the rows. The schema is applied automatically **only when the database volume is first created**.
4. Grafana reads the same database through a provisioned PostgreSQL datasource. It does not receive data from the app.

### Why each piece exists

| Decision | Reason |
|---|---|
| Docker Compose | Reproducible local startup without installing PHP, PostgreSQL, or Grafana on the host |
| PHP + Apache | Minimal HTTP/database app that keeps the focus on delivery rather than a framework |
| PostgreSQL | Real relational storage with constraints, indexes, and analytical SQL |
| Grafana provisioning | Dashboard and datasource are versioned in Git instead of clicked together manually |
| Jenkins | Demonstrates declarative pipelines, `pollSCM`, `post` cleanup, and artifact archiving |
| Bash + curl tests | Fast end-to-end checks against the running system, including Grafana itself |

---

## 3. Repository structure

```text
CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability/
├── Dockerfile                     # PHP 8.2 + Apache app image
├── docker-compose.yml             # app, PostgreSQL, and Grafana services
├── Jenkinsfile                    # six-stage declarative pipeline
├── apache/
│   └── security.conf              # headers, version hiding, no directory listing
├── init-db/
│   └── 01-schema.sql              # table, constraints, created_at index
├── monitoring/
│   └── grafana/
│       ├── Dockerfile             # Railway-only Grafana image
│       ├── dashboards/
│       │   └── canvasops.json      # 20-panel dashboard
│       └── provisioning/
│           ├── dashboards/dashboard.yml
│           └── datasources/datasource.yml
├── scripts/
│   └── ci.sh                      # reusable CI phases + full local run
├── src/
│   ├── config.php                 # PDO connection helper
│   ├── index.php                  # server-rendered gallery page
│   ├── paintings.php              # JSON API: GET / POST / DELETE
│   └── public/
│       ├── css/style.css
│       └── js/app.js
├── tests/
│   └── smoke.sh                   # exactly 18 end-to-end checks
├── deploy/
│   └── railway/README.md          # optional Railway deployment guide
├── .env.example                   # safe template; real .env is gitignored
├── OPTIMIZATION-REPORT.md         # audit, changes, measurements, limitations
└── README.md
```

### Important files

| File | Purpose |
|---|---|
| `docker-compose.yml` | Defines the three services, healthchecks, network, ports, and persistent volume |
| `Dockerfile` | Installs the PostgreSQL PDO extension and curl, adds security config, copies app source |
| `init-db/01-schema.sql` | Creates `paintings`, validation constraints, and `idx_paintings_created_at` |
| `src/paintings.php` | API contract: validation, prepared statements, status codes, JSON responses |
| `src/index.php` | HTML page, server-side gallery, escaping, stats fallback |
| `src/public/js/app.js` | Progressive enhancement for add/delete without a full page reload |
| `scripts/ci.sh` | One implementation used both locally and by Jenkins |
| `Jenkinsfile` | Six visible stages; each calls one `ci.sh` phase |
| `tests/smoke.sh` | 18 app/API/Grafana checks with a cleanup trap |
| `monitoring/grafana/dashboards/canvasops.json` | Versioned 20-panel dashboard |

---

## 4. Quick start

### Prerequisites

- Docker Desktop on Windows/macOS, or Docker Engine + Compose on Linux
- Git
- Bash (Git Bash on Windows) for the helper scripts

You do **not** need PHP, PostgreSQL, Grafana, or Jenkins installed to run the app.

### 1. Clone and configure

```bash
git clone https://github.com/Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability.git
cd CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability
cp .env.example .env
```

Generate two strong passwords:

```bash
openssl rand -hex 24
openssl rand -hex 24
```

If `openssl` is unavailable, use a password manager or any long random value. Open `.env` and fill in:

```env
DB_PASSWORD=<first random value>
GRAFANA_ADMIN_PASSWORD=<second random value>
```

`DB_USER` and `GRAFANA_ADMIN_USER` can stay as your chosen usernames. Never commit `.env`.

### 2. Start the stack

```bash
docker compose up -d --build
```

The first run downloads the base images and can take a few minutes. Later starts are much faster.

| Service | URL | Notes |
|---|---|---|
| Gallery | <http://localhost:8081> | Main app |
| JSON API | <http://localhost:8081/paintings.php> | `GET`, `POST`, `DELETE` |
| Grafana | <http://localhost:3000> | Log in with the Grafana values from `.env` |

### 3. Check health

```bash
docker compose ps
```

All three services should eventually show `Up (healthy)`.

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8081/
curl -s http://localhost:8081/paintings.php
curl -s http://localhost:3000/api/health
```

Expected: `200`, `"success":true`, and `"database":"ok"`.

### 4. Stop or reset

```bash
docker compose down      # stop containers, keep the database volume
docker compose down -v   # stop containers and delete the database volume
```

`down -v` is destructive. Use it only when you intentionally want a fresh database.

> **Upgrading from the old `paintings-hall` project name?** The Compose project, network, volume, and database are now named `canvasops*`, so data in the old volume is not reused. Back up anything you need, then remove the old stack with `docker compose -p paintings-hall down -v`. The renamed stack initializes a fresh database on its first start.

---

## 5. Environment variables

| Variable | Required | Default | Used by | Purpose |
|---|---|---|---|---|
| `APP_PORT` | No | `8081` | Compose | Host port for the gallery |
| `GRAFANA_PORT` | No | `3000` | Compose | Host port for Grafana |
| `DB_PORT` | No | `5432` | Compose | Host port for PostgreSQL (bound to `127.0.0.1`) |
| `DB_NAME` | No | `canvasops-db` | app, db, Grafana | Database name |
| `DB_USER` | No | `yashu` | app, db, Grafana | Database user |
| `DB_PASSWORD` | **Yes** | — | app, db, Grafana | Database password; Compose refuses to start without it |
| `DB_SSLMODE` | No | `disable` | app, Grafana | `require` for managed PostgreSQL such as Railway |
| `GRAFANA_ADMIN_USER` | No | `yashu` | Grafana | Initial Grafana admin username |
| `GRAFANA_ADMIN_PASSWORD` | **Yes** | — | Grafana | Grafana admin password; Compose refuses to start without it |

The CI script additionally supports `CI_APP_PORT`, `CI_GRAFANA_PORT`, `CI_DB_PORT`, and `CI_READY_TIMEOUT` to override its fixed defaults.

---

## 6. API

The API is served by `src/paintings.php`. Requests and responses are JSON.

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/paintings.php` | List all paintings, newest first |
| `POST` | `/paintings.php` | Create a painting |
| `DELETE` | `/paintings.php?id={id}` | Delete one painting |

### Create a painting

```bash
curl -X POST http://localhost:8081/paintings.php \
  -H 'Content-Type: application/json' \
  -d '{"title":"The Starry Night","artist":"Vincent van Gogh","year":1889}'
```

Accepted fields:

| Field | Required | Rules |
|---|---|---|
| `title` | Yes | Non-empty text, at most 255 characters after trimming |
| `artist` | Yes | Non-empty text, at most 255 characters after trimming |
| `year` | No | Integer from `0` to `9999`; empty string becomes `NULL` |
| `image_url` | No | Valid `http://` or `https://` URL |
| `description` | No | Text; blank becomes `NULL` |

Successful creation returns the new id:

```json
{"success":true,"id":1}
```

### List and delete

```bash
curl -s http://localhost:8081/paintings.php
curl -X DELETE "http://localhost:8081/paintings.php?id=1"
```

### Status codes

| Code | Meaning |
|---|---|
| `200` | Successful `GET`, `POST`, or `DELETE` |
| `400` | Invalid JSON, missing title/artist, invalid year, invalid URL, or missing id |
| `404` | Delete requested for an id that does not exist |
| `405` | Unsupported method (for example `PUT`) |
| `500` | Database or unexpected server failure; details are logged server-side |

API responses include `Cache-Control: no-store` so browsers do not reuse stale gallery data.

---

## 7. Database

`init-db/01-schema.sql` is mounted into PostgreSQL's `/docker-entrypoint-initdb.d/` directory. PostgreSQL runs it **only when the data volume is empty**.

The schema includes:

- `SERIAL` primary key and `created_at` timestamp
- `NOT NULL` constraints for title, artist, and created time
- `CHECK` constraints for non-blank title/artist and year range `0–9999`
- `idx_paintings_created_at` for the newest-first gallery and Grafana panels

To apply the schema manually to an existing database:

```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < init-db/01-schema.sql
```

In PowerShell:

```powershell
Get-Content -Raw init-db/01-schema.sql | docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

The `POSTGRES_USER` and `POSTGRES_DB` variables already exist inside the database container, so this works even after you change the names in `.env`.

Railway's managed PostgreSQL does not run `init-db` automatically; use the same SQL in the Railway query console. See [deploy/railway/README.md](deploy/railway/README.md).

---

## 8. Jenkins CI pipeline

The `Jenkinsfile` has six visible stages. Every stage calls a single reusable script phase, so local CI and Jenkins cannot drift apart.

| # | Stage | Command | What it verifies |
|---|---|---|---|
| 1 | Check Docker | `bash scripts/ci.sh check` | Docker CLI, Compose, and daemon access |
| 2 | Prepare Test Environment | `bash scripts/ci.sh prepare` | Generates temporary `.env.ci`, validates Compose |
| 3 | Build App Image | `bash scripts/ci.sh build` | Builds the app image |
| 4 | Check PHP Syntax | `bash scripts/ci.sh lint` | Runs `php -l` on every PHP file |
| 5 | Start Test Stack | `bash scripts/ci.sh start` | Starts isolated services and waits for app + Grafana health |
| 6 | Run 18 Smoke Tests | `bash scripts/ci.sh test` | Runs the app, API, and Grafana checks |

### CI isolation

The CI stack uses:

- Project name `canvasops-ci`
- Ports `18081` (app), `13000` (Grafana), and `15432` (database)
- Its own Docker volume
- Fresh random passwords in `.env.ci`
- Its own cleanup: `docker compose down -v`, removal of `.env.ci`, and log archival

It does not touch the local Compose project or its volume.

### Triggers and behavior

- Manual build via **Build Now**
- `pollSCM` checks `master` about every five minutes
- 25-minute timeout
- Concurrent builds disabled
- Last 10 builds retained
- `post { always { ... } }` saves `compose-logs.txt`, tears down the CI stack, deletes `.env.ci`, and archives the log even when a stage fails

### Jenkins setup

Jenkins needs Docker, Git, Bash, curl, and the **Git** and **Pipeline** plugins. To create the job:

1. **New Item** → Pipeline → name it `canvasops`.
2. Select **Pipeline script from SCM**.
3. Repository: `https://github.com/Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability.git`
4. Branch: `*/master`
5. Script path: `Jenkinsfile`

If Jenkins runs in WSL and cannot access Docker:

```bash
sudo usermod -aG docker jenkins
sudo systemctl restart jenkins
```

Also enable **Docker Desktop → Settings → Resources → WSL Integration** for the distro.

> The Jenkins stages were exercised individually during development, but the Jenkins server itself was not available in the verification environment. The same commands were run successfully through `scripts/ci.sh`.

---

## 9. Run the same checks locally

```bash
bash scripts/ci.sh
```

This no-argument form runs the complete flow: check, prepare, build, lint, start, test, save logs, and cleanup. It uses the isolated CI project and ports, not your local `.env`.

A successful run ends with:

```text
Smoke test summary: 18 passed, 0 failed

CI passed.
Logs saved to compose-logs.txt
```

Individual phases are useful for debugging. Run `prepare` before `build`, `start`, or `test`, because those phases use the generated `.env.ci`:

```bash
bash scripts/ci.sh check
bash scripts/ci.sh prepare
bash scripts/ci.sh build
bash scripts/ci.sh lint
bash scripts/ci.sh start
bash scripts/ci.sh test
bash scripts/ci.sh cleanup
```

The 18 checks cover:

1. Home page returns HTTP 200
2. GET reports success
3. POST creates a painting
4. New painting appears in GET
5. POST returns the new id
6. DELETE without id returns 400
7. DELETE with unknown id returns 404
8. DELETE removes the painting
9. Deleted painting disappears from GET
10. POST rejects missing title/artist
11. POST rejects a non-numeric year
12. PUT returns 405
13. Grafana is healthy
14. Grafana PostgreSQL datasource is healthy
15. Dashboard is provisioned
16. Dashboard contains the Total Paintings panel
17. Grafana can query the paintings table
18. Grafana query returns no API error

These are end-to-end smoke tests, not unit tests.

---

## 10. Grafana dashboard

Grafana starts with:

- A provisioned PostgreSQL datasource named `canvasops-postgres`
- The **CanvasOps Overview** dashboard, set as the home dashboard
- A 30-second default refresh (the previous default was 10 seconds)

The dashboard keeps all 20 panels:

**Collection analytics:** Total Paintings · Artists · Oldest Year · Newest Year · Last Painting Added · Collection Growth (cumulative) · Paintings Added per Day · Paintings by Artist · Paintings by Century · Collection Completeness · Recent Paintings · Oldest Paintings

**PostgreSQL health:** Database Size · PostgreSQL Cache Hit Ratio · Database Connections · Paintings Table Rows · Paintings Table Maintenance · Paintings Table Activity · Database Transactions · PostgreSQL Uptime

The **Collection Completeness** query uses `NULLIF(COUNT(*), 0)` so an empty gallery does not cause division-by-zero errors.

Grafana monitors the **database**, not application request latency, error rates, or business events. Those would require a metrics endpoint and Prometheus or similar.

---

## 11. Security and reliability

Implemented:

- PDO prepared statements with `ATTR_EMULATE_PREPARES => false`
- Server-side validation of text length, year range, URL scheme, and JSON shape
- HTML escaping in `index.php` and `textContent` / attribute-safe updates in the frontend
- `Content-Security-Policy`, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, and `Permissions-Policy`
- `ServerTokens Prod`, `ServerSignature Off`, `TraceEnable Off`, and `expose_php=Off`
- Apache directory listing disabled
- Database port published only on `127.0.0.1`
- `.env` and `.env.*` gitignored; only `.env.example` is committed
- Temporary CI credentials generated with `openssl rand -hex 24`, written with `umask 077`, and deleted after the run
- Healthchecks and `depends_on: condition: service_healthy`
- `connect_timeout=5` on the PDO connection
- Cleanup that runs even when a CI stage fails

Not implemented: application login, authorization, TLS, rate limiting, CSRF protection, migrations, and backups. This is appropriate for a local demo, not for production.

---

## 12. Measured results

Measured on the project machine on 2026-12-15 (Windows + Docker Desktop, warm image cache unless noted):

| Metric | Before | After | Change |
|---|---|---|---|
| Application image size | 731 MB | 723 MB | ~8 MB smaller (~1.1%) |
| Full CI, warm cache | 45.3 s (one baseline run) | 42.7–46.7 s, median 44.7 s (three runs) | Within local noise; no speed-up claimed |
| Grafana dashboard refresh | 10 s | 30 s | 3× fewer refresh cycles |
| Initial API fetch | Server render + duplicate API call | API call only on server error | One fewer request per normal page load |
| App healthcheck interval | 30 s | 10 s | Faster health detection |
| Database healthcheck interval | 30 s | 5 s | Faster readiness detection |
| Grafana healthcheck interval | 30 s | 10 s | Faster health detection |
| Security headers | None | CSP, nosniff, frame, referrer, permissions | Added |
| Apache version disclosure | On | Hidden | Reduced fingerprinting |

The page and API response times were also sampled, but the differences were within local network noise (roughly 20–60 ms for both) and are **not** presented as a performance win. The index is expected to help as the table grows; it has not been load-tested at scale.

The final clean CI run took **374.9 s** because Docker had pruned the PostgreSQL and Grafana images and had to pull them again. That is a cold-cache outlier, not a representative build time.

CI duration varies between runs because it includes image build, container startup, Grafana provisioning, and local Docker overhead. The three final warm-cache samples were 46.7 s, 44.7 s, and 42.7 s; the baseline was 45.3 s. The changes target image size, isolation, and safety, not raw pipeline speed.

Full details: [OPTIMIZATION-REPORT.md](OPTIMIZATION-REPORT.md).

---

## 13. Troubleshooting

| Problem | Likely cause | Fix |
|---|---|---|
| `DB_PASSWORD must be set in .env` | `.env` missing or password empty | Copy `.env.example` to `.env` and set a value |
| `GRAFANA_ADMIN_PASSWORD must be set in .env` | Grafana password empty | Set it in `.env` |
| Old `paintings-hall` containers still exist | The project was renamed to `canvasops` | Remove the old stack once with `docker compose -p paintings-hall down -v`, then start the renamed stack |
| `port is already allocated` | Another process uses 8081/3000/5432 | Change `APP_PORT`, `GRAFANA_PORT`, or `DB_PORT` in `.env` |
| CI fails on ports 18081/13000/15432 | Another process is using a CI port | Set `CI_APP_PORT`, `CI_GRAFANA_PORT`, or `CI_DB_PORT` |
| App returns 500 | Database not ready, wrong credentials, or schema missing | `docker compose logs --tail=50 app db`; verify `.env` and schema |
| Database authentication fails after changing credentials | Volume was initialized with the old user/password | Use a fresh volume with `docker compose down -v` (deletes data), or update the role manually |
| Grafana says database connection failed | Wrong `DB_*` values or `DB_SSLMODE` | Check Grafana logs and `.env`; use `require` only for managed PostgreSQL |
| Grafana dashboard missing | Provisioning mount or dashboard UID changed | Check `monitoring/grafana/provisioning/` and `docker compose logs grafana` |
| App page looks stale after an edit | Local bind mount or browser cache | Hard refresh; verify `./src` is mounted into the app container |
| Jenkins cannot use Docker | Jenkins user lacks access | `sudo usermod -aG docker jenkins && sudo systemctl restart jenkins`; enable WSL integration |
| CI leaves a test row | Docker was unavailable during cleanup | Delete it manually with `DELETE FROM paintings WHERE title LIKE 'smoke-test-%';` |
| `docker compose down` hangs | WSL/Docker Desktop issue | Restart Docker Desktop; retry `docker compose down` |
| Windows scripts fail with `\r` errors | CRLF line endings | Use Git Bash; `.gitattributes` enforces LF for scripts |

Useful diagnostics:

```bash
docker compose ps
docker compose logs --tail=50 app
docker compose logs --tail=50 db
docker compose logs --tail=50 grafana
docker compose config --quiet
```

Use `config --quiet` rather than plain `docker compose config`: the full output includes your passwords.

---

## 14. How to explain this in an interview

**Short version:**

> “CanvasOps is a small painting gallery used to practise end-to-end delivery. Three Docker services — PHP/Apache, PostgreSQL, and Grafana — start with one Compose command. PostgreSQL creates its schema on first start. A six-stage Jenkins pipeline builds the image, lints the PHP, starts a completely isolated test stack with temporary credentials, runs 18 smoke tests, archives the logs, and tears everything down. Grafana is provisioned from code with a 20-panel dashboard for collection analytics and PostgreSQL health. The app is deliberately simple; the project is about making the delivery repeatable, testable, and observable.”

**If asked “why is the app so simple?”**

> “Because I wanted the engineering to be inspectable. A small CRUD app makes the pipeline, isolation, validation, and monitoring the main subject rather than hiding them behind a framework.”

**If asked “what would you improve next?”**

> “Deploy it to a small cloud host with HTTPS, add a second CI path with GitHub Actions, add PHPUnit for unit-level validation, add application metrics through Prometheus, and introduce authentication and rate limiting.”

**If asked “is this production-ready?”**

> “No, and the README says so. It is a local single-host project. It demonstrates the delivery patterns, but production would need TLS, secrets management, backups, migrations, authentication, alerting, and a managed database.”

---

## 15. Limitations and next steps

Current limitations:

- Local single-host deployment only; no live URL
- No application authentication or authorization
- No TLS termination (the app serves HTTP locally)
- Grafana covers PostgreSQL health, not application request metrics
- Smoke tests are end-to-end, not unit tests
- No load, soak, or failure-injection testing
- Schema changes are applied manually to existing databases; no migration tool
- No image registry or vulnerability scan in the pipeline

A sensible improvement order:

1. Deploy to a small VM or managed platform with HTTPS.
2. Add GitHub Actions as a second CI path.
3. Add PHPUnit tests for validation and API contracts.
4. Add a `/metrics` endpoint + Prometheus for application-level observability.
5. Add authentication, rate limiting, and pagination.
6. Add migrations and automated backups.
7. Scan and push the image to a registry.

---

## 16. Related documentation

- [OPTIMIZATION-REPORT.md](OPTIMIZATION-REPORT.md) — audit, changes, before/after measurements, test evidence, and limitations
- [deploy/railway/README.md](deploy/railway/README.md) — optional Railway deployment guide
- [RESUME-PROJECT.md](RESUME-PROJECT.md) — resume and interview notes
- [.env.example](.env.example) — configuration template
