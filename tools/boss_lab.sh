#!/bin/bash
# Everything to build a boss fight with. Works in every copy of the project.
#   tools/boss_lab.sh compile
#   tools/boss_lab.sh test <world> rules win solid clumsy:1 parked:orange:3 ...   parts side by side
#   tools/boss_lab.sh all <world>                         every part of the test, JOBS at a time
#   tools/boss_lab.sh look <world> <columns> [name,name] [--eye x,y,z --at x,y,z]   pictures of moments
#   tools/boss_lab.sh film <world> <orange|coral> <seed> <name>   a whole fight as a film with sound
#   tools/boss_lab.sh strip <name> <from> <every> <rows> [columns] [width]    a sheet out of that film
#   tools/boss_lab.sh fit <boss> <size> [pose,pose | move [speed]]            poses against the floor
#   tools/boss_lab.sh map <world>                         the boss from above: what is seen, what is solid
#   tools/boss_lab.sh reach <world>                       everything can be reached, nothing can be skipped
#   tools/boss_lab.sh games <world>                       whole games: AI as both, two phones, a friend who comes back
# PORT=<n> gives this copy ports of its own, LIMIT=<s> the longest time of one run, JOBS=<n> how many run at once,
# REJOIN=<s> how long the friend who comes back may take, for a long fight.
G="/d/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
cd "$(dirname "$0")/.." || exit 1
O="$(cygpath -m "${TEMP:-/tmp}")/boss_lab/$(basename "$PWD" | tr ' ' '_')"; mkdir -p "$O"
PORT=${PORT:-53000}; LIMIT=${LIMIT:-110}; JOBS=${JOBS:-6}; ERR='SCRIPT ERROR|Parse Error|   at: .*res:|FELL|NO SOUND|STUCK'
compile() {
  local o; o=$(timeout 60 "$G" --headless --path . res://tools/compile_test.tscn 2>&1 | grep -E "COMPILE|^BAD|Parse Error|Compile Error|SCRIPT ERROR|   at: GDScript::reload" | head -16)
  echo "$o"; echo "$o" | grep -q "COMPILE-TEST ok"
}
parts() { # world part ...
  local w=$1; shift; local n=0
  for p in "$@"; do ( timeout $LIMIT "$G" --headless --fixed-fps 60 --path . res://tools/boss_test.tscn -- $w $p > "$O/test_${w}_${p//:/_}.log" 2>&1; echo "exit $?" >> "$O/test_${w}_${p//:/_}.log" ) & n=$((n+1)); [ $((n % JOBS)) = 0 ] && wait; done; wait
  for p in "$@"; do echo "== $p"; grep -E "^ +(ok|BAD)|^       |BOSS-TEST|$ERR|^exit [1-9]" "$O/test_${w}_${p//:/_}.log" | head -${LINES_:-70}; done
}
case "$1" in
  compile) compile;;
  import) timeout 100 "$G" --headless --path . --import > "$O/import.log" 2>&1; grep -E "ERROR" "$O/import.log" | head;;
  test) shift; compile || exit 1; parts "$@";;
  all) compile || exit 1; LINES_=120 parts $2 rules win solid clumsy:1 clumsy:2 clumsy:3 parked:orange:3 parked:orange:2 parked:orange:1 parked:coral:3 parked:coral:2 parked:coral:1;;
  look) w=$2; c=$3; shift 3; compile || exit 1; mkdir -p "$O/look"; rm -f "$O/look/${w}_"*.jpg
    timeout $LIMIT "$G" --path . --audio-driver Dummy --resolution 1280x720 --position 5000,3000 res://tools/boss_look.tscn -- $w "$O/look" "$@" 2>&1 | grep -E "$ERR|golden"
    f=($(ls -tr "$O/look/${w}_"*.jpg)); n=${#f[@]}; [ $n = 0 ] && exit 1; i=(); for q in "${f[@]}"; do i+=(-i "$q"); done
    ffmpeg -y -loglevel error "${i[@]}" -filter_complex "$(for ((k=0;k<n;k++)); do echo -n "[$k:v]scale=800:-1[v$k];"; done)$(for ((k=0;k<n;k++)); do echo -n "[v$k]"; done)$([ $n -gt 1 ] && echo -n "concat=n=$n:v=1:a=0," || echo -n null,)tile=${c}x$(( (n + c - 1) / c ))" -frames:v 1 -q:v 2 "$O/look_$w.jpg"; echo "$O/look_$w.jpg";;
  film) shift; compile || exit 1
    timeout $LIMIT "$G" --path . --write-movie "$O/$4.avi" --fixed-fps 30 --resolution 1280x720 --position 5000,3000 -- --world $1 --seed $3 --port $((PORT+5)) --ai-game $2 --ai-test --at-boss > "$O/$4.log" 2>&1
    grep -E "$ERR|AI-GAME|boss" "$O/$4.log" | head -40; echo "$O/$4.avi $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$O/$4.avi") s";;
  strip) c=${6:-4}; w=${7:-480}; ffmpeg -y -loglevel error -ss $3 -i "$O/$2.avi" -vf "fps=1/$4,scale=$w:-1,tile=${c}x$5" -frames:v 1 -q:v 3 "$O/$2_$3.jpg"; echo "$O/$2_$3.jpg";;
  mp4) S=""; D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$O/$2.avi" | cut -d. -f1); [ -n "$5" ] && S="-ss $4 -to $5" && D=$(($5 - $4)) # name out [from to]
    R=$((25 * 8000 / D - 200)); [ $R -gt 4200 ] && R=4200 # a phone takes files up to 30 MB
    ffmpeg -y -loglevel error $S -i "$O/$2.avi" -c:v libx264 -preset medium -crf 23 -maxrate ${R}k -bufsize $((R * 2))k -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$O/$3.mp4"; du -m "$O/$3.mp4";;
  fit) shift; timeout 60 "$G" --headless --fixed-fps 60 --path . res://tools/boss_fit.tscn -- "$@" 2>&1 | grep -E "\.\.|moving|$ERR";;
  map) timeout $LIMIT "$G" --headless --path . res://tools/through_test.tscn -- $2 --list 2>&1 | grep -E "THROUGH|boss|$ERR|^    [.#o+]|above" | head -50;;
  games) compile || exit 1; w=$2
    ( BASE=$((PORT+10)) LIMIT=$LIMIT tools/ai_test.sh $w:orange:7 $w:coral:12 ) & ( BASE=$((PORT+40)) LIMIT=$LIMIT tools/playtest.sh $w:3 | grep -E "RESULT|STUCK|ERROR" | head -30 ) & ( LIMIT=${REJOIN:-108} tools/rejoin_boss_test.sh $w $((PORT+60)) $3 2>&1 | grep -v Killed ) & wait;;
  reach) ( timeout $LIMIT "$G" --headless --fixed-fps 60 --path . res://tools/reach_test.tscn -- $2 5 2>&1 | grep -E "REACH|^    |$ERR" ) & ( timeout $LIMIT "$G" --headless --fixed-fps 60 --path . res://tools/skip_test.tscn -- $2 3 2>&1 | grep -E "CHEAT|SKIP|$ERR" ) & ( timeout $LIMIT "$G" --headless --fixed-fps 60 --path . res://tools/skip_test.tscn -- $2 3 --open 2>&1 | grep -E "CHEAT|$ERR" ) & wait;;
  *) sed -n 2,16p "$0";;
esac
