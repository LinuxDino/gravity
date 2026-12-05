#!/usr/bin/env bash
# Export builds. Usage: tools/export.sh [macOS|Linux] (default: macOS)
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
PRESET="${1:-macOS}"
case "$PRESET" in
	macOS) OUT="build/macos/SingularitySnacks.zip" ;;
	Linux) OUT="build/linux/SingularitySnacks.x86_64" ;;
	*) echo "unknown preset $PRESET"; exit 1 ;;
esac
mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --path . --export-release "$PRESET" "$OUT"
ls -la "$OUT"
