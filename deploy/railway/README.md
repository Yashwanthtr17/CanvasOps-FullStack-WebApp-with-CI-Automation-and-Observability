# Deploy Paintings Hall to Railway

Railway runs each container as a separate service. This project needs exactly three:

| Service | Source | Public port |
|---|---|---|
| `app` | This repo's root `Dockerfile` | `80` |
| `Postgres` | Railway managed PostgreSQL | private only |
| `grafana` | `monitoring/grafana/Dockerfile` | `3000` |

Railway gives you HTTPS and a `*.up.railway.app` domain automatically.

> **Netlify:** do not connect this repository to Netlify. Netlify serves static files and JavaScript functions; it cannot execute PHP or run PostgreSQL/Grafana. Close the Netlify build-settings page.

---

## 1. Create the project and database

1. Sign in at <https://railway.com/dashboard>.
2. Click **+ New Project** → **Empty Project**. Name it `paintings-hall`.
3. Click **+ New** → **Database** → **PostgreSQL**.
4. Wait until the Postgres service says **Deployed**. Its default service name is `Postgres`; keep it, because the variable references below use that name.

## 2. Create the table

Railway's managed Postgres does **not** run the `init-db` folder automatically, so run the schema once.

1. Open the **Postgres** service.
2. Open the **Data** tab → **Query** (or use **Connect** → `psql`).
3. Paste the contents of [`init-db/01-schema.sql`](../../init-db/01-schema.sql):

```sql
CREATE TABLE IF NOT EXISTS paintings (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL CHECK (char_length(btrim(title)) > 0),
    artist VARCHAR(255) NOT NULL CHECK (char_length(btrim(artist)) > 0),
    year INTEGER CHECK (year IS NULL OR (year BETWEEN 0 AND 9999)),
    image_url TEXT,
    description TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_paintings_created_at
    ON paintings (created_at DESC);
```

4. Run it, then verify:

```sql
SELECT COUNT(*) FROM paintings;
```

You should get `0`.

## 3. Deploy the app

1. Click **+ New** → **GitHub Repo**.
2. Choose `Yashwanthtr17/CanvasOps-FullStack-WebApp-with-CI-Automation-and-Observability` and branch `master`.
3. Railway should detect the root `Dockerfile` automatically. If it does not, open **Settings → Build** and set the Dockerfile path to `Dockerfile`.
4. Open the **Variables** tab → **Raw Editor** and paste:

```env
DB_HOST=${{Postgres.RAILWAY_PRIVATE_DOMAIN}}
DB_PORT=${{Postgres.PGPORT}}
DB_NAME=${{Postgres.PGDATABASE}}
DB_USER=${{Postgres.PGUSER}}
DB_PASSWORD=${{Postgres.PGPASSWORD}}
DB_SSLMODE=require
```

5. Click **Deploy** and wait for it to finish.
6. Open **Settings → Networking → Public Networking** → **Generate Domain**.
7. If Railway asks for a target port, enter **80**.
8. Open the generated URL. Add a painting to confirm the database write works.

**If the page returns 500:** open the app's **Deploy Logs**. The usual causes are a missing `DB_*` variable, the table not being created, or Postgres not being ready yet. Check the variables, run the schema, and redeploy.

## 4. Deploy Grafana

1. Click **+ New** → **GitHub Repo** and choose the same repository and `master` branch.
2. Open **Settings → Source** and set **Root Directory** to `monitoring/grafana`.
3. Railway should detect the `Dockerfile` in that directory. If not, set the Dockerfile path to `Dockerfile`.
4. Open **Variables** → **Raw Editor** and paste:

```env
GF_SECURITY_ADMIN_USER=admin
GF_SECURITY_ADMIN_PASSWORD=replace-with-a-strong-password
GF_USERS_ALLOW_SIGN_UP=false
GF_AUTH_ANONYMOUS_ENABLED=true
GF_AUTH_ANONYMOUS_ORG_ROLE=Viewer
GF_SERVER_HTTP_PORT=3000
GF_DASHBOARDS_DEFAULT_HOME_DASHBOARD_PATH=/var/lib/grafana/dashboards/paintings-hall.json
DB_HOST=${{Postgres.RAILWAY_PRIVATE_DOMAIN}}
DB_PORT=${{Postgres.PGPORT}}
DB_NAME=${{Postgres.PGDATABASE}}
DB_USER=${{Postgres.PGUSER}}
DB_PASSWORD=${{Postgres.PGPASSWORD}}
DB_SSLMODE=require
```

5. Click **Deploy**.
6. Open **Settings → Networking → Public Networking** → **Generate Domain**.
7. If Railway asks for a target port, enter **3000**.
8. Open the Grafana URL. The **Paintings Hall Overview** dashboard should load without a login because anonymous Viewer access is enabled. Log in with the admin credentials only when you need to edit it.

**No volume is required.** The datasource and dashboard are baked into the image, so Grafana re-provisions them on every start.

## 5. Verify the live deployment

Replace the placeholders with your Railway domains:

```bash
curl -s -o /dev/null -w "%{http_code}\n" https://YOUR-APP.up.railway.app/
curl -s https://YOUR-APP.up.railway.app/paintings.php
curl -s https://YOUR-GRAFANA.up.railway.app/api/health
```

Expected:

- `200` from the app
- `"success":true` from the API
- `"database":"ok"` from Grafana

Then add a painting in the app and check the **Recent Paintings** panel in Grafana. It refreshes every 30 seconds by default.

## 6. Put the links on your resume and README

Add this near the top of the main `README.md`:

```markdown
**Live demo:** https://YOUR-APP.up.railway.app  
**Grafana dashboard:** https://YOUR-GRAFANA.up.railway.app
```

Add the app link to the resume project entry and the `RESUME-PROJECT.md` file. Remove the “Live Demo: add after deploying” placeholder.

---

## Cost and limits

- **Free Trial:** $5 credit for 30 days, no credit card.
- **Free plan:** 1 project, 3 services, 0.5 GB RAM per service, services sleep after 5–10 minutes without traffic and wake on the next request. This project fits exactly, but the first page load after a sleep can be slow.
- **Hobby:** $5/month, always-on, more memory. Use this if you want the resume link to load instantly.

If Railway ever asks you to upgrade for managed Postgres, the Hobby plan is the simplest fix.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| App returns 500 | Missing/wrong `DB_*` variable, or table not created | Check app logs, variables, and run the schema |
| Grafana says “database connection failed” | `DB_SSLMODE` not set, or Postgres was not ready | Set `DB_SSLMODE=require`, redeploy/restart Grafana |
| Grafana dashboard missing | Wrong root directory or Dockerfile path | Root directory must be `monitoring/grafana` |
| Domain shows “target port” error | Wrong port selected | App: `80`; Grafana: `3000` |
| `${{Postgres...}}` shows as literal text | Postgres service was renamed | Use the actual service name in the reference, e.g. `${{paintings-db.PGHOST}}` |
| `RAILWAY_PRIVATE_DOMAIN` reference fails | Older Railway environment | Use `${{Postgres.PGHOST}}` instead |
| First request is very slow | Free plan slept the service | Upgrade to Hobby for always-on, or accept the cold start |

## Why not import the Compose file?

Railway can import Compose services, but this stack relies on bind mounts (`./src`, `./init-db`) and an init-SQL volume. Those do not map cleanly to Railway. Creating three services explicitly is more predictable and preserves the “configuration as code” story.
