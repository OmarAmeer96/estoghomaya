#!/bin/bash
# Points Godot at the Android signing tools. Usage: setup_godot_android.sh <android sdk folder> <java folder>
mkdir -p ~/.config/godot
cat > ~/.config/godot/editor_settings-4.8.tres <<X
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$1"
export/android/java_sdk_path = "$2"
X
