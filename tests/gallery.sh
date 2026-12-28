#!/bin/bash
# Pictures of every screen of the real game. tests/gallery.sh phone|pc ar|en FOLDER      Needs a screen or xvfb-run.
cd "$(dirname "$0")/.."; GODOT=${GODOT:-godot}; IP=$(hostname -I | awk '{print $1}')
[ $1 = phone ] && { R=1600x720; M=mobile; T=--touch; } || { R=1600x900; M=forward_plus; T=; }
O="--no_save --no_measure --no_auto --window --free_mouse"; P=${PORT:-47770}
[ $2 = ar ] && NAMES=("عمر" "سارة" "كريم" "منى") || NAMES=("Omar" "Sara" "Karim" "Mona")
xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . --audio-driver Dummy --resolution $R --rendering-method $M -- $O $T --set=$1 --preset=${PRESET:-high} --language=$2 --name=${NAMES[0]} --address=$IP --bot=gallery --out=$3 --players=4 > $3.log 2>&1 &
G=$!
for i in 1 2 3; do ( for k in $(seq 60); do sleep 5; $GODOT --headless --path . -- $O --set=phone --name=${NAMES[$i]} --bot=play --mercy=100000 --join=$IP --rounds=9 >> $3.copy$i.log 2>&1; kill -0 $G 2> /dev/null || break; done ) & done
wait $G; pkill -P $$; grep GALLERY $3.log | tail -3
