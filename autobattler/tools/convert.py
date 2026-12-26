#!/usr/bin/env python3
"""RTD 리소스 → 오토배틀러(고도) 리소스. 실행: python3 tools/convert.py  (autobattler/ 에서, 먼저 fx_export.mjs)
- 캐릭터 104명 시트·무기·손 + data/chars.json (프레임·무기 위치)
- 스킬 이펙트(전용·공용) + data/fx.json
- 배경: 키 아트·술집을 640x360 도트로, 전장은 땅을 아래로 늘리고 계절·시간대로 색을 바꾼 7장
- 유물·아이템·시너지 아이콘, 음악, 글꼴은 그대로 복사
"""
import json, subprocess, shutil, sys, os, colorsys
from pathlib import Path
from PIL import Image
import numpy as np

HERE = Path(__file__).resolve().parent.parent
RTD = HERE.parent
PUB = RTD / 'public/assets'
A = HERE / 'assets'
D = HERE / 'data'

def js(expr):
    return json.loads(subprocess.check_output(['node', '-e', expr], cwd=RTD))

def save(im, p):
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, optimize=True)

# ── 캐릭터 ──
def chars():
    m = json.load(open(PUB / 'custom/manifest.json'))['sprites']
    out = {}
    (A / 'chars').mkdir(parents=True, exist_ok=True)
    for k, e in m.items():
        if not k.startswith('char_'): continue
        cid = k[5:]
        rig = e.get('rig')
        if not rig: print('무기 없음', cid); continue
        for f in (e['file'], m[rig['weapon']]['file'], m[rig['hand']]['file']):
            shutil.copy(PUB / 'custom' / f, A / 'chars' / Path(f).name)
        an = e['animations']
        def pack(a): return {'f': a['frames'], 'ms': a['ms'], **({'hit': a['hit']} if 'hit' in a else {})}
        out[cid] = {'fw': e['frameWidth'], 'fh': e['frameHeight'], 'px': e['pivotX'], 'py': e['pivotY'], 'still': e['still'],
                    'idle': pack(an['idle']), 'atk': pack(an['attack']),
                    'wpn': Path(m[rig['weapon']]['file']).name, 'hand': Path(m[rig['hand']]['file']).name, 'wp': rig['pivot'], 'rig': rig['frames']}
    json.dump(out, open(D / 'chars.json', 'w'), separators=(',', ':'))
    print('chars', len(out))

# ── RTD 이펙트 ──
def fx():
    sig = js("import('./src/data/fxSig.js').then(r=>console.log(JSON.stringify(r.FX_SIG)))")
    sets = js("import('./src/data/fxSets.js').then(r=>console.log(JSON.stringify(r.FX_SETS)))")
    out = {}
    (A / 'fx').mkdir(parents=True, exist_ok=True)
    for src, tbl in (('sig', sig), ('sets', sets)):
        for k, e in tbl.items():
            f = PUB / 'fx' / src / f'{k}.png'
            if not f.exists(): continue
            shutil.copy(f, A / 'fx' / f'{k}.png')
            im = Image.open(f)
            out[k] = {'w': e['w'], 'h': e['h'], 'n': e['n'], 'cols': im.width // e['w'], 'ms': e['ms'], 'ax': e['ax'], 'ay': e['ay'], 'kind': e.get('kind', '')}
            b = PUB / 'fx' / src / f'{k}_back.png'
            if e.get('back') and b.exists():
                shutil.copy(b, A / 'fx' / f'{k}_back.png'); out[k]['back'] = 1
    for c in ('red', 'blue', 'green', 'gold'): shutil.copy(PUB / f'fx/arrow_{c}.png', A / 'fx')
    json.dump(out, open(D / 'fx.json', 'w'), separators=(',', ':'))
    print('fx', len(out))

def icons():
    for d in ('relics', 'items'):
        (A / d).mkdir(parents=True, exist_ok=True)
        for f in (PUB / 'custom' / d).glob('*.png'): shutil.copy(f, A / d)

# ── 배경 ──
def dots(im, n=96):
    return im.convert('RGB').resize((640, 360), Image.BOX).quantize(n, method=Image.Quantize.MEDIANCUT, dither=0).convert('RGB')

def hsv(a):
    a = a / 255.0; mx = a.max(-1); mn = a.min(-1); d = mx - mn + 1e-9
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return np.stack([h, (mx - mn) / (mx + 1e-9), mx], -1)

def rgb(h):
    i = np.floor(h[..., 0] * 6).astype(int) % 6; f = h[..., 0] * 6 - np.floor(h[..., 0] * 6)
    v = h[..., 2]; s = h[..., 1]; p = v * (1 - s); q = v * (1 - f * s); t = v * (1 - (1 - f) * s)
    c = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]
    out = np.zeros_like(h)
    for k in range(6):
        m = i == k
        for ch in range(3): out[..., ch][m] = c[k][ch][m]
    return out

GROUND = 268  # 들판(가까운 풀)이 시작되는 줄
FIELD_H = 460  # 전장 그림 높이 — 아래로 땅을 늘림

def field_base():
    im = np.array(dots(Image.open(PUB / 'lobby/lobby_key.webp'))).astype(float)
    ext = np.zeros((FIELD_H, 640, 3)); ext[:360] = im
    ref = im[318:350].mean((0, 1))
    rnd = np.random.RandomState(3)
    # 아래 풀밭: 가까운 풀(300~352)을 좌우로 밀어 이어 붙이고, 밝기를 맞춘 뒤 이음새는 점묘로 섞는다
    y, k = 340, 1
    while y < FIELD_H:
        src = np.roll(im[298:352], 190 * k, axis=1)[:, ::(-1 if k % 2 else 1)]
        src = src * (ref / src.mean(1, keepdims=True).mean(0))
        for i in range(min(54, FIELD_H - y)):
            t = min(1, (i + 1) / 16)  # 위 16줄은 섞임
            m = rnd.rand(640) < t if ext[y + i].any() else np.ones(640, bool)
            ext[y + i][m] = src[i][m]
        y += 38; k += 1
    # 싸우는 자리는 대비를 눌러 캐릭터가 돋보이게
    for y in range(GROUND - 20, FIELD_H):
        t = min(1, (y - GROUND + 20) / 40) * 0.42
        ext[y] = ext[y] * (1 - t) + ext[y].mean(0) * t
    return np.clip(ext, 0, 255).astype(np.uint8)

def grade(ext, name):
    a = ext.astype(float); h = hsv(a); H, S, V = h[..., 0].copy(), h[..., 1].copy(), h[..., 2].copy()
    low = (np.arange(a.shape[0]) > 238)[:, None]
    green = (H > 0.16) & (H < np.where(low, 0.62, 0.47)) & (S > np.where(low, 0.12, 0.25)); blue = (H > 0.5) & (H < 0.7) & (S > 0.2)
    yy = np.linspace(0, 1, a.shape[0])[:, None]
    if name == 'spring': return ext
    if name == 'autumn':
        H[green] = 0.055 + (H[green] - 0.16) * 0.28; S[green] = np.clip(S[green] * 0.95, 0, 1); V[green] = V[green] * 0.94
        S[blue] *= 0.72; V[blue] = np.clip(V[blue] * 1.02, 0, 1)
    elif name == 'snow':
        H[green] = 0.58; S[green] = np.clip(0.42 - V[green] * 0.36, 0.05, 0.4); V[green] = np.clip(0.48 + V[green] * 0.55, 0, 1)
        S[blue] *= 0.45
    r = rgb(np.stack([H, S, V], -1)) * 255
    if name == 'dusk':   # 노을
        sky = np.array([255, 168, 96.]); m = np.array([1.08, 0.72, 0.62])
        r = r * m; r = r * (1 - 0.20 * (1 - yy[..., None])) + sky * 0.20 * (1 - yy[..., None])
    elif name == 'night':
        lum = r.mean(-1, keepdims=True); r = r * 0.45 + lum * 0.1; r = r * np.array([0.52, 0.66, 1.12])
    elif name == 'blood':
        lum = r.mean(-1, keepdims=True); r = r * 0.3 + lum * 0.35; r = r * np.array([1.12, 0.46, 0.55])
    elif name == 'dawn':
        r = r * np.array([0.98, 0.86, 1.02]) * 0.92 + np.array([255, 190, 220.]) * 0.08
    elif name == 'snow':
        r = r * np.array([0.97, 0.99, 1.0])
    return np.clip(r, 0, 255).astype(np.uint8)

def backgrounds():
    ext = field_base()
    for n in ('spring', 'dusk', 'autumn', 'night', 'snow', 'dawn', 'blood'):
        g = Image.fromarray(grade(ext, n)).quantize(96, method=Image.Quantize.MEDIANCUT, dither=0).convert('RGB')
        if n in ('night', 'blood'):  # 별
            px = g.load(); rnd = np.random.RandomState(7)
            for _ in range(90):
                x, y = rnd.randint(640), rnd.randint(120); c = px[x, y]
                if sum(c) < 260 and c[2] >= c[1]: v = rnd.randint(150, 255); px[x, y] = (v, v, min(255, v + 20))
        save(g, A / f'bg/field_{n}.png')
    save(dots(Image.open(PUB / 'tavern/tavern_bg.webp'), 128), A / 'bg/tavern.png')
    save(dots(Image.open(PUB / 'lobby/lobby_key.webp'), 128), A / 'bg/title.png')
    print('bg ok')

def misc():
    (A / 'audio').mkdir(parents=True, exist_ok=True)
    for f in (PUB / 'audio').glob('*.mp3'): shutil.copy(f, A / 'audio')

def squeeze():
    """pfx 시트: 아주 약한 빛을 잘라 내고 다시 압축"""
    for f in (A / 'pfx').glob('*.png'):
        a = np.array(Image.open(f).convert('RGBA')); c = a[..., :3]; al = a[..., 3]
        weak = (al == 0) & (c.max(-1) < 10); c[weak] = 0
        lit = al < 255; c[lit] = (c[lit] // 6) * 6
        Image.fromarray(a, 'RGBA').save(f, optimize=True)

for fn in [f for f in (chars, fx, icons, backgrounds, misc, squeeze) if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]: fn()
