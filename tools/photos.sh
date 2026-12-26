#!/bin/bash
# Takes the pictures for the challenge menu and puts them into assets/ui/photos.
# usage: tools/photos.sh [world ...]
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")/photos"; mkdir -p "$T" assets/ui/photos
W=("$@"); [ $# -eq 0 ] && W=(creek switchworks lighthouse floodworks skyrail grove mine observatory cliff falls clockwork tree giant)
for ((i = 0; i < ${#W[@]}; i += 4)); do timeout ${LIMIT:-100} "$G" --path . --audio-driver Dummy --resolution 1280x720 --position 5000,3000 res://tools/photos.tscn -- "$T" "${W[@]:i:4}" 2>&1 | grep -E "SCRIPT ERROR|at: " & done; wait
for w in "${W[@]}"; do grep -q "^const PHOTO" "tools/boss_rules/$w.gd" 2>/dev/null && timeout ${LIMIT:-100} "$G" --path . --audio-driver Dummy --resolution 1280x720 --position 5000,3000 res://tools/boss_look.tscn -- "$w" "$T" --photo 2>&1 | grep -E "SCRIPT ERROR|at: .*res:"; done # the fourth one: the boss
uv run --no-project --with pillow python - "$T" "${W[@]}" <<'P'
import os, sys
from PIL import Image
t, *worlds = sys.argv[1:]
for w in worlds:
    for k in (1, 2, 3, 4):
        if not os.path.exists(f"{t}/{w}_{k}.png"): continue
        Image.open(f"{t}/{w}_{k}.png").convert("RGB").resize((1152, 648), Image.LANCZOS).save(f"assets/ui/photos/{w}_{k}.webp", quality=84, method=6)
P
uv run --no-project --with pillow python tools/photos_small.py "${W[@]}"
