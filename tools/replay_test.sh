#!/bin/bash
# Two processes play the same challenge again and again. Everybody has to start at its beginning, also when
# news about the last game is still on its way.
# usage: tools/replay_test.sh [world] [port] [times]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; W=${1:-creek}; P=${2:-49800}; N=${3:-10}; C="$T/px_rep_$P"; rm -f "$C"
timeout ${LIMIT:-80} "$G" --headless --path . -- --auto-host "$C" --replays $N --world $W --port $P > "$T/rep_h_$P.log" 2>&1 &
for i in $(seq 60); do [ -s "$C" ] && break; sleep 0.1; done
timeout ${LIMIT:-80} "$G" --headless --path . -- --auto-guest "$C" --replays $N --world $W --port $P > "$T/rep_g_$P.log" 2>&1; wait; rm -f "$C"
grep -hE "^REPLAY" "$T/rep_h_$P.log" "$T/rep_g_$P.log"; echo "script errors: $(cat "$T/rep_h_$P.log" "$T/rep_g_$P.log" | grep -c "SCRIPT ERROR")"
