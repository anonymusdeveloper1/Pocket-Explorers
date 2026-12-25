#!/bin/bash
# A friend replaces the companion while both hang on a wall, then drops out, and
# the companion plays the challenge to its end with the test bot.
# usage: tools/takeover_wall_test.sh <world> [port]
E="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; W=${1:-cliff}; P=${2:-54100}; SEE="hanging=true"; [ "$W" = cliff ] && SEE="walls=" # there one of the two is in the balloon
timeout ${LIMIT:-170} "$E" --headless --path . -- --world $W --seed 9 --port $P --fast --ai-game orange --ai-back --ai-test --patient --watch HOST > "$T/tw_h_$W.log" 2>&1 & H=$!
for i in $(seq 200); do C=$(grep -oE "^ROOM [0-9]{6}" "$T/tw_h_$W.log" | cut -c6-); [ -n "$C" ] && grep -qE "both on wall_a|section 1: (go to|over|hit)" "$T/tw_h_$W.log" && break; sleep 0.1; done
"$E" --headless --path . -- --rejoin "$C" --port $P --watch FRIEND > "$T/tw_g_$W.log" 2>&1 & F=$!
for i in $(seq 400); do grep -q "WATCH FRIEND peers=2 me=coral .*stage=.*$SEE" "$T/tw_g_$W.log" && break; sleep 0.1; done; sleep 0.7
echo "$W friend: $(grep 'WATCH FRIEND' "$T/tw_g_$W.log" | tail -1 | grep -oE 'me=.*' | cut -c1-40) $(grep 'WATCH FRIEND' "$T/tw_g_$W.log" | tail -1 | grep -oE 'tools=.*')"
kill -9 $F; wait $H; echo "$W end:    $(grep -E 'AI-GAME|STUCK' "$T/tw_h_$W.log" | head -1)"
grep -q "AI-GAME.*ok" "$T/tw_h_$W.log" && grep -q "WATCH FRIEND peers=2 me=coral .*stage=.*$SEE" "$T/tw_g_$W.log" && echo "PASS $W takeover on the wall" || echo "FAIL $W"
echo "script errors: $(cat "$T/tw_h_$W.log" "$T/tw_g_$W.log" | grep -c 'SCRIPT ERROR')"
