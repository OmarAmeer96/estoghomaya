#!/bin/bash
# Real object or player: the same picture? tests/same.sh phone|pc preset [FOLDER]
cd "$(dirname "$0")/.."; [ $1 = phone ] && M=mobile || M=forward_plus; mkdir -p "${3:-/tmp/same}"
xvfb-run -a -s "-screen 0 1920x1080x24" ${GODOT:-godot} --path . --audio-driver Dummy --resolution ${RES:-640x360} --rendering-method $M res://tests/run.tscn -- --do=tests/test_same.gd --window --no_auto --no_save --set=$1 --preset=$2 --map=${MAP:-shop} "${3:-/tmp/same}" 2>&1 | grep -E "RESULT|SCRIPT|ERROR" | tee "${3:-/tmp/same}/result.txt"
grep -q ": OK" "${3:-/tmp/same}/result.txt"
