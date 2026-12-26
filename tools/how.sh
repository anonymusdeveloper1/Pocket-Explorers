#!/bin/bash
# Takes the pictures for "How it works" and puts them into assets/ui/how. At the end it shows all strips of the world on one
# sheet, with their words, and prints where the sheet is.
# usage: tools/how.sh <world> [1_2 3 ...]      (stage_picture, or a whole stage; stage 4 is the boss)
#        tools/how.sh all                      every world, about 40 seconds each: after the look of the blocks has changed
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; cd "$(dirname "$0")/.." || exit 1
if [ "$1" = all ]; then for f in tools/how/*.gd; do "$0" "$(basename "$f" .gd)"; done; exit; fi
W=$1; T="$(cygpath -m "${TEMP:-/tmp}")/how"; mkdir -p "$T" assets/ui/how
timeout ${LIMIT:-110} "$G" --path . --audio-driver Dummy --resolution 320x180 --position 5000,3000 res://tools/how.tscn -- assets/ui/how "$@" > "$T/$W.log" 2>&1
grep -E "SCRIPT ERROR|Parse Error|ERROR: This|   at: .*res:|^HOW" "$T/$W.log"
timeout 100 "$G" --headless --path . --import > /dev/null 2>&1 # so the game knows them
if grep -lq "compress/mode=0" assets/ui/how/*.import; then # small in the app as well
  sed -i "s#compress/mode=0#compress/mode=1#; s#compress/lossy_quality=.*#compress/lossy_quality=0.82#" assets/ui/how/*.import
  timeout 100 "$G" --headless --path . --import > /dev/null 2>&1
fi
uv run --no-project --with pillow python tools/how.py "$W" "$T/how_$W.png"
