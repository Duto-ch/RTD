"""이펙트 도트 (전장 도트, 셀 카툰풍 4~6색, 반투명·번짐 없음). 도형을 점 단위로 찍어 몇 장으로 끊는다.
실행: python3 bake_fx.py  (PREVIEW=<폴더> 면 확대 시트) -> assets/fx/*.png + fx.json"""
import json, os, numpy as np
from PIL import Image
from math import pi, sin, cos, hypot
C = lambda s: [tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) for h in s.split()]
FIRE, ICE, HOLY, SOUL, DUST, STEEL, BLOOD, SONG, LEAF = (C(s) for s in (
    "ffffff fff08a ffb03a ee4e30 8f2438", "ffffff c4f4ff 6fc4ff 3c74e6 2b3a8e", "ffffff fff6b0 ffd84d f0a92e a86a2a", "ffffff e6c4ff b46cff 6a3fc0 34205e",
    "fff8e8 f2dcb8 d0ab82 a07a5c 6a4a3e", "ffffff e4f4ff 9fd0f4 5c8fd0 34508e", "ffffff ffd0b0 ff7a58 d93a48 7a1f3a", "ffffff ffe0f0 ff9cc8 e0559c 7a2f6e", "ffffff e8ffb0 9fe04c 4fae44 236a4c"))

class Cv:
    def __init__(s, w, h, ox, oy, t=0.):                   # t = 돌린 각도. 좌표를 돌려서 찍으므로 어느 방향이든 도트가 깨지지 않는다
        s.a = np.zeros((h, w, 4), np.uint8); Y, X = np.mgrid[0:h, 0:w]+.5; X = X-ox; Y = Y-oy; s.X, s.Y = X*cos(t)+Y*sin(t), -X*sin(t)+Y*cos(t)
    def m(s, mask, c): s.a[mask] = (*c, 255); return s
    def cut(s, mask): s.a[mask] = 0; return s
    def disc(s, x, y, r, c, ky=1.): return s.m(((s.X-x)**2+((s.Y-y)/ky)**2) <= r*r, c) if r > .4 else s
    def hole(s, x, y, r, ky=1.): return s.cut(((s.X-x)**2+((s.Y-y)/ky)**2) <= r*r) if r > 0 else s
    def puff(s, x, y, r, P):                                   # 두 색 구름 덩이
        if r < .8: return s
        s.disc(x, y, r, P[2]); return s.disc(x-r*.18, y-r*.24, r*.8, P[1]) if r > 1.6 else s
    def poly(s, pts, c):
        M = np.ones(s.X.shape, bool); n = len(pts); sg = 0
        for i in range(n): sg += pts[i][0]*pts[(i+1) % n][1]-pts[(i+1) % n][0]*pts[i][1]
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[(i+1) % n]; M &= ((x1-x0)*(s.Y-y0)-(y1-y0)*(s.X-x0))*np.sign(sg) >= -1e-6
        return s.m(M, c)
    def ray(s, x, y, a, r0, r1, w, c):                        # 끝이 뾰족한 빛줄기
        ca, sa = cos(a), sin(a); return s.poly([(x+ca*r0-sa*w, y+sa*r0+ca*w), (x+ca*r1, y+sa*r1), (x+ca*r0+sa*w, y+sa*r0-ca*w), (x-ca*w*.3, y-sa*w*.3)], c)
    def star(s, x, y, r, c, n=4, w=.28, a0=0.):
        for i in range(n): s.ray(x, y, a0+i*2*pi/n, 0, r, r*w, c)
        return s.disc(x, y, r*w*1.15, c)
    def arc(s, r, a0, a1, w, c, ky=1., out=1., k=1.3, x=0., y=0.):   # 초승달: 진행 방향 끝이 두껍다
        X, Y = s.X-x, (s.Y-y)/ky; R = np.hypot(X, Y); T = np.arctan2(Y, X); d = a1-a0; u = np.mod((T-a0)*np.sign(d), 2*pi)/abs(d)
        t = np.where(u <= 1, w*np.sin(pi*np.clip(u, 0, 1)**k), 0); return s.m((u <= 1) & (t > .35) & (R <= r*out) & (R > r*out-t), c)

FX = {}
def fx(name, w, h, ox, oy, n, fps, loop=False, dirs=1):
    def deco(f):
        rows = []
        for d in range(dirs):
            rng = np.random.default_rng(len(name)*7+n); st = {}; fr = []
            for i in range(n): c = Cv(w, h, ox, oy, d*2*pi/dirs); f(c, i, rng, st); fr.append(c.a)
            rows.append(np.concatenate(fr, 1))
        FX[name] = (rows, dict(w=w, h=h, ox=ox, oy=oy, n=n, fps=fps, loop=loop, dirs=dirs)); return f
    return deco

# ---- 베기 · 찌르기 · 맞는 순간
def slash(name, R, P, wd):
    S = R*2+6
    @fx(name, S, S, S/2, S/2, 5, 20, dirs=16)
    def _(c, i, g, st):
        a0 = [-2.3, -2.2, -1.5, -.7, .1][i]; a1 = [.2, 1.25, 1.45, 1.5, 1.5][i]; w = [wd, wd*1.05, wd*.75, wd*.45, wd*.22][i]; k = [1.8, 1.7, 1.5, 1.2, 1.][i]
        c.arc(R, a0, a1, w, P[3], k=k); c.arc(R, a0+.06, a1-.03, w*.82, P[2], k=k)
        if i < 4: c.arc(R, a0+.15, a1-.06, w*.6, P[0], k=k)
        if i == 1: c.star(cos(1.2)*R*.92, sin(1.2)*R*.92, 5, P[0])
slash("slash", 22, STEEL, 13); slash("slash_red", 21, BLOOD, 13); slash("slash_big", 34, HOLY, 20); slash("slash_dark", 32, BLOOD, 19); slash("slash_small", 14, STEEL, 9)

@fx("thrust", 84, 84, 42, 42, 4, 20, dirs=16)
def _(c, i, g, st):
    L, w = [(30, 4.5), (38, 4), (40, 2.4), (38, 1.2)][i]; b = [0, 4, 16, 27][i]
    for q, k in ((STEEL[3], 1.), (STEEL[2], .8), (STEEL[0], .5)): c.poly([(b, 0), (b+(L-b)*.6, -w*k), (L, 0), (b+(L-b)*.6, w*k)], q)
    if i in (1, 2): c.ray(4, -6, 0, 0, 18+i*8, 1, STEEL[1]); c.ray(8, 6, 0, 0, 14+i*8, 1, STEEL[1])

def hit(name, r, P, n=4):
    S = int(r*2.6)//2*2+6
    @fx(name, S, S, S/2, S/2, 5, 20)
    def _(c, i, g, st):
        if i == 0: st["a"] = g.uniform(0, 6.28, 7); c.disc(0, 0, r*.55, P[1]); c.disc(0, 0, r*.4, P[0])
        if i == 1: c.star(0, 0, r*1.15, P[2], n, .36, .5); c.star(0, 0, r*.95, P[1], n, .34, .5); c.star(0, 0, r*.62, P[0], n, .4, .5)
        if i == 2: c.star(0, 0, r*1.2, P[1], n, .17, .5); c.star(0, 0, r*.6, P[0], n, .2, .5)
        if i >= 2:
            for a in st["a"]: q = r*[0, 0, .85, 1.08, 1.22][i]; c.disc(cos(a)*q, sin(a)*q, [0, 0, 2.2, 1.6, .9][i]*r/13, P[2 if i > 2 else 1])
hit("hit", 11, HOLY); hit("crit", 19, FIRE, 6); hit("hit_ice", 11, ICE); hit("hit_soul", 11, SOUL); hit("hit_song", 11, SONG); hit("parry", 15, STEEL, 8); hit("hit_holy", 13, HOLY, 6)

# ---- 구름 · 폭발
def puffs(name, r, P, n=7, ky=.55, up=.0):
    S = int(r*3)//2*2+4; H = int(S*(ky+.45))
    @fx(name, S, H, S/2, H*.62, 6, 15)
    def _(c, i, g, st):
        if i == 0: st["a"] = [(k*2*pi/n+g.uniform(-.3, .3), g.uniform(.75, 1.15)) for k in range(n)]
        d = r*[.25, .62, .86, 1., 1.08, 1.14][i]; s = r*[.42, .4, .34, .26, .17, .09][i]
        for a, q in sorted(st["a"], key=lambda t: sin(t[0])): c.puff(cos(a)*d*q, sin(a)*d*q*ky-i*up, s*q, P)
puffs("dust", 9, DUST, 6); puffs("dust_big", 20, DUST, 10, .5); puffs("poof", 13, [DUST[0], DUST[0], (232, 216, 226)], 8, .9, .6); puffs("poof_dark", 13, [SOUL[1], SOUL[2], SOUL[3]], 8, .9, .8)

def boom(name, r, P, sm=DUST):
    S = int(r*3)//2*2+4
    @fx(name, S, S, S/2, S*.6, 9, 18)
    def _(c, i, g, st):
        if i == 0: st["a"] = [(k*2*pi/8+g.uniform(-.25, .25), g.uniform(.8, 1.15)) for k in range(8)]; c.disc(0, 0, r*.72, P[1]); c.disc(0, 0, r*.55, P[0]); return
        L = [0, .5, .68, .8, .9, 1.02, 1.12, 1.2, 1.26][i]*r; s = [0, .52, .5, .44, .38, .32, .24, .15, .08][i]*r; ky = .82; up = i*r*.035
        for q, col, k in (((1, P[3], 1.), (1, P[2], .8), (.8, P[1], .62), (.45, P[0], .5)) if i < 3 else ((1, P[3], 1.), (.95, P[2], .72), (.6, P[1], .4)) if i == 3 else ()):
            for a, z in st["a"]: c.disc(cos(a)*L*q*z, sin(a)*L*q*z*ky-up, s*k*z, col)
            c.disc(0, -up, L*q*k, col, ky)
        if i == 3: c.hole(0, -up, r*.3, ky)
        if i >= 4:
            for a, z in sorted(st["a"], key=lambda t: sin(t[0])): c.puff(cos(a)*L*z, sin(a)*L*z*ky-up*1.6, s*z, sm)
            if i == 4:
                for a, z in st["a"][::2]: c.disc(cos(a)*L*z*.8, sin(a)*L*z*.8*ky-up, s*.5, P[2])
        if 1 <= i <= 4:
            for k, (a, z) in enumerate(st["a"][::2]): q = r*(.8+.18*i); c.disc(cos(a+.4)*q, sin(a+.4)*q*ky-up*2+i*i*.3, 1.4, P[1 if k % 2 else 2])
boom("boom", 16, FIRE); boom("boom_big", 34, FIRE); boom("boom_ice", 15, ICE, [ICE[0], ICE[1], ICE[2]]); boom("boom_soul", 15, SOUL, [SOUL[0], SOUL[1], SOUL[2]])

# ---- 회오리 · 강타
@fx("whirl", 56, 34, 28, 18, 4, 20, True)
def _(c, i, g, st):
    a = i*pi/2
    for o, L in ((0, 4.2), (4.6, 1.3)):
        c.arc(26, a+o-L, a+o, 10, STEEL[3], .56, k=1.9); c.arc(26, a+o-L+.1, a+o-.05, 8, STEEL[2], .56, k=1.9); c.arc(26, a+o-L+.25, a+o-.12, 5.6, STEEL[0], .56, k=1.9)

@fx("quake", 76, 56, 38, 36, 8, 18)
def _(c, i, g, st):
    if i == 0: st["r"] = [(k*2*pi/9+g.uniform(-.2, .2), g.uniform(.7, 1.1), g.uniform(2., 3.6)) for k in range(9)]
    R = 32*[.35, .65, .85, .97, 1.04, 1.08, 1.1, 1.12][i]
    if i < 5: w = [10, 8, 6, 3.5, 1.6][i]; c.disc(0, 0, R, DUST[1] if i else DUST[0], .56); c.hole(0, 0, R-w, .56)
    if i < 6:
        for a, z, s in st["r"][::2]: L = 24*min(1, .5+i*.25); c.poly([(cos(a)*3, sin(a)*2), (cos(a+.12)*L*.6, sin(a+.12)*L*.34), (cos(a)*L*z, sin(a)*L*z*.56), (cos(a-.1)*L*.5, sin(a-.1)*L*.28)], DUST[4])
    for a, z, s in st["r"]:
        t = (i+.6)/7; h = 26*z*4*t*(1-t); q = R*.8*z
        if i < 7: x, y = cos(a)*q, sin(a)*q*.56-h; c.disc(x, y, s, DUST[3]); c.disc(x-.6, y-.8, s*.6, DUST[1])

# ---- 불 · 얼음 · 번개
def flame(c, x, y, h, w, P, lean=0.):
    for k, col in ((1., P[3]), (.76, P[2]), (.46, P[1])):
        c.disc(x, y-w*k*.75, w*k, col); c.poly([(x-w*k, y-w*k*.8), (x+w*k, y-w*k*.8), (x+lean, y-h*k)], col)
@fx("lava", 64, 50, 32, 32, 4, 9, True)
def _(c, i, g, st):
    if i == 0: st["f"] = [(g.uniform(0, 6.28), g.uniform(.25, .92), g.integers(4)) for _ in range(12)]
    c.disc(0, 0, 26, FIRE[4], .56); c.disc(0, 0, 24, FIRE[3], .56); c.disc(1, .5, 18+(i % 2), FIRE[2], .5); c.disc(-2, 0, 9+((i+1) % 2)*2, FIRE[1], .5)
    for a, q, p in sorted(st["f"], key=lambda t: sin(t[0])*t[1]): t = (i+p) % 4; flame(c, cos(a)*24*q, sin(a)*24*q*.56+2, [7, 11, 13, 8][t], [2.4, 3, 2.6, 1.8][t], FIRE, [-1, 0, 1, 1.5][t])
@fx("burn", 16, 18, 8, 16, 4, 10, True)
def _(c, i, g, st): flame(c, -3, 0, [9, 12, 8, 11][i], 2.8, FIRE, [-1, 1, 0, -1][i]); flame(c, 3, 1, [11, 8, 12, 9][i], 2.8, FIRE, [1, 0, -1, 1][i])
@fx("brazier", 18, 22, 9, 20, 4, 8, True)
def _(c, i, g, st): flame(c, 0, 0, [16, 18, 15, 17][i], 5, FIRE, [-1, 1.5, 2, -1.5][i]); flame(c, [-4, -3, 4, 3][i], 0, [10, 8, 11, 9][i], 2.8, FIRE, 0); c.disc([4, 5, -5, -3][i], [-14, -17, -13, -16][i], .9, FIRE[2])
@fx("torch", 16, 18, 8, 16, 6, 11, True)
def _(c, i, g, st): h = [11, 13, 12, 10, 13, 11][i]; q = [-1, 0, 1.5, 1, -.5, -1.5][i]; flame(c, 0, .4, h+2, 4.8, FIRE[4:]*4, q); flame(c, 0, 0, h, 3.8, FIRE, q); flame(c, [-3, -3, -2, 3, 3, 2][i], 0, [6, 8, 5, 6, 8, 5][i], 1.9, FIRE, 0); c.disc([4, 4, 3, -4, -4, -3][i], [-8, -11, -14, -8, -11, -14][i], .7, FIRE[2])
@fx("meteor", 34, 40, 22, 28, 3, 12, True)
def _(c, i, g, st):
    for k, col, w in ((1., FIRE[3], 11), (.8, FIRE[2], 8.4), (.6, FIRE[1], 5.6)):
        c.poly([(-w*.8, w*.3), (w*.6, -w*.8), (-20*k+[0, 2, -2][i], -26*k+[0, -1, 1][i])], col)
    c.disc(0, 0, 9.5, FIRE[4]); c.disc(-1, -1, 7.6, DUST[3]); c.disc(-2, -2.4, 4.6, DUST[2]); c.disc(3, 3, 1.8, FIRE[2]); c.disc(-4, 4, 1.4, FIRE[2]); c.disc(4, -3, 1.2, FIRE[1])

def crystal(c, x, y, h, w, lean):
    t = (x+lean, y-h); c.poly([(x-w, y), t, (x+w, y)], ICE[3]); c.poly([(x-w, y), t, (x+w*.35, y)], ICE[2]); c.poly([(x-w*.75, y), t, (x-w*.1, y)], ICE[0])
@fx("spike", 40, 40, 20, 34, 9, 18)
def _(c, i, g, st):
    k = [.45, 1.12, 1., 1., 1., 1., .96, .5, 0][i]
    if i in (0, 1): c.puff(-12, 1, 3+i, [0, ICE[0], ICE[1]]); c.puff(12, 1, 3+i, [0, ICE[0], ICE[1]])
    if i < 7:
        for x, y, h, w, l in ((-9, -1, 15, 3.4, -5), (9, -1, 17, 3.6, 5), (0, -2, 28, 5, 1), (-5, 2, 14, 3.2, -2), (6, 2, 12, 3, 3)): crystal(c, x, y, h*k, w, l*k)
    if i >= 6:
        for a in range(8): q = (i-5)*6.; c.disc(cos(a*.8)*q, -10+sin(a*.8)*q*.8, 2.4-(i-6)*.8, ICE[1 if a % 2 else 2])
@fx("frozen", 26, 28, 13, 25, 1, 1, True)
def _(c, i, g, st):
    for x, y, h, w, l in ((-9, 0, 13, 3, -2), (9, 0, 14, 3, 2), (-5, 1.6, 9, 2.6, -1), (5, 1.6, 8, 2.6, 1), (0, 2, 6, 2.4, 0)): crystal(c, x, y, h, w, l)
@fx("snow", 92, 62, 46, 36, 6, 10, True)
def _(c, i, g, st):
    if i == 0: st["f"] = [(g.uniform(0, 6.28), g.uniform(.25, 1), g.uniform(0, 18), g.integers(3)) for _ in range(26)]
    c.disc(0, 0, 40, ICE[2], .56); c.disc(0, 0, 38, ICE[1], .56); c.disc(0, 0, 33, (232, 250, 255), .56)
    for q in range(3): a = i*pi/9+q*2.1; c.arc(30-q*8, a-1.6, a, 3, ICE[0], .56); c.arc(30-q*8, a-1.4, a, 1.4, ICE[2], .56)
    for a, r, h, k in st["f"]:
        x, y = cos(a+i*pi/9)*40*r, sin(a+i*pi/9)*40*r*.56-h; c.star(x, y, 2.6, ICE[0], 4, .3) if k == 0 else c.disc(x, y, 1.1 if k == 1 else .75, ICE[0])
@fx("bolt", 40, 124, 20, 112, 6, 18)
def _(c, i, g, st):
    if i == 0: st["p"] = [(0, 0)]+[(g.uniform(-8, 8), -18*k) for k in range(1, 7)]
    P = st["p"]
    if i < 4:
        for col, w in ((SOUL[3], 5.2), (HOLY[2], 3.6), (HOLY[0], 2.)) if i < 2 else ((HOLY[2], 2.4), (HOLY[0], 1.1)):
            for (x0, y0), (x1, y1) in zip(P, P[1:]):
                if i == 3 and int(y0) % 4 < 2: continue
                n = hypot(x1-x0, y1-y0); a, b = -(y1-y0)/n*w*.5, (x1-x0)/n*w*.5; c.poly([(x0-a, y0-b), (x1-a, y1-b), (x1+a, y1+b), (x0+a, y0+b)], col); c.disc(x1, y1, w*.5, col)
    r = [10, 14, 13, 10, 7, 4][i]
    if i < 3: c.star(0, 0, r+3, HOLY[2], 6, .3); c.star(0, 0, r, HOLY[0], 6, .3)
    for k in range(7): a = k*.9; c.disc(cos(a)*(5+i*3), sin(a)*(4+i*2)-1, 1.6-i*.2, HOLY[2] if k % 2 else SOUL[2])

# ---- 회복 · 상태 표시
def plus(c, x, y, r, P): c.m((np.abs(c.X-x) <= r) & (np.abs(c.Y-y) <= r*.36), P[2]).m((np.abs(c.X-x) <= r*.36) & (np.abs(c.Y-y) <= r), P[2]); c.m((np.abs(c.X-x) <= r-1) & (np.abs(c.Y-y) <= r*.2), P[0]).m((np.abs(c.X-x) <= r*.2) & (np.abs(c.Y-y) <= r-1), P[0])
@fx("heal", 28, 36, 14, 32, 8, 14)
def _(c, i, g, st):
    for k, (x, y, d) in enumerate(((-7, -4, 0), (6, -8, 1), (-1, -14, 2), (8, -18, 3), (-8, -20, 3))):
        t = i-d
        if 0 <= t < 5: plus(c, x, y-t*2.2, [2, 3.6, 3.6, 2.6, 1.4][t], LEAF)
    if i < 5: c.arc(12, 0, 6.28, 3-i*.5, LEAF[1], .4, k=.1)
@fx("stun", 26, 12, 13, 6, 6, 12, True)
def _(c, i, g, st):
    for k in range(3): a = i*pi/9+k*2*pi/3; c.star(cos(a)*9, sin(a)*3, 3.6 if sin(a) > -.3 else 2.6, HOLY[2], 5, .42, -pi/2); c.disc(cos(a)*9, sin(a)*3, 1, HOLY[0])
@fx("shield", 30, 34, 15, 26, 5, 14)
def _(c, i, g, st):
    r = [9, 14, 15, 14, 14][i]; c.disc(0, -9, r, STEEL[3], 1.08); c.disc(0, -9, r-1, STEEL[1], 1.08); c.hole(0, -9, r-[1, 3, 2, 1.6, 1.4][i], 1.08); c.arc(r-2.5, 3.4, 4.6, 2.4, STEEL[0], 1., y=-9)
    if i == 4: c.cut((c.X+c.Y).astype(int) % 2 == 0)
@fx("up", 22, 30, 11, 26, 6, 12)
def _(c, i, g, st):
    for x, d in ((-7, 0), (0, 1), (7, 0)):
        t = i-d
        if 0 <= t < 5:
            y = -4-t*3.6; w = [2, 3, 3, 3, 2][t]
            for col, o in ((FIRE[3], 1), (FIRE[1], 0)): c.poly([(x-w, y+w+o), (x, y+o), (x+w, y+w+o), (x, y+w*.45+o+1.4)][:3], col); c.m((np.abs(c.X-x) <= 1) & (c.Y > y+w-1) & (c.Y < y+w+3+o), col)
@fx("rage", 12, 12, 6, 6, 4, 8, True)
def _(c, i, g, st):
    r = [4.6, 5.4, 4.6, 5][i]
    for k in range(4): a = k*pi/2+.78; c.arc(3, a+2.2, a+4.1, 1.9, BLOOD[3], x=cos(a)*r, y=sin(a)*r, k=1)
@fx("note", 12, 14, 6, 12, 2, 5, True)
def _(c, i, g, st):
    y = -i; P = SONG
    for o, col in ((1, P[4]), (0, P[2])): c.disc(-1.5+o*.0, y-1.5+o, 2.4, col, .85); c.m((c.X > 0) & (c.X < 1.6) & (c.Y > y-10+o) & (c.Y < y-1+o), col); c.poly([(0, y-10+o), (4.5, y-7+o), (4.5, y-4.5+o), (0, y-7+o)], col)
@fx("spark", 14, 14, 7, 7, 4, 12)
def _(c, i, g, st): r = [3, 6.4, 5, 2.4][i]; c.star(0, 0, r, HOLY[2], 4, .22); c.star(0, 0, r*.7, HOLY[0], 4, .25)
@fx("blink", 34, 36, 17, 30, 5, 18)
def _(c, i, g, st):
    for k in range(5): x = -10+k*5; h = [26, 20, 13, 7, 3][i]*(1-abs(k-2)*.22); w = [3, 2.4, 2, 1.4, 1][i]; c.poly([(x-w, 0), (x, -h), (x+w, 0)], SOUL[3 if k % 2 else 2]); c.poly([(x-w*.4, 0), (x, -h*.7), (x+w*.4, 0)], SOUL[1])

# ---- 투사체 (오른쪽으로 나는 모양)
@fx("orb_fire", 30, 30, 15, 15, 3, 14, True, dirs=16)
def _(c, i, g, st):
    for k, col in ((5, FIRE[3]), (4, FIRE[2]), (2.6, FIRE[1])): c.disc(0, 0, k, col); c.poly([(0, -k), (-13*k/5+[0, 1.5, -1][i], [0, -2, 2][i]), (0, k)], col)
    c.disc(1, 0, 1.4, FIRE[0])
@fx("orb_ice", 26, 26, 13, 13, 2, 10, True, dirs=16)
def _(c, i, g, st): c.poly([(-12+i*2, 0), (-1, -4), (6, 0), (-1, 4)], ICE[3]); c.poly([(-9+i*2, 0), (-1, -2.8), (5, 0), (-1, 2)], ICE[1]); c.disc(1, -.5, 1.4, ICE[0])
@fx("orb_soul", 26, 26, 13, 13, 4, 10, True, dirs=16)
def _(c, i, g, st):
    y = [0, -1, 0, 1][i]
    for k, col in ((5, SOUL[4]), (4.2, SOUL[2])): c.disc(0, y, k, col); c.poly([(0, y-k), (-11, y+[2, 0, -2, 0][i]), (0, y+k)], col)
    c.disc(1, y-1, 2.6, SOUL[1]); c.disc(0, y, 1.1, SOUL[4]); c.disc(3, y, 1.1, SOUL[4])
@fx("orb_holy", 14, 14, 7, 7, 3, 12, True)
def _(c, i, g, st): c.star(0, 0, 6.6, HOLY[3], 4, .34, i*.5); c.star(0, 0, 5.2, HOLY[1], 4, .4, i*.5); c.disc(0, 0, 1.6, HOLY[0])

def main():
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fx"); os.makedirs(out, exist_ok=True); J = {}
    for k, (fr, m) in FX.items(): Image.fromarray(np.concatenate(fr, 0)).save(f"{out}/{k}.png", optimize=True); J[k] = m
    json.dump(J, open(out+"/fx.json", "w"))
    pv = os.environ.get("PREVIEW")
    if pv:
        c = Image.new("RGB", (1890, 4200), (236, 198, 138)); x = y = hh = 0
        for k, (fr, m) in FX.items():
            im = Image.fromarray(fr[0]); im = im.resize((im.width*2, im.height*2), 0)
            if im.width > 1890: im = im.crop((0, 0, 1890, im.height))
            if x+im.width > 1890: x = 0; y += hh+4; hh = 0
            c.paste(im, (x, y), im); x += im.width+14; hh = max(hh, im.height)
        c.crop((0, 0, 1890, y+hh)).save(pv+"/fx.png"); print(len(FX), "종", y+hh)
main()
