#!/bin/bash
# Kills the guest mid-level, then joins again with the same six digits.
# usage: tools/rejoin_test.sh [port]
E="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-48500}; C="$T/px_rejoin_$P"; rm -f "$C"
"$E" --headless --path . -- --auto-host "$C" --fast --stay --patient --seed 9 --port $P --watch HOST > "$T/rj_h_$P.log" 2>&1 & H=$!
for i in $(seq 200); do [ -s "$C" ] && break; sleep 0.1; done
"$E" --headless --path . -- --auto-guest "$C" --fast --seed 9 --port $P --watch G1 > "$T/rj_g1_$P.log" 2>&1 & G1=$!
for i in $(seq 300); do grep -q "bridge latched" "$T/rj_g1_$P.log" && break; sleep 0.1; done; sleep 0.3
kill -9 $G1 && echo ">>> guest killed"; A=$SECONDS
for i in $(seq 250); do grep -q "WATCH HOST peers=1 .*paused=true" "$T/rj_h_$P.log" && break; sleep 0.1; done; echo "host noticed and paused after about $((SECONDS - A)) s"
"$E" --headless --path . -- --rejoin "$(cat "$C")" --port $P --watch G2 > "$T/rj_g2_$P.log" 2>&1 & G2=$!; A=$SECONDS
for i in $(seq 250); do grep -q "WATCH G2 peers=2 .*stage=" "$T/rj_g2_$P.log" && { echo "PASS rejoined after about $((SECONDS - A)) s"; break; }; sleep 0.1; done; sleep 0.6; kill -9 $G2 $H 2>/dev/null; rm -f "$C"
grep "WATCH G1" "$T/rj_g1_$P.log" | tail -1; grep "WATCH HOST peers=1 .*paused=true" "$T/rj_h_$P.log" | tail -1; echo ">>> rejoined"; grep "WATCH HOST" "$T/rj_h_$P.log" | tail -1; grep "WATCH G2" "$T/rj_g2_$P.log" | tail -1; grep -hE "SCRIPT ERROR|ERROR" -A2 "$T/rj_h_$P.log" "$T/rj_g2_$P.log" | sort | uniq -c | sort -rn | head -6
