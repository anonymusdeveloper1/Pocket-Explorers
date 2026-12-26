#!/bin/bash
# A friend joins in the middle of a game with the AI, then drops out again.
# usage: tools/takeover_test.sh [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-54000}
"$G" --headless --path . -- --world creek --seed 9 --port $P --ai-game orange --ai-back --watch HOST > "$T/to_h.log" 2>&1 & H=$!
for i in $(seq 150); do C=$(grep -oE "^ROOM [0-9]{6}" "$T/to_h.log" | cut -c6-); [ -n "$C" ] && grep -q "coral=(5\|coral=(4" "$T/to_h.log" && break; sleep 0.1; done
echo "before: $(grep 'WATCH HOST' "$T/to_h.log" | tail -1 | cut -c1-150)"
"$G" --headless --path . -- --rejoin "$C" --port $P --watch FRIEND > "$T/to_g.log" 2>&1 & F=$!
for i in $(seq 100); do grep -q "WATCH FRIEND peers=2 me=coral .*stage=" "$T/to_g.log" && break; sleep 0.1; done; sleep 6 # both play now, so the loss is noticed soon, see Net.be_patient
echo "friend: $(grep 'WATCH FRIEND' "$T/to_g.log" | tail -1 | cut -c1-150)"; echo "host:   $(grep 'WATCH HOST' "$T/to_h.log" | tail -1 | cut -c1-150)"
kill -9 $F; A=$SECONDS; for i in $(seq 250); do tail -1 "$T/to_h.log" | grep -q " ai=coral " && { echo "PASS the AI has stepped in after about $((SECONDS - A)) s"; break; }; sleep 0.1; done
echo "after:  $(grep 'WATCH HOST' "$T/to_h.log" | tail -1 | cut -c1-150)"; kill -9 $H
echo "script errors: $(cat "$T/to_h.log" "$T/to_g.log" | grep -c 'SCRIPT ERROR')"; grep -h -A2 "SCRIPT ERROR" "$T/to_h.log" "$T/to_g.log" | sort | uniq -c | head -6
