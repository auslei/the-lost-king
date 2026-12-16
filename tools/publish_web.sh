#!/bin/bash
# Publishes the game to GitHub Pages: https://auslei.github.io/the-lost-king/
#
#   tools/publish_web.sh            run the tests, export the Web build, publish it
#   tools/publish_web.sh --no-tests skip the tests (quicker, riskier)
#
# What it does:
#   1. stops if you have changes that aren't committed (so the site matches a commit)
#   2. runs the test suite (stops if anything fails)
#   3. exports the "Web" preset into builds/web/
#   4. pushes those files to the gh-pages branch, which GitHub serves as the site
# The site updates about a minute later. Hard-refresh the page (Cmd+Shift+R) to see it.
set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
REPO="$(pwd)"

if [ -n "$(git status --porcelain)" ]; then
	echo "You have uncommitted changes. Commit them first, so the site matches a commit."
	exit 1
fi
BRANCH="$(git branch --show-current)"
if [ "$BRANCH" != "main" ]; then
	echo "Note: publishing from '$BRANCH', not main."
fi

if [ "${1:-}" != "--no-tests" ]; then
	echo "Running tests (2-3 minutes)..."
	STATUS=0
	OUT="$(timeout 300 "$GODOT" --headless --path . --fixed-fps 60 -s res://test/run_tests.gd 2>&1)" || STATUS=$?
	echo "$OUT" | grep -E "FAIL|passed" || true
	if [ "$STATUS" -ne 0 ]; then
		echo "Tests failed: not publishing."; exit 1
	fi
fi

echo "Exporting the Web build..."
rm -rf builds/web && mkdir -p builds/web
"$GODOT" --headless --path . --export-release "Web" builds/web/index.html >/dev/null 2>&1 || true
if [ ! -f builds/web/index.wasm ] || [ ! -f builds/web/index.pck ]; then
	echo "Export failed (no index.wasm / index.pck in builds/web)."; exit 1
fi
touch builds/web/.nojekyll  # tells GitHub to serve the files as they are

echo "Publishing to gh-pages..."
SHA="$(git rev-parse --short HEAD)"
URL="$(git remote get-url origin)"
TMP="$(mktemp -d)"
cp -R builds/web/. "$TMP"/
cd "$TMP"
git init -q -b gh-pages
git add -A
git commit -q -m "Web build of The Lost King ($BRANCH $SHA)"
git push -f -q "$URL" gh-pages
cd "$REPO" && rm -rf "$TMP"
echo "Done. Live in about a minute: https://auslei.github.io/the-lost-king/"
