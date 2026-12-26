#!/bin/bash
# 화면 찍기: tests/shot.sh <장면,장면> [폴더] — 오류만 보여 준다
O=${2:-/tmp/shots}; mkdir -p "$O"; cd "$(dirname "$0")/.."
xvfb-run -a -s "-screen 0 1280x720x24" timeout ${T:-100} godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 res://tests/shot.tscn -- "$1" "$O" 2>&1 | grep -E -A2 "SCRIPT ERROR|^ERROR|화면 점검" | grep -vE "leaked|resources still" | awk '!s[$0]++' | head -${L:-24}
