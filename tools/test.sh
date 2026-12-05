#!/usr/bin/env bash
# Import assets (refresh the class cache) and run the headless test suite.
# Fails on failing tests AND on any SCRIPT ERROR printed while running.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
LOG=$(mktemp)
"$GODOT" --headless --path . -s res://tests/run_tests.gd 2>&1 | tee "$LOG"
CODE=${PIPESTATUS[0]}
if grep -q "SCRIPT ERROR" "$LOG"; then
	echo "Script errors were printed during the tests:"
	grep -A2 "SCRIPT ERROR" "$LOG" | head -30
	CODE=1
fi
rm -f "$LOG"
exit $CODE
