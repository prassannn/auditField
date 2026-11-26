# FieldAudit

An offline-first audit / inspection app: build checklists, conduct audits on a
phone with **no signal** (photos, signatures, GPS, barcodes), get scores and
grades, raise and close **corrective actions**, see a dashboard and export PDF
reports. One Flutter codebase for **Android** and the **web (installable PWA)**,
and a server in Dart. A learning project modelled on *auditForm*.

| Folder | What it is |
|---|---|
| `packages/audit_core/` | The rules, shared by app AND server: form model, show-if conditions, scoring, grades, auto-fail, validation, reports |
| `server/` | REST API (Dart Frog) + Postgres, also serves the web app |
| `app/` | Flutter app (Android + web) with its own SQLite database for offline work |
| `deploy/` | Production: docker compose (Postgres + server + Caddy HTTPS), backups |
| `docs/` | `DEPLOY.md` (running a pilot), `PILOT_GUIDE.md` (for testers) |
| `tool/` | `build_web.sh`, `build_server_image.sh`, `build_apk.sh` |

## How the pieces fit

```
 Phone / browser                         Server
 ┌──────────────────────────┐            ┌──────────────────────────┐
 │ Flutter UI               │            │ Dart Frog routes         │
 │  ↕ Riverpod providers    │  HTTPS     │  ↕ services (auth, orgs, │
 │ SQLite (Drift) ◄─ sync ──┼──/v1/... ──┼►  forms, audits, actions)│
 │ audit_core (scores live) │            │ audit_core (official     │
 └──────────────────────────┘            │  score on submit)        │
                                         │  ↕ Postgres + file store │
                                         └──────────────────────────┘
```

- **Offline-first:** everything is saved on the device first. Changed records
  are marked *dirty*; the sync engine uploads them (answers → photos → submit),
  then downloads what changed since the last sync. Ids are made on the device,
  so retries never duplicate anything. Conflicting edits ask "keep mine / use theirs".
- **One set of rules:** the phone shows a live score; the server recalculates
  the official one with the same `audit_core` code, so they always agree.

## Everyday commands

```bash
docker compose up -d db                  # local Postgres (port 5440)
flutter pub get                          # all three packages (workspace)

cd packages/audit_core && dart test      # the rules
cd server && dart test                   # services against Postgres
cd server && tool/e2e.sh                 # real HTTP tests against a built server
cd server && dart_frog dev               # API on http://localhost:8080

cd app && flutter test
cd app && flutter run                    # phone: first `adb reverse tcp:8080 tcp:8080`
cd app && flutter run -d chrome          # web (debug)

tool/build_web.sh                        # release web app → server/public
tool/build_server_image.sh               # production Docker image
tool/build_apk.sh https://your.domain    # signed Android app
```
