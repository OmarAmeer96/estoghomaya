#!/bin/bash
# A small internet on one Linux machine, for tests of online rooms: homes with routers of their own, and between them two STUN servers
# and the Firebase emulator with the real rules. Needs root, iproute2, iptables, coturn, Java and the emulator's jar (JAR=...).
# lab.sh up "easy strict easy"   one home for each word: easy (an ordinary router), strict (as mobile data), blocked (no UDP goes out)
# lab.sh in 2 COMMAND...         runs something in the second home;  lab.sh slow MS LOSS%  every way gets that slow;  lab.sh down
cd "$(dirname "$0")/.."; JAR=${JAR:-/home/claude/fb/db.jar}; W=/tmp/lab; mkdir -p $W
case $1 in
up) $0 down; ip netns add net; ip netns exec net ip link set lo up; ip -n net link add br0 type bridge; ip -n net link set br0 up; ip -n net addr add 9.9.9.1/24 dev br0; ip -n net addr add 9.9.9.2/24 dev br0
  i=0; for kind in $2; do i=$((i + 1)); for n in r$i h$i; do ip netns add $n; ip -n $n link set lo up; done
    ip -n net link add p$i type veth peer name out netns r$i; ip -n net link set p$i master br0 up; ip -n r$i addr add 9.9.9.1$i/24 dev out; ip -n r$i link set out up
    ip -n r$i link add in type veth peer name wlan0 netns h$i; ip -n r$i addr add 192.168.$i.1/24 dev in; ip -n r$i link set in up; ip -n h$i addr add 192.168.$i.5/24 dev wlan0; ip -n h$i link set wlan0 up; ip -n h$i route add default via 192.168.$i.1
    R="ip netns exec r$i"; $R sysctl -qw net.ipv4.ip_forward=1; $R iptables -P FORWARD DROP; $R iptables -P INPUT DROP; $R iptables -A FORWARD -i in -j ACCEPT; $R iptables -A FORWARD -m conntrack --ctstate ESTABLISHED -j ACCEPT
    [ $kind = strict ] && $R iptables -t nat -A POSTROUTING -o out -p udp -j MASQUERADE --random-fully; $R iptables -t nat -A POSTROUTING -o out -j MASQUERADE
    [ $kind = blocked ] && $R iptables -I FORWARD -i in -p udp -j DROP; done
  for a in 1 2; do ip netns exec net turnserver -n -S -L 9.9.9.$a -p 3478 --no-tls --no-dtls --no-cli --pidfile $W/stun$a.pid --log-file $W/stun$a.log > /dev/null 2>&1 & done
  ip netns exec net java -jar $JAR --host 9.9.9.1 --port 9000 > $W/db.log 2>&1 &
  for t in $(seq 60); do ip netns exec net curl -s -X PUT -H "Authorization: Bearer owner" --data-binary @${RULES:-docs/database.rules.json} "http://9.9.9.1:9000/.settings/rules.json?ns=x" 2> /dev/null | grep -q ok && break; sleep .5; done; echo "the lab is up: $2" ;;
in) n=$2; shift 2; exec ip netns exec h$n "$@" ;;
slow) for n in $(ip netns | grep -oE '^r[0-9]+'); do ip netns exec $n tc qdisc replace dev out root netem delay ${2}ms $(($2 / 5))ms loss ${3:-0}% 2>&1; done ;;
down) for n in $(ip netns | grep -oE '^(net|[rh][0-9]+)( |$)'); do ip netns pids $n | xargs -r kill -9 2> /dev/null; ip netns del $n; done ;;
esac
