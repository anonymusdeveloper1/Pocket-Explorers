#!/bin/bash
# Pictures of what is on the screen while playing, for looking at them. They land in $TEMP/hud_<size>, and on one sheet.
# usage: tools/hud_look.sh [1280x720|2340x1080] [moment ...]      moments: see tools/hud_look.gd
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; cd "$(dirname "$0")/.." || exit 1
SIZE=${1:-1280x720}; shift
T="$(cygpath -m "${TEMP:-/tmp}")/hud_$SIZE"; mkdir -p "$T"
timeout ${LIMIT:-115} "$G" --path . --audio-driver Dummy --resolution "$SIZE" --position 5000,3000 res://tools/hud_look.tscn -- "$T" "$@" > "$T/log.txt" 2>&1
grep -E "SCRIPT ERROR|Parse Error|   at: .*res:|^LOOK|NO PICTURE" "$T/log.txt" | sort | uniq -c | sort -rn | grep -v " LOOK" | head -20
grep -c "^LOOK" "$T/log.txt"; echo "$T"
