# CanvasOps Optimization Report

**Project:** CanvasOps — Full-Stack Web App with CI Automation & Observability<br>
**Repository:** `Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability`  
**Baseline commit:** `dff674b` on `master`  
**Report date:** 2026-12-15  
**Scope:** performance, efficiency, code quality, readability, maintainability, reliability, security, and beginner friendliness — without changing the stack, UI/UX, container count, six Jenkins stages, 18 smoke tests, 20 Grafana panels, API contract, or persistent data design.

---

## 1. Executive summary

The original project already worked: three healthchecked containers, automatic schema initialization, a six-stage Jenkins pipeline, 18 passing smoke tests, and a provisioned 20-panel Grafana dashboard. The main weaknesses were duplication, avoidable image weight, weak boundary validation, missing HTTP hardening, a Grafana divide-by-zero edge case, and documentation that had drifted from the code.

This pass made the system smaller, safer, easier to maintain, and easier to learn from:

- Replaced duplicated Jenkins/CI logic with one reusable `scripts/ci.sh` phase interface.
- Reduced the application image from **731 MB to 723 MB** by removing build-only packages and redundant Dockerfile work.
- Added strict API validation, typed JSON handling, Unicode-aware length checks, and `RETURNING id`.
- Added a `created_at DESC` index for the gallery and monitoring queries.
- Added Apache/PHP security headers and disabled version banners and directory listing.
- Fixed the Grafana completeness query against an empty gallery and reduced refresh load from 10 s to 30 s.
- Preserved exactly **20 panels** and exactly **18 smoke tests**.
- Rewrote the README as a beginner-friendly operational guide with architecture, flows, file purposes, commands, troubleshooting, and an interview explanation.

**Measured results:** 18/18 smoke tests passed in three consecutive warm-cache CI runs (42.7 s, 44.7 s, 46.7 s; median 44.7 s) against a 45.3 s baseline. That range is local run-to-run noise, so no CI speed-up is claimed. The final cold-cache run took 374.9 s because Docker had pruned the PostgreSQL and Grafana images and re-pulled them; that number is an environment outlier, not a regression.

---

## 2. Audit findings and resolutions

| # | Finding | Risk / impact | Resolution |
|---|---|---|---|
| 1 | Jenkinsfile and `scripts/ci.sh` duplicated prepare/build/lint/start/test/cleanup logic | Two places to fix; local and Jenkins behavior could drift | `scripts/ci.sh` is now the single implementation; each Jenkins stage calls one phase |
| 2 | Docker image installed `libpq-dev` and kept it at runtime; build steps spread across layers | Larger image and more layers than necessary | Install runtime + build packages in one layer, build PDO, purge `libpq-dev`, remove apt lists, use `--no-install-recommends` |
| 3 | Dockerfile enabled unused `mod_rewrite` and rewrote Apache docroot with `sed`/`ENV` | Dead configuration and unnecessary build steps | Removed; the base image already uses `/var/www/html` |
| 4 | Frontend fetched the API again immediately after the server-rendered page loaded | One wasted request and a flash of duplicate work | Initial API call removed; retry happens only when the server-rendered page is in its error state |
| 5 | API validation used `empty()` and loose type handling | Year `0` and description `"0"` could be misread; arrays could cause warnings | Explicit `null`/empty handling, `is_string` checks, integer range `0–9999`, max length 255, http/https URL check |
| 6 | Create used `lastInsertId()` after the insert | Extra database round trip and weaker portability | `INSERT ... RETURNING id` |
| 7 | No index for the newest-first ordering used by the page and Grafana | Sort cost grows with table size | `idx_paintings_created_at` |
| 8 | Schema allowed blank titles/artists and out-of-range years | Invalid rows could bypass the app | `CHECK` constraints for non-blank text and year `0–9999` |
| 9 | No security headers; Apache/PHP exposed versions and directory listings | Needlessly easy fingerprinting and framing/content-type risks | CSP, nosniff, frame, referrer, permissions headers; `ServerTokens Prod`, `ServerSignature Off`, `expose_php=Off`, `Options -Indexes` |
| 10 | Grafana completeness divided by `COUNT(*)` | Division-by-zero on an empty gallery | `NULLIF(COUNT(*), 0)` |
| 11 | Grafana refreshed every 10 s | Three times the default query load for a local dashboard | Default refresh changed to 30 s; all panels preserved |
| 12 | Healthchecks were slow and had no curl timeout | Slower readiness detection and possible hangs | Shorter intervals/timeouts, `--max-time 5`, `pg_isready` with faster polling |
| 13 | CI cleanup could fail when `.env.ci` was missing | Noisy post-build failure after an earlier stage failed | Cleanup guards on file/daemon availability and is invoked with `|| true` in Jenkins |
| 14 | ShellCheck warnings in the CI/test scripts | Small quoting/arithmetic risks, especially under `set -e` | Fixed `rc` initialization, avoided `grep -q` pipeline race, used safe arithmetic |
| 15 | README had wrong repository URLs, missing file/flow explanations, and no measured results | Harder for a beginner or reviewer to run and understand | Rewrote README; corrected URLs; documented architecture, commands, API, CI, Grafana, security, troubleshooting, and limitations |
| 16 | `.env.example` had weak guidance and omitted `GRAFANA_PORT` | New users could not tell what was required | Added port/documentation sections, empty secret placeholders, generation guidance |
| 17 | `.dockerignore` did not exclude docs/deploy/test files | Unnecessary build context | Excludes docs, deploy, init-db, monitoring, tests, scripts, logs, and project evidence |

The local database still contains only real project data. Temporary rows created during verification were deleted, and the local volume was preserved (`docker compose down` without `-v`).

---

## 3. Changes by area

### 3.1 Application

| File | Change |
|---|---|
| `src/config.php` | Clearer connection helper, `connect_timeout=5`, removed redundant function guard |
| `src/paintings.php` | Reusable JSON/error helpers, typed input handling, stricter validation, `RETURNING id`, `Allow` header, `Cache-Control: no-store`, Unicode-aware max-length check |
| `src/index.php` | Escaping helper defined before the database `try` block, cleaner stats loop, correct year `0` and description `"0"` handling, `aria-busy`/`aria-atomic`, async image decoding, numeric input mode |
| `src/public/js/app.js` | Cached stat elements, JSON reader helper, browser validity check, `aria-busy`, safer delete error handling, removed duplicate initial fetch |
| `src/public/css/style.css` | Busy-state opacity and long-text wrapping |

The API contract is unchanged: the same methods, fields, success shape, error messages, and status codes remain. Validation is stricter only at the boundaries.

### 3.2 Database

| File | Change |
|---|---|
| `init-db/01-schema.sql` | Non-blank `CHECK` constraints, year range constraint, `created_at NOT NULL`, `idx_paintings_created_at` |

The script remains idempotent (`CREATE TABLE IF NOT EXISTS`, `CREATE INDEX IF NOT EXISTS`) so it can be re-run on an existing database without deleting data. PostgreSQL still runs it automatically only when the volume is initially empty. No destructive migration was added.

### 3.3 Docker and Compose

| File | Change |
|---|---|
| `Dockerfile` | One package/build layer; `--no-install-recommends`; purge build-only `libpq-dev`; remove apt lists; enable `headers`; install security config; disable `expose_php`; remove redundant `mod_rewrite`, docroot `sed`, and `ENV`; `EXPOSE 80` |
| `apache/security.conf` | Security headers, version hiding, `TraceEnable Off`, directory listing disabled |
| `docker-compose.yml` | Removed obsolete `APACHE_DOCUMENT_ROOT`; passed `DB_SSLMODE` to the app; faster healthchecks with bounded curl timeouts; disabled Grafana analytics/update checks |
| `.dockerignore` | Reduced build context by excluding docs, deployment guides, database init files, monitoring assets, tests, scripts, and logs |

### 3.4 Jenkins and Bash

| File | Change |
|---|---|
| `scripts/ci.sh` | Function-based phases (`all`, `check`, `prepare`, `build`, `lint`, `start`, `test`, `cleanup`); fixed CI project/ports/volume; temporary credentials; guarded cleanup; bounded waits; clearer logs |
| `Jenkinsfile` | Six stages remain, each calls one `ci.sh` phase; `post always` archives logs and runs guarded cleanup; kept `pollSCM`, timeout, concurrent-build guard, and build rotation |
| `tests/smoke.sh` | Still exactly 18 checks; clearer helpers, curl timeouts, safe test-title escaping, guarded cleanup, CR stripping |
| `tests/smoke.sh` cleanup | Deletes only the generated test row; no interpolation of arbitrary user input |

### 3.5 Grafana

| File | Change |
|---|---|
| `monitoring/grafana/dashboards/canvasops.json` | `NULLIF(COUNT(*), 0)` in the completeness query; dashboard description; clearer panel titles; 30 s refresh |
| `monitoring/grafana/provisioning/dashboards/dashboard.yml` | Provisioning refresh interval 10 s → 30 s |

All 20 panels and their panel IDs are preserved. The datasource UID, database queries, and provisioning layout are unchanged.

### 3.6 Documentation and configuration

| File | Change |
|---|---|
| `README.md` | Rewritten as the main guide: purpose, stack rationale, Mermaid + ASCII architecture, request/CI flows, directory tree, file purposes, environment table, quick start, API rules, database, Jenkins, testing, Grafana, security, measured results, troubleshooting, interview explanation, limitations |
| `OPTIMIZATION-REPORT.md` | This report |
| `deploy/railway/README.md` | Updated repo URL, schema snippet (constraints + index), and 30 s refresh text |
| `RESUME-PROJECT.md` | Corrected GitHub repository URL |
| `.env.example` | Safe placeholders, required secret guidance, port sections |
| `.gitignore` / `.gitattributes` | Reviewed; already correctly exclude `.env`, CI logs, and enforce LF for scripts/YAML |

---

## 4. Before/after metrics

### 4.1 Measured

| Metric | Before | After | Result |
|---|---|---|---|
| Application image size | 731 MB | 723 MB | **~8 MB smaller (~1.1%)** |
| Full CI, warm cache | 45.3 s (one run) | 42.7–46.7 s, median 44.7 s (three runs) | Within local noise; no speed-up claimed |
| Smoke tests | 18/18 | 18/18 | No regression |
| Grafana panels | 20 | 20 | No regression |
| Grafana default refresh | 10 s | 30 s | 3× fewer refresh cycles |
| PHP syntax | Passed before baseline CI | Passed | No regression |
| ShellCheck | Not part of baseline | Exit 0 | Improved script quality |

Measured on the project machine: Windows, Docker Desktop, local stack on overridden development ports, CI on its isolated ports. Image sizes are Docker's reported sizes (`docker images`); the after image inspect value was `722,610,770` bytes.

### 4.2 Expected improvements (not separately benchmarked)

| Change | Expected effect | Why it is not claimed as measured |
|---|---|---|
| Removed duplicate initial API fetch | One fewer HTTP request per normal page load | No browser network trace was captured before/after |
| `created_at DESC` index | Avoids a sort for newest-first queries as the table grows | The local dataset is tiny; index benefit is not visible at this size |
| Faster healthcheck intervals | Faster readiness detection | Startup timing varies with host cache and image pulls |
| 30 s Grafana refresh | Fewer datasource queries per hour | Dashboard load was not benchmarked under sustained use |
| Smaller build context | Less data sent to the Docker builder | Build cache state varied between runs |
| API validation/`RETURNING id` | Fewer invalid rows and one fewer database round trip on create | No throughput benchmark was run |

### 4.3 Page/API timing samples

Ten local page requests after the changes ranged from roughly **23–61 ms**; ten API requests ranged from roughly **24–62 ms**. The baseline was roughly 30–38 ms for the page and about 30 ms for the API on an empty database. These differences are dominated by local Docker/Windows networking noise, so no latency improvement is claimed. The index is a scalability change, not a demonstrated speed-up at the current data size.

### 4.4 Cold-cache outlier

The final clean CI run took **374.9 s** because Docker had pruned the Grafana and PostgreSQL images and needed to pull roughly 600 MB again. This is not a fair before/after comparison.

Even with warm images, CI duration is noisy: the three final samples were 46.7 s, 44.7 s, and 42.7 s, compared with a single 45.3 s baseline. The median is 44.7 s, which is within normal local variance. No pipeline speed-up is claimed; the CI changes target isolation, cleanup safety, and maintainability.

---

## 5. Verification evidence

Only executed checks are listed. No tests are claimed as run when they were not.

### 5.1 Full CI

Command:

```bash
bash scripts/ci.sh
```

Result:

```text
Smoke test summary: 18 passed, 0 failed
CI passed.
Logs saved to compose-logs.txt
```

Exit code: `0` in all three final warm-cache runs. Durations: **46.7 s, 44.7 s, and 42.7 s** (median **44.7 s**). Each run included Docker checks, temporary credentials, Compose validation, image build, PHP lint, isolated stack startup, app/Grafana readiness waits, all 18 smoke tests, log archival, and cleanup.

An earlier 41.0 s sample was taken before the final Grafana/security edits and is not used for the before/after comparison.

### 5.2 Individual Jenkins phases

The six Jenkins phases were invoked separately in sequence:

```text
check → prepare → build → lint → start → test → cleanup
```

Each phase exited successfully, `.env.ci` was created and then removed, and the CI project had no remaining containers afterward. This validates the stage boundary behavior, not the Jenkins server itself.

### 5.3 Static checks

- `php -l` on `src/config.php`, `src/index.php`, and `src/paintings.php`: all passed.
- `node --check src/public/js/app.js`: passed.
- `bash -n scripts/ci.sh` and `bash -n tests/smoke.sh`: passed.
- ShellCheck (`koalaman/shellcheck:stable`) on both scripts: exit `0`.
- Dashboard JSON parsed successfully: 20 panels, no duplicate panel IDs.
- `docker compose config --quiet`: passed.

### 5.4 Manual API and security checks

| Check | Result |
|---|---|
| Valid create, list, delete | Passed |
| GET contains created title | Passed |
| Delete unknown id | `404` |
| Delete without id | `400` |
| `PUT` | `405` |
| Empty title/artist | `400` with expected message |
| Invalid year | `400` with expected message |
| Invalid image URL | `400` with expected message |
| Title over 255 characters | `400` |
| Array title (wrong type) | `400` |
| Raw `<script>` title/artist rendered in page | Escaped (`&lt;script&gt;...`) |
| Security headers present | CSP, nosniff, frame, referrer, permissions |
| PHP version banner | Hidden |
| Apache version detail | Reduced to `Server: Apache` |
| Directory request `/public/` | `403`, not a listing |
| Nonexistent directory | `404` |
| Database index present | `idx_paintings_created_at` |
| Data survives `docker compose restart` | Passed; probe row still present |
| Test rows removed afterward | Count `0` |
| Grafana dashboard title and 30 s refresh | Confirmed through the Grafana API |
| Grafana provisioning and 20 panels | Confirmed by JSON and running container |

The local stack was stopped with `docker compose down` (no `-v`), so the local database volume was preserved.

---

## 6. Preserved behavior and constraints

- **Technology stack:** HTML/CSS/JS, PHP 8.2, Apache, PostgreSQL 15, Docker Compose, Jenkins, Grafana, Bash.
- **Three containers:** app, database, Grafana.
- **Six Jenkins stages** with the same purpose.
- **Exactly 18 smoke tests.**
- **Exactly 20 Grafana panels**, same dashboard UID `canvasops-overview`.
- **API methods and success/error shapes** (`GET`, `POST`, `DELETE`; 400/404/405 behavior; POST success remains HTTP 200).
- **Automatic initialization** on a fresh volume.
- **Healthchecks, provisioning, persistent volume, CI isolation, temporary credentials, log archiving, and cleanup.**
- **No new frameworks, services, containers, or runtime dependencies.**
- **No UI redesign.**

---

## 7. Limitations and non-goals

- The project remains a **local, single-host** system. It is not cloud-deployed.
- No application authentication, authorization, TLS, rate limiting, or CSRF layer exists.
- Grafana monitors PostgreSQL health and collection data, not application request latency or error rates.
- The 18 checks are **end-to-end smoke tests**, not unit tests.
- The `created_at` index was not benchmarked on a large dataset.
- No load, soak, or failure-injection testing was performed.
- No container vulnerability scan or image registry push was added.
- Jenkins itself was not available in this environment; its exact stage commands were executed individually.
- The image is still about 723 MB because the PHP/Apache base and runtime libraries dominate it. A multi-stage build or a different base image could reduce it further, but that was outside the scope of preserving the existing stack and behavior.
- The final cold-cache CI duration is not directly comparable to the baseline because Docker image pulls dominated it.

---

## 8. How to reproduce

```bash
# Static checks
bash -n scripts/ci.sh
bash -n tests/smoke.sh

# Full isolated CI (18 tests, logs, cleanup)
bash scripts/ci.sh

# Local stack (requires .env with passwords)
docker compose up -d --build
docker compose ps

# Manual API checks
curl -s http://localhost:8081/paintings.php
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8081/
curl -s http://localhost:3000/api/health

# Stop without deleting data
docker compose down
```

To inspect the image size:

```bash
docker images --format "{{.Repository}}:{{.Tag}} {{.Size}}"
```

To inspect the Grafana dashboard:

```bash
curl -u "$GRAFANA_ADMIN_USER:$GRAFANA_ADMIN_PASSWORD" \
  http://localhost:3000/api/dashboards/uid/canvasops-overview
```

---

## 9. File summary

| File | Status | Summary |
|---|---|---|
| `Dockerfile` | Modified | Slimmer one-layer build, security config, redundant Apache work removed |
| `docker-compose.yml` | Modified | Faster healthchecks, `DB_SSLMODE`, removed obsolete env, analytics disabled |
| `Jenkinsfile` | Modified | Six stages call reusable `ci.sh` phases; guarded cleanup/log archival |
| `apache/security.conf` | Added | Headers, version hiding, trace disabled, no directory listing |
| `init-db/01-schema.sql` | Modified | Constraints, `NOT NULL` created_at, created_at index |
| `monitoring/grafana/dashboards/canvasops.json` | Modified | Divide-by-zero fix, description, clearer titles, 30 s refresh |
| `monitoring/grafana/provisioning/dashboards/dashboard.yml` | Modified | 30 s provisioning refresh |
| `scripts/ci.sh` | Modified | Single CI implementation with phase subcommands and guarded cleanup |
| `tests/smoke.sh` | Modified | Still 18 tests; safer helpers, timeouts, cleanup |
| `src/config.php` | Modified | Clearer PDO helper and connection timeout |
| `src/index.php` | Modified | Safer rendering, correct zero-value handling, accessibility improvements |
| `src/paintings.php` | Modified | Typed validation, reusable JSON/error helpers, `RETURNING id`, no-store |
| `src/public/js/app.js` | Modified | Removed duplicate initial fetch, safer DOM/error handling |
| `src/public/css/style.css` | Modified | Busy state and long-text wrapping |
| `.env.example` | Modified | Required-secret guidance and complete port list |
| `.dockerignore` | Modified | Smaller build context |
| `README.md` | Rewritten | Beginner-friendly guide with architecture, commands, flows, and limitations |
| `OPTIMIZATION-REPORT.md` | Added | This report |
| `deploy/railway/README.md` | Modified | Correct repo URL, current schema, 30 s refresh |
| `RESUME-PROJECT.md` | Modified | Correct repo URL |

All changes are left uncommitted for review. Nothing was pushed to GitHub.
