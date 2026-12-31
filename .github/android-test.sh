#!/bin/bash
# Opens the released APK (ARM code and all) in an Android emulator, presses its buttons, and plays rounds with computer copies.
# android-test.sh file.apk "open hosts joins winhosts winjoins"; the last two need the Windows zip unpacked in win/ and Wine
mkdir -p out; APK=$1; MODES=${2:-open hosts joins}; P=com.omar.estoghomaya; BAD=0
PATH=$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH
export ANDROID_AVD_HOME=$HOME/.android/avd; mkdir -p $ANDROID_AVD_HOME
echo no | avdmanager create avd -n t -k "$IMAGE" -d pixel_6 > /dev/null
sed -i "/disk.dataPartition.size/d" $ANDROID_AVD_HOME/t.avd/config.ini; echo "disk.dataPartition.size=6000M" >> $ANDROID_AVD_HOME/t.avd/config.ini
emulator -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu ${GPU:-swiftshader_indirect} -memory ${MEMORY:-$([ "$MAP" = flat ] && echo 7500 || echo 5000)} -cores 3 -partition-size 6000 > out/emulator.log 2>&1 &
note() { echo "::notice title=$1::$(head -c 3600 | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')"; }
ok() { if [ $1 = 0 ]; then echo "  ok      $2"; else echo "  FAILED  $2"; fi | tee -a out/result.txt; [ $1 = 0 ] || { BAD=1; return 1; }; }
timeout 180 adb wait-for-device || { tail -15 out/emulator.log | note emulator; exit 1; }
for i in $(seq 120); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
sleep 8; adb root > /dev/null; sleep 4; adb wait-for-device
for i in 1 2 3 4 5; do adb install $APK 2>&1 | tail -1 | tee out/install.txt; grep -q Success out/install.txt && break; sleep 15; done
{ sha256sum $APK; adb shell getprop ro.product.cpu.abilist; adb shell dumpsys package $P | grep -E "primaryCpuAbi|versionName|versionCode|targetSdk" | head -4; } | tee out/app.txt
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put system accelerometer_rotation 0
adb shell settings put global hide_error_dialogs 1      # at seconds a picture Android asks whether to wait, and its question takes the next touch
adb shell wm size ${SIZE:-720x1600}; adb shell wm density 280
inside() { # add: computers outside the emulator reach a room inside it, which its own network doesn't allow (tests/udp_relay.c). del: that port is free again for a room on this computer
  pkill -x udp_relay; adb shell pkill udp_relay; sleep 1; [ $1 = add ] || return 0; gcc -static -O2 -o udp_relay tests/udp_relay.c; adb push udp_relay /data/local/tmp/ > /dev/null; adb shell chmod 755 /data/local/tmp/udp_relay
  adb shell /data/local/tmp/udp_relay in 5600 47770 > out/relay_in.txt 2>&1 & sleep 2; adb forward tcp:5600 tcp:5600; ./udp_relay out 47770 5600 > out/relay_out.txt 2>&1 & sleep 2; }
FIRST=${FIRST:-3000}      # loading with every picture drawn by the processor
start() { # words for the test, or nothing for a start like anybody's
  adb shell am force-stop $P; adb logcat -c; adb logcat -b crash -c
  adb shell "mkdir -p /data/data/$P/files; printf %s '$*' > /data/data/$P/files/test_args.txt; chown -R \$(stat -c %u:%g /data/data/$P) /data/data/$P/files; restorecon -R /data/data/$P/files"
  adb shell am start -W -n $P/com.godot.game.GodotAppLauncher ${WORDS:+--esa command_line_params "${WORDS// /,}"} | tee -a out/start.txt | grep -q ok; T0=$SECONDS; }
log() { adb logcat -d -s godot | sed 's/^.*godot *: //'; }
wait_for() { for i in $(seq $(($2/2))); do log | grep -qE "$1" && return 0; [ -z "$(adb shell pidof $P)" ] && [ $i -gt 8 ] && { echo "the app is gone"; return 1; }; sleep 2; done; return 1; }
on_screen() { for i in $(seq 90); do log | grep ' tell ' | tail -1 | grep -q "\"screen\":\"$1\"" && return 0; sleep 2; done; return 1; }
picture() { adb exec-out screencap -p > out/$1.png; }
press() { # the button with this text, where the game says it is
  local at=$(log | grep ' tell ' | tail -1 | python3 -c "import json,re,sys; b=json.loads(re.search(r'tell (\{.*\})', sys.stdin.read()).group(1))['buttons']; print(*next((v for k,v in b.items() if '$1' in k), []))")
  [ -n "$at" ] || { echo "no button $1"; return 1; }; adb shell input swipe $at $at 200; }
finish() { sleep 1; rm -f out/$1_*.tmp; log > out/$1.log; adb logcat -b crash -d | grep -v "^---" > out/$1_crash.log; adb logcat -d | grep -iE "estoghomaya|lmkd|lowmemory|AndroidRuntime|libc  |DEBUG|vulkan" | cut -c1-240 | tail -300 > out/$1_all.log
  mkdir -p out/$1_copies; cp out/copy*.log out/$1_copies/ 2>/dev/null; [ -n "$(adb shell pidof $P)" ] || [ "$2" = ended ]; ok $? "$1: the app is still running"; ! [ -s out/$1_crash.log ]; ok $? "$1: no crash"; ! grep -q "SCRIPT ERROR" out/$1.log; ok $? "$1: no errors in its log"; }
HERE="--set=pc --no_save --no_measure --window --free_mouse --patient --bot=play"
copies() { for i in $(seq $1); do godot --headless --main-pack win/Estoghomaya/Estoghomaya.pck -- $HERE --map=${MAP:-shop} --name=Computer$i "${@:2}" > out/copy$i.log 2>&1 & done; }
windows() { # the released Windows program itself, run by Wine next to the emulator, without a picture
  docker run --rm --name win --network ${WINNET:-host} -e WINEDEBUG=-all -v "$PWD:/w" -w /w wine timeout ${LIMIT:-4500} xvfb-run -a wine win/Estoghomaya/Estoghomaya.exe --headless --log-file 'Z:\w\out\copy9.log' -- --set=pc --no_save --no_measure --window --free_mouse --patient --bot=play --map=${MAP:-shop} --name=Windows "$@" > out/wine.txt 2>&1 & }
rounds() { cat out/$1.log out/copy*.log | grep -oE "round [0-9]+ done, winner [a-z]+" | sort | uniq -c | tee -a out/result.txt; for r in $(seq $2); do [ $(cat out/$1.log out/copy*.log | grep -oE "round $r done, winner [a-z]+" | sort | uniq -c | awk '{print $1}' | head -1) = $3 ]; ok $? "$1: round $r ended the same for all $3"; done
  [ $(cat out/$1.log out/copy*.log | grep -oE "role [a-z]+ seed [0-9]+ first .*" | cut -d' ' -f3- | sort | uniq -c | wc -l) = $2 ]; ok $? "$1: everybody had the same shop"; }
for m in $MODES; do rm -f out/copy*.log; case $m in
  open)
    start --map=${MAP:-shop} --bot=tell --tell --language=ar; wait_for "tell .*home" $FIRST; ok $? "open: it starts and shows the first page after $((SECONDS-T0)) s"; sleep 3; picture open_1_home
    log | grep -iE "vulkan|opengl|device|measure|preset" | head -5 | tee -a out/result.txt
    press "افتح"; wait_for "tell .*lobby" 180; ok $? "open: a thumb on Create room opens one"; sleep 3; picture open_2_room
    press "اخرج"; on_screen home; ok $? "open: Leave room goes home"
    press "ادخل"; on_screen join; ok $? "open: Join room opens"; sleep 5; picture open_4_join; adb shell input keyevent 4; on_screen home; ok $? "open: the phone's Back goes home from there";  press "تدريب"; on_screen practice; press "مستخبي"; on_screen game; ok $? "open: practice begins"; sleep 25; picture open_5_practice
    W=$(adb shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+'); B=${W%x*}; A=${W#*x}
    adb shell input swipe $((A*2/10)) $((B*7/10)) $((A*2/10)) $((B*4/10)) 3500; sleep 3; picture open_6_walked; adb shell input swipe $((A*7/10)) $((B*3/10)) $((A*5/10)) $((B*3/10)) 600; sleep 3; picture open_7_looked
    adb shell input keyevent 3; sleep 6; adb shell am start -W -n $P/com.godot.game.GodotAppLauncher > /dev/null; sleep 12; picture open_8_back_from_home_screen; finish open ;;
  hosts)
    adb shell svc wifi enable; inside add; start --map=${MAP:-shop} --bot=play --host --players=4 --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9; wait_for " code " $FIRST; ok $? "hosts: the phone opens a room" || { log | tail -30 > out/hosts_failed.log; adb logcat -d | grep -iE "godot|AndroidRuntime|DEBUG" | tail -150 > out/hosts_why.log; finish hosts; continue; }
    copies 3 --join=127.0.0.1 --rounds=2; for i in $(seq 120); do sleep 10; [ $i = 8 ] && picture hosts_playing; log | grep -q "round 2 done" && break; done; sleep 5; picture hosts_end; log > out/hosts.log; rounds hosts 2 4; pkill -f "headless --main-pack"; docker rm -f win > /dev/null 2>&1; sudo chmod -R a+rw out; finish hosts ended ;;
  joins)
    inside del; adb shell svc wifi enable; sleep 4; copies 1 --host --players=4 --rounds=2 --address=10.0.2.2 --start_after=5; mv out/copy1.log out/copy0.log 2>/dev/null; sleep 6; copies 2 --join=127.0.0.1 --rounds=2
    start --map=${MAP:-shop} --bot=play --join=10.0.2.2 --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9; for i in $(seq 180); do sleep 10; [ $i = 14 ] && picture joins_playing; log | grep -q "round 2 done" && break; done; sleep 4; picture joins_end; log > out/joins.log; rounds joins 2 4; pkill -f "headless --main-pack"; docker rm -f win > /dev/null 2>&1; sudo chmod -R a+rw out; finish joins ended ;;
  winhosts)  # Windows opens the room; the phone and two computers join it
    inside del; adb shell svc wifi enable; sleep 4; windows --host --players=4 --rounds=2 --linger=9 --address=10.0.2.2; for i in $(seq 90); do grep -q " code " out/copy9.log 2>/dev/null && break; sleep 1; done; grep -q " code " out/copy9.log; ok $? "winhosts: the Windows program opens a room"; copies 2 --join=127.0.0.1 --rounds=2
    start --map=${MAP:-shop} --bot=play --join=10.0.2.2 --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9; for i in $(seq 500); do sleep 8; log | grep -q "round 2 done" && break; done; sleep 4; log > out/winhosts.log; rounds winhosts 2 4; pkill -f "headless --main-pack"; docker rm -f win > /dev/null 2>&1; sudo chmod -R a+rw out; finish winhosts ended ;;
  onhosts|onjoins)  # online rounds with a Windows machine in another place (tests/windows_test.py online); room codes ROOM1 and ROOM2
    [ $m = onjoins ] && { A="--join=$ROOM1 --retry"; B="$A"; } || { A="--host --players=3 --room=$ROOM2"; B="--join=$ROOM2 --retry"; }
    inside del; adb shell svc wifi enable; sleep 4; rm -f out/copy*.log; start --map=${MAP:-shop} --bot=play --online $A --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9
    copies 1 --online $B --rounds=2; for i in $(seq 560); do sleep 8; log | grep -q "round 2 done\|BOT .* ended" && break; done; sleep 6; log > out/$m.log; grep -hE "online\]|delay|ended" out/$m.log out/copy1.log | cut -c1-150 | tee -a out/result.txt
    rounds $m 2 2; pkill -f "headless --main-pack"; finish $m ended ;;
  onwinhosts|onwinjoins)  # online, on this one computer: Windows sits in a network of its own behind a router (Docker's), the phone in the emulator's
    ROOM=$(shuf -i 700000-799999 -n 1); inside del; adb shell svc wifi enable; sleep 4; rm -f out/copy*.log; H="--host --players=3 --room=$ROOM"; J="--join=$ROOM --retry"; [ $m = onwinhosts ] && { W=$H; A=$J; } || { W=$J; A=$H; }
    start --map=${MAP:-shop} --bot=play --online $A --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9; WINNET=bridge windows --online $W --rounds=2 --linger=9; copies 1 --online $J --rounds=2
    for i in $(seq 560); do sleep 8; log | grep -q "round 2 done\|BOT .* ended" && break; done; sleep 6; log > out/$m.log; grep -hE "online\]|delay|ended" out/$m.log out/copy*.log | grep -v NO_ROOM | cut -c1-150 | tee -a out/result.txt
    rounds $m 2 3; pkill -f "headless --main-pack"; docker rm -f win > /dev/null 2>&1; sudo chmod -R a+rw out; finish $m ended ;;
  onbackup)  # as on Omar's phone: the usual way to the room list is blocked, only Android's own network code gets through; and then nothing at all does
    python3 tests/proxy.py 8899 > out/proxy.log 2>&1 & adb shell settings put global http_proxy 10.0.2.2:8899; for t in iptables ip6tables; do adb shell $t -A OUTPUT -p tcp --dport 443 -j DROP; done
    start --map=${MAP:-shop} --bot=lobby --online --host --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=3 --for=60; wait_for "online. room [0-9]+ is open|BOT .* ended" $FIRST; log | grep -q "room [0-9]* is open"; ok $? "onbackup: a room opens through Android's own network code"; log | grep -E "online\]" | cut -c1-150 | tee -a out/result.txt; sleep 40; finish onbackup ended
    adb shell settings put global http_proxy :0; start --map=${MAP:-shop} --bot=lobby --online --host --name=Phone --no_measure --patient ${LIGHT:---tiny}; wait_for "BOT .* ended" $FIRST; log | grep -qE "ended NET_NO_(SERVER|INTERNET)"; ok $? "onoff: with everything blocked it says so"; log | grep -E "ended|online\] stopped" | tee -a out/result.txt; sleep 5; finish onoff
    for t in iptables ip6tables; do adb shell $t -F OUTPUT; done; pkill -f proxy.py ;;
  winjoins)  # the phone opens the room; Windows and two computers join it
    adb shell svc wifi enable; inside add; start --map=${MAP:-shop} --bot=play --host --players=4 --rounds=2 --name=Phone --no_measure --patient ${LIGHT:---tiny} --linger=9; wait_for " code " $FIRST; ok $? "winjoins: the phone opens a room" || { log | tail -30 > out/winjoins_failed.log; finish winjoins; continue; }
    windows --join=127.0.0.1 --rounds=2; copies 2 --join=127.0.0.1 --rounds=2; for i in $(seq 250); do sleep 8; [ $i = 7 ] && picture winjoins_playing; log | grep -q "round 2 done" && break; done; sleep 4; picture winjoins_end; log > out/winjoins.log; rounds winjoins 2 4; pkill -f "headless --main-pack"; docker rm -f win > /dev/null 2>&1; sudo chmod -R a+rw out; finish winjoins ended ;;
esac; done
adb emu kill; rm -f out/emulator.log; for f in out/*.png; do python3 -c "import sys;from PIL import Image;i=Image.open(sys.argv[1]).convert('RGB');i.save(sys.argv[1][:-3]+'jpg',quality=88)" $f; rm -f $f; done
cat out/result.txt | note result; exit $BAD
