#!/usr/bin/env bash
# Builds the production Docker image: the web app + a native-compiled server.
#   Usage (repo root):  tool/build_server_image.sh          (SKIP_WEB=1 to reuse the last web build)
# Then copy it to a server with:  docker save fieldaudit-server:latest | ssh host docker load
set -euo pipefail
cd "$(dirname "$0")/.."

[ -n "${SKIP_WEB:-}" ] || tool/build_web.sh

cd server
dart_frog build > /dev/null      # copies audit_core in, generates build/Dockerfile
TAG="$(date -u +%Y%m%d%H%M)"
docker build -t "fieldaudit-server:$TAG" -t fieldaudit-server:latest build
rm -rf build
echo "Built fieldaudit-server:$TAG (also tagged latest)"
