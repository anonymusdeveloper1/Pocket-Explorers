#!/bin/bash
# Saves every screen and window of the menus, at the size of a small and of a long phone, and one sheet of each.
# usage: tools/screens.sh <folder> [names...]     e.g. tools/screens.sh /tmp/s home settings
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; O="$(cygpath -m "$1")"; shift
X=""; [ $# -gt 0 ] && X="--only $(IFS=,; echo "$*")"
for S in 1280x720 2340x1080; do
  mkdir -p "$O/$S"; [ -z "$X" ] && rm -f "$O/$S"/*.png
  timeout ${LIMIT:-100} "$G" --path . --position 5000,3000 --audio-driver Dummy --resolution 1280x720 -- --port ${BASE:-54600} --screens-shot --size $S --shots "$O/$S" $X 2>&1 | grep -E "ERROR|WARNING|   at:|res://" | grep -vE "leaked|still in use|cleanup|core/io/resource"
  uv run --no-project --with pillow python tools/screens_sheet.py "$O/$S" "$O/screens_$S.jpg"
done
