#!/usr/bin/env bash
# Render a screenshot of a scene with the real (Forward+) renderer.
# Uses Xvfb + Mesa lavapipe when there's no display (cloud/CI).
#   tools/screenshot.sh [out.png] [-- --yaw=0.6 --pitch=-0.2 --dist=75 --frames=60 --scene=res://scenes/main.tscn --quality=2]
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
OUT="${1:-screenshots/shot.png}"; shift || true
[ "${1:-}" = "--" ] && shift
mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
RES="${RES:-1280x720}"
CMD=("$GODOT" --path . --rendering-driver vulkan --audio-driver Dummy --resolution "$RES" -s res://tools/screenshot.gd -- "--out=$OUT_ABS" "$@")
if [ -z "${DISPLAY:-}" ] && [ "$(uname)" = "Linux" ]; then
	xvfb-run -a -s "-screen 0 ${RES}x24" "${CMD[@]}"
else
	"${CMD[@]}"
fi
