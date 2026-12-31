#!/bin/bash
# The 12 fixed cameras. tests/views.sh phone|pc FOLDER [numbers|all] [preset]
cd "$(dirname "$0")/.."; [ $1 = phone ] && M=mobile || M=forward_plus; mkdir -p "$2"
xvfb-run -a -s "-screen 0 1920x1080x24" ${GODOT:-godot} --path . --audio-driver Dummy --resolution ${RES:-1920x1080} --rendering-method $M res://tests/run.tscn -- --do=tools/godot/views.gd --window --no_auto --preset=${4:-ultra} --map=${MAP:-shop} ${CAM:+--cam=$CAM} ${ROBOTS:+--robots=yes} ${ALLFOR:+--all_for=$ALLFOR} $1 "$2" ${3:-all} 2>&1 | grep -E "saved|SCRIPT|ERROR" | tee "$2/views_$3.txt"
