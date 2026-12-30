#!/bin/bash
# Eight copies on this machine play a whole round over the real network code. tests/net.sh [list|code|quiet]
# MAP=flat: on that map; THEN=flat: the host changes to it in the room, with everybody already there.
# list: they find the room by themselves. code: by the 6-digit code, broadcasts switched off. quiet: the host does not answer who looks for rooms either.
cd "$(dirname "$0")/.."; GODOT=${GODOT:-godot}; HOW=${1:-list}; N=${N:-8}; L=${LOGS:-$(mktemp -d)}; mkdir -p $L; IP=$(hostname -I | awk '{print $1}')
ALL="--set=phone --no_save --no_measure --window --free_mouse --address=$IP --bot=play --rounds=1 --map=${MAP:-shop} --then_map=$THEN"
case $HOW in list) H=""; J="--join=list";; code) H=""; J="--no_broadcast";; quiet) H="--hidden"; J="--no_broadcast";; esac
$GODOT --headless --path . -- $ALL --name=P1 --host --players=$N --seed=5 --hunter=host --linger=4 $H > $L/1.log 2>&1 &
for i in $(seq 40); do grep -q " code " $L/1.log && break; sleep .5; done; CODE=$(grep -oE "code [0-9]{6} at" $L/1.log | cut -d' ' -f2)
[ $HOW = list ] || J="$J --join=$CODE"
for i in $(seq 2 $N); do $GODOT --headless --path . -- $ALL --name=P$i $J > $L/$i.log 2>&1 & done
for i in $(seq ${LONG:-200}); do sleep 1; [ $(cat $L/*.log | grep -c "BOT .* bye\|BOT .* ended") -ge $N ] && break; done; pkill -9 -P $$ 2>/dev/null
python3 tests/net_check.py $L $N
