#!/bin/bash
# Two processes start a level, return to camp, and start another one.
# usage: tools/camp_test.sh [world] [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; W=${1:-creek}; P=${2:-49700}; C="$T/px_camp_$W"; rm -f "$C"
timeout ${LIMIT:-70} "$G" --headless --path . -- --auto-host "$C" --camp-again --world $W --port $P > "$T/camp_h_$W.log" 2>&1 &
for i in $(seq 200); do [ -s "$C" ] && break; sleep 0.1; done
timeout ${LIMIT:-70} "$G" --headless --path . -- --auto-guest "$C" --camp-again --world $W --port $P > "$T/camp_g_$W.log" 2>&1; wait; rm -f "$C"
grep -hE "^CAMP" "$T/camp_h_$W.log" "$T/camp_g_$W.log"
n=$(cat "$T/camp_h_$W.log" "$T/camp_g_$W.log" | grep -cE "SCRIPT ERROR|Lambda capture"); echo "script errors: $n"; [ "$n" -eq 0 ] || grep -hE "SCRIPT ERROR|Lambda capture" "$T/camp_h_$W.log" "$T/camp_g_$W.log" | sort | uniq -c
