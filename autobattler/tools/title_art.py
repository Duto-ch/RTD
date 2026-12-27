#!/usr/bin/env python3
"""제목 화면 그림과 영어 로고: python3 tools/title_art.py
성 언덕은 tools/maps_src/castle.png(RTD 로비 그림)에서 오려 밤 색으로 바꾸고, 나머지(하늘·금화 달·구름·글자)는 여기서 그린다.
→ assets/bg/title{,_moon,_cloud,_hill}.png · assets/ui/{logo,tag}.png · assets/icon.png"""
import pathlib
from collections import deque
import numpy as np
from PIL import Image, ImageDraw

HERE = pathlib.Path(__file__).resolve().parent.parent
BG, UIP = HERE / 'assets/bg', HERE / 'assets/ui'
W, H, SS = 640, 360, 8
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
ramp = lambda *c: np.array([hx(x) for x in c])
STEEL = ramp('343a68', '5a679c', '8e9fcb', 'c8d4ee', 'ffffff')
GOLD = ramp('7a3318', 'b8601c', 'ee9f2c', 'ffd85c', 'fffbd2')
INK = hx('170a24')

def poly(w, h, outs, holes=()):
    """8배로 칠하고 줄여 만든 또렷한 1비트 마스크"""
    im = Image.new('L', (w * SS, h * SS)); d = ImageDraw.Draw(im)
    for ps, v in [(p, 255) for p in outs] + [(p, 0) for p in holes]: d.polygon([(x * SS, y * SS) for x, y in ps], fill=v)
    return np.array(im.resize((w, h), Image.Resampling.BOX)) > 127

def shift(m, x, y):
    o = np.zeros_like(m); h, w = m.shape
    o[max(0, y):h + min(0, y), max(0, x):w + min(0, x)] = m[max(0, -y):h - max(0, y), max(0, -x):w - max(0, x)]; return o

def grow(m, r):
    o = m.copy()
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r + 1: o |= shift(m, x, y)
    return o

def dithered(v, cols):
    """0~1 값을 색 단계로 (단계 사이는 바둑판 섞기)"""
    n = len(cols) - 1; b = np.tile(BAYER, (v.shape[0] // 4 + 1, v.shape[1] // 4 + 1))[:v.shape[0], :v.shape[1]]
    return cols[np.clip(np.round(v * n + b * 0.9), 0, n).astype(int)]

def save(a, p): Image.fromarray(np.asarray(a).astype('uint8')).save(p); print(p.relative_to(HERE), a.shape[1], a.shape[0])

# ── 글자: 칼로 깎은 획. 높이 100 기준 다각형 (바깥, 구멍들, 폭)
G = {
    'B': ([(0, 0), (60, 0), (78, 14), (78, 37), (66, 49), (84, 62), (84, 86), (66, 100), (0, 100), (9, 90), (9, 10)], [[(34, 20), (50, 20), (54, 24), (54, 36), (50, 40), (34, 40)], [(34, 60), (54, 60), (59, 65), (59, 75), (54, 80), (34, 80)]], 84),
    'L': ([(0, 0), (43, 0), (34, 10), (34, 79), (50, 79), (64, 62), (70, 62), (70, 100), (0, 100), (9, 90), (9, 10)], [], 70),
    'A': ([(32, 0), (58, 0), (84, 90), (92, 100), (52, 100), (59, 90), (56, 77), (34, 77), (31, 90), (38, 100), (0, 100), (8, 90)], [[(45, 28), (52, 59), (38, 59)]], 92),
    'D': ([(0, 0), (58, 0), (84, 24), (84, 76), (58, 100), (0, 100), (9, 90), (9, 10)], [[(34, 21), (49, 21), (59, 32), (59, 68), (49, 79), (34, 79)]], 84),
    'E': ([(0, 0), (69, 0), (69, 35), (63, 35), (50, 20), (34, 20), (34, 40), (45, 40), (55, 31), (55, 68), (45, 59), (34, 59), (34, 80), (50, 80), (64, 64), (70, 64), (70, 100), (0, 100), (9, 90), (9, 10)], [], 70),
    'S': ([(18, 0), (56, 0), (65, 7), (72, 0), (72, 36), (66, 36), (52, 20), (32, 20), (26, 25), (26, 32), (60, 45), (74, 59), (74, 83), (57, 100), (18, 100), (9, 93), (2, 100), (2, 62), (8, 62), (24, 80), (45, 80), (50, 75), (50, 68), (15, 54), (2, 41), (2, 16)], [], 74),
    'C': ([(26, 0), (58, 0), (67, 7), (74, 0), (74, 38), (68, 38), (54, 21), (37, 21), (26, 32), (26, 68), (37, 79), (54, 79), (70, 60), (76, 63), (76, 84), (59, 100), (26, 100), (0, 76), (0, 24)], [], 76),
    'R': ([(0, 0), (60, 0), (80, 16), (80, 42), (65, 56), (80, 88), (92, 100), (60, 100), (40, 61), (34, 61), (34, 90), (43, 100), (0, 100), (9, 90), (9, 10)], [[(34, 20), (50, 20), (55, 25), (55, 36), (50, 41), (34, 41)]], 88),
    'T': ([(0, 0), (80, 0), (80, 36), (74, 36), (62, 20), (53, 20), (53, 90), (62, 100), (18, 100), (27, 90), (27, 20), (18, 20), (6, 36), (0, 36)], [], 80),
    'N': ([(0, 0), (34, 0), (60, 50), (60, 10), (52, 0), (92, 0), (84, 10), (84, 100), (62, 100), (33, 44), (33, 90), (42, 100), (0, 100), (9, 90), (9, 10)], [], 92),
}

def word(txt, h, x0, y0, W_, H_, gap=7):
    k = h / 100; outs, holes, x = [], [], x0
    for ch in txt:
        if ch == 'I': x += 32 * k + gap * k; continue  # I 자리는 칼
        o, hs, w = G[ch]; f = lambda ps: [(x + px * k, y0 + py * k) for px, py in ps]
        outs.append(f(o)); holes += [f(q) for q in hs]; x += (w + gap) * k
    return poly(W_, H_, outs, holes), outs + holes

def chisel(m, polys, cols, mid):
    """가장 가까운 다각형 변의 방향으로 빛을 정한다 → 가운데가 솟은 칼날 같은 면"""
    h, w = m.shape; yy, xx = np.mgrid[:h, :w] + .5; best = np.full((h, w), 1e9); lit = np.zeros((h, w))
    for ps in polys:
        for (ax, ay), (bx, by) in zip(ps, ps[1:] + ps[:1]):
            ex, ey = bx - ax, by - ay; L = ex * ex + ey * ey
            if not L: continue
            t = np.clip(((xx - ax) * ex + (yy - ay) * ey) / L, 0, 1); dx, dy = ax + t * ex - xx, ay + t * ey - yy; q = np.hypot(dx, dy) + 1e-6
            s = q < best; best[s] = q[s]; lit[s] = (-(dx * .55 + dy * .85) / q)[s]
    t = 2 + np.round(lit * 1.6) - (yy > mid) * (np.abs(lit) < .5)
    t = np.where((best < 1.1) & (lit > .2), 4, t); t = np.where((best < 1.1) & (lit < -.2), 0, t)
    return cols[np.clip(t, 0, 4).astype(int)]

def put(img, m, rgb):
    img[..., :3][m] = rgb[m] if np.ndim(rgb) == 3 else rgb; img[..., 3][m] = 255

def logo():
    w, h = 316, 134; img = np.zeros((h, w, 4), int)
    up, upp = word('BLADES', 54, 8, 6, w, h); low, lowp = word('CREDIT', 54, 63, 66, w, h)
    # I = 아래로 꽂힌 칼
    k = .54; ix = 63 + (76 + 88 + 70 + 84 + 7 * 4) * k + 15 * k
    bp = [[(ix - 5.5, 76), (ix + 5.5, 76), (ix + 5.5, 118), (ix, 130), (ix - 5.5, 118)]]; blade = poly(w, h, bp)
    gp = [[(ix - 11, 71), (ix + 11, 71), (ix + 9, 77), (ix - 9, 77)], [(ix - 2, 62), (ix + 2, 62), (ix + 2, 72), (ix - 2, 72)], [(ix - 4, 58), (ix + 4, 58), (ix + 4, 63), (ix - 4, 63)]]; guard = poly(w, h, gp)
    # ON: 붉은 띠에 작은 글자
    rib = poly(w, h, [[(2, 84), (56, 80), (61, 91), (56, 103), (2, 107), (9, 95)]])
    on, _ = word('N', 17, 33, 85, w, h)
    allm = up | low | blade | guard | rib; out = grow(allm, 2); deep = np.zeros_like(out)
    for i in range(1, 5): deep |= shift(out, 0, i)
    put(img, deep, hx('0b0414')); put(img, out, INK)
    put(img, rib, hx('b8303c')); put(img, rib & ~shift(rib, 0, 2), hx('e8605a')); put(img, rib & ~shift(rib, 0, -2), hx('781c30'))
    put(img, grow(on, 1) & rib, hx('5a1226')); put(img, on, hx('fff0c8'))
    put(img, up, chisel(up, upp, STEEL, 33)); put(img, low, chisel(low, lowp, GOLD, 93))
    put(img, blade, chisel(blade, bp, STEEL, 100)); put(img, guard, chisel(guard, gp, GOLD, 70))
    # O = 금화
    yy, xx = np.mgrid[:h, :w]; r = np.hypot(xx - 21.5, yy - 93.5)
    put(img, r < 10.5, hx('4a1420')); put(img, r < 9.2, GOLD[2]); put(img, (r < 9.2) & (r > 7) & (xx + yy < 113), GOLD[4]); put(img, (r < 9.2) & (r > 7) & (xx + yy > 118), GOLD[1])
    put(img, (abs(xx - 21.5) < 1.6) & (abs(yy - 93.5) < 4.6), GOLD[0])
    # 칼날 위로 스치는 반짝임
    for x, y, s in ((72, 9, 4), (ix + 0, 82, 3), (283, 70, 3)):
        x = int(x)
        for i in range(-s, s + 1): put(img, (yy == y) & (xx == x + i) | (xx == x) & (yy == y + i), hx('ffffff'))
    save(img, UIP / 'logo.png'); return ix

def castle():
    """성 언덕을 오려 밤 색으로. 빛은 뒤의 금화 달에서 온다"""
    a = np.array(Image.open(HERE / 'tools/maps_src/castle.png').convert('RGB')).astype(int)
    lum = (a * [.3, .59, .11]).sum(2); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    sky = (lum > 98) & (b >= g) & (b > 150); sky[232:] = False
    er = sky & shift(sky, 1, 0) & shift(sky, -1, 0) & shift(sky, 0, 1) & shift(sky, 0, -1); er[0] = True  # 가는 틈은 막아 성 안으로 새지 않게
    seen = np.zeros((H, W), bool); q = deque((0, x) for x in range(W)); seen[0] = True
    while q:
        y, x = q.popleft()
        for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= v < H and 0 <= u < W and not seen[v, u] and er[v, u]: seen[v, u] = True; q.append((v, u))
    keep = ~(grow(seen, 1) & sky); lab = np.zeros((H, W), bool); q = deque([(300, 320)]); lab[300, 320] = True  # 땅과 이어진 것만
    while q:
        y, x = q.popleft()
        for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= v < H and 0 <= u < W and keep[v, u] and not lab[v, u]: lab[v, u] = True; q.append((v, u))
    lab |= poly(W, H, [[(539, 163), (545, 163), (545, 173), (539, 173)], [(480, 141), (482, 133), (488, 133), (490, 141)], [(577, 184), (581, 174), (586, 184), (585, 197), (578, 197)]])  # 옅은 색이라 잘려 나간 탑
    lab[:, :345] &= np.arange(H)[:, None] > 226  # 왼쪽 산은 새로 그린다
    grass = (g > b + 8) & (g >= r); stone = ~grass & (np.abs(r - g) < 40)
    v = np.clip(lum / 255, 0, 1); yy, xx = np.mgrid[:H, :W]
    o = dithered(v, ramp('150a2c', '1f1140', '2c1a55', '402a6c', '5b3d80', '80558c'))
    near = np.clip((yy - 236) / 124, 0, 1)
    o = np.where(grass[..., None] | (yy > 236)[..., None], dithered(np.clip(v * .8 - near * .22 + .05, 0, 1), ramp('0f0b26', '16163a', '1c2850', '28425f', '45656a', '8a8f66')), o)
    # 창문 불빛: 밝은 벽 사이의 어두운 점
    wall = (lum > 170) & stone & (yy > 100) & (yy < 226)
    win = (lum < 150) & (yy > 104) & (yy < 226) & (shift(wall, 1, 0) | shift(wall, 2, 0)) & (shift(wall, -1, 0) | shift(wall, -2, 0)) & (xx > 345)
    run = win & shift(win, 0, 1) & shift(win, 0, 2) & shift(win, 0, 3)  # 긴 세로줄은 창문이 아니라 기둥
    for i in range(4): win &= ~shift(run, 0, -i)
    o[win] = hx('ffd060'); o[win & ~shift(win, 0, 1)] = hx('fff0a8')
    rim = lab & ~shift(lab, 1, 1) & (yy < 232) & (xx > 345); o[rim] = hx('ffb04a')
    for x, y in ((498, 104), (475, 134), (511, 129), (523, 135), (458, 142), (541, 152), (562, 164), (581, 175)):  # 깃발
        o[y - 7:y, x] = hx('ffb04a'); lab[y - 7:y, x] = True; f = (slice(y - 7, y - 4), slice(x + 1, x + 5)); o[f] = hx('c8404c'); lab[f] = True; lab[y - 5, x + 4] = False
    out = np.dstack([o, lab * 255]); s = 54  # 달이 보이게 오른쪽으로
    out = np.concatenate([out[:, s:0:-1], out[:, :W - s]], 1); save(out, BG / 'title_hill.png')

MX, MY = 442, 116  # 금화 달 한가운데 (title.gd 와 같은 값)

def sky():
    yy, xx = np.mgrid[:H, :W]; d = np.hypot(xx - MX, (yy - MY) * 1.05)
    v = np.clip((yy / 236) ** 1.5 * .66 + np.clip(1 - d / 330, 0, 1) ** 2 * .42, 0, 1)
    o = dithered(v, ramp('0d0826', '150c38', '20124c', '321a5e', '4c226c', '6e2c72', '963c70', 'c05666', 'e07c58', 'f6a85c')); rnd = np.random.RandomState(4)
    for _ in range(150):
        x, y = rnd.randint(W), int(rnd.randint(170) * rnd.rand())
        if d[y, x] > 118: o[y, x] = [(255, 240, 210), (190, 170, 230), (140, 110, 190)][rnd.randint(3)]
    def ridge(seed, y0, amp, cols):  # 산: 봉우리마다 달 쪽 비탈이 밝다
        r = np.random.RandomState(seed); xs = np.arange(-20, W + 60, 38); xs = xs + r.randint(-9, 9, len(xs)); ys = y0 - r.randint(0, amp, len(xs))
        ys[1::2] += amp // 2; top = np.interp(np.arange(W), xs, ys) + np.interp(np.arange(W), np.arange(0, W + 5, 5), r.randint(-2, 3, 129))
        for x in range(W):
            t = int(top[x]); up = top[min(W - 1, x + 6)] > top[max(0, x - 6)]; side = up if x < MX else not up
            for y in range(max(0, t), 250): k = 2 if side and (y - t) < 18 + (x * 7) % 9 else 1; o[y, x] = cols[k if y - t < 34 else 0]
            o[t, x] = cols[3]
    ridge(3, 214, 46, ramp('43215f', '4c2766', '6b3570', 'b05a72')); ridge(9, 232, 30, ramp('24154a', '2a1950', '3c225c', '6e3a6c'))
    save(o, BG / 'title.png')

def moon():
    n = 212; c = n / 2 - .5; yy, xx = np.mgrid[:n, :n]; r = np.hypot(xx - c, yy - c); img = np.zeros((n, n, 4), int)
    lit = np.clip(.62 - ((xx - c) * .5 + (yy - c) * .8) / 260 - .0, 0, 1); C = ramp('8a3f1a', 'b9601e', 'dc8a28', 'f4b13e', 'ffd062', 'ffe68e', 'fff6c4')
    put(img, r < 104, dithered(lit - .1, C)); put(img, (r < 101) & (r > 90), dithered(lit + .14, C))
    ang = np.arctan2(yy - c, xx - c); put(img, (r < 98) & (r > 93.5) & (np.sin(ang * 60) > .1), dithered(lit - .2, C))
    put(img, (r <= 90.5) & (r > 88) & (xx + yy < 2 * c), C[1]); put(img, (r <= 90.5) & (r > 88) & (xx + yy >= 2 * c), C[5])
    # 동전에 새긴 대금업자 얼굴 (중절모·귀·찢어진 눈·씩 웃는 입)
    P = lambda *ps: poly(n, n, [[(x + 106, y + 106) for x, y in q] for q in ps])
    head = P([(-34, -22), (34, -22), (40, 2), (30, 26), (12, 42), (-12, 42), (-30, 26), (-40, 2)], [(-34, -14), (-74, -30), (-62, -2), (-38, 10)], [(34, -14), (74, -30), (62, -2), (38, 10)])
    hat = P([(-52, -30), (52, -30), (48, -22), (-48, -22)], [(-32, -68), (32, -68), (29, -31), (-29, -31)]); band = P([(-30, -42), (30, -42), (29, -34), (-29, -34)])
    eyes = P([(-27, -8), (-7, 1), (-9, 8), (-23, 6)], [(27, -8), (7, 1), (9, 8), (23, 6)]); mouth = P([(-24, 18), (24, 18), (15, 30), (0, 34), (-15, 30)])
    teeth = P(*[[(x, 18), (x + 7, 18), (x + 3.5, 24)] for x in (-20, -10, 3, 13)]); nose = P([(-4, 6), (4, 6), (7, 15), (-7, 15)])
    def emboss(m, dv):
        put(img, m, dithered(lit + dv, C)); put(img, m & ~shift(m, 1, 1), C[6]); put(img, ~m & shift(m, 1, 1) & (r < 88), C[1])
    emboss(head, .1); emboss(hat, .02); put(img, band, dithered(lit - .26, C)); emboss(nose, .16)
    for m in (eyes, mouth): put(img, m, C[0]); put(img, m & ~shift(m, 1, 1), hx('5a2412'))
    put(img, teeth, C[6])
    save(img, BG / 'title_moon.png')

def clouds():
    """가로로 이어지는 구름 띠 (달 앞을 흐른다)"""
    rnd = np.random.RandomState(12); m = np.zeros((60, W), bool); yy, xx = np.mgrid[:60, :W]
    for cx, cy, s in ((70, 40, 1.0), (250, 26, .7), (430, 44, 1.2), (575, 22, .6)):
        for _ in range(9):
            x = cx + rnd.randint(-46, 47) * s; rx, ry = rnd.randint(12, 26) * s, rnd.randint(4, 10) * s; dx = np.minimum(abs(xx - x), W - abs(xx - x))
            m |= ((dx / rx) ** 2 + ((yy - cy) / ry) ** 2 < 1) & (yy <= cy + 2)
        m |= (np.minimum(abs(xx - cx), W - abs(xx - cx)) < 62 * s) & (abs(yy - cy - 1) < 1.6)
    img = np.zeros((60, W, 4), int); put(img, m, hx('5a2c72')); put(img, m & ~shift(m, 0, 4), hx('8a4478')); put(img, m & ~shift(m, 0, 2), hx('d07a70')); put(img, m & ~shift(m, 0, 1), hx('ffc27a'))
    save(img, BG / 'title_cloud.png')

def tag():
    """칼에 매달린 외상 꼬리표"""
    from PIL import ImageFont
    im = Image.new('RGBA', (40, 34)); d = ImageDraw.Draw(im)
    d.line([(20, 0), (20, 9)], fill=hx('e8d8b0') + (255,)); d.polygon([(11, 7), (29, 7), (37, 15), (37, 32), (3, 32), (3, 15)], fill=hx('f4e2b4') + (255,), outline=INK + (255,)); d.line([(5, 30), (35, 30)], fill=hx('c8a468') + (255,))
    d.rectangle([19, 9, 21, 11], fill=INK + (255,)); d.fontmode = '1'
    d.text((20, 22), '외상', hx('b8303c') + (255,), font=ImageFont.truetype(str(HERE / 'assets/fonts/Galmuri11-Bold.ttf'), 12), anchor='mm'); im.save(UIP / 'tag.png')

def campfire():
    """모닥불 8장 (장작·돌은 그대로, 불꽃만 흔들림)"""
    w, h, n = 32, 34, 8; out = np.zeros((h, w * n, 4), int); yy, xx = np.mgrid[:h, :w]; F = ramp('d8401c', 'f77a1e', 'ffb83a', 'ffe98a', 'fffbe0')
    for i in range(n):
        im = np.zeros((h, w, 4), int); p = i / n * 2 * np.pi
        for bx, by, bh, bw, q in ((16, 28, 23 + 2 * np.sin(p), 7.5, 0), (11, 28, 13 + 2 * np.sin(p + 2), 4.5, 2), (21, 28, 15 + 2 * np.sin(p + 4), 4.5, 4)):
            u = (by - yy) / bh; wid = bw * np.sqrt(np.clip(1 - u, 0, 1)) * np.clip(.55 + u * 2.2, 0, 1); v = 1 - abs(xx - bx - np.sin(p + u * 5 + q) * 2.4 * np.clip(u, 0, 1)) / np.maximum(wid, .01)
            m = (u > 0) & (u < 1) & (v > 0); put(im, m & ((v * 1.3 + .7 - u * 1.5) * 2.4 > 0), F[np.clip((v * 1.3 + .7 - u * 1.5) * 2.4, 0, 4).astype(int)])
        for k in range(3):  # 불티
            y = int(22 - (i * 2.6 + k * 9) % 22); x = int(16 + np.sin(p + k * 2.3) * (3 + (24 - y) * .22)); put(im, (yy == y) & (xx == x), F[2 + k % 2])
        for a, b, c in (((5, 30), (24, 25), '6b3a22'), ((27, 30), (8, 25), '844a2a')):
            t = Image.new('L', (w, h)); d = ImageDraw.Draw(t); d.line([a, b], 255, 4); m = np.array(t) > 0
            put(im, grow(m, 1), INK); put(im, m, hx(c)); put(im, m & ~shift(m, 0, 1), hx('c87a3c'))
        for x in (4, 10, 16, 22, 28):
            m = ((xx - x) / 3.2) ** 2 + ((yy - 31) / 2.2) ** 2 < 1; put(im, grow(m, 1) & (yy > 28), INK); put(im, m, hx('6a5a86')); put(im, m & ~shift(m, 0, 1), hx('d09a78'))
        out[:, i * w:(i + 1) * w] = im
    save(out, UIP / 'campfire.png')

def icon():
    n = 48; img = np.zeros((n, n, 4), int); yy, xx = np.mgrid[:n, :n]; r = np.hypot(xx - 23.5, yy - 23.5); put(img, r < 99, dithered(np.clip(yy / 60, 0, 1), ramp('150c38', '321a5e', '6e2c72', 'c05666')))
    put(img, r < 21, INK); put(img, r < 19.5, GOLD[2]); put(img, (r < 19.5) & (r > 16) & (xx + yy < 46), GOLD[4]); put(img, (r < 19.5) & (r > 16) & (xx + yy >= 46), GOLD[1])
    m, mp = word('B', 26, 13, 11, n, n); put(img, grow(m, 1), GOLD[0]); put(img, m, chisel(m, mp, STEEL, 24))
    Image.fromarray(img.astype('uint8')).resize((192, 192), 0).save(HERE / 'assets/icon.png')

if __name__ == '__main__':
    logo(); castle(); sky(); moon(); clouds(); tag(); campfire(); icon()
