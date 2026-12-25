#!/bin/bash
# A friend joins when the result of a game with the AI is already shown: both must see it, with its buttons.
# usage: tools/late_friend_test.sh [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-54200}
"$G" --headless --path . -- --world creek --seed 9 --port $P --ai-game orange --ai-end --buttons HOST > "$T/lf_h.log" 2>&1 & H=$!
for i in $(seq 200); do C=$(grep -oE "^ROOM [0-9]{6}" "$T/lf_h.log" | cut -c6-); [ -n "$C" ] && grep -q "BUTTONS HOST.*PLAY AGAIN" "$T/lf_h.log" && break; sleep 0.1; done
echo "alone:  $(grep 'BUTTONS HOST' "$T/lf_h.log" | tail -1)"
"$G" --headless --path . -- --rejoin "$C" --port $P --buttons FRIEND > "$T/lf_g.log" 2>&1 & F=$!
for i in $(seq 120); do grep -q "BUTTONS FRIEND peers=2.*CAMP" "$T/lf_g.log" && break; sleep 0.1; done; sleep 1.5
h="$(grep 'BUTTONS HOST' "$T/lf_h.log" | tail -1)"; f="$(grep 'BUTTONS FRIEND' "$T/lf_g.log" | tail -1)"; kill -9 $F $H 2>/dev/null
echo "host:   $h"; echo "friend: $f"
case "$h$f" in *"peers=2"*"PLAY AGAIN"*"BACK TO CAMP"*FRIEND*"BACK TO CAMP"*) echo "PASS late friend";; *) echo "FAIL late friend";; esac
echo "script errors: $(cat "$T/lf_h.log" "$T/lf_g.log" | grep -c 'SCRIPT ERROR')"
