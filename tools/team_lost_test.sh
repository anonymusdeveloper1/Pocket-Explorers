#!/bin/bash
# A challenge for four with three phones: two friends take over from AIs one after the other, one is lost, the AI steps in, the
# friend comes back. Then the phone with the room is gone: one friend goes on with the game, and the other finds it by itself.
# usage: tools/team_lost_test.sh [port] [world]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-54200}; OK=1; ALL=()
want() { # file, text that has to be in its last line, what it means
  for i in $(seq ${3:+250}); do tail -1 "$T/$1" | grep -qE "$2" && { echo "  ok   $3"; return; }; sleep 0.1; done; OK=0; echo "  BAD  $3: $(tail -1 "$T/$1" | cut -c1-300)"; }
start() { # log, then what the game gets
  local L=$1; shift; "$G" --headless --path . -- --port $P "$@" > "$T/$L" 2>&1 & LAST=$!; ALL+=($LAST); }
start tl_h.log --world ${2:-ruins} --seed 9 --ai-game orange --figures cobalt --watch HOST; H=$LAST
want tl_h.log 'paused=false .*me=cobalt .*bots=\["orange", "coral", "violet"\] mine=\["orange", "coral", "cobalt", "violet"\]' "alone: three AIs, all moved by this phone"
C=$(grep -oE "^ROOM [0-9]{6}" "$T/tl_h.log" | cut -c6-)
start tl_a.log --rejoin "$C" --figures coral --watch A; A=$LAST
want tl_a.log 'me=coral robots=\["orange", "violet"\] bots=\[\] mine=\["coral"\]' "a friend is Coral and moves only Coral"
want tl_h.log 'bots=\["orange", "violet"\] mine=\["orange", "cobalt", "violet"\]' "one AI less"
start tl_b.log --rejoin "$C" --figures coral --watch B; B=$LAST
want tl_b.log 'me=orange robots=\["violet"\] bots=\[\] mine=\["orange"\]' "another friend would like Coral too and gets Rusty, whom an AI played"
want tl_a.log 'paused=false .*me=coral robots=\["violet"\] bots=\[\] mine=\["coral"\]' "the first friend knows that and plays on"
want tl_h.log 'bots=\["violet"\] mine=\["cobalt", "violet"\]' "only one AI is left"
sleep 5; kill -9 $A
want tl_h.log 'paused=false .*bots=\["violet", "coral"\] mine=\["coral", "cobalt", "violet"\]' "the first friend is lost: an AI steps in, nobody waits"
want tl_b.log 'paused=false .*me=orange robots=\["coral", "violet"\] bots=\[\] mine=\["orange"\]' "the other friend plays on"
start tl_a2.log --rejoin "$C" --figures coral --carry-on 2 --watch AGAIN; A=$LAST
want tl_a2.log 'paused=false .*me=coral robots=\["violet"\] bots=\[\] mine=\["coral"\]' "the friend is back as Coral"
want tl_h.log 'paused=false .*bots=\["violet"\] mine=\["cobalt", "violet"\]' "and the AI is gone again"
sleep 5; kill -9 $H
want tl_a2.log 'paused=false .*me=coral .*bots=.*"cobalt".* mine=\[.*"coral", "cobalt", "violet"\]' "the phone with the room is gone: Coral goes on with the game"
want tl_b.log 'paused=false .*me=orange robots=\["cobalt", "violet"\] bots=\[\] mine=\["orange"\]' "Rusty finds it there and is Rusty again"
want tl_a2.log 'me=coral robots=\["cobalt", "violet"\] .* mine=\["coral", "cobalt", "violet"\]' "two people and two AIs"
kill -9 "${ALL[@]}" 2>/dev/null
echo "script errors: $(cat "$T"/tl_*.log | grep -c 'SCRIPT ERROR')"; cat "$T"/tl_*.log | grep -h -A2 "SCRIPT ERROR\|^ERROR" | grep -v "^--" | sort | uniq -c | sort -rn | head -8
[ $OK = 1 ] && echo "TEAM-LOST-TEST ok" || echo "TEAM-LOST-TEST FAILED"
