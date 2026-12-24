#!/bin/bash
# Kills the guest mid-level, then joins again with the same six digits.
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; C="$T/px_rejoin"; rm -f "$C"
E="${G/_console/}"
"$E" --headless --path . -- --auto-host "$C" --fast --stay --seed 9 --port 48500 --watch HOST > "$T/rj_h.log" 2>&1 & H=$!
for i in $(seq 40); do [ -s "$C" ] && break; sleep 0.1; done
"$E" --headless --path . -- --auto-guest "$C" --fast --seed 9 --port 48500 --watch G1 > "$T/rj_g1.log" 2>&1 & G1=$!
for i in $(seq 120); do grep -q "bridge latched" "$T/rj_g1.log" && break; sleep 0.1; done; sleep 0.3
kill -9 $G1 && echo ">>> guest killed"
for i in $(seq 100); do grep -q "WATCH HOST peers=1 .*paused=true" "$T/rj_h.log" && break; sleep 0.1; done; echo "host noticed and paused after $((i/10)).$((i%10))s"
"$E" --headless --path . -- --rejoin "$(cat "$C")" --port 48500 --watch G2 > "$T/rj_g2.log" 2>&1 & G2=$!
for i in $(seq 120); do grep -q "WATCH G2 peers=2 .*stage=" "$T/rj_g2.log" && { echo "PASS rejoined after $((i/10)).$((i%10))s"; break; }; sleep 0.1; done; sleep 0.6; kill -9 $G2 $H 2>/dev/null
grep "WATCH G1" "$T/rj_g1.log" | tail -1; grep "WATCH HOST peers=1 .*paused=true" "$T/rj_h.log" | tail -1; echo ">>> rejoined"; grep "WATCH HOST" "$T/rj_h.log" | tail -1; grep "WATCH G2" "$T/rj_g2.log" | tail -1; grep -hE "SCRIPT ERROR|ERROR" -A2 "$T/rj_h.log" "$T/rj_g2.log" | sort | uniq -c | sort -rn | head -6
