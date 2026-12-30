#!/bin/bash
# Pictures of every screen of the real game. tests/gallery.sh phone|pc ar|en FOLDER      Needs a screen or xvfb-run.
# EXTRA=--online_only for the screens of online rooms, which need no other copies.
# N=8 for eight players, EXTRA=--blind for the pages alone, without the shop.
cd "$(dirname "$0")/.."; GODOT=${GODOT:-godot}; IP=$(hostname -I | awk '{print $1}')
[ $1 = phone ] && { R=1600x720; M=mobile; T=--touch; } || { R=1600x900; M=forward_plus; T=; }
O="--no_save --no_measure --no_auto --window --free_mouse --patient"; P=${PORT:-47770}
[ $2 = ar ] && NAMES=("عمر" "سارة" "كريم" "منى" "يوسف" "مريم" "عبد الرحمن" "نور") || NAMES=("Omar" "Sara" "Karim" "Mona" "Youssef" "Mariam" "Abdelrahman" "Nour")
xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . --audio-driver Dummy --resolution $R --rendering-method $M -- $O $T --set=$1 --preset=${PRESET:-high} --language=$2 --name=${NAMES[0]} --address=$IP --bot=gallery --out=$3 --players=${N:-4} $EXTRA > $3.log 2>&1 &
G=$!
case "$EXTRA" in *online_only*) wait $G; grep GALLERY $3.log | tail -20; exit;; esac
for k in $(seq 900); do grep -q "hosting at" $3.log 2> /dev/null && break; kill -0 $G 2> /dev/null || break; sleep 1; done
for i in $(seq $((${N:-4} - 1))); do $GODOT --headless --path . -- $O --set=phone --name="${NAMES[$i]}" --bot=play --mercy=100000 --join=$IP --rounds=9 > $3.copy$i.log 2>&1 & sleep .3; done
wait $G; pkill -P $$; grep GALLERY $3.log | tail -3
