#!/bin/bash
# Pictures of the climbing worlds, taken off screen, one process per job.
# usage: tools/look.sh <out dir> "<world> <seed> <who> <shot> <shot> ..." ["<world> ..."]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; O="$1"; shift; mkdir -p "$O"
for j in "$@"; do set -- $j; W=$1; S=$2; P=$3; shift 3
  ( timeout ${LIMIT:-55} "$G" --path . --resolution ${RES:-1280x720} --position 5000,3000 res://tools/look.tscn -- $W $S $P "$O/$W" "$@" 2>&1 | grep -E "BUILD|SHOT|SCRIPT ERROR|at: |ERROR: B" | sort | uniq -c | sort -rn | head -${LINES_MAX:-12} ) & done; wait
