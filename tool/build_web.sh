#!/usr/bin/env bash
# Builds the Flutter web app (installable PWA) and puts it in server/public,
# so the API server also serves the app from the SAME address (no CORS).
#   Usage (from the repo root):  tool/build_web.sh
set -euo pipefail
cd "$(dirname "$0")/.."

(
  cd app
  # --no-web-resources-cdn: bundle CanvasKit etc. locally, so the app also
  # starts with no internet (by default they load from Google's CDN).
  # --web-content-hash: changed files get NEW names (main.dart.<hash>.js), so
  # the service worker can cache them forever without ever serving stale code.
  flutter build web --release --no-web-resources-cdn --web-content-hash
)

OUT=app/build/web
rm -f "$OUT/flutter_service_worker.js"   # Flutter's deprecated self-unregistering worker
VERSION="$(date -u +%Y%m%d%H%M%S)"

# Every file the app needs, for the service worker to pre-cache.
# (Only the CanvasKit engine a JavaScript build uses: skwasm/wimp/webparagraph
# are for --wasm builds and would add ~25 MB for nothing.)
PRECACHE="$(cd "$OUT" && find . -type f \
  ! -name 'sw.template.js' ! -name 'sw.js' ! -name '*.map' ! -name '*.symbols' ! -name 'NOTICES' \
  ! -path './canvaskit/skwasm*' ! -path './canvaskit/wimp*' ! -path './canvaskit/webparagraph/*' \
  | sed 's#^\./##' | sort | python3 -c 'import json,sys; print(json.dumps(["./"] + [l.strip() for l in sys.stdin if l.strip()], indent=2))')"

python3 - "$OUT" "$VERSION" "$PRECACHE" <<'PY'
import sys
out, version, precache = sys.argv[1:]
template = open(f'{out}/sw.template.js').read()
open(f'{out}/sw.js', 'w').write(template.replace('__VERSION__', version).replace('__PRECACHE__', precache))
PY
rm -f "$OUT/sw.template.js"

rm -rf server/public
cp -r "$OUT" server/public
echo "Web app built (version $VERSION) → server/public ($(du -sh server/public | cut -f1))"
