#!/usr/bin/env python3
"""전투 맵 7곳: PixelLab 원본 5장(tools/maps_src) 을 전장 규격(640x460)에 맞추고, 늪·해변은 있는 그림으로 합성.
전장 좌표로 땅이 시작되는 줄은 그림 y=250 근처 (field.gd 에서 배경 y=-122). 실행: python3 tools/maps.py"""
import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw
HERE = Path(__file__).resolve().parent.parent
OUT = HERE / 'assets/bg'; W, H, TOP = 640, 460, 250
rng = np.random.default_rng(7)

def load(p): return np.array(Image.open(p).convert('RGB')).astype(int)
def save(a, n): Image.fromarray(a.clip(0, 255).astype('uint8')).save(OUT / f'field_{n}.png'); print(n)
def hx(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)])

def seam_paste(a, y, block, ov=22, band=None):
    """block 을 y 부터 붙이되 겹치는 ov 줄에서 가장 티 안 나는 경계선을 따라 잇는다. band(x) = 경계가 지나야 할 줄 범위"""
    w = a.shape[1]; e = ((a[y:y + ov] - block[:ov]) ** 2).sum(2).astype(float)
    if band is not None:
        r = np.arange(ov)[:, None]; e += 1e6 * ((r < band[0] - y) | (r > band[1] - y))
    c = e.copy()
    for x in range(1, w):
        p = np.pad(c[:, x - 1], 1, constant_values=1e15); c[:, x] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
    cut = np.zeros(w, int); cut[-1] = c[:, -1].argmin()
    for x in range(w - 2, -1, -1):
        lo = max(0, cut[x + 1] - 1); cut[x] = lo + c[lo:cut[x + 1] + 2, x].argmin()
    n = min(len(block), len(a) - y)
    for x in range(w): a[y + cut[x]:y + n, x] = block[cut[x]:n, x]

def quilt(src, boxes, h):
    """빈 땅 조각(boxes = x0,y0,x1,y1)을 이음새 없이 이어 W x h 를 채움"""
    out = np.zeros((h + 60, W, 3), int); y = 0
    while y < h:
        ph = min(b[3] - b[1] for b in boxes); row = np.zeros((ph, W + 260, 3), int); x = 0
        while x < W:
            x0, y0, x1, y1 = boxes[rng.integers(len(boxes))]; oy = rng.integers(0, y1 - y0 - ph + 1); b = src[y0 + oy:y0 + oy + ph, x0:x1]
            if rng.random() < .5: b = b[:, ::-1]
            if x == 0: b = b[:, rng.integers(0, b.shape[1] // 2):]; row[:, :b.shape[1]] = b; x = b.shape[1]; continue
            t = row.transpose(1, 0, 2); seam_paste(t, x - 14, b.transpose(1, 0, 2), 14); x += b.shape[1] - 14
        if y == 0: out[:ph] = row[:, :W]; y = ph
        else: seam_paste(out, y - 12, row[:, :W], 12); y += ph - 12
    return out[:h]

def fit(src, horizon, y, ov, boxes, band=None):
    """원본을 땅 줄에 맞춰 놓고, 원본 y~y+ov 사이에서 이어 붙여 그 아래(절벽·검은 줄)를 빈 땅으로 채움"""
    a = np.zeros((H, W, 3), int); d = TOP - horizon
    a[max(0, d):d + y + ov] = src[max(0, -d):y + ov]; a[:max(0, d)] = src[0]
    seam_paste(a, d + y, quilt(src, boxes, H - d - y), ov, None if band is None else band + d)
    return a

def no_moon(a, cx, cy, r):
    yy, xx = np.mgrid[:a.shape[0], :W]; m = ((xx - cx) ** 2 + (yy - cy) ** 2 < r * r)
    for y in range(a.shape[0]):
        row = a[y]; pale = row.sum(1) > 330; hit = m[y] & pale
        if hit.any():
            sky = row[(~m[y]) & (row[:, 2] > row[:, 1] + 20) & (row.sum(1) > 90) & ~pale]
            row[hit] = np.median(sky, 0) if len(sky) else hx('3a2358')

g = load(HERE / 'tools/maps_src/grave.png'); no_moon(g, 131, 73, 78)
save(fit(g, 176, 290, 24, [(330, 212, 590, 282), (90, 212, 230, 282)]), 'grave')
save(fit(load(HERE / 'tools/maps_src/cave.png'), 168, 262, 34, [(60, 182, 600, 262)]), 'cave')
v = load(HERE / 'tools/maps_src/vault.png'); a = np.zeros((H, W, 3), int); a[92:414] = v[:322]; a[414:] = v[276:322]; save(a, 'vault')
xs = np.arange(W); lo = np.where(xs < 228, 282, np.where((xs > 385) & (xs < 548), 295, 250)); hi = np.where(xs < 228, 306, np.where((xs > 385) & (xs < 548), 314, 260))
save(fit(load(HERE / 'tools/maps_src/witch.png'), 192, 248, 68, [(62, 283, 145, 313), (358, 294, 575, 316), (150, 290, 226, 313)], np.array([lo, hi])), 'witch')
cn = load(HERE / 'tools/maps_src/canyon.png'); sand_boxes = [(275, 196, 580, 300), (270, 222, 440, 300)]
tone = lambda a: a * np.array([.9, .86, .9]) * .82 + a.mean(2, keepdims=True) * .14   # 샛노란 모래를 가라앉혀 용병이 먼저 보이게
save(tone(fit(cn, 168, 262, 40, sand_boxes)), 'canyon')

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
def ramp(v, cols):
    """0~1 값 → 색 단계 (점무늬로 섞음)"""
    yy, xx = np.indices(v.shape); q = v * (len(cols) - 1) + BAYER[yy % 4, xx % 4] - 0.5
    return np.array([hx(c) for c in cols])[q.round().clip(0, len(cols) - 1).astype(int)]
def lum(a): return (a @ np.array([0.3, 0.55, 0.15])) / 255
def noise(w, h, s):
    n = rng.random((h // s + 2, w // (s * 2) + 2)); im = Image.fromarray((n * 255).astype('uint8')).resize((w + s * 2, h + s), Image.BICUBIC); return np.array(im)[:h, :w] / 255.0

# ── 늪: 묘지의 고목을 안개 속에 겹치고, 봄 들판의 땅을 물에 적신다
a = np.zeros((H, W, 3), int); yy, xx = np.mgrid[:H, :W]
a[:] = ramp(((yy - 60) / 190.0).clip(0, 1) * 0.85 + noise(W, H, 40) * 0.15, ['12211f', '1c3530', '2b4d3f', '45704f', '6d9a62', '9dbf78'])
trees = load(HERE / 'tools/maps_src/grave.png').sum(2) < 75; trees[172:] = False; trees[100:172, :] &= np.isin(np.arange(W) // 1, np.r_[0:75, 232:315, 590:640])
def forest(shift, base, col, flip):
    t = trees[:, ::-1] if flip else trees; t = np.roll(t, shift, 1); y = base - 172
    r = a[max(0, y):base]; r[t[max(0, -y):172]] = hx(col)
forest(150, 226, '3d6450', True); forest(-90, 234, '284a3f', False); forest(40, 244, '152b28', True)
sp = load(OUT / 'field_spring.png'); gl = lum(sp[TOP - 4:]); gl = (gl - gl.min()) / (gl.max() - gl.min())
a[TOP - 4:] = ramp((gl * 1.15).clip(0, 1), ['14261f', '1d3a2a', '2b5236', '3f6b3c', '5c8745', '88a95a', 'b9c98a'])
im = Image.fromarray(a.astype('uint8')); d = ImageDraw.Draw(im)
n = noise(W, H, 14)
for cx, cy, rx, ry in ((92, 262, 88, 13), (330, 256, 120, 11), (560, 268, 96, 16), (40, 350, 84, 22), (300, 432, 130, 20), (612, 372, 92, 28), (500, 425, 60, 12)):
    e = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 + (n - 0.5) * 0.9; px = np.array(im)
    px[(e < 1.16) & (e >= 1)] = hx('0f1f1c'); w = e < 1
    px[w] = ramp((0.28 + 0.55 * (1 - e.clip(0, 1)) * n + 0.12 * np.sin(yy * 1.7 + n * 9)).clip(0, 1), ['14343a', '1c4a4c', '2c6a60', '4b8f74', '8cc59a'])[w]
    im = Image.fromarray(px); d = ImageDraw.Draw(im)
    for _ in range(int(rx * ry / 260) + 1):   # 연잎과 꽃
        lx = cx + rng.uniform(-.6, .6) * rx; ly = cy + rng.uniform(-.5, .5) * ry; s = rng.integers(4, 7)
        d.ellipse((lx - s, ly - s * .45, lx + s, ly + s * .45), fill='#5f9a48', outline='#24452c'); d.line((lx, ly, lx + s, ly - 1), fill='#24452c')
        if rng.random() < .45: d.rectangle((lx - 2, ly - 3, lx, ly - 2), fill='#f7b8d4'); d.point((lx - 1, ly - 4), fill='#fff0f6')
    for _ in range(int(rx / 9)):              # 부들
        t = rng.uniform(np.pi, 2 * np.pi); bx = cx + np.cos(t) * rx * 1.02; by = cy + np.sin(t) * ry * 1.05; h = rng.integers(9, 18)
        d.line((bx, by, bx + 1, by - h), fill='#2f5a34'); d.line((bx - 2, by, bx - 3, by - h * .6), fill='#3f7540')
        if rng.random() < .6: d.rectangle((bx, by - h - 4, bx + 1, by - h), fill='#7a4a2a')
save(np.array(im).astype(int), 'swamp')

# ── 해변: 노을 하늘(성은 왼쪽 하늘을 뒤집어 덮음) + 바다 + 협곡의 모래
dk = load(OUT / 'field_dusk.png'); a = np.zeros((H, W, 3), int)
sky = dk[:236].copy(); sky[:, 330:] = sky[:, 20:330][:, ::-1]; hz = 196
a[:hz] = ramp((yy[:hz] / float(hz)) ** 1.3, ['3a5f86', '5c86a0', '93a9ab', 'e0b79c', 'ffcf9c', 'ffe2b8'])
cl = sky[:150]; warm = (cl[:, :, 0] > cl[:, :, 2] + 8) | (cl.sum(2) > 520); warm[125:, 305:355] = False; a[hz - 160:hz - 10][warm] = cl[warm]     # 구름만 옮김
for cx, wd, ht, col in ((150, 90, 13, '7d7f98'), (228, 60, 8, '8f8ba0'), (420, 130, 17, '6f7492'), (560, 70, 10, '8f8ba0')):   # 수평선의 섬
    top = hz - ht * (1 - ((xx - cx) / wd) ** 2) + np.round(2 * np.sin(xx / 5.0)); m = (yy >= top) & (yy < hz) & (abs(xx - cx) < wd); a[m] = hx(col)
v = (yy - hz) / float(TOP + 6 - hz); wv = np.sin(yy * 2.4 / (0.35 + v.clip(0.05, 1)) + n * 14) * .5 + .5
sea = ramp((0.62 - 0.45 * v + 0.35 * wv * n + 0.3 * np.exp(-((xx - 250) / 60.0) ** 2) * wv).clip(0, 1), ['1d3f6e', '27588c', '3579a6', '5aa3bd', '9fd0cc', 'ffe2b8'])
shore = TOP - 2 + (np.sin(xx / 37.0) * 5 + np.sin(xx / 13.0 + 1) * 2).astype(int); s = (yy >= hz) & (yy < shore); a[s] = sea[s]
c = quilt(cn, [(440, 196, 580, 262), (345, 250, 420, 300)], H - TOP + 14)
gl = lum(c); sand = ramp(((gl - .25) / .6).clip(0, 1), ['7a5a5c', 'a67f6c', 'cfa983', 'e6c897', 'f3deb0', 'fff0cc'])
s = yy >= shore; full = np.zeros_like(a); full[H - len(sand):] = sand; a[s] = full[s]
for k, col in ((0, 'fff6e6'), (1, 'fff6e6'), (2, 'cfe8e0'), (5, 'b98f78'), (6, 'c49b80'), (7, 'cfa983')): m = yy == shore + k; a[m] = hx(col)
m = (yy == shore - 7) & (n > .45); a[m] = hx('e8f6ee')
im = Image.fromarray(a.astype('uint8')); d = ImageDraw.Draw(im)
for _ in range(26):
    x = rng.integers(10, 630); y = rng.integers(TOP + 24, H - 8); k = rng.integers(0, 4)
    if k == 0: [d.line((x, y, x + np.cos(t) * 5, y + np.sin(t) * 3), fill='#e8704a', width=2) for t in np.arange(5) * 1.2566 - 1.57]; d.point((x, y), fill='#ffc29a')
    elif k == 1: d.pieslice((x - 4, y - 4, x + 4, y + 4), 180, 360, fill='#f7d9e2', outline='#a86a80'); d.line((x, y - 3, x, y), fill='#d79ab0')
    elif k == 2: d.ellipse((x - 6, y - 3, x + 6, y + 3), fill='#8f7f8c', outline='#4a3c4c'); d.line((x - 3, y - 2, x + 2, y - 2), fill='#b9a9b2')
    else: d.line((x - 7, y, x + 5, y - 2), fill='#8a6a50', width=2); d.line((x - 5, y - 1, x + 2, y - 2), fill='#c09a72')
def palm(x, y, h, lean):
    for i in range(h): cx = x + lean * (i / h) ** 2; d.line((cx - 2, y - i, cx + 2, y - i), fill='#5d3f34' if i % 5 else '#3a2628'); d.point((cx - 1, y - i), fill='#8d6348')
    tx, ty = x + lean, y - h
    for t in (-2.9, -2.3, -1.2, -.5, .1, 2.9, 3.4):
        for i in range(26): px = tx + np.cos(t) * i; py = ty + np.sin(t) * i * .7 + (i / 9.0) ** 2; l = 5 - abs(i - 9) * .28; d.line((px, py - 1, px, py + max(1, l)), fill='#24493f' if i % 3 else '#356a4a')
    for q in (-3, 1, 4): d.ellipse((tx + q - 2, ty, tx + q + 2, ty + 4), fill='#6b4030', outline='#2e1c20')
palm(150, 256, 78, 20); palm(178, 262, 56, -16); palm(470, 254, 70, -24); palm(596, 268, 92, -30)
save(np.array(im).astype(int), 'beach')
