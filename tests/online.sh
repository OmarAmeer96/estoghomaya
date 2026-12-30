#!/bin/bash
# KEEP=1 F=5: in a lab that is up already, beginning with its fifth home.
# Whole rounds over an online room, every copy in a home of its own (tests/lab.sh, needs root). tests/online.sh [LAG_MS] [LOSS_%] [ROUNDS]
cd "$(dirname "$0")/.."; GODOT=${GODOT:-godot}; N=${N:-4}; LAG=${1:-0}; LOSS=${2:-0}; ROUNDS=${3:-1}; F=${F:-1}; L=$(mktemp -d)
[ -n "$KEEP" ] || tests/lab.sh up "$(printf 'easy %.0s' $(seq $N))"
ALL="--set=phone --no_save --no_measure --window --free_mouse --bot=play --rounds=$ROUNDS --online --db=http://9.9.9.1:9000?ns=x --stun=9.9.9.1:3478,9.9.9.2:3478"
ALL="$ALL $EXTRA"; [ $LAG = 0 ] || ALL="$ALL --lag=$LAG --loss=$LOSS"
tests/lab.sh in $F $GODOT --headless --path . -- $ALL --name=P1 --host --players=$N --seed=5 --hunter=${HUNTER:-other} --linger=4 > $L/1.log 2>&1 &
for i in $(seq 120); do grep -q " code " $L/1.log && break; sleep .5; done; CODE=$(grep -oE "code [0-9]{6} at" $L/1.log | cut -d' ' -f2)
for i in $(seq 2 $N); do tests/lab.sh in $((F + i - 1)) $GODOT --headless --path . -- $ALL --name=P$i --join=$CODE > $L/$i.log 2>&1 & done
for i in $(seq $((320 * ROUNDS))); do sleep 1; [ $(cat $L/*.log | grep -c "BOT .* bye\|BOT .* ended") -ge $N ] && break; done; sleep 1
grep -h "no direct\|delay" $L/*.log | cut -c1-90; echo "  hits not counted: $(cat $L/*.log | grep -c "did not count"), finds: $(grep -c '"what":"found"' $L/1.log)"; python3 tests/net_check.py $L $N; R=$?
ip netns exec net curl -s -H "Authorization: Bearer owner" "http://9.9.9.1:9000/rooms/$CODE.json?ns=x" | grep -q null && echo "  ok      nothing is left in the database" || { echo "  FAILED  something is left in the database"; R=1; }
[ -n "$KEEP" ] || tests/lab.sh down; exit $R
