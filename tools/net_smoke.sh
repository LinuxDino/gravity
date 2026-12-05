#!/usr/bin/env bash
# Two real game instances on localhost (ENet): host + client.
# Checks both see 2 players and that voice packets (a test tone) arrive.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --host-enet --voice-test-tone --smoke-seconds=5 >"$LOG/host.txt" 2>&1 &
HOST=$!
sleep 2
"$GODOT" --headless --path . -- --join-enet=127.0.0.1 --voice-test-tone --smoke-mine --smoke-seconds=4 >"$LOG/client.txt" 2>&1 &
CLIENT=$!
wait $HOST $CLIENT
grep -hE "ERROR|SCRIPT ERROR" "$LOG/host.txt" "$LOG/client.txt" | grep -v "ALSA\|audio" | head -20
python3 - "$LOG" <<'PY'
import json, sys, re, pathlib
ok = True
for who in ("host", "client"):
    txt = pathlib.Path(sys.argv[1], who + ".txt").read_text()
    reports = [json.loads(m) for m in re.findall(r"SMOKE (\{.*\})", txt)]
    if not reports:
        print(f"FAIL {who}: no report"); ok = False; continue
    players = max(r["players"] for r in reports)
    voice = max(r["voice_frames"] for r in reports)
    print(f"{who}: max players={players}, voice frames received={voice}")
    if players != 2: print(f"FAIL {who}: players={players}"); ok = False
    if voice <= 0: print(f"FAIL {who}: no voice received"); ok = False
    dug = max(r["planet_removed"] for r in reports)
    rocks = max(r["rocks"] for r in reports)
    print(f"{who}: planet dug (max)={dug} m3, rocks seen (max)={rocks}")
    if dug <= 0: print(f"FAIL {who}: no digging seen"); ok = False
    if rocks <= 0: print(f"FAIL {who}: no rocks (client mining didn't reach the host or didn't sync)"); ok = False
print("NET SMOKE: PASS" if ok else "NET SMOKE: FAIL")
sys.exit(0 if ok else 1)
PY
