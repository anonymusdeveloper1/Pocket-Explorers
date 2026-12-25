#!/bin/bash
# Kills the guest in the middle of a boss fight and joins again with the same code. Both phones must
# then show the same boss at the same place, and the two must be able to win the fight.
# usage: tools/rejoin_boss_test.sh <world> [port] [mode of the boss in which the guest is lost]
E="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; W=${1:-switchworks}; P=${2:-48700}; M=$3
[ -z "$M" ] && case $W in creek|falls) M=wait;; grove) M=awake;; mine) M=dig;; giant) M=stand;; clockwork) M=tick;; tree) M=throw;; lighthouse) M=sit;; skyrail) M=play;; floodworks) M=swim;; *) M=live;; esac
K="${W}_$M"; C="$T/px_rb_$K"; rm -f "$C" "$T/rb_"*"_$K.log"
"$E" --headless --path . -- --auto-host "$C" --stay --at-boss --world $W --seed 9 --port $P --watch HOST > "$T/rb_h_$K.log" 2>&1 & H=$!
for i in $(seq 60); do [ -s "$C" ] && break; sleep 0.1; done
"$E" --headless --path . -- --auto-guest "$C" --at-boss --world $W --seed 9 --port $P --watch G1 > "$T/rb_g1_$K.log" 2>&1 & G1=$!
IN=; for i in $(seq 900); do grep -qE "WATCH G1 .*boss=$M hp=2" "$T/rb_g1_$K.log" && { IN=1; break; }; sleep 0.1; done
kill -9 $G1; for i in $(seq 100); do grep -q "WATCH HOST peers=1 .*paused=true" "$T/rb_h_$K.log" && break; sleep 0.1; done
"$E" --headless --path . -- --rejoin "$(cat "$C")" --bot --at-boss --port $P --watch G2 > "$T/rb_g2_$K.log" 2>&1 & G2=$!
for i in $(seq ${LIMIT:-70}); do grep -q "RESULT host" "$T/rb_h_$K.log" && grep -q "RESULT rejoined" "$T/rb_g2_$K.log" && break; sleep 1; done; kill -9 $G2 $H 2>/dev/null
echo "$K lost:   $(grep "WATCH HOST peers=1 .*paused=true" "$T/rb_h_$K.log" | head -1 | grep -oE "boss=.*")"
echo "$K back:   $(grep "WATCH G2 peers=2.*paused=false" "$T/rb_g2_$K.log" | head -1 | grep -oE "boss=.*")"
# every line of the guest has to agree with a line of the host at the same time in the level (within 0.6 s)
node -e '
const fs=require("fs");const read=(f,t)=>fs.readFileSync(f,"utf8").split("\n").filter(l=>l.startsWith("WATCH "+t+" peers=2")&&l.includes("boss=")).map(l=>({c:+/clock=([\d.]+)/.exec(l)[1],m:/boss=(\w+)/.exec(l)[1],hp:+/hp=(-?\d+)/.exec(l)[1],x:+/ x=(-?[\d.]+)/.exec(l)[1],z:+/ z=(-?[\d.]+)/.exec(l)[1]}));
const h=read(process.argv[1],"HOST"),g=read(process.argv[2],"G2");let ok=0,far=0;for(const a of g){const n=h.filter(b=>Math.abs(b.c-a.c)<=0.6);if(n.some(b=>b.m===a.m&&b.hp===a.hp))ok++;far=Math.max(far,Math.min(...n.map(b=>Math.hypot(b.x-a.x,b.z-a.z)),99));}
console.log(process.argv[3]+" after:  "+ok+" of "+g.length+" views agree, boss at most "+far.toFixed(1)+" m apart");' "$T/rb_h_$K.log" "$T/rb_g2_$K.log" "$K"
[ -z "$IN" ] && { echo "FAIL $K the boss was never in the mode $M in round two, so nothing was tested"; exit 1; }
grep -q "RESULT host ok" "$T/rb_h_$K.log" && grep -q "RESULT rejoined ok" "$T/rb_g2_$K.log" && echo "PASS $K rejoined in the fight and won it" || echo "FAIL $K $(tail -1 "$T/rb_h_$K.log" | cut -c1-200)"
echo "script errors: $(cat "$T/rb_h_$K.log" "$T/rb_g1_$K.log" "$T/rb_g2_$K.log" | grep -c 'SCRIPT ERROR')"
