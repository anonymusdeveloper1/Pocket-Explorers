#!/bin/bash
# A film of two phones side by side, with the sound of the left one. usage: tools/together_film.sh <out.mp4> [port]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${2:-55200}; C="$T/px_film_$P"; rm -f "$C" "$T/film_"[lr]"_$P".*
run() { timeout ${LIMIT:-540} "$G" --path . --write-movie "$T/film_$1_$P.avi" --fixed-fps 30 --resolution 960x540 --position 5000,3000 res://tools/together_film.tscn -- $2 "$C" $P > "$T/film_$1_$P.log" 2>&1; }
run l --host & for i in $(seq 600); do [ -s "$C" ] && break; sleep 0.1; done; run r --guest; wait; rm -f "$C"
grep -hE "^FILM|BAD|SCRIPT ERROR" "$T/film_l_$P.log" "$T/film_r_$P.log"
