#!/bin/bash
# A challenge for four with two people: a friend takes over from one of the AIs, is lost, the AI steps in, and the friend comes back.
# usage: tools/team_lost_test.sh [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-54200}; OK=1
want() { # file, text that has to be in its last line, what it means
  for i in $(seq 250); do tail -1 "$T/$1" | grep -q "$2" && { echo "  ok   $3"; return; }; sleep 0.1; done; OK=0; echo "  BAD  $3: $(tail -1 "$T/$1" | cut -c1-260)"; }
"$G" --headless --path . -- --world ruins --seed 9 --port $P --ai-game orange --figures cobalt,coral --ai-back --watch HOST > "$T/tl_h.log" 2>&1 & H=$!
want tl_h.log 'bots=\["orange", "coral", "violet"\] mine=\["orange", "coral", "cobalt", "violet"\]' "alone: three AIs, all moved by this phone"
C=$(grep -oE "^ROOM [0-9]{6}" "$T/tl_h.log" | cut -c6-)
"$G" --headless --path . -- --rejoin "$C" --port $P --watch FRIEND > "$T/tl_g.log" 2>&1 & F=$!
want tl_g.log 'me=coral robots=\["orange", "violet"\] bots=\[\] mine=\["coral"\]' "the friend is Coral and moves only Coral"
want tl_h.log 'bots=\["orange", "violet"\] mine=\["orange", "cobalt", "violet"\]' "one AI less"
sleep 6; kill -9 $F
want tl_h.log 'bots=\["orange", "violet", "coral"\] mine=\["orange", "coral", "cobalt", "violet"\]' "the friend is lost, the AI steps in"
"$G" --headless --path . -- --rejoin "$C" --port $P --watch AGAIN > "$T/tl_g2.log" 2>&1 & F=$!
want tl_g2.log 'me=coral .*mine=\["coral"\]' "the friend is back as Coral"
want tl_h.log 'paused=false .*bots=\["orange", "violet"\] mine=\["orange", "cobalt", "violet"\]' "and the game goes on"
kill -9 $F $H 2>/dev/null
echo "script errors: $(cat "$T"/tl_h.log "$T"/tl_g.log "$T"/tl_g2.log | grep -c 'SCRIPT ERROR')"; grep -h -A2 "SCRIPT ERROR" "$T"/tl_*.log | sort | uniq -c | head -6
[ $OK = 1 ] && echo "TEAM-LOST-TEST ok" || echo "TEAM-LOST-TEST FAILED"
