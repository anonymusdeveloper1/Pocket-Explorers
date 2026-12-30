#!/bin/bash
# Two phones in the camp choose a challenge together, with real taps. usage: tools/together_test.sh [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-54900}; C="$T/px_tog_$P"; rm -f "$C" "$C".*
timeout ${LIMIT:-150} "$G" --headless --path . res://tools/together_test.tscn -- --host "$C" $P > "$T/tog_h_$P.log" 2>&1 & H=$!
for i in $(seq 300); do [ -s "$C" ] && break; sleep 0.1; done
timeout ${LIMIT:-150} "$G" --headless --path . res://tools/together_test.tscn -- --guest "$C" $P > "$T/tog_g_$P.log" 2>&1; wait $H; rm -f "$C" "$C".*
grep -hE "BAD|TOGETHER-TEST" "$T/tog_h_$P.log" "$T/tog_g_$P.log"; grep -hE "SCRIPT ERROR" -A3 "$T/tog_h_$P.log" "$T/tog_g_$P.log" | head -12
[ "$(cat "$T/tog_h_$P.log" "$T/tog_g_$P.log" | grep -c 'TOGETHER-TEST.*ok')" = 2 ] && echo "PASS together" || echo "FAIL together"
