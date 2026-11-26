#!/usr/bin/env bash
# Builds the production server, starts it against the TEST database,
# runs the end-to-end HTTP tests, then stops it.
#   Usage (from server/):  tool/e2e.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PORT="${E2E_PORT:-8095}"
LOG="$(mktemp)"

dart_frog build > /dev/null
DB_NAME=fieldaudit_test BCRYPT_ROUNDS=4 PORT="$PORT" dart build/bin/server.dart > "$LOG" 2>&1 &
SERVER_PID=$!
trap 'kill $SERVER_PID 2>/dev/null; rm -rf build "$LOG"' EXIT

for _ in $(seq 1 60); do
  curl -sf "http://127.0.0.1:$PORT/health" > /dev/null && break
  sleep 0.5
done
curl -sf "http://127.0.0.1:$PORT/health" > /dev/null || { echo "Server did not start:"; cat "$LOG"; exit 1; }

E2E_BASE_URL="http://127.0.0.1:$PORT" dart test -t e2e "$@"
