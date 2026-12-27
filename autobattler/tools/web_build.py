#!/usr/bin/env python3
"""웹 판 만들기: python3 tools/web_build.py → build/web (godot 내보내기 + wasm 압축)
wasm 은 38MB 라 gzip 으로 줄여 같은 이름으로 두고, 페이지가 받을 때 푼다."""
import gzip, pathlib, subprocess, sys
R = pathlib.Path(__file__).resolve().parent.parent; W = R / 'build/web'; W.mkdir(parents=True, exist_ok=True); (R / 'build/.gdignore').touch()
r = subprocess.run(['godot', '--headless', '--path', R, '--export-release', 'Web'], capture_output=True, text=True)
bad = [l for l in (r.stdout + r.stderr).splitlines() if 'SCRIPT ERROR' in l or 'Parse Error' in l]
if bad or not (W / 'index.wasm').exists(): sys.exit('\n'.join(bad) or r.stderr[-2000:])
f = W / 'index.wasm'; f.write_bytes(gzip.compress(f.read_bytes(), 9))
h = (W / 'index.html').read_text()
h = h.replace('<head>', '''<head>
<script>
// .pck 를 안 내주는 곳이 있어 pack.wasm 이름으로 싣고, 엔진 wasm 은 gzip 이면 푼다
const _fetch = window.fetch;
window.fetch = async (u, o) => {
	const n = String(u.url || u).split('?')[0];
	if (n.endsWith('index.pck')) return _fetch(n.replace('index.pck', 'pack.wasm'), o);
	const r = await _fetch(u, o);
	if (!n.endsWith('.wasm') || !r.ok) return r;
	const b = new Uint8Array(await r.arrayBuffer());
	const body = b[0] === 0x1f && b[1] === 0x8b ? new Response(b).body.pipeThrough(new DecompressionStream('gzip')) : b;
	return new Response(body, { headers: { 'content-type': 'application/wasm' } });
};
</script>''', 1).replace('<html lang="en">', '<html lang="ko">').replace('<title>외상 용병단', '<title>Blades on Credit')
(W / 'index.pck').rename(W / 'pack.wasm')
(W / 'index.html').write_text(h)
for p in W.glob('*.import'): p.unlink()
for p in sorted(W.iterdir()): print(p.name, round(p.stat().st_size / 1e6, 2), 'MB')
