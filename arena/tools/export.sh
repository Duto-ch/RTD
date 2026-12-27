#!/bin/bash
# 내보내기: tools/export.sh -> build/win/sandcrown.exe, build/web/ (비공개 웹 링크용 — wasm 을 gzip 으로 줄이고 페이지에서 푼다)
cd "$(dirname "$0")/.."; rm -rf build/win build/web; mkdir -p build/win build/web; touch build/.gdignore   # 없으면 build 안의 작업용 그림이 게임에 섞여 들어감
godot --headless --path . --export-release Windows build/win/sandcrown.exe 2>&1 | grep -iE "^ERROR"
godot --headless --path . --export-release Web build/web/index.html 2>&1 | grep -iE "^ERROR"
cd build/web; gzip -9 -c index.wasm > wasm.bin; rm index.wasm
python3 - <<'P'
s = open("index.html").read(); i = s.index('<script src="index.js">')
s = s[:i]+'''<script>
const _f = window.fetch;
window.fetch = async (u, o) => String(u.url || u).split('?')[0].endsWith('index.wasm') ? new Response((await _f('wasm.bin')).body.pipeThrough(new DecompressionStream('gzip')), {headers: {'Content-Type': 'application/wasm'}}) : _f(u, o);
</script>
'''+s[i:]
open("index.html", "w").write(s)
P
ls -la . ../win | awk '{print $5, $9}'
