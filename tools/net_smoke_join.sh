#!/usr/bin/env bash
# Late join: the host digs first, a client joins later and must receive the
# carved planet (chunk snapshots) and agree on the removed volume.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --host-enet --dev-dig --no-space --smoke-stock --smoke-factory --smoke-seconds=9 >"$LOG/host.txt" 2>&1 &
HOST=$!
sleep 4
"$GODOT" --headless --path . -- --join-enet=127.0.0.1 --no-space --smoke-seconds=4 >"$LOG/client.txt" 2>&1 &
CLIENT=$!
wait $HOST $CLIENT
python3 - "$LOG" <<'PY'
import json, re, sys, pathlib
rep = {}
for who in ("host", "client"):
    r = [json.loads(m) for m in re.findall(r"SMOKE (\{.*\})", pathlib.Path(sys.argv[1], who + ".txt").read_text())]
    rep[who] = (max(x["planet_removed"] for x in r), r[-1]["crater_r"]) if r else (-1, -1)
print(f"host removed {rep['host'][0]} m3 (crater floor r={rep['host'][1]}), client removed {rep['client'][0]} m3 (crater floor r={rep['client'][1]})")
ok = rep["host"][0] > 50 and abs(rep["host"][0] - rep["client"][0]) < 0.5 and rep["host"][1] < 58 and abs(rep["host"][1] - rep["client"][1]) < 0.6
# Factory state built before the join must reach the late joiner too.
last = {}
for who in ("host", "client"):
    r = [json.loads(m) for m in re.findall(r"SMOKE (\{.*\})", pathlib.Path(sys.argv[1], who + ".txt").read_text())]
    last[who] = r[-1] if r else {}
h, c = last["host"], last["client"]
fact = bool(h) and bool(c) and len(h.get("belts", [])) == 1 and h.get("belts") == c.get("belts") and h.get("mining") == c.get("mining") == 1 and h.get("inv") == c.get("inv") and h.get("stats") == c.get("stats")
print(f"late joiner sees belts={c.get('belts')} mining={c.get('mining')} stats={c.get('stats')}")
ok = ok and fact
print("JOIN SMOKE: PASS" if ok else "JOIN SMOKE: FAIL")
sys.exit(0 if ok else 1)
PY
