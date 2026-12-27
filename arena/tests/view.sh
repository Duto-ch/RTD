#!/bin/bash
# 가상 화면으로 검사·촬영: tests/view.sh <이름> [인자...]
cd "$(dirname "$0")/.."
FILTER='^Godot Engine|^$|backtrace \(most|^OpenGL|leaked|at: cleanup|resources still|resource.cpp|V-Sync|use_vsync|_free_rids|never freed|~ShaderGLES3|~Utilities'
timeout ${T:-50} xvfb-run -a -s "-screen 0 1920x1080x24" godot --resolution ${R:-1920x1080} --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tests/run.tscn -- "$@" 2>&1 | grep -vE "$FILTER" | awk '!s[$0]++' | head -${N:-40}
