#!/usr/bin/env bash
# Host + client (ENet). The client crafts at the host's workbench, lays a belt
# and buys a skill. Both sides must agree on inventory, skills, stats and the belt.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --host-enet --no-space --smoke-stock --smoke-seconds=8 >"$LOG/host.txt" 2>&1 &
HOST=$!
sleep 2
"$GODOT" --headless --path . -- --join-enet=127.0.0.1 --no-space --smoke-factory --smoke-seconds=6 >"$LOG/client.txt" 2>&1 &
CLIENT=$!
wait $HOST $CLIENT
grep -hE "SCRIPT ERROR" "$LOG/host.txt" "$LOG/client.txt" | head -10
python3 - "$LOG" <<'PY'
import json, sys, re, pathlib
last = {}
for who in ("host", "client"):
    txt = pathlib.Path(sys.argv[1], who + ".txt").read_text()
    reports = [json.loads(m) for m in re.findall(r"SMOKE (\{.*\})", txt)]
    if not reports:
        print(f"FAIL {who}: no report"); sys.exit(1)
    last[who] = reports[-1]
h, c = last["host"], last["client"]
ok = True
def check(name, cond, detail=""):
    global ok
    print(("ok   " if cond else "FAIL ") + name + (f"  ({detail})" if detail else ""))
    ok = ok and cond
check("client's craft reached the host", h["inv"]["copper"] == 18 and h["inv"]["wire"] == 6, f"host copper={h['inv']['copper']} wire={h['inv']['wire']} (+3 craft, -1 belt)")
check("inventory synced", h["inv"] == c["inv"], f"host={h['inv']} client={c['inv']}")
check("skill bought", h["mining"] == 1 and c["mining"] == 1, f"host={h['mining']} client={c['mining']}")
check("stats synced", h["stats"] == c["stats"], f"host={h['stats']} client={c['stats']}")
check("belt placed and synced", len(h["belts"]) == 1 and h["belts"] == c["belts"], f"host={h['belts']} client={c['belts']}")
print("FACTORY SMOKE: PASS" if ok else "FACTORY SMOKE: FAIL")
sys.exit(0 if ok else 1)
PY
