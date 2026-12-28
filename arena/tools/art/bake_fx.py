"""이펙트 도트 (전장 도트, 반투명·번짐 없음). 대부분은 PVFX Foundry(https://pvfx.deimos.studio, CC0 1.0)에서 받은 도트를
그대로 자르고 기준점만 맞춘다: art-src/pvfx/<갈래>__<이름>.zip (Tier Strict · 1x · Sprite sheet). 벰 5종·화로·지팡이 불·음표·반짝임은 코드로 찍는다.
실행: python3 bake_fx.py  (PREVIEW=<폴더> 면 확대 시트) -> assets/fx/*.png + fx.json"""
import io, json, os, zipfile, numpy as np
from PIL import Image
from math import pi, sin, cos
from scipy import ndimage as nd
from bake_chars import spin
HERE = os.path.dirname(os.path.abspath(__file__))
C = lambda s: [tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) for h in s.split()]
FIRE, ICE, HOLY, SOUL, STEEL, BLOOD, SONG = (C(s) for s in (
    "ffffff fff08a ffb03a ee4e30 8f2438", "ffffff c4f4ff 6fc4ff 3c74e6 2b3a8e", "ffffff fff6b0 ffd84d f0a92e a86a2a", "ffffff e6c4ff b46cff 6a3fc0 34205e",
    "ffffff e4f4ff 9fd0f4 5c8fd0 34508e", "ffffff ffd0b0 ff7a58 d93a48 7a1f3a", "ffffff ffe0f0 ff9cc8 e0559c 7a2f6e"))

class Cv:
    def __init__(s, w, h, ox, oy, t=0.):                   # t = 돌린 각도. 좌표를 돌려서 찍으므로 어느 방향이든 도트가 깨지지 않는다
        s.a = np.zeros((h, w, 4), np.uint8); Y, X = np.mgrid[0:h, 0:w]+.5; X = X-ox; Y = Y-oy; s.X, s.Y = X*cos(t)+Y*sin(t), -X*sin(t)+Y*cos(t)
    def m(s, mask, c): s.a[mask] = (*c, 255); return s
    def disc(s, x, y, r, c, ky=1.): return s.m(((s.X-x)**2+((s.Y-y)/ky)**2) <= r*r, c) if r > .4 else s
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

# ---- 불 · 얼음 · 번개
def flame(c, x, y, h, w, P, lean=0.):
    for k, col in ((1., P[3]), (.76, P[2]), (.46, P[1])):
        c.disc(x, y-w*k*.75, w*k, col); c.poly([(x-w*k, y-w*k*.8), (x+w*k, y-w*k*.8), (x+lean, y-h*k)], col)
@fx("brazier", 18, 22, 9, 20, 4, 8, True)
def _(c, i, g, st): flame(c, 0, 0, [16, 18, 15, 17][i], 5, FIRE, [-1, 1.5, 2, -1.5][i]); flame(c, [-4, -3, 4, 3][i], 0, [10, 8, 11, 9][i], 2.8, FIRE, 0); c.disc([4, 5, -5, -3][i], [-14, -17, -13, -16][i], .9, FIRE[2])
@fx("torch", 16, 18, 8, 16, 6, 11, True)
def _(c, i, g, st): h = [11, 13, 12, 10, 13, 11][i]; q = [-1, 0, 1.5, 1, -.5, -1.5][i]; flame(c, 0, .4, h+2, 4.8, FIRE[4:]*4, q); flame(c, 0, 0, h, 3.8, FIRE, q); flame(c, [-3, -3, -2, 3, 3, 2][i], 0, [6, 8, 5, 6, 8, 5][i], 1.9, FIRE, 0); c.disc([4, 4, 3, -4, -4, -3][i], [-8, -11, -14, -8, -11, -14][i], .7, FIRE[2])
@fx("note", 12, 14, 6, 12, 2, 5, True)
def _(c, i, g, st):
    y = -i; P = SONG
    for o, col in ((1, P[4]), (0, P[2])): c.disc(-1.5+o*.0, y-1.5+o, 2.4, col, .85); c.m((c.X > 0) & (c.X < 1.6) & (c.Y > y-10+o) & (c.Y < y-1+o), col); c.poly([(0, y-10+o), (4.5, y-7+o), (4.5, y-4.5+o), (0, y-7+o)], col)
@fx("spark", 14, 14, 7, 7, 4, 12)
def _(c, i, g, st): r = [3, 6.4, 5, 2.4][i]; c.star(0, 0, r, HOLY[2], 4, .22); c.star(0, 0, r*.7, HOLY[0], 4, .25)
# ---- 받아 온 도트: art-src/pvfx/<갈래>__<이름>.zip = pvfx.deimos.studio (CC0) 에서 Strict·1배로 받은 그대로
def src(name):
    with zipfile.ZipFile(f"{HERE}/../../art-src/pvfx/{name}.zip") as z: m = json.loads(z.read("manifest.json")); s = np.array(Image.open(io.BytesIO(z.read("sprite-sheet.png"))).convert("RGBA"))
    w, h = m["source_size"]; c = s.shape[1]//w; return np.stack([s[i//c*h:i//c*h+h, i % c*w:i % c*w+w] for i in range(len(m["frames"]))]), *m["pivot"]
def box(m): y, x = np.nonzero(m); return x.min(), y.min(), x.max()+1, y.max()+1
def put(name, A, ox, oy, fps, loop=False, dirs=1):
    if dirs > 1:
        on = A[..., 3] > 0; pal, I = np.unique(A[on], axis=0, return_inverse=True); J = np.full(on.shape, -1, np.int16); J[on] = I.ravel()+1; pal = np.vstack([pal[:1]*0, pal, pal[:1]*0])
        _, y, x = np.nonzero(on); R = int(np.hypot(x-ox, y-oy).max())+2; T = [spin(j, ox, oy, R, [d*2*pi/dirs for d in range(dirs)], 1., 6) for j in J]
        A = pal[np.stack(T, 1)]; ox = oy = R               # spin 이 두르는 검은 테두리(0)와 빈칸(-1)은 둘 다 투명
    else: A = A[None]
    x0, y0, x1, y1 = box((A[..., 3] > 0).any((0, 1))); A = A[:, :, y0:y1, x0:x1]
    FX[name] = ([np.concatenate(list(r), 1) for r in A], dict(w=int(x1-x0), h=int(y1-y0), ox=int(ox-x0), oy=int(oy-y0), n=A.shape[1], fps=fps, loop=loop, dirs=dirs))
def pv(name, s, pick, fps, loop=False, dirs=1, ramp=None, up=0, mid=False):
    """pick = 쓸 장면, ramp = 밝은 색부터 다시 입힐 색, up = 위로 올릴 칸, mid = 첫 장면 가운데를 기준점으로"""
    A, ox, oy = src(s); A = A[pick]
    if mid: x0, y0, x1, y1 = box(A[0][..., 3] > 0); ox, oy = (x0+x1)//2, (y0+y1)//2
    if ramp:
        on = A[..., 3] > 0; pal, I = np.unique(A[on], axis=0, return_inverse=True); k = np.argsort(np.argsort(-(pal[:, :3] @ [.3, .59, .11])))
        A[on] = np.array([(*ramp[round(q*(len(ramp)-1)/max(1, len(pal)-1))], 255) for q in k], np.uint8)[I.ravel()]
    put(name, A, ox, oy+up, fps, loop, dirs)
def r(a, b): return list(range(a, b+1))

pv("thrust", "melee__spear-thrust", r(1, 7), 22, dirs=16)
pv("hit", "impacts__punch-hit", r(2, 7), 24, mid=True); pv("crit", "impacts__crit-hit", r(1, 8), 20); pv("parry", "impacts__perfect-parry-flash", r(1, 7), 20); pv("block", "impacts__metal-clang", r(1, 7), 22)
for k, P in (("ice", ICE), ("soul", SOUL), ("song", SONG), ("holy", HOLY)): pv("hit_"+k, "impacts__magic-hit", r(1, 8), 22, ramp=P)
pv("dust", "smoke__landing-dust", r(1, 9), 20); pv("dust_big", "smoke__dust-puff", r(1, 10), 18); pv("poof", "impacts__death-poof", r(1, 9), 18); pv("poof_dark", "smoke__smoke-bomb", [3, 4, 7, *r(11, 19)], 18); pv("grave", "shadow__grave-rise", r(0, 14), 16)
pv("boom", "explosions__small-explosion", r(1, 13), 18); pv("boom_big", "explosions__big-explosion", r(1, 16), 16); pv("boom_fire", "fire__fireball-impact", r(6, 13), 20, mid=True); pv("boom_ice", "projectiles__ice-shard-impact", r(3, 10), 20, mid=True)
pv("whirl", "melee__whirlwind-cyclone-slash", r(0, 11), 22, True); pv("quake", "impacts__crater-impact", r(1, 15), 16)
pv("lava", "fire__ground-flames", r(0, 15), 14, True); pv("burn", "status__burning-aura", r(0, 11), 13, True)
pv("spike", "ice__ice-spike", [1, 2, 3, 4, *r(9, 24)], 20); pv("nova_ice", "ice__frost-nova", r(5, 16), 14); pv("frozen", "status__frozen-chill", r(0, 13), 14, True); pv("snow", "ice__frozen-ground", r(0, 23), 14, True)
pv("bolt", "lightning__lightning-strike", [2, 3, 5, 6, *r(10, 15)], 16, ramp=[HOLY[0], HOLY[1], HOLY[2], SOUL[3]])
pv("heal", "ui__heal-plus", r(1, 11), 16, up=6); pv("up", "ui__buff-arrow", r(1, 11), 16); pv("stun", "status__stun-stars", r(0, 15), 13, True); pv("shield", "holy__aegis-ward", r(0, 19), 14, True, up=14)
pv("aura", "status__power-up-aura", r(0, 13), 14, True); pv("bless", "holy__healing-circle", r(0, 19), 13, True); pv("blink", "arcane__blink-out", r(0, 13), 22)
for k, s in (("fire", "fireball"), ("ice", "ice-shard"), ("soul", "shadow-bolt"), ("holy", "holy-lance")): pv("orb_"+k, f"projectiles__{s}-flight", r(0, 5), 14, True, 16)

def meteor():                                               # 떨어지는 장면에서 돌과 불꼬리만 떼어 오른쪽 아래로 떨어지게 뒤집는다
    A, _, _ = src("fire__meteor-strike"); out = np.zeros((2, 52, 60, 4), np.uint8)
    for i, a in enumerate(A[3:5, :, ::-1]):
        L, _ = nd.label(a[..., 3] > 0, np.ones((3, 3))); m = L == np.bincount(L[L > 0]).argmax(); y1 = box(m)[3]; m[:max(0, y1-50)] = False; x1 = box(m)[2]; Y, X = np.nonzero(m); out[i, Y-y1+52, X-x1+60] = a[Y, X]
    put("meteor", out, 52, 44, 12, True)
meteor()

def main():
    out = HERE+"/../../assets/fx"; os.makedirs(out, exist_ok=True); J = {}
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
