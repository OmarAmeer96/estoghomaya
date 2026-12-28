#!/bin/bash
# People leaving, a full room, another version, a silent player. tests/leave.sh
cd "$(dirname "$0")/.."; GODOT=${GODOT:-godot}; IP=$(hostname -I | awk '{print $1}'); BAD=0
C="--set=phone --no_save --no_measure --window --free_mouse --address=$IP"; L=$(mktemp -d)
run() { n=$1; shift; $GODOT --headless --path . -- $C --name=$n "$@" > $L/$n.log 2>&1 & }
wait_for() { for i in $(seq $((${4:-40}*4))); do grep -qE "$2" $L/$1.log 2>/dev/null && { echo "  ok      $3"; return 0; }; sleep .25; done; echo "  FAILED  $3"; tail -4 $L/$1.log | cut -c1-200; BAD=1; }
pid() { pgrep -f -- "--name=$1( |\$)" | head -1; }
case ${1:-all} in
all) for t in hider hunter host silent full version; do $0 $t || BAD=1; done; [ $BAD = 0 ] && echo "RESULT leave: OK" || echo "RESULT leave: FAILED"; exit $BAD ;;
hider) echo "a hider leaves"; run a --host --bot=lobby --players=3 --hunter=host --seed=2 --for=70; sleep 2; run b --bot=lobby --join=$IP; run c --bot=lobby --join=$IP; wait_for a "role hunter" "the round begins"; kill -9 $(pid b); wait_for a '"what":"left"' "the host notices within 10 s" 12; wait_for c '"what":"left"' "the others are told" 5; sleep 1; grep -q "lobby\|over" $L/a.log && BAD=1 && echo "  FAILED  the round goes on" || echo "  ok      the round goes on" ;;
hunter) echo "the last hunter leaves"; run a --host --bot=lobby --players=3 --hunter=other --seed=2 --for=70; sleep 2; run b --bot=lobby --join=$IP; sleep 1.5; run c --bot=lobby --join=$IP; wait_for b "role hunter" "the round begins"; kill -9 $(pid b); wait_for a "lobby LAST_HUNTER_LEFT" "cancelled, back to the room" 14; wait_for c "lobby LAST_HUNTER_LEFT" "for everybody" 5 ;;
host) echo "the host leaves"; run a --host --bot=lobby --players=2 --hunter=host --seed=2 --for=9; sleep 2; run b --bot=lobby --join=$IP; wait_for b "role hider" "the round begins"; wait_for b "ended NET_HOST_LEFT" "the others go home with a message" 20 ;;
silent) echo "a device goes silent"; run a --host --bot=lobby --players=3 --hunter=host --seed=2 --for=70; sleep 2; run b --bot=lobby --join=$IP; run c --bot=lobby --join=$IP; wait_for a "role hunter" "the round begins"; sleep 1; kill -STOP $(pid b); wait_for a '"what":"left"' "out after 8 s of silence" 11; kill -CONT $(pid b) 2>/dev/null; wait_for b "ended NET_" "and it is told when it wakes up" 14 ;;
full) echo "a ninth player"; run a --host --bot=lobby --players=99 --for=70; sleep 2; for i in 1 2 3 4 5 6 7; do run p$i --bot=lobby --join=$IP --blind; done; for i in 1 2 3 4 5 6 7; do wait_for p$i "joined" "player $((i+1)) is in" 25 | grep FAILED; done; sleep 2; run late --bot=lobby --join=$IP; wait_for late "ended NET_FULL" "the room is full" 20 ;;
version) echo "another version"; run a --host --bot=lobby --players=99 --for=50; sleep 2; run b --bot=lobby --join=$IP --version=0.9.9; wait_for b "ended NET_VERSION 1" "both numbers are shown" 20 ;;
esac
sleep .3; pkill -9 -P $$ 2>/dev/null; grep -l "SCRIPT ERROR\|handle_crash" $L/*.log && BAD=1; exit $BAD
