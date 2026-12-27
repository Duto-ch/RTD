"""art-src/body·anim·weapons.png (고른 도트) + bosses.py -> assets/chars/*.png + chars.json.
고른 그림은 그대로 쓴다. 움직임에서 흔들리는 얼굴만 원본 얼굴로 덮고, 떨어진 잡티를 지우고, 색을 원본 색표에 맞춘다.
구단 색으로 바뀌는 천은 알파 200 + R = 밝기로 적는다 (char.gdshader 가 칠한다). 나머지는 진짜 색.
실행: python3 bake_chars.py  (PREVIEW=<폴더> 면 확대 시트도 저장)"""
import json, os, numpy as np
from PIL import Image
from bosses import BOSSES

HERE = os.path.dirname(os.path.abspath(__file__)); SRC = f"{HERE}/../../art-src"; OUTDIR = f"{HERE}/../../assets/chars"
S, BASE = 48, 44                                         # 한 칸 크기, 발바닥 아래 줄
FRAMES = ["idle0", "idle1", "blink", *(f"walk{i}" for i in range(8)), "wind", "strike", "hurt", "cast", "win", "cheer", "fall", "down", "hand"]
CLOTH = 200
CLUB = dict(teal="6fe3cf 21a39f 14697c", coral="ffa07c ec5450 a92c50", royal="7fc0ff 3c74e6 2b429e", gold="ffe27a f0a92e ad6226",      # UI 색 밝음·기본·어두움
            violet="cf9cff 8d55dd 57349a", leaf="bfe86a 5cb23e 2c7444", rose="ffc0d4 f0709c a83a74", slate="a8b4cc 66718e 3c4460")
DYE = dict(teal="1f5a60", coral="9a2f2c", royal="2c4e9c", gold="b07a22", violet="613c8c", leaf="4c6e2c", rose="a84a6c", slate="5a6272")             # 캐릭터 옷감 색
RGB = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

# ── 고른 18명 ── cloth = 구단 색이 되는 청록들 · face = 얼굴 상자(32칸 그림 좌표) · eyes = 깜빡일 눈 상자들
# hand = 앞손 자리(48칸, 발바닥 41줄): 대기·준비·타격·맞음·시전·승리·환호. cut = 움직임 그림에서 지울 곳(장면, x0, x1) · keep = 원본 얼굴로 덮을 장면
C = {
"guard":    dict(face=(14, 12, 21, 17), eyes=[(14, 13, 16, 14), (20, 13, 20, 14)], hand="29,33 31,28 32,32 28,33 32,12 32,12 33,26", cloth="1c5259 173a44"),
"sword":    dict(face=(15, 9, 20, 14), eyes=[(16, 10, 17, 11), (20, 10, 20, 11)], hand="30,32 31,14 31,33 30,26 31,14 31,14 34,24", cloth="245562 193c45"),
"berserk":  dict(face=(13, 13, 20, 18), eyes=[(13, 13, 15, 15), (19, 13, 20, 15)], hand="29,34 31,25 29,32 29,26 33,17 33,17 34,25", keep="wind", cloth="1d5758 162b31"),
"spear":    dict(face=(15, 12, 20, 17), eyes=[(15, 13, 16, 14), (19, 13, 20, 14)], hand="29,34 29,33 30,32 29,31 32,32 32,32 32,31", cloth="1f6266 1b3e3f 122f34"),
"hammer":   dict(face=(14, 7, 22, 13), eyes=[(15, 9, 17, 10), (22, 9, 22, 10)], hand="33,32 33,14 36,31 31,31 33,14 34,10 38,18", keep="strike", cloth="28666d 17565c"),
"monk":     dict(face=(13, 10, 21, 16), eyes=[(14, 11, 16, 13), (20, 11, 21, 13)], hand="33,27 31,29 37,25 31,29 34,15 34,15 35,26", cloth="1b5352"),
"rogue":    dict(face=(14, 10, 20, 15), eyes=[(14, 11, 15, 13), (19, 11, 20, 13)], hand="29,33 29,32 30,31 28,31 30,9 30,9 32,23", cloth="1a555a 18474d 0f3941 07252e"),
"duelist":  dict(face=(14, 11, 19, 17), eyes=[(14, 12, 15, 14), (18, 12, 19, 13)], hand="30,33 32,30 33,30 29,27 30,9 30,11 33,24", keep="strike", cloth="175f61 13454a 123137"),
"archer":   dict(face=(15, 12, 19, 16), eyes=[(15, 13, 16, 14), (19, 13, 19, 14)], hand="29,34 31,28 32,31 28,28 30,16 30,16 32,23", cloth="47736d 326665 255455 184141"),
"crossbow": dict(face=(15, 11, 20, 15), eyes=[(15, 12, 16, 12), (19, 12, 20, 13)], hand="29,34 29,31 30,32 29,28 29,9 29,9 32,16", cloth="2e575c 23494f 122c34"),
"bomber":   dict(face=(14, 11, 19, 17), eyes=[(14, 12, 15, 14)], hand="29,34 11,23 36,30 29,28 28,8 29,9 30,17", cloth="2e7a71 245f56 2a493c"),
"trapper":  dict(face=(14, 12, 20, 17), eyes=[(14, 13, 14, 14), (20, 13, 20, 14)], hand="29,34 14,31 34,28 27,30 32,17 32,19 34,25", cloth="235456 204b4e 1c353a", cut=[("wind", 0, 13), ("strike", 36, 48)]),
"pyro":     dict(face=(14, 10, 20, 15), eyes=[(14, 11, 16, 12), (19, 11, 20, 12)], hand="29,33 30,17 36,28 28,27 30,17 30,17 31,24", cloth="225856 1c4743 1b2e30 14272c"),
"cryo":     dict(face=(14, 10, 19, 15), eyes=[(14, 11, 15, 13), (18, 11, 19, 12)], hand="29,33 31,11 34,25 30,32 31,9 31,9 32,12", keep="strike", cloth="275d68 34515c 19343e"),
"storm":    dict(face=(15, 9, 21, 12), eyes=[], hand="30,33 32,18 37,28 30,33 32,9 32,9 33,20", cloth="356669 2b5559 1b474c 123338"),
"priest":   dict(face=(14, 10, 20, 16), eyes=[(14, 11, 15, 13), (19, 11, 20, 13)], hand="29,31 32,10 35,31 27,26 33,16 32,12 31,21", cloth="1e7f65 0c7259 0e3f36 11302e"),
"bard":     dict(face=(13, 9, 20, 15), eyes=[], hand="28,33 28,32 28,32 27,30 29,11 29,11 32,27", keep="wind strike", cloth="296865 1f5f5f 265746 1d5353 062f35"),
"necro":    dict(face=(14, 10, 19, 16), eyes=[(14, 11, 15, 13), (18, 11, 19, 13)], hand="29,33 31,25 31,31 30,32 31,20 31,20 31,25", cloth="225856 173f41"),
}

def load(p): return np.array(Image.open(p).convert("RGBA"))
def lum(c): return c[..., :3].astype(float) @ (.3, .59, .11)

def biggest(a):
    """떨어져 나온 잡티를 지운다: 이어진 덩어리 중 가장 큰 것만 남긴다"""
    m = a[..., 3] > 127; seen = np.zeros_like(m); best = []
    for s in np.argwhere(m):
        if seen[tuple(s)]: continue
        q = [tuple(s)]; seen[tuple(s)] = True
        for y, x in q:
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (y+dy, x+dx)
                    if 0 <= n[0] < m.shape[0] and 0 <= n[1] < m.shape[1] and m[n] and not seen[n]: seen[n] = True; q.append(n)
        if len(q) > len(best): best = q
    o = np.zeros_like(a)
    for y, x in best: o[y, x] = (*a[y, x, :3], 255)
    return o

def snap(a, pal):
    """원본 색표에서 가장 가까운 색으로. 원본에 없는 색(벌린 입 등)은 그대로 둔다"""
    d = ((a[..., None, :3].astype(int)-pal[None, None])**2 @ np.array([3, 5, 2])); i = d.argmin(-1); o = a.copy(); near = d.min(-1) < 9000
    o[..., :3] = np.where(near[..., None], pal[i], a[..., :3]); return o

def find_head(ref, a, box):
    """원본 얼굴 상자가 이 장면에서 얼마나 옮겨 갔는지 (dx, dy)"""
    x0, y0, x1, y1 = box; x0, y0, x1, y1 = x0-3, y0-5, x1+3, y1+1; best = (1e18, 0, 0); r = ref[y0:y1+1, x0:x1+1].astype(int)
    for dy in range(-4, 5):
        for dx in range(-5, 6):
            w = a[y0+dy:y1+1+dy, x0+dx:x1+1+dx].astype(int)
            if w.shape != r.shape: continue
            e = ((w-r)**2).sum()+40*(dx*dx+dy*dy)
            if e < best[0]: best = (e, dx, dy)
    return best[1:]

def cloth(a, hexes):
    o = a.copy(); m = np.isin(a[..., 0]*65536+a[..., 1]*256+a[..., 2], [int(h, 16) for h in hexes.split()]) & (a[..., 3] > 0)
    o[m] = np.stack([a[..., :3].max(-1)]*3+[np.full(a.shape[:2], CLOTH)], -1)[m]; return o

def hero(cid):
    d = C[cid]; body = load(f"{SRC}/body/{cid}.png").astype(int); ys = np.nonzero(body[..., 3].any(1))[0]; oy = BASE-1-ys.max()
    b = np.zeros((S, S, 4), int); b[oy:oy+32, 8:40] = body[:S-oy]; pal = np.unique(b[b[..., 3] > 0][:, :3], axis=0)
    box = lambda t: (t[0]+8, t[1]+oy, t[2]+8, t[3]+oy); face = box(d["face"]); H = [tuple(map(int, p.split(","))) for p in d["hand"].split()]; hands = {}
    A = load(f"{SRC}/anim/{cid}.png").astype(int); raw = {n: np.roll(A[:, i*48:i*48+48], 3, 0) for i, n in enumerate(FRAMES[4:-1])}      # 띠의 발바닥은 41줄, 여기는 44줄
    out = {"idle0": b, "walk0": b}; hands["idle0"] = hands["walk0"] = np.array((H[0][0], H[0][1]+3))
    waist = oy+24; o = b.copy(); o[1:waist+1] = b[:waist]; o[0] = 0; out["idle1"] = o; hands["idle1"] = hands["idle0"]+(0, 1)                       # 숨쉬기: 허리 한 줄을 접는다
    o = b.copy(); lit = [tuple(c) for c in b[face[1]:face[3]+1, face[0]:face[2]+1].reshape(-1, 4) if c[0] > 100 and c[0] > c[2]+15]; skin = max(set(lit), key=lit.count)                                                                                    # 깜빡임: 살색으로 덮고 아랫줄에 속눈썹
    for e in d["eyes"]:
        x0, y0, x1, y1 = box(e); E = b[y0-1:y1+1, x0:x1+1].reshape(-1, 4); dark = E[lum(E).argmin()]; o[y0-1:y1+1, x0:x1+1] = skin; o[y1, x0:x1+1] = dark
    out["blink"] = o; hands["blink"] = hands["idle0"]
    for n, f in raw.items():
        for w, x0, x1 in d.get("cut", []):
            if w == n: f[:, x0:x1] = 0
        f = snap(biggest(f), pal)
        if n.startswith("walk") or n in d.get("keep", "").split():
            dx, dy = find_head(b, f, face); x0, y0, x1, y1 = face; f[y0+dy:y1+1+dy, x0+dx:x1+1+dx] = b[y0:y1+1, x0:x1+1]
        if n.startswith("walk"): hands[n] = hands["idle0"]+(min(dx, 2), dy)
        else:
            lift = BASE-1-np.nonzero(f[..., 3].any(1))[0].max(); f = np.roll(f, lift, 0)                                                         # 뛰는 장면도 발을 땅에 — 높이는 게임이 준다
            k = FRAMES[11:17].index(n)+1 if n in FRAMES[11:17] else 0; hands[n] = np.array((H[k][0], H[k][1]+3+lift))
        out[n] = f
    near = [b[hands["idle0"][1]+j, hands["idle0"][0]+i] for j in (-1, 0, 1) for i in (-1, 0, 1)]; near = [c for c in near if c[3] and lum(c) > 60] or [skin]; near.sort(key=lum)
    out["hand"] = fist(near[-1], near[len(near)//2] if len(near) > 1 else near[-1]*(.8, .75, .75, 1), pal[lum(pal).argmin()])
    return [cloth(out[n].astype(int), d["cloth"]) for n in FRAMES], hands

def fist(light, mid, dark):
    o = np.zeros((S, S, 4), int); c = S//2
    for j, l in enumerate(("###", "#lmm#", "#mmm#", "###")):
        for i, k in enumerate(l): o[c-2+j, c-(len(l)//2)+i] = (*{"#": dark, "l": light, "m": mid}[k][:3], 255)
    return o

# ── 무기 ── art-src/weapons.png 안의 자리(x0, y0, x1, y1)와 쥐는 점 g(그림 좌표). k = 배율, cut = 뺄 줄, dup = 되풀이해 길게 할 줄, flip = 좌우 뒤집기
W = {
"shortsword": dict(box=(33, 4, 45, 33), g=(38.5, 27.5), cut=(10, 16)), "greatsword": dict(box=(83, 0, 97, 48), g=(89.5, 38), cut=(8, 17)), "axe": dict(box=(131, 0, 145, 32), g=(141.5, 21), flip=1),
"spear": dict(box=(162, 0, 171, 32), g=(166.5, 24), dup=(20, 30)), "warhammer": dict(box=(4, 37, 21, 64), g=(12.5, 57), dup=(55, 61)), "dagger": dict(box=(111, 50, 119, 74), g=(115.5, 69), cut=(55, 60)),
"rapier": dict(box=(134, 37, 147, 75), g=(140.5, 69), cut=(44, 50)), "hook": dict(box=(132, 77, 150, 102), g=(140.5, 92), k=.85), "bow": dict(box=(240, 32, 250, 75), g=(246.5, 53.5), k=.74),
"crossbow": dict(box=(0, 70, 26, 96), g=(12.5, 88), k=.76), "bomb": dict(box=(56, 77, 73, 96), g=(64, 89), k=.8), "lute": dict(box=(32, 128, 46, 158), g=(38.5, 145), k=.8), "shield": dict(box=(53, 128, 76, 158), g=(64, 142), k=.66),
"firestaff": dict(box=(186, 74, 200, 96), g=(192, 98), dup=(88, 96)), "icestaff": dict(box=(7, 102, 19, 128), g=(12, 128), dup=(116, 126)), "stormrod": dict(box=(83, 101, 96, 128), g=(89, 128), dup=(118, 128)),
"sunscepter": dict(box=(134, 102, 148, 128), g=(140, 129), dup=(118, 128)), "bonestaff": dict(box=(185, 103, 199, 128), g=(192, 128), dup=(116, 126)), "arrow": dict(box=(162, 129, 171, 157), g=(166.5, 143), k=.7), "bolt": dict(box=(214, 129, 223, 157), g=(218.5, 143), k=.55),
}
def weapon(A, w):
    """32방향으로 돌린 그림들. 검은 테두리는 벗겨 내고 돌린 뒤 다시 두른다"""
    x0, y0, x1, y1 = w["box"]; a = A[y0:y1, x0:x1]; gx, gy = int(w["g"][0])-x0, int(w["g"][1])-y0; rows = list(range(y1-y0))
    if "cut" in w: p, q = w["cut"]; rows = [r for r in rows if not p <= r+y0 < q]; gy -= q-p
    if "dup" in w: p, q = w["dup"]; i = q-y0; rows[i:i] = range(p-y0, q-y0)
    a = a[rows].copy(); gr = a[..., 1] > a[..., 0]*1.2; gr &= a[..., 1] > a[..., 2]*1.6; a[gr] = (255, 214, 92, 255)      # 불꽃에 섞인 초록은 노랑으로
    if w.get("flip"): a = a[:, ::-1]; gx = a.shape[1]-1-gx
    solid = np.pad(a[..., 3] > 127, 1); rim = solid[1:-1, 1:-1] & ~(solid[:-2, 1:-1] & solid[2:, 1:-1] & solid[1:-1, :-2] & solid[1:-1, 2:]); m = a[..., 3] > 127; m &= ~(rim & (lum(a) < 45))
    pal, idx = np.unique(a[m], axis=0, return_inverse=True); pal = np.vstack([[[0, 0, 0, 255]], pal]); I = np.full(m.shape, -1, np.int16); I[m] = idx.ravel()+1; k = w.get("k", 1.)
    R = int(np.ceil(max(np.hypot(x-gx, y-gy) for x in (0, a.shape[1]) for y in (0, a.shape[0]))*k))+2; out = []
    for p in spin(I, gx, gy, R, np.arange(32)*np.pi/16, k, 6 if k == 1 else 5): o = np.zeros((*p.shape, 4), int); o[p >= 0] = pal[p[p >= 0]]; out.append(o)
    return out

# ── 우두머리·해골 (고른 그림이 나오기 전까지 옛 도트를 1.5배로) ──
KEYS = "#abcdsomxyzeiwgGlLqrtuvnNRPfFkBYOV"; IDX = {c: i for i, c in enumerate(KEYS)}
FIX = dict(g="d8ab3e", G="99691f", l="94613a", L="5c3a26", q="dfe3e6", r="9ea6b0", t="626b7a", u="f0e8d8", v="b8aea6", n="6f4630", N="46281f", R="b8322f",
           P="843f49", f="85552f", F="54331f", k="000000", B="8fd0ea", Y="f5e08a", O="d8742f", V="9a5cd0", w="ffffff", x=158, y=100, z=62); FIX["#"] = "000000"      # x·y·z = 구단 천의 밝기
LOOK = dict(skeleton="ffffff e8e6ee b9b6cb 85829f ffe3c6 f4a878 b0553c 6a1b2e e8483e", puppet="fff0a0 fbcf58 dd9638 a5602c ffe3c6 f4a878 b0553c 6b3a1a f2b43c", beast="6d5a78 453a55 2e2640 1d1829 f3bd8c d2844f 88422c 6a1b2e e8483e",
            queen="ffffff d3dcf2 98a5cd 666f9e f6e6e6 d8a9b5 97607a 27357c 4f9af0", king="ffc05c f98a38 d15a28 8f3426 f3bd8c d2844f 88422c 6b3a1a f2b43c")
BOSS_HAND = dict(idle0=(9, -13), wind=(-2, -21), strike=(20, -13), hurt=(8, -10), cast=(5, -30), win=(10, -24), cheer=(10, -22))                                   # 발바닥 가운데 기준

def grid(s): r = s.strip("\n").split("\n"); w = max(map(len, r)); return [l.ljust(w, ".") for l in r]
def raw(rows): return np.array([[-1 if c == "." else IDX[c] for c in l] for l in rows], np.int8)

def face(rows, shut=False, wow=False):
    """'1'·'2' 자리에 똑같은 얼굴을 찍는다: 눈 2x2 두 개(간격 2) · 뺨 그늘 · 입"""
    R = [list(l) for l in rows]
    for y, l in enumerate(rows):
        for x, c in enumerate(l):
            if c not in "12": continue
            for dx in (0, 4) if c == "1" else (0,):
                if R[y][x+dx] in "gBku": continue
                R[y][x+dx], R[y][x+dx+1], R[y+1][x+dx], R[y+1][x+dx+1] = "ssee" if shut else "wewi"
            for dx, k in ((-1, "o"), (0, "o"), (3, "m"), (5, "o"), (6, "o")):
                if R[y+2][x+dx] in "so": R[y+2][x+dx] = k
            if wow and y+3 < len(R) and R[y+3][x+3] in "so": R[y+3][x+3] = "m"
            return ["".join(r) for r in R]
    if shut:                                            # 눈을 직접 찍은 우두머리·해골
        for y in range(len(R)-1):
            for x in range(len(R[0])-1):
                if R[y][x] == "w" and R[y][x+1] == "e": R[y][x] = R[y][x+1] = "s"; R[y+1][x] = R[y+1][x+1] = "e"
    return ["".join(r) for r in R]

def put(c, a, x, y):
    for j, i in np.argwhere(a >= 0):
        if 0 <= y+j < c.shape[0] and 0 <= x+i < c.shape[1]: c[y+j, x+i] = a[j, i]

def outline(a):
    m = a >= 0; e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    o = a.copy(); o[e & ~m] = 0; return o

def epx(a):
    """Scale2x: 도트 모양을 지키며 두 배"""
    p = np.pad(a, 1, mode="edge"); C = p[1:-1, 1:-1]; U, D, L, R = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; o = np.repeat(np.repeat(a, 2, 0), 2, 1)
    k = (U != D) & (L != R)
    o[::2, ::2] = np.where(k & (L == U), L, C); o[::2, 1::2] = np.where(k & (U == R), R, C); o[1::2, ::2] = np.where(k & (L == D), L, C); o[1::2, 1::2] = np.where(k & (D == R), R, C); return o

def spin(a, gx, gy, R, turns, z=1.5, need=8):
    """z 배로 키워 돌린다: 안쪽만 8배로 키워 칸마다 가장 많은 색(16점 가운데 need 점 넘게) -> 외곽선은 마지막에. (gx, gy) 가 칸 가운데"""
    h, w = a.shape; b = epx(epx(epx(a))); k = ((np.arange(2*R*4)+.5)/4-R)/z; X, Y = np.meshgrid(k, k); out = []
    for t in turns:
        c, s = np.cos(t), np.sin(t); U = (X*c+Y*s+gx)*8; V = (-X*s+Y*c+gy)*8; ok = (U >= 0) & (V >= 0) & (U < w*8) & (V < h*8)
        p = np.full(X.shape, -1, a.dtype); p[ok] = b[V[ok].astype(int), U[ok].astype(int)]; p = p.reshape(2*R, 4, 2*R, 4).transpose(0, 2, 1, 3).reshape(2*R, 2*R, 16)
        o = np.full((2*R, 2*R), -1, a.dtype)
        for y, x in np.argwhere((p >= 0).sum(2) >= need): o[y, x] = np.bincount(p[y, x][p[y, x] >= 0]).argmax()
        out.append(outline(o))
    return out

def boss(cid):
    d = BOSSES[cid]; Z = 48; big = 0 if cid == "skeleton" else 1; head, torso = grid(d["head"]), grid(d["torso"]); T = raw(torso); hh, th = len(head), len(torso)
    fw, fh, bx, fx = ((3, 3, 6, 13) if big else (2, 2, 5, 8)) if cid != "queen" else (2, 1, 8, 14)
    a, b = "uu" if cid == "skeleton" else d.get("legs", "nN"); cx = bx+(fx+fw-bx)/2; ox = int(Z/2-cx); base = Z-4
    H = {k: raw(face(head, shut=k == "shut", wow=k == "wow")) for k in ("open", "shut", "wow")}
    x1 = next((l.index("1") for l in head if "1" in l), 5); back = 5-x1
    col = np.arange(T.shape[1]); hair = np.isin(T, [IDX[c] for c in "abcd"]) | (T >= 0) & (col < d.get("veil", 0))
    tail = np.where(hair, T, -1); nape = np.where(hair & (col < 7), IDX["d"], -1); T = np.where(hair, -1, T)
    def pose(hx=0, hy=0, tx=0, ty=0, B=(0, 0), F=(0, 0), eye="open"):
        c = np.full((Z, Z), -1, np.int8); ty0 = base-fh-th+ty
        for (dx, dy), x in ((B, bx), (F, fx)):
            for y in range(ty0+th-1, base+dy):
                for k in range(fw): c[y, ox+x+dx+k] = IDX[b if y == base+dy-1 else a]
        put(c, nape, ox+tx, ty0); put(c, tail, ox+tx+back, ty0); put(c, T, ox+tx, ty0); put(c, H[eye], ox+hx+back, ty0-hh+hy); return c
    L = 1+big; W = [pose(B=(-L, 0), F=(L, -1)), pose(ty=-1), pose(B=(-L, -1), F=(L, 0)), pose(ty=-1, hy=1)]
    P = [pose(), pose(hy=1), pose(eye="shut"), *(W[i//2] for i in range(8)), pose(hx=-L, hy=1, B=(-L, 0)), pose(hx=L, hy=1, tx=L, B=(-L, 0), F=(2*L, 0)), pose(hx=-2*L, tx=-L, F=(1, -1), eye="shut"),
         pose(hy=-1 if th > 3 else 0, eye="shut"), pose(eye="wow"), pose(eye="wow"), pose(hx=-2*L, tx=-L, F=(1, -1), eye="shut")]
    lay = np.rot90(pose(eye="shut"), 1); ys, xs = np.nonzero(lay >= 0); l2 = np.full((Z, Z), -1, np.int8)
    put(l2, lay[ys.min():ys.max()+1, xs.min():xs.max()+1], (Z-(xs.max()-xs.min()+1))//2, base-(ys.max()-ys.min()+1)); P.append(l2)
    hand = np.full((Z, Z), -1, np.int8); hand[23:25, 23:25] = IDX["u"] if cid == "skeleton" else IDX["s"]; R = 36
    n = 72; out = []
    for p in P:                                          # 발바닥(44줄)이 72칸의 68줄에 오게
        out.append(spin(p, Z/2, base-(68-R)/1.5, R, [0])[0])
    out.append(spin(hand, 24, 24, R, [0])[0]); pal = LOOK[cid]; k = 1.0 if big else .7
    return [paint(p, pal) for p in out], {f: (np.array(BOSS_HAND.get(f, BOSS_HAND["idle0"]))*k).round().astype(int) for f in FRAMES}

def paint(a, look=LOOK["puppet"]):
    lut = {**FIX, **dict(zip("abcdsomei", look.split()))}; o = np.zeros((*a.shape, 4), int)
    for c, i in IDX.items(): v = lut[c]; o[a == i] = (v, v, v, CLOTH) if isinstance(v, int) else (*RGB(v), 255)
    return o

def sheet(P, cols):
    z = P[0].shape[0]; c = np.zeros((-(-len(P)//cols)*z, cols*z, 4), np.uint8)
    for i, p in enumerate(P): c[i//cols*z:i//cols*z+z, i % cols*z:i % cols*z+z] = p
    return c

def show(a, club=(31, 90, 96)):
    o = a.copy(); m = a[..., 3] == CLOTH; o[m] = np.clip(np.concatenate([np.array(club)*(a[m][:, :1]/92.), np.full((m.sum(), 1), 255)], 1), 0, 255); return Image.fromarray(o)

def main():
    os.makedirs(OUTDIR, exist_ok=True); pv = os.environ.get("PREVIEW"); J = dict(frames=FRAMES, club={k: v.split() for k, v in CLUB.items()}, cloth=DYE, chars={})
    for cid in (*C, *BOSSES):
        P, hands = hero(cid) if cid in C else boss(cid); z = P[0].shape[0]; sh = sheet(P, len(P)); Image.fromarray(sh).save(f"{OUTDIR}/{cid}.png"); ys = np.nonzero(P[0][..., 3].any(1))[0]
        J["chars"][cid] = dict(size=z, top=int(z-4-ys.min()), hand=[[int(v) for v in (hands.get(f, hands["idle0"])-((S//2, BASE) if cid in C else (0, 0)))] for f in FRAMES[:-1]])
        if pv: im = show(sh); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*3, im.height*3), 0).save(f"{pv}/{cid}.png")
    A = load(f"{SRC}/weapons.png").astype(int)
    for wid, w in W.items():
        P = weapon(A, w)
        if wid == "shield": teal = [p[..., 1] > p[..., 0]*1.35 for p in P]; P = [np.where(t[..., None] & (p[..., 3:] > 0), np.stack([p[..., :3].max(-1)]*3+[np.full(t.shape, CLOTH)], -1), p) for p, t in zip(P, teal)]
        sh = sheet(P, 8); Image.fromarray(sh).save(f"{OUTDIR}/w_{wid}.png")
        if pv: z = P[0].shape[0]; im = show(sh[:z, :5*z]); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*4, im.height*4), 0).save(f"{pv}/w_{wid}.png")
    json.dump(J, open(f"{OUTDIR}/chars.json", "w"), separators=(",", ":")); print(len(J["chars"]), "명", len(W), "무기")

if __name__ == "__main__": main()
