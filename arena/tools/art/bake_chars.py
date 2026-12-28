"""art-src/body·anim·weapons.png·weapons_boss.png (고른 도트) -> assets/chars/*.png + chars.json.
고른 그림은 그대로 쓴다. 움직임에서 흔들리는 얼굴만 원본 얼굴로 덮고, 떨어진 잡티를 지우고, 색을 원본 색표에 맞춘다.
구단 색으로 바뀌는 천은 알파 200 + R = 밝기로 적는다 (char.gdshader 가 칠한다). 나머지는 진짜 색.
실행: python3 bake_chars.py  (PREVIEW=<폴더> 면 확대 시트도 저장)"""
import json, os, numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)); SRC = f"{HERE}/../../art-src"; OUTDIR = f"{HERE}/../../assets/chars"
FRAMES = ["idle0", "idle1", "blink", *(f"walk{i}" for i in range(8)), "wind", "strike", "hurt", "cast", "win", "cheer", "fall", "down", "hand"]
CLOTH = 200
CLUB = dict(teal="6fe3cf 21a39f 14697c", coral="ffa07c ec5450 a92c50", royal="7fc0ff 3c74e6 2b429e", gold="ffe27a f0a92e ad6226",      # UI 색 밝음·기본·어두움
            violet="cf9cff 8d55dd 57349a", leaf="bfe86a 5cb23e 2c7444", rose="ffc0d4 f0709c a83a74", slate="a8b4cc 66718e 3c4460")
DYE = dict(teal="1f5a60", coral="9a2f2c", royal="2c4e9c", gold="b07a22", violet="613c8c", leaf="4c6e2c", rose="a84a6c", slate="5a6272")             # 캐릭터 옷감 색
RGB = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

# ── 고른 18명 + 우두머리 4종 + 해골 병사 (우두머리는 원본 56칸 -> 72칸, 나머지는 32 -> 48) ── cloth = 구단 색이 되는 청록들 · face = 얼굴 상자(32칸 그림 좌표) · eyes = 깜빡일 눈 상자들
# hand = 앞손 자리(48칸, 발바닥 41줄): 대기·준비·타격·맞음·시전·승리·환호. cut = 움직임 그림에서 지울 곳(장면, x0, x1) · keep = 원본 얼굴로 덮을 장면
C = {
"guard":    dict(face=(14, 12, 21, 17), eyes=[(14, 13, 16, 14), (20, 13, 20, 14)], hand="29,33 31,28 32,32 28,33 32,15 32,15 33,26", cloth="1c5259 173a44"),
"sword":    dict(face=(15, 9, 20, 14), eyes=[(16, 10, 17, 11), (20, 10, 20, 11)], hand="30,32 31,14 31,33 30,26 31,14 31,14 34,24", cloth="245562 193c45"),
"berserk":  dict(face=(13, 13, 20, 18), eyes=[(13, 13, 15, 15), (19, 13, 20, 15)], hand="29,34 31,25 29,32 29,26 33,17 33,17 34,25", keep="wind", cloth="1d5758 162b31"),
"spear":    dict(face=(15, 12, 20, 17), eyes=[(15, 13, 16, 14), (19, 13, 20, 14)], hand="29,34 29,33 30,32 29,31 32,32 32,32 32,31", cloth="1f6266 1b3e3f 122f34"),
"hammer":   dict(face=(14, 7, 22, 13), eyes=[(15, 9, 17, 10), (22, 9, 22, 10)], hand="33,32 33,14 36,31 31,31 33,14 34,10 38,18", keep="strike", cloth="28666d 17565c"),
"monk":     dict(face=(13, 10, 21, 16), eyes=[(14, 11, 16, 13), (20, 11, 21, 13)], hand="33,27 31,29 37,25 31,29 34,15 34,15 35,26", cloth="1b5352"),
"rogue":    dict(face=(14, 10, 20, 15), eyes=[(14, 11, 15, 13), (19, 11, 20, 13)], hand="29,33 29,32 30,31 28,31 30,13 30,13 32,23", cloth="1a555a 18474d 0f3941 07252e"),
"duelist":  dict(face=(14, 11, 19, 17), eyes=[(14, 12, 15, 14), (18, 12, 19, 13)], hand="30,33 32,30 33,30 29,27 30,15 30,15 33,24", keep="strike", cloth="175f61 13454a 123137"),
"archer":   dict(face=(15, 12, 19, 16), eyes=[(15, 13, 16, 14), (19, 13, 19, 14)], hand="29,34 31,28 32,31 28,28 30,16 30,16 32,23", cloth="47736d 326665 255455 184141"),
"crossbow": dict(face=(15, 11, 20, 15), eyes=[(15, 12, 16, 12), (19, 12, 20, 13)], hand="29,34 29,31 30,32 29,28 29,13 29,13 32,16", cloth="2e575c 23494f 122c34"),
"bomber":   dict(face=(14, 11, 19, 17), eyes=[(14, 12, 15, 14)], hand="29,34 11,23 36,30 29,28 29,6 30,5 31,6", cloth="2e7a71 245f56 2a493c"),
"trapper":  dict(face=(14, 12, 20, 17), eyes=[(14, 13, 14, 14), (20, 13, 20, 14)], hand="29,34 14,31 34,28 27,30 32,17 32,19 34,25", cloth="235456 204b4e 1c353a", cut=[("wind", 0, 13), ("strike", 36, 48)]),
"pyro":     dict(face=(14, 10, 20, 15), eyes=[(14, 11, 16, 12), (19, 11, 20, 12)], hand="29,33 30,17 36,28 28,27 30,17 30,17 31,24", cloth="225856 1c4743 1b2e30 14272c"),
"cryo":     dict(face=(14, 10, 19, 15), eyes=[(14, 11, 15, 13), (18, 11, 19, 12)], hand="29,33 31,11 34,25 30,32 31,12 31,12 32,12", keep="strike", cloth="275d68 34515c 19343e"),
"storm":    dict(face=(15, 9, 21, 12), eyes=[], hand="30,33 32,18 37,28 30,33 32,12 32,12 33,20", cloth="356669 2b5559 1b474c 123338"),
"priest":   dict(face=(14, 10, 20, 16), eyes=[(14, 11, 15, 13), (19, 11, 20, 13)], hand="29,31 32,14 35,31 27,26 33,16 32,12 31,21", cloth="1e7f65 0c7259 0e3f36 11302e"),
"bard":     dict(face=(13, 9, 20, 15), eyes=[], hand="28,33 28,32 28,32 27,30 30,14 30,14 32,27", keep="wind strike", cloth="296865 1f5f5f 265746 1d5353 062f35"),
"necro":    dict(face=(14, 10, 19, 16), eyes=[(14, 11, 15, 13), (18, 11, 19, 13)], hand="29,33 31,25 31,31 30,32 31,20 31,20 31,25", cloth="225856 173f41"),
"skeleton": dict(face=(12, 11, 21, 16), eyes=[], hand="29,33 31,16 34,32 29,33 31,16 31,16 30,16", cloth="08333b 0b1b21 1f4f51 286263 365f67"),
"puppet":   dict(face=(22, 11, 35, 26), eyes=[], hand="51,54 45,16 54,47 51,41 45,16 45,16 45,16", cloth="05242b 1a4749", big=1),
"beast":    dict(face=(32, 13, 40, 25), eyes=[], hand="55,49 16,13 60,42 54,43 18,13 16,13 18,13", cloth="101e1f 264745", big=1),
"queen":    dict(face=(25, 22, 32, 29), eyes=[(26, 25, 27, 26), (30, 25, 31, 26)], hand="43,48 45,31 45,42 43,43 45,31 45,31 45,31", cloth=""),                   # 얼음빛 드레스는 구단 색으로 물들이지 않는다
"king":     dict(face=(28, 21, 35, 29), eyes=[], hand="51,54 48,16 61,44 50,57 48,16 48,16 48,16", cloth="152728 224445 284d4e", big=1),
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
    d = C[cid]; body = load(f"{SRC}/body/{cid}.png").astype(int); n0 = len(body); S = n0+16; BASE = S-4; ys = np.nonzero(body[..., 3].any(1))[0]; oy = BASE-1-ys.max()
    b = np.zeros((S, S, 4), int); b[oy:oy+n0, 8:8+n0] = body[:S-oy]; pal = np.unique(b[b[..., 3] > 0][:, :3], axis=0)
    box = lambda t: (t[0]+8, t[1]+oy, t[2]+8, t[3]+oy); face = box(d["face"]); H = [tuple(map(int, p.split(","))) for p in d["hand"].split()]; hands = {}
    A = load(f"{SRC}/anim/{cid}.png").astype(int); raw = {n: np.roll(A[:, i*S:i*S+S], 3, 0) for i, n in enumerate(FRAMES[4:-1])}      # 띠의 발바닥은 세 칸 위
    out = {"idle0": b, "walk0": b}; hands["idle0"] = hands["walk0"] = np.array((H[0][0], H[0][1]+3))
    waist = oy+n0*3//4; o = b.copy(); o[1:waist+1] = b[:waist]; o[0] = 0; out["idle1"] = o; hands["idle1"] = hands["idle0"]+(0, 1)                       # 숨쉬기: 허리 한 줄을 접는다
    o = b.copy(); lit = [tuple(c) for c in b[face[1]:face[3]+1, face[0]:face[2]+1].reshape(-1, 4) if c[0] > 100 and c[0] > c[2]+15]; skin = max(set(lit), key=lit.count, default=None)                                                                                    # 깜빡임: 살색으로 덮고 아랫줄에 속눈썹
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
    near = [b[hands["idle0"][1]+j, hands["idle0"][0]+i] for j in (-1, 0, 1) for i in (-1, 0, 1)]; near = [c for c in near if c[3] and lum(c) > 60] or [np.array(skin)]; near.sort(key=lum)
    out["hand"] = fist(near[-1], near[len(near)//2] if len(near) > 1 else near[-1]*(.8, .75, .75, 1), pal[lum(pal).argmin()], S, d.get("big"))
    return [cloth(out[n].astype(int), d["cloth"]) for n in FRAMES], {k: v-(S//2, BASE) for k, v in hands.items()}

def fist(light, mid, dark, S, big):
    o = np.zeros((S, S, 4), int); c = S//2
    for j, l in enumerate(("#####", "#lllmm#", "#llmm##", "#lmmmm#", "#mmm###", "#mmmmm#", "#####") if big else ("###", "#lmm#", "#mmm#", "###")):
        for i, k in enumerate(l): o[c-(3 if big else 2)+j, c-(len(l)//2)+i] = (*{"#": dark, "l": light, "m": mid}[k][:3], 255)
    return o

# ── 무기 ── art-src/weapons.png (boss = weapons_boss.png) 안의 자리(x0, y0, x1, y1)와 쥐는 점 g(그림 좌표). k = 배율, cut = 뺄 줄, dup = 되풀이해 길게 할 줄, flip = 좌우 뒤집기
W = {
"shortsword": dict(box=(33, 4, 45, 33), g=(38.5, 27.5), cut=(10, 16)), "greatsword": dict(box=(83, 0, 97, 48), g=(89.5, 38), cut=(8, 17)), "axe": dict(box=(131, 0, 145, 32), g=(141.5, 21), flip=1),
"spear": dict(box=(162, 0, 171, 32), g=(166.5, 24), dup=(20, 30)), "warhammer": dict(box=(4, 37, 21, 64), g=(12.5, 57), dup=(55, 61)), "dagger": dict(box=(111, 50, 119, 74), g=(115.5, 69), cut=(55, 60)),
"rapier": dict(box=(134, 37, 147, 75), g=(140.5, 69), cut=(44, 50)), "hook": dict(box=(132, 77, 150, 102), g=(140.5, 92), k=.85), "bow": dict(box=(240, 32, 250, 75), g=(246.5, 53.5), k=.74),
"crossbow": dict(box=(0, 70, 26, 96), g=(12.5, 88), k=.76), "bomb": dict(box=(56, 77, 73, 96), g=(64, 89), k=.8), "lute": dict(box=(32, 128, 46, 158), g=(38.5, 145), k=.8), "shield": dict(box=(53, 128, 76, 158), g=(64, 142), k=.66),
"firestaff": dict(box=(186, 74, 200, 96), g=(192, 98), dup=(88, 96)), "icestaff": dict(box=(7, 102, 19, 128), g=(12, 128), dup=(116, 126)), "stormrod": dict(box=(83, 101, 96, 128), g=(89, 128), dup=(118, 128)),
"sunscepter": dict(box=(134, 102, 148, 128), g=(140, 129), dup=(118, 128)), "bonestaff": dict(box=(185, 103, 199, 128), g=(192, 128), dup=(116, 126)), "bossblade": dict(boss=1, box=(37, 4, 60, 125), g=(48, 104), k=.6, cut=(13, 30)), "bossaxe": dict(boss=1, box=(195, 3, 254, 125), g=(224, 103), k=.55, cut=(52, 78)),
"frostscepter": dict(boss=1, box=(5, 130, 28, 254), g=(16, 230), k=.6, cut=(185, 217)), "lionhammer": dict(boss=1, box=(192, 133, 224, 255), g=(208, 232), k=.7, cut=(182, 218)),
"arrow": dict(box=(162, 129, 171, 157), g=(166.5, 143), k=.7), "bolt": dict(box=(214, 129, 223, 157), g=(218.5, 143), k=.55),
}
def weapon(w):
    """32방향으로 돌린 그림들. 검은 테두리는 벗겨 내고 돌린 뒤 다시 두른다"""
    x0, y0, x1, y1 = w["box"]; a = load(f"{SRC}/weapons{'_boss' if w.get('boss') else ''}.png").astype(int)[y0:y1, x0:x1]; gx, gy = int(w["g"][0])-x0, int(w["g"][1])-y0; rows = list(range(y1-y0))
    if "cut" in w: p, q = w["cut"]; rows = [r for r in rows if not p <= r+y0 < q]; gy -= q-p
    if "dup" in w: p, q = w["dup"]; i = q-y0; rows[i:i] = range(p-y0, q-y0)
    a = a[rows].copy(); gr = a[..., 1] > a[..., 0]*1.2; gr &= a[..., 1] > a[..., 2]*1.6; a[gr] = (255, 214, 92, 255)      # 불꽃에 섞인 초록은 노랑으로
    if w.get("flip"): a = a[:, ::-1]; gx = a.shape[1]-1-gx
    solid = np.pad(a[..., 3] > 127, 1); rim = solid[1:-1, 1:-1] & ~(solid[:-2, 1:-1] & solid[2:, 1:-1] & solid[1:-1, :-2] & solid[1:-1, 2:]); m = a[..., 3] > 127; m &= ~(rim & (lum(a) < 45))
    pal, idx = np.unique(a[m], axis=0, return_inverse=True); pal = np.vstack([[[0, 0, 0, 255]], pal]); I = np.full(m.shape, -1, np.int16); I[m] = idx.ravel()+1; k = w.get("k", 1.)
    R = int(np.ceil(max(np.hypot(x-gx, y-gy) for x in (0, a.shape[1]) for y in (0, a.shape[0]))*k))+2; out = []
    for p in spin(I, gx, gy, R, np.arange(32)*np.pi/16, k, 6 if k == 1 else 5): o = np.zeros((*p.shape, 4), int); o[p >= 0] = pal[p[p >= 0]]; out.append(o)
    return out

def outline(a):
    m = a >= 0; e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    o = a.copy(); o[e & ~m] = 0; return o

def epx(a):
    """Scale2x: 도트 모양을 지키며 두 배"""
    p = np.pad(a, 1, mode="edge"); C = p[1:-1, 1:-1]; U, D, L, R = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; o = np.repeat(np.repeat(a, 2, 0), 2, 1)
    k = (U != D) & (L != R)
    o[::2, ::2] = np.where(k & (L == U), L, C); o[::2, 1::2] = np.where(k & (U == R), R, C); o[1::2, ::2] = np.where(k & (L == D), L, C); o[1::2, 1::2] = np.where(k & (D == R), R, C); return o

def spin(a, gx, gy, R, turns, z, need):
    """z 배로 키워 돌린다: 안쪽만 8배로 키워 칸마다 가장 많은 색(16점 가운데 need 점 넘게) -> 외곽선은 마지막에. (gx, gy) 가 칸 가운데"""
    h, w = a.shape; b = epx(epx(epx(a))); k = ((np.arange(2*R*4)+.5)/4-R)/z; X, Y = np.meshgrid(k, k); out = []
    for t in turns:
        c, s = np.cos(t), np.sin(t); U = (X*c+Y*s+gx)*8; V = (-X*s+Y*c+gy)*8; ok = (U >= 0) & (V >= 0) & (U < w*8) & (V < h*8)
        p = np.full(X.shape, -1, a.dtype); p[ok] = b[V[ok].astype(int), U[ok].astype(int)]; p = p.reshape(2*R, 4, 2*R, 4).transpose(0, 2, 1, 3).reshape(2*R, 2*R, 16)
        o = np.full((2*R, 2*R), -1, a.dtype)
        for y, x in np.argwhere((p >= 0).sum(2) >= need): o[y, x] = np.bincount(p[y, x][p[y, x] >= 0]).argmax()
        out.append(outline(o))
    return out

def sheet(P, cols):
    z = P[0].shape[0]; c = np.zeros((-(-len(P)//cols)*z, cols*z, 4), np.uint8)
    for i, p in enumerate(P): c[i//cols*z:i//cols*z+z, i % cols*z:i % cols*z+z] = p
    return c

def show(a, club=(31, 90, 96)):
    o = a.copy(); m = a[..., 3] == CLOTH; o[m] = np.clip(np.concatenate([np.array(club)*(a[m][:, :1]/92.), np.full((m.sum(), 1), 255)], 1), 0, 255); return Image.fromarray(o)

def main():
    os.makedirs(OUTDIR, exist_ok=True); pv = os.environ.get("PREVIEW"); J = dict(frames=FRAMES, club={k: v.split() for k, v in CLUB.items()}, cloth=DYE, chars={})
    for cid in C:
        P, hands = hero(cid); z = P[0].shape[0]; sh = sheet(P, len(P)); Image.fromarray(sh).save(f"{OUTDIR}/{cid}.png"); ys = np.nonzero(P[0][..., 3].any(1))[0]
        J["chars"][cid] = dict(size=z, top=int(z-4-ys.min()), hand=[[int(v) for v in (hands.get(f, hands["idle0"]))] for f in FRAMES[:-1]])
        if pv: im = show(sh); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*3, im.height*3), 0).save(f"{pv}/{cid}.png")
    for wid, w in W.items():
        P = weapon(w)
        if wid == "shield": teal = [p[..., 1] > p[..., 0]*1.35 for p in P]; P = [np.where(t[..., None] & (p[..., 3:] > 0), np.stack([p[..., :3].max(-1)]*3+[np.full(t.shape, CLOTH)], -1), p) for p, t in zip(P, teal)]
        sh = sheet(P, 8); Image.fromarray(sh).save(f"{OUTDIR}/w_{wid}.png")
        if pv: z = P[0].shape[0]; im = show(sh[:z, :5*z]); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*4, im.height*4), 0).save(f"{pv}/w_{wid}.png")
    json.dump(J, open(f"{OUTDIR}/chars.json", "w"), separators=(",", ":")); print(len(J["chars"]), "명", len(W), "무기")

if __name__ == "__main__": main()
