#!/bin/bash
# Runs the whole test suite in parallel parts (default 8) and adds up the results.
# Usage: tools/test_parallel.sh [parts]     Exit code 1 if any part fails.
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PARTS="${1:-8}"
LOGS="$(mktemp -d)"
pids=()
for i in $(seq "$PARTS"); do
	TEST_PART="$i/$PARTS" timeout 300 "$GODOT" --headless --path . --fixed-fps 60 \
		-s res://test/run_tests.gd > "$LOGS/$i.log" 2>&1 &
	pids+=($!)
done
bad=0
for pid in "${pids[@]}"; do wait "$pid" || bad=1; done
grep -hE -A8 "^  FAIL" "$LOGS"/*.log | grep -E "^  FAIL|^          - "
grep -hE "^[0-9]+ passed" "$LOGS"/*.log | awk '{p += $1; f += $3} END {print p + 0 " passed, " f + 0 " failed"}'
if [ "$(grep -lE "^[0-9]+ passed" "$LOGS"/*.log | wc -l)" -ne "$PARTS" ]; then
	echo "A part did not finish."
	bad=1
fi
echo "Logs: $LOGS"
exit $bad
