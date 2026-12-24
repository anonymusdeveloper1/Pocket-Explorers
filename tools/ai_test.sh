#!/bin/bash
# A test bot plays the person and does only its own part; the companion must do the rest unasked.
# ARGS=--orders: the bot taps everything instead. --ideas: it asks for ideas. --clumsy: it often errs.
# usage: tools/ai_test.sh <world>:<you>:<seed> ...
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${BASE:-52500}
for j in "$@"; do IFS=: read -r W Y S <<< "$j"; P=$((P+10))
  ( timeout ${LIMIT:-60} "$G" --headless --path . -- --world $W --seed ${S:-7} --port $P --fast --ai-game $Y --ai-test $ARGS > "$T/ai_${W}_${Y}_${S:-7}.log" 2>&1
    R=$(grep -E "^AI-GAME" "$T/ai_${W}_${Y}_${S:-7}.log"); echo "${R:-FAILED $W me=$Y seed=${S:-7}: $(grep -E 'STUCK' "$T/ai_${W}_${Y}_${S:-7}.log" | head -1)}  falls=$(grep -c FELL "$T/ai_${W}_${Y}_${S:-7}.log") errors=$(grep -c 'SCRIPT ERROR' "$T/ai_${W}_${Y}_${S:-7}.log")" ) & done; wait
