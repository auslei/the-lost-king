#!/bin/bash
# Makes the web version in builds/web/ without publishing it.
#   tools/build_web.sh
# Try it: python3 -m http.server 8000 --directory builds/web   then open http://localhost:8000/
set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
WEB=builds/web

rm -rf "$WEB" && mkdir -p "$WEB"
"$GODOT" --headless --path . --export-release "Web" "$WEB/index.html" >/dev/null 2>&1 || true
if [ ! -f "$WEB/index.wasm" ] || [ ! -f "$WEB/index.pck" ]; then
	echo "Export failed (no index.wasm / index.pck in $WEB)."; exit 1
fi

# Godot's web app option also adds a "service worker", which keeps a copy of the game in the
# browser. That can leave players on an old version, or reload a game being played. We only
# want the other half: icons and full screen from the home screen. So take the worker out.
python3 - "$WEB/index.html" <<'PY'
import re, sys
path = sys.argv[1]
page = open(path).read()
page, found = re.subn(r'"serviceWorker":"[^"]*"', '"serviceWorker":""', page)
if found != 1:
    sys.exit("Could not take the service worker out of index.html (found %d)." % found)
open(path, "w").write(page)
PY
rm -f "$WEB/index.service.worker.js" "$WEB/index.offline.html"
touch "$WEB/.nojekyll"  # tells GitHub to serve the files as they are
