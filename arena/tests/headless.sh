#!/bin/bash
# 화면 없이: tests/headless.sh <이름> [인자...]
# 고도는 스크립트 오류 뒤에도 계속 떠 있으므로, 오류가 보이면 2초 뒤 이 스크립트가 띄운 것만 끝낸다
cd "$(dirname "$0")/.."; L=$(mktemp)
timeout ${T:-50} godot --headless --path . res://tests/run.tscn -- "$@" >"$L" 2>&1 & P=$!
while kill -0 $P 2>/dev/null; do sleep 0.3; if grep -q "SCRIPT ERROR" "$L"; then sleep 2; kill $P 2>/dev/null; break; fi; done
wait $P 2>/dev/null
grep -vE '^Godot Engine|^$|backtrace \(most|leaked|at: cleanup|resources still|resource.cpp' "$L" | awk '!s[$0]++' | head -${N:-40}; rm -f "$L"
