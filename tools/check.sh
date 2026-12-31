#!/bin/bash
# All tests without a window, a few at a time, one line for each. About ten minutes on a calm PC.
# usage: tools/check.sh      JOBS=5 how many run side by side      PICK="edge|gate" only these
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; O="$(cygpath -m "${TEMP:-/tmp}")/px_check"; mkdir -p "$O"; rm -f "$O"/*.log
W=(creek switchworks lighthouse floodworks skyrail grove mine observatory cliff falls clockwork tree giant ruins lagoon meadow penguins seasons)
L=(); add() { L+=("$*"); } # name, then what Godot gets
add compile --path . res://tools/compile_test.tscn
for t in touch close leave menu post pace cast four grow team lagoon meadow toss; do [ -f tools/${t}_test.tscn ] && add $t --path . res://tools/${t}_test.tscn; done
for t in back room ride fight balloon mate plants poke cling corner; do [ -f tools/${t}_test.tscn ] && add $t --fixed-fps 60 --path . res://tools/${t}_test.tscn; done
for g in "layouts year1 year2 year3" "layouts year4 year5" "layouts year6" "lake" "alone"; do add "year-${g##* }" --path . res://tools/year_test.tscn -- $g; done
for g in "creek switchworks floodworks" "skyrail mine cliff falls" "clockwork tree giant"; do add "hum-${g%% *}" --path . res://tools/hum_test.tscn -- $g; done
add victory --path . res://tools/victory_view.tscn
for g in "creek switchworks lighthouse" "floodworks skyrail grove" "mine observatory tutorial" "cliff falls clockwork tree giant"; do add "slip-${g%% *}" --fixed-fps 60 --path . res://tools/slip_test.tscn -- $g; done
for g in "creek 3" "switchworks 4" "lighthouse 5" "floodworks 6" "skyrail 7" "grove 8" "mine 9" "cliff 10" "tree 11"; do add "monkey-${g%% *}" --fixed-fps 60 --path . res://tools/monkey_test.tscn -- $g --seconds 30; done
for g in look stick climb aim; do add "feel-$g" --fixed-fps 60 --path . res://tools/feel_test.tscn -- $g; done
for g in "hands none" "pet ai" "places creek switchworks lighthouse floodworks" "places skyrail grove mine observatory" "places cliff falls clockwork tree giant"; do n=${g#places }; add "toy-${n%% *}" --fixed-fps 60 --path . res://tools/toy_test.tscn -- $g; done
P=47800; for g in play clumsy hand ways silly skip again stuck; do add "tutorial-$g" --fixed-fps 60 --path . res://tools/tutorial_test.tscn -- $g --port $((P += 4)); done
[ -f tools/phrase_test.tscn ] && add phrase --path . res://tools/phrase_test.tscn
for g in "creek switchworks" "lighthouse floodworks" "skyrail grove" "mine" "observatory" "cliff falls" "clockwork tree" "giant ruins" "lagoon" "meadow" "penguins" "seasons"; do
  [ -f tools/guide_test.tscn ] && add "guide-${g%% *}" --path . res://tools/guide_test.tscn -- $g
done
for g in "creek switchworks lighthouse floodworks" "skyrail grove mine observatory" "cliff falls clockwork tree giant tutorial ruins" "lagoon meadow penguins seasons"; do
  add "edge-${g%% *}" --path . res://tools/edge_test.tscn -- $g --seeds 5,12,19
done
for g in "creek switchworks lighthouse" "floodworks skyrail grove" "mine observatory cliff" "falls clockwork" "tree giant tutorial ruins" "lagoon" "meadow" "penguins" "seasons"; do
  add "camera-${g%% *}" --path . res://tools/camera_test.tscn -- $g
  add "gate-${g%% *}" --fixed-fps 60 --path . res://tools/gate_test.tscn -- $g
  add "glide-${g%% *}" --fixed-fps 60 --path . res://tools/glide_test.tscn -- $g --runs 20
done
for g in "hands hop nut" "rounds" "aim wolves tanks" "after"; do add "window-${g%% *}" --fixed-fps 60 --path . res://tools/window_test.tscn -- $g; done
for w in "${W[@]}" tutorial; do add "reach-$w" --fixed-fps 60 --path . res://tools/reach_test.tscn -- $w 8; add "skip-$w" --fixed-fps 60 --path . res://tools/skip_test.tscn -- $w 11; done
run() { # one test: its last word, and what went wrong
  local n=$1; shift; local t0=$SECONDS
  timeout ${LIMIT:-240} "$G" --headless "$@" > "$O/$n.log" 2>&1; local code=$?
  local say; say=$(grep -E "TEST|CHEAT|REACH|HUM" "$O/$n.log" | tail -1 | cut -c1-150); [ $code -eq 124 ] && say="TIME IS UP"
  printf "%-20s %4ds  %s\n" "$n" $((SECONDS - t0)) "$say"
  grep -E "^ +BAD|SCRIPT ERROR|SKIP " "$O/$n.log" | sort | uniq -c | sort -rn | head -4 | cut -c1-200
}
for l in "${L[@]}"; do set -- $l
  if [ -n "$PICK" ] && ! echo "$1" | grep -qE "$PICK"; then continue; fi
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-5}" ]; do sleep 0.3; done
  run "$@" &
done; wait
