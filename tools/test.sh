#!/usr/bin/env bash
# Import assets (first run) and run the headless test suite.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
[ -d .godot ] || "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tests/run_tests.gd
