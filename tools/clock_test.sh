#!/bin/bash
# Two phones in one level; one of them freezes for a while, like a phone that is put away for a moment.
# Afterwards both must show the same time again, or the guest sees every danger too late.
# usage: tools/clock_test.sh [port] [milliseconds] [host|guest: who freezes]
E="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"; T="$(cygpath -m "${TEMP:-/tmp}")"; P=${1:-48900}; MS=${2:-1200}; W=${3:-guest}; C="$T/px_clock_$P"; rm -f "$C" "$T/clock_"*"_$P.log"
s() { [ $W = $1 ] && echo "--stall $MS"; }
"$E" --headless --path . -- --auto-host "$C" --stay --world creek --seed 9 --port $P --watch HOST $(s host) > "$T/clock_h_$P.log" 2>&1 & H=$!
for i in $(seq 60); do [ -s "$C" ] && break; sleep 0.1; done
"$E" --headless --path . -- --auto-guest "$C" --world creek --seed 9 --port $P --watch GUEST $(s guest) > "$T/clock_g_$P.log" 2>&1 & G=$!
for i in $(seq 45); do grep -q "WATCH GUEST.*clock=9" "$T/clock_g_$P.log" && break; sleep 1; done; kill -9 $H $G; wait $H $G 2>/dev/null
node -e '
const fs=require("fs");const read=f=>fs.readFileSync(f,"utf8").split("\n").filter(l=>l.startsWith("WATCH")&&/clock=/.test(l)&&/peers=2/.test(l)).map(l=>({at:+/at=([\d.]+)/.exec(l)[1],c:+/clock=([\d.]+)/.exec(l)[1]})).filter(q=>q.c>0.5);
const h=read(process.argv[1]),g=read(process.argv[2]);const off=g.map(q=>{let b=h[0];for(const p of h)if(Math.abs(p.at-q.at)<Math.abs(b.at-q.at))b=p;return [q.c,(q.c-q.at)-(b.c-b.at)]});
const last=off.slice(-4).map(q=>q[1]);console.log(process.argv[3]+" froze; guest minus host, in seconds:",off.map(q=>q[1].toFixed(2)).join(" "));
console.log(last.length&&last.every(d=>Math.abs(d)<0.12)?"PASS the clocks agree again":"FAIL the clocks stay apart");' "$T/clock_h_$P.log" "$T/clock_g_$P.log" $W
