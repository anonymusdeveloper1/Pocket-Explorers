#!/bin/bash
# Kills the guest while both hang on the first climbing wall and joins again with
# the same code. Both phones must then show the same wall, tools and explorers. The bots are patient, because a line that has not
# been calm for three seconds yet is only given up after twenty (Net.be_patient).
# usage: tools/rejoin_wall_test.sh <world> [port]
E="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; W=${1:-cliff}; P=${2:-48600}; C="$T/px_rw_$W"; rm -f "$C"; SEE="hanging=true"; [ "$W" = cliff ] && SEE="walls=" # there one is in the balloon, and the other may be over the top by then
"$E" --headless --path . -- --auto-host "$C" --fast --stay --patient --world $W --seed 9 --port $P --watch HOST > "$T/rw_h_$W.log" 2>&1 & H=$!
for i in $(seq 200); do [ -s "$C" ] && break; sleep 0.1; done
"$E" --headless --path . -- --auto-guest "$C" --fast --patient --world $W --seed 9 --port $P --watch G1 > "$T/rw_g1_$W.log" 2>&1 & G1=$!
for i in $(seq 400); do grep -qE "both on wall_a|section 1: (go to|over|hit)" "$T/rw_g1_$W.log" && break; sleep 0.1; done; sleep 0.8
kill -9 $G1; for i in $(seq 250); do grep -q "WATCH HOST peers=1 .*paused=true" "$T/rw_h_$W.log" && break; sleep 0.1; done
"$E" --headless --path . -- --rejoin "$(cat "$C")" --port $P --watch G2 > "$T/rw_g2_$W.log" 2>&1 & G2=$!
for i in $(seq 300); do grep -q "WATCH G2 peers=2 .*tools=" "$T/rw_g2_$W.log" && break; sleep 0.1; done; sleep 2.2; kill -9 $G2 $H 2>/dev/null
cut_() { grep "$1" "$2" | tail -1 | grep -oE "stage=[0-9]+|tools=.*"| tr '\n' ' '; }
B="$(grep "WATCH HOST peers=1" "$T/rw_h_$W.log" | tail -1 | grep -oE "tools=.*")"; A="$(cut_ "WATCH HOST peers=2" "$T/rw_h_$W.log")"; F="$(cut_ "WATCH G2 peers=2" "$T/rw_g2_$W.log")"
echo "$W before: $B"; echo "$W host:   $A"; echo "$W guest:  $F"; [ -n "$F" ] && [ "$A" = "$F" ] && [[ "$F" == *$SEE* ]] && echo "PASS $W rejoined on the wall" || echo "FAIL $W"
echo "script errors: $(cat "$T/rw_h_$W.log" "$T/rw_g2_$W.log" | grep -c 'SCRIPT ERROR')"
