#!/bin/bash
# Photographs the things of the game for hints, buttons and menus and puts them into assets/ui/things. Run it again after
# the look of the blocks has changed. It takes about a minute.
# usage: tools/things.sh [world, group (tools faces bosses golden) or name ...]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; cd "$(dirname "$0")/.." || exit 1
T="$(cygpath -m "$(mktemp -d)")"; mkdir -p assets/ui/things
timeout ${LIMIT:-110} "$G" --path . --audio-driver Dummy --resolution 320x180 --position 5000,3000 res://tools/things.tscn -- "$T" "$@" > "$T/log.txt" 2>&1
grep -E "SCRIPT ERROR|Parse Error|MISSING|   at: .*res:" "$T/log.txt"
uv run --no-project --with numpy --with pillow python tools/things.py "$T" assets/ui/things
echo "$(grep -c '^THING' "$T/log.txt") photographs, now $(ls assets/ui/things/*.webp | wc -l) in assets/ui/things"
timeout 100 "$G" --headless --path . --import > /dev/null 2>&1 # so the game knows the new ones
if grep -lq "mipmaps/generate=false" assets/ui/things/*.import; then # they are shown much smaller too
  sed -i "s#mipmaps/generate=false#mipmaps/generate=true#" assets/ui/things/*.import
  timeout 100 "$G" --headless --path . --import > /dev/null 2>&1
fi
