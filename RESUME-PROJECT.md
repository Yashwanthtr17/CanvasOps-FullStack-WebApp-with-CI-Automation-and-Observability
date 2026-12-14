# Resume Kit — Paintings Hall

> **Positioning:** Do not sell an art gallery. Sell **end-to-end delivery** — containerization, CI/CD, automated testing, and observability built around a real web app.

The app is intentionally simple. The engineering is in everything around it. That is the story.

---

## 1. The resume entry (copy-paste)

**Paintings Hall — Dockerized Full-Stack App with CI/CD & Observability**<br>
*Personal Project · Solo · [GitHub](https://github.com/Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability) · Live Demo: add after deploying*<br>
**Tech:** Docker, Docker Compose, Jenkins, PHP 8.2, Apache, PostgreSQL 15, Grafana, Bash, Linux, Git, REST API

- Containerized a PHP 8.2/Apache + PostgreSQL 15 gallery into 3 healthchecked Docker services with automatic schema initialization, dependency-aware startup, and one-command local setup.
- Built a 6-stage Jenkins CI/CD pipeline that builds the image, lints PHP, boots an isolated test stack with ephemeral credentials on separate ports and volumes, runs 18 end-to-end smoke tests, archives logs, and cleans up automatically.
- Wrote Bash/curl tests covering CRUD, input validation, HTTP 400/404/405 behavior, Grafana health, datasource connectivity, and dashboard provisioning to catch API and configuration regressions automatically.
- Provisioned a 20-panel Grafana dashboard as code for collection analytics and PostgreSQL health (cache-hit ratio, connections, table activity, uptime); documented setup, API usage, and troubleshooting in the README.

**If you only have room for 3 bullets**, use bullets 1, 2, and 4.

**Do not add** “production-grade,” “highly scalable,” “cloud deployed,” or “unit tested” until those things are actually true.

---

## 2. Project title options

| Use | Title | Why |
|---|---|---|
| **Recommended for resume** | **Paintings Hall — Dockerized Full-Stack App with CI/CD & Observability** | Clear, keyword-rich, honest |
| DevOps-heavy roles | **GalleryOps — End-to-End CI/CD & Observability for a Containerized Web App** | Product-style name; leads with the engineering |
| ATS-heavy applications | **Containerized PHP/PostgreSQL Web App with Jenkins CI/CD and Grafana Monitoring** | Maximum keyword matching |
| LinkedIn / portfolio | **From Commit to Dashboard: Building a Repeatable Delivery Pipeline for a Dockerized Web App** | Story-driven; good for a post or case study |

**Rule:** the title should contain at least two of — Docker, CI/CD, Jenkins, PostgreSQL, Grafana, Observability. Recruiters scan for role keywords, not project themes.

---

## 3. Tech stack (grouped, ATS-ready)

**DevOps & Delivery:** Docker, Docker Compose, Jenkins (declarative pipeline), GitHub, Git, Bash  
**Application:** PHP 8.2, Apache, REST API, JavaScript (ES6), HTML/CSS  
**Data:** PostgreSQL 15, SQL, PDO prepared statements  
**Observability:** Grafana OSS, provisioning as code, healthchecks, log archival  
**Testing:** Bash, curl, HTTP status/response assertions, end-to-end smoke tests  
**OS / Environment:** Linux (WSL2), Windows, `.env`-based configuration

**One-line tech stack for the resume:**  
`Docker · Docker Compose · Jenkins · PHP 8.2 · Apache · PostgreSQL 15 · Grafana · Bash · Linux · Git`

Do not list tools you cannot defend in an interview. If you have not used Terraform, AWS, Kubernetes, or Prometheus, leave them out of this project's stack.

---

## 4. One-liners for different places

**Resume summary line:**  
Containerized PHP/PostgreSQL gallery with a 6-stage Jenkins CI/CD pipeline, 18 end-to-end smoke tests, and Grafana observability provisioned as code.

**LinkedIn project description:**  
Built a containerized PHP/PostgreSQL gallery to practice end-to-end delivery: a 6-stage Jenkins pipeline with an isolated test environment, 18 Bash/curl smoke tests, ephemeral CI credentials, and a 20-panel Grafana dashboard provisioned as code. The whole stack starts with one Docker Compose command.

**GitHub repository description (160 chars):**  
Containerized PHP + PostgreSQL gallery with a 6-stage Jenkins CI/CD pipeline, 18 smoke tests, and Grafana observability as code.

**GitHub topics:**  
`docker` `docker-compose` `jenkins` `ci-cd` `postgresql` `grafana` `php` `observability` `devops` `bash` `smoke-tests` `infrastructure-as-code`

**The narrative spine (use this in interviews):**  
> “Most student projects stop at ‘it works on my machine.’ I wanted to prove I could take one all the way to a repeatable, tested, observable system. The app is simple on purpose — the engineering is in the delivery pipeline around it.”

---

## 5. The 30-second pitch (HR / recruiter round)

> “Paintings Hall is a small gallery web app I used to practice end-to-end delivery. It runs as three Docker containers — PHP/Apache, PostgreSQL, and Grafana — with healthchecks so they start in the right order. A six-stage Jenkins pipeline builds it, checks the code, spins up a completely isolated copy with temporary passwords, runs 18 smoke tests, archives the logs, and cleans everything up. Grafana is provisioned entirely from code with a 20-panel dashboard for database health. The app is simple on purpose; the project is really about repeatable, observable delivery.”

**Why this works:** it answers *what*, *how*, and *why* in under 30 seconds, with four concrete numbers (3 services, 6 stages, 18 tests, 20 panels).

---

## 6. The 2-minute technical walkthrough

Use this structure. Practice it out loud until it sounds natural, not memorized.

**1. Context (15 seconds)**  
“The project is a painting gallery: add a painting, view the collection, delete one. It stores everything in PostgreSQL and exposes a small JSON API. I built it because I wanted a realistic app to practice the delivery side — Docker, CI/CD, and observability — not because I wanted to build an art site.”

**2. Architecture (30 seconds)**  
“There are three services in Docker Compose. The app is a custom PHP 8.2/Apache image with the PostgreSQL PDO extension. The database is PostgreSQL 15, with the schema created automatically on first start. Grafana connects to the same database for dashboards. The app waits for the database healthcheck before starting, and the database port is bound to localhost only. The browser talks to the app on port 8081; Grafana is on 3000.”

**3. CI/CD flow (45 seconds)**  
“The Jenkinsfile has six stages. First it checks that Jenkins can use Docker. Then it creates `.env.ci` with random passwords generated by OpenSSL and validates the Compose file. It builds the app image and runs `php -l` on every PHP file. Then it starts a fully isolated stack — separate project name, ports 18081/13000/15432, and its own volume — and waits until the app and Grafana are healthy. Finally it runs 18 smoke tests. The `post` block always saves the container logs, tears down the stack and volume, deletes `.env.ci`, and archives the logs. The pipeline is triggered by `pollSCM` and has a 25-minute timeout.”

**4. Testing (20 seconds)**  
“The tests are Bash and curl against the running stack. They cover the home page, GET, POST, create-and-delete, 400 for invalid input, 404 for a missing painting, 405 for unsupported methods, Grafana health, datasource health, dashboard provisioning, and a real SQL query through Grafana. A cleanup trap removes the test row even if an assertion fails.”

**5. Observability (15 seconds)**  
“Grafana is provisioned from code: the datasource and a 20-panel dashboard are mounted into the container. The dashboard covers collection growth, artist distribution, century breakdown, completeness, and PostgreSQL health — cache-hit ratio, connections, table activity, transactions, and uptime.”

**6. What I’d improve (15 seconds)**  
“The biggest gap is that it runs locally. Next I’d deploy it to a small cloud VM with HTTPS, add GitHub Actions for cloud CI, add PHPUnit for unit-level validation, and add Prometheus metrics so the dashboard covers application latency and error rates, not just database health.”

---

## 7. Interview Q&A

### “What does the app actually do?”
It’s a gallery CRUD app: add a painting with title, artist, year, image URL, and description; view cards newest-first; delete a painting; see live stats for total paintings, distinct artists, and year range. The API supports `GET`, `POST`, and `DELETE` with validation and proper status codes.

### “Why did you use Docker?”
Reproducibility and isolation. Without Docker, anyone running the project needs PHP, the PostgreSQL extension, Apache, and Grafana installed and configured. With Compose, it’s one command, the same on any machine, and the services are isolated with their own network and volume.

### “Why Jenkins instead of GitHub Actions?”
Jenkins is still common in enterprises and it let me learn declarative pipelines, self-hosted agents, `pollSCM`, build rotation, and `post` cleanup blocks. GitHub Actions is the better default for a cloud-native repo, and the concepts transfer directly. For a team, I’d likely use GitHub Actions; for a company already on Jenkins, this experience is directly useful.

### “Walk me through the pipeline.”
Six stages: check Docker access, prepare an isolated `.env.ci` with random credentials, build the image, lint every PHP file, start the isolated stack and wait for health, run 18 smoke tests. `post { always { ... } }` archives logs and tears everything down. `options` adds a 25-minute timeout, disables concurrent builds, and keeps the last 10 builds. `triggers` polls `master` every five minutes.

### “How do you handle secrets?”
`.env` is gitignored; only `.env.example` with placeholders is committed. CI generates fresh passwords with `openssl rand -hex 24`, writes `.env.ci`, sets permissions to `600`, and deletes it in the cleanup block. The local CI script also unsets local database and Grafana variables so a developer’s `.env` cannot leak into a test run. For production I’d use Jenkins Credentials, GitHub Secrets, or a secrets manager instead of files.

### “How do you know the database is ready before the app starts?”
Both the app and Grafana use `depends_on` with `condition: service_healthy`. PostgreSQL’s healthcheck is `pg_isready`; the app’s is an HTTP check; Grafana’s is `/api/health`. The CI pipeline also polls the app and Grafana endpoints for up to 180 seconds before running tests. This avoids the classic “app started before the database” race.

### “What exactly do the 18 tests cover?”
Home page returns 200; GET returns success; POST creates a painting; the new painting appears in GET; POST returns an ID; DELETE without an ID returns 400; DELETE with an unknown ID returns 404; DELETE removes the painting; the deleted painting disappears; POST with missing title/artist returns 400; POST with a non-numeric year returns 400; PUT returns 405; Grafana is healthy; the PostgreSQL datasource is healthy; the dashboard is provisioned; the “Total Paintings” panel exists; Grafana can query the paintings table; and the query returns no API error. A `trap` deletes the test row on exit.

### “What was the hardest part?”
Pick one real story and tell it with detail.

**Strong option — the Windows CRLF bug:**  
“On Windows, `.env` files can have CRLF line endings. When the Bash test script sourced the file, a hidden carriage return was appended to values like the database name. `psql` then tried to connect to a database whose name had an invisible `\r` in it. It looked like a database failure, but it was a line-ending problem. I added a `strip_cr` helper and normalized every environment value before using it. It taught me to validate data at the boundary instead of trusting the environment.”

**Alternative — Jenkins and Docker in WSL:**  
“Jenkins runs in WSL and initially couldn’t access the Docker daemon. I added the Jenkins user to the `docker` group, enabled Docker Desktop’s WSL integration, and restarted Jenkins. I documented the fix in the README because it’s the kind of setup issue that costs hours if you don’t write it down.”

### “What would you improve next?”
In order: deploy it to a cloud VM with HTTPS and a live URL; add GitHub Actions as a second CI path; add PHPUnit tests for validation and API contracts; add a `/metrics` endpoint and Prometheus so Grafana shows application latency and error rates, not just database health; add authentication and rate limiting; move schema changes to a migration tool; scan the image with Trivy and push it to a registry; add Terraform for the cloud infrastructure.

### “How would you scale or deploy this for real?”
The app container is stateless, so it can run behind a load balancer and scale horizontally. PostgreSQL is stateful, so I’d move it to a managed service with backups and connection pooling. Grafana can stay separate or move to Grafana Cloud. I’d build the image in CI, push it to a registry, and deploy to ECS, Kubernetes, or a small VM with Compose. I’d add TLS at a reverse proxy, a secrets manager, health-based rollouts, and alerting. For this project’s scope, single-host Compose is the right tool; Kubernetes would add overhead without a real benefit.

### “Why PHP? Isn’t it outdated?”
“PHP was the fastest way to get a real HTTP + database app running, and the project’s focus was the delivery system, not the language. I’m comfortable moving to Node, Python, or Go; the Docker, CI/CD, testing, and observability patterns are the same.”

### “What did you learn?”
End-to-end ownership: a feature isn’t done when the code works locally; it’s done when it can be built, tested, started reliably, observed, and torn down. I also learned how much reliability comes from small things — healthchecks, timeouts, isolated ports, ephemeral credentials, and cleanup that runs even on failure.

### “Did you use AI to build this?”
Answer honestly. Then pivot to what you understand: “I used AI as a learning aid, but I can walk through every file and explain why it’s there. The pipeline design, the isolation strategy, and the debugging were mine.” Only say this if true — interviewers will probe.

---

## 8. Recruiter lens: what stands out, what to de-emphasize

| What recruiters look for | Where it shows up | Strength |
|---|---|---|
| End-to-end ownership | App + database + CI + monitoring + documentation | Strong |
| Automation | Compose, Jenkinsfile, Bash scripts | Strong |
| Reliability thinking | Healthchecks, dependency ordering, timeouts, guaranteed cleanup | Strong |
| Testing | 18 end-to-end smoke tests | Medium–strong |
| Observability | 20-panel Grafana dashboard as code | Strong |
| Security hygiene | Gitignored secrets, ephemeral CI credentials, localhost-only DB, prepared statements, output escaping | Medium |
| Cloud deployment | None yet | Gap |
| Infrastructure as code | None yet | Gap |
| Kubernetes / scale | Single-host Compose | Gap |

**Lead with:** end-to-end ownership, CI isolation, observability as code, and documentation.

**De-emphasize:** the art theme, CSS details, and long tool lists without outcomes.

**Do not lead with PHP.** For DevOps/cloud roles, PHP is the vehicle, not the skill. For full-stack roles, reorder the bullets to lead with the API and database work.

### Industry demand snapshot (2026)

| Skill | Demand | Your evidence |
|---|---|---|
| Docker / Compose | Very high | 3 services, custom image, healthchecks |
| CI/CD | Very high | 6-stage Jenkins pipeline |
| PostgreSQL / SQL | High | Schema, CRUD, analytics queries |
| Grafana / observability | High | 20 panels, provisioning as code |
| Linux / Bash | High | CI scripts, WSL setup |
| Git / GitHub | High | Repo, `pollSCM`, documentation |
| Cloud (AWS/Azure/GCP) | Very high | **Gap** |
| Terraform / IaC | High | **Gap** |
| Kubernetes | High for platform roles | **Gap** |
| Prometheus / app metrics | Medium–high | **Gap** (Grafana only) |

This project is strong for **entry-level DevOps, cloud trainee, platform, or full-stack roles**. It is not yet a cloud project. Deploying it is the single highest-value upgrade.

---

## 9. Honest boundaries: what not to claim

- ❌ “Production-grade” — it’s a local, single-host learning project.
- ❌ “Highly available” or “scalable” — one instance of each service.
- ❌ “Cloud deployed” — until you actually deploy it.
- ❌ “Unit tested” — these are end-to-end smoke tests, not unit tests.
- ❌ “Application monitoring” — Grafana is monitoring PostgreSQL, not request latency or error rates.
- ❌ “Zero downtime” — no rolling deployments.
- ❌ “Reduced deployment time by 80%” — you have no measurement; don’t invent one.
- ❌ “18/18 passing” — only if you can show a green build or a recent successful run.

**Say instead:** “18 end-to-end smoke tests,” “database observability,” “one-command local setup,” “isolated CI environment,” “automatic cleanup even on failure.”

---

## 10. Gaps and a realistic upgrade plan

Do these in order. Stop when you run out of time; the first three matter most.

| Priority | Upgrade | Why it matters | Effort |
|---|---|---|---|
| **1** | Deploy to a live URL (single VM with Compose + Caddy HTTPS, or Render/Railway + managed Postgres + Grafana Cloud) | Recruiters can click it; biggest credibility boost | A weekend |
| **2** | Add GitHub Actions (build, lint, smoke tests) and a status badge | Covers cloud CI; visible green check on GitHub | 2–3 hours |
| **3** | Add an architecture diagram, screenshots, and a 60–90s demo GIF/video to the README | Recruiters spend ~30 seconds on GitHub; visuals sell the project | 2 hours |
| **4** | Push the image to GHCR and scan it with Trivy | Registry + container security keywords | 2 hours |
| **5** | Add PHPUnit tests for validation and API contracts | “Unit testing” keyword; complements smoke tests | 3 hours |
| **6** | Add a `/metrics` endpoint + Prometheus + an application dashboard | Real observability, not just database health | 1 day |
| **7** | Add authentication, rate limiting, and pagination | Makes the app more realistic | 1–2 days |
| **8** | Add Terraform for the cloud infrastructure | IaC keyword; strong for cloud roles | 1–2 days |

**If you only do one thing:** deploy it. A live link changes the conversation from “trust me” to “try it.”

---

## 11. GitHub / README checklist

Recruiters often open the repo before the interview. Make the first screen count.

- [ ] One-line description at the top: what it is + the engineering focus.
- [ ] Architecture diagram (Mermaid is fine; see below).
- [ ] Screenshot of the gallery and the Grafana dashboard.
- [ ] Live demo link (after deploying).
- [ ] CI status badge.
- [ ] “What this project demonstrates” — 4 bullets.
- [ ] Quick start: one command.
- [ ] Pipeline stages table.
- [ ] Testing section with the 18 checks summarized.
- [ ] Observability section with a dashboard screenshot.
- [ ] “What I’d improve next” — shows self-awareness.
- [ ] No secrets, no `.env`, no logs committed.

### Mermaid architecture diagram (paste into README)

```mermaid
flowchart TB
    Dev[Git push] --> Jenkins[Jenkins Pipeline]
    Jenkins --> Build[Build PHP image]
    Build --> Lint[PHP syntax check]
    Lint --> TestStack[Isolated Compose stack]
    TestStack --> Smoke[18 smoke tests]
    Smoke --> Archive[Archive logs + cleanup]

    User[Browser] --> App[PHP 8.2 + Apache]
    App -->|PDO prepared statements| DB[(PostgreSQL 15)]
    Grafana[Grafana OSS] -->|SQL| DB

    subgraph Docker Compose
        App
        DB
        Grafana
    end
```

---

## 12. Resume layout advice for a first project

**Order (recommended for a strong project):**  
Header → Summary → Skills → Projects → Education → Certifications

If you’re applying through campus placements where education-first is expected, Education can go above Projects. Either is acceptable; the project should be on the first page.

**Rules:**
- Keep it to one page.
- 3–4 bullets for this project, no more.
- Start every bullet with a strong verb: Containerized, Built, Automated, Tested, Provisioned, Documented.
- Put a number in every bullet where possible: 3 services, 6 stages, 18 tests, 20 panels, 1 command.
- Link GitHub and a live demo. A recruiter should not have to search for the repo.
- Label it “Personal Project · Solo” so your ownership is clear.
- Put the tech stack on one line under the title; don’t bury keywords in prose.
- Do not use a photo, graphics, or skill bars.
- Do not list “MS Word, PowerPoint” or generic soft skills.

**Summary line for the top of the resume:**  
> DevOps-focused fresher with hands-on experience in Docker, Jenkins CI/CD, PostgreSQL, and Grafana observability; built and documented an end-to-end containerized project from code to tested deployment.

Only use “DevOps-focused” if you’re targeting DevOps/cloud roles. For full-stack roles, say “Full-stack developer with DevOps experience.”

---

## 13. The one-paragraph version (for a cover letter or LinkedIn “About”)

> I built Paintings Hall to answer one question: can I take a simple app all the way from code to a repeatable, tested, observable deployment? It runs as three Docker services — PHP/Apache, PostgreSQL, and Grafana — with healthchecks and one-command startup. A six-stage Jenkins pipeline builds the image, lints the code, starts an isolated test stack with temporary credentials, runs 18 smoke tests, archives logs, and cleans up automatically. Grafana is provisioned from code with a 20-panel dashboard covering collection analytics and PostgreSQL health. The app is deliberately simple; the project is about the delivery system around it. Next, I’m deploying it to the cloud and adding application-level metrics.

---

## 14. Quick self-check before you send the resume

- [ ] Can you explain every bullet without reading it?
- [ ] Can you draw the architecture on a whiteboard in 60 seconds?
- [ ] Can you explain why each service has a healthcheck?
- [ ] Can you explain how CI is isolated from your local environment?
- [ ] Can you name one real bug you fixed and how you found it?
- [ ] Can you say what you’d improve next without being defensive?
- [ ] Does the GitHub repo have a screenshot and a clear README?
- [ ] Is every claim on the resume true and demonstrable?

If you can answer yes to all eight, you’re ready.
