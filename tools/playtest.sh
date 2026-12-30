#!/bin/bash
# For each seed, two real game processes join over the network and must finish
# Creek Crossing. Seeds run side by side on their own ports.
# usage: tools/playtest.sh <world>:<seed> [<world>:<seed>...]  (a bare seed means creek)      SHOTS=<dir> opens windows and saves pictures
# ARGS=--toys: both also pet the first animal together
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
T="$(cygpath -m "${TEMP:-/tmp}")"
one() {
  local J=$1 P=$2 W=creek S=$1; case "$1" in *:*) W=${1%%:*}; S=${1##*:};; esac; local K="${W}_$S" C="$T/px_code_${W}_$S"; rm -f "$C"
  if [ -n "$SHOTS" ]; then V="--resolution 1280x720"; X="--shots $SHOTS"; else V="--headless"; X=""; fi
  timeout ${LIMIT:-55} "$G" $V --path . -- --auto-host "$C" --fast --list-sounds --world $W --seed $S --port $P $ARGS $X > "$T/px_host_$K.log" 2>&1 &
  for i in $(seq 40); do [ -s "$C" ] && break; sleep 0.1; done
  timeout ${LIMIT:-55} "$G" $V --path . -- --auto-guest "$C" --fast --list-sounds --world $W --seed $S --port $P $ARGS $X > "$T/px_guest_$K.log" 2>&1
  wait; rm -f "$C"
}
N=${BASE:-47800}; for s in "$@"; do one $s $N & N=$((N+10)); done; wait
for s in "$@"; do
  case "$s" in *:*) s=${s/:/_};; *) s=creek_$s;; esac
  echo "== $s: $(grep -hE 'RESULT' "$T/px_host_$s.log" "$T/px_guest_$s.log" | tr '\n' ';')"
  if [ $# -eq 1 ] || ! grep -q "RESULT host ok" "$T/px_host_$s.log"; then grep -hE '^\[bot' "$T/px_host_$s.log" "$T/px_guest_$s.log" | sort -t']' -k2 -s; fi
  grep -hE -A3 "ERROR|WARNING" "$T/px_host_$s.log" "$T/px_guest_$s.log" | grep -vE "^--$|backtrace|still in use|leaked|cleanup|core/io/resource|core/object" | sort | uniq -c | sort -rn | head -8
done
