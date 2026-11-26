# Deploying FieldAudit for a pilot

One server runs everything: **Postgres**, the **FieldAudit server** (API + the
web app/PWA) and **Caddy** (HTTPS). Phones use the Android app or the web app.

## 1. What you need

- A Linux server (2 GB RAM is plenty for a pilot) with **Docker** and ports **80/443** open.
- A **domain name** pointing at it, e.g. `audit.example.com`.
  HTTPS is required: browsers only allow the PWA install, camera and GPS on
  HTTPS, and Android release builds refuse plain `http://`.

## 2. Build the server image (on your laptop)

```bash
tool/build_server_image.sh            # builds the web app + server image (~3 min)
docker save fieldaudit-server:latest | gzip | ssh you@server 'gunzip | docker load'
scp -r deploy you@server:/opt/fieldaudit/
```

## 3. Start it (on the server)

```bash
cd /opt/fieldaudit/deploy
cp .env.example .env
nano .env        # DOMAIN, DB_PASSWORD, JWT_SECRET (see the file); SEED_DEMO=true for demo data
docker compose up -d
docker compose logs -f server    # "Applied migrations…", then "Running on …"
```

Open `https://<your domain>`: the sign-in page should appear.
With `SEED_DEMO=true` you can sign in as `admin@demo.test` or `inspector@demo.test`
(password from `.env` or the server log). Set `SEED_DEMO=false` afterwards.

## 4. The Android app

```bash
tool/build_apk.sh https://audit.example.com
```

Share `app/build/app/outputs/flutter-apk/app-release.apk` with testers
(e.g. by link); they allow "install from this source" once.

**Back up the signing key now:** `~/.fieldaudit/fieldaudit-upload.jks` and
`app/android/key.properties`. Without them you can never publish an update
to the same app (Android rejects a different key).

## 5. Backups

```bash
crontab -e
15 2 * * *  cd /opt/fieldaudit/deploy && ./backup.sh >> backup.log 2>&1
```

Each run saves the database and all photos to `deploy/backups/` (14 days kept).
Copy that folder off the server regularly (a backup on the same disk is not a backup).

**Restore:**

```bash
docker compose stop server
docker compose exec -T db pg_restore -U fieldaudit -d fieldaudit --clean --if-exists < backups/db-YYYYMMDD-HHMM.dump
docker run --rm -v fieldaudit_storage:/data -v "$PWD/backups:/b" alpine tar xzf /b/storage-YYYYMMDD-HHMM.tar.gz -C /data
docker compose start server
```

## 6. Updating

Build a new image (step 2), copy it over, then `docker compose up -d`.
Database changes apply themselves on start (migrations). Phones and browsers
pick up the new web app on their next visit.

## 7. Error reporting (optional)

Create a free Sentry project, then:
- server: add `SENTRY_DSN=…` to `.env` and `docker compose up -d`
- app: `tool/build_apk.sh https://audit.example.com <SENTRY_DSN>`

Nothing is sent when no DSN is set, and no personal data is sent when it is.

## Security notes

- Sign-in is rate-limited (10 tries per account and IP, 50 per IP, per 15 minutes).
- Passwords are bcrypt-hashed; refresh tokens are stored hashed and rotated;
  reusing an old one ends all that user's sessions.
- Every request is checked against the user's organization and role
  (tests prove one organization can't read another's data).
- Uploads: images only, 10 MB max. JSON requests: 1 MB max.
- The server runs only behind Caddy; the database isn't exposed to the internet.
