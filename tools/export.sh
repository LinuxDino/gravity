#!/usr/bin/env bash
# Export builds. Usage: tools/export.sh [macOS|Linux|Windows|all] (default: macOS)
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
PRESET="${1:-macOS}"
case "$PRESET" in
	macOS) OUT="build/macos/SingularitySnacks.zip" ;;
	Linux) OUT="build/linux/SingularitySnacks.x86_64" ;;
	Windows) OUT="build/windows/SingularitySnacks.exe" ;;
	all) for p in macOS Linux Windows; do "$0" "$p" || exit 1; done; exit 0 ;;
	*) echo "unknown preset $PRESET"; exit 1 ;;
esac
mkdir -p "$(dirname "$OUT")"
"$GODOT" --headless --path . --export-release "$PRESET" "$OUT"
ls -la "$OUT"
