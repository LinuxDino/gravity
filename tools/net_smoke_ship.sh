#!/usr/bin/env bash
# Host spawns the ship; client boards it and flies. Both must agree it moved.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --host-enet --dev-ship --smoke-seconds=8 >"$LOG/host.txt" 2>&1 &
HOST=$!
sleep 2
"$GODOT" --headless --path . -- --join-enet=127.0.0.1 --smoke-board --smoke-seconds=6 >"$LOG/client.txt" 2>&1 &
CLIENT=$!
wait $HOST $CLIENT
python3 - "$LOG" <<'PY'
import json, re, sys, pathlib, math
ok = True
res = {}
for who in ("host", "client"):
    reps = [json.loads(m) for m in re.findall(r"SMOKE (\{.*\})", pathlib.Path(sys.argv[1], who + ".txt").read_text())]
    reps = [r for r in reps if r.get("ship_pos")]
    if len(reps) < 2:
        print(f"FAIL {who}: no ship reports"); ok = False; continue
    moved = math.dist(reps[0]["ship_pos"], reps[-1]["ship_pos"])
    pilots = {r["pilot"] for r in reps}
    print(f"{who}: ship moved {moved:.1f} m, pilots seen {pilots}")
    res[who] = (moved, pilots)
    if moved < 3: print(f"FAIL {who}: ship didn't move"); ok = False
    if not any(p not in (0, 1) for p in pilots): print(f"FAIL {who}: client never piloted"); ok = False
print("SHIP SMOKE: PASS" if ok else "SHIP SMOKE: FAIL")
sys.exit(0 if ok else 1)
PY
