"""art-src/body(고른 그림 한 장)·parts(조각 지도)·weapons.png·weapons_boss.png -> assets/chars/*.png + chars.json.
장면마다 새로 그리지 않는다. 고른 그림을 조각(머리·머리카락·몸통·망토·두 손·두 발)으로 나눠 정수 칸만 옮기므로 얼굴과 옷이 모든 장면에서 같다. 새로 그리는 것은 감은 눈·벌린 입·든 팔의 소매뿐이다.
parts 의 색: 빨강 머리 · 노랑 머리카락 · 보라 망토 · 파랑 무기 든 손 · 초록 반대 손 · 분홍/갈색 두 발 · 회색 몸통 (도트 편집기로 고치고 다시 구우면 된다)
구단 색으로 바뀌는 천은 알파 200 + R = 밝기로 적는다 (char.gdshader 가 칠한다). 나머지는 진짜 색.
실행: python3 bake_chars.py  (PREVIEW=<폴더> 면 확대 시트도 저장)"""
import json, os, numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__)); SRC = f"{HERE}/../../art-src"; OUTDIR = f"{HERE}/../../assets/chars"
FRAMES = ["idle0", "idle1", "blink", *(f"walk{i}" for i in range(8)), "wind", "strike", "hurt", "cast", "win", "cheer", "fall", "down", "hand"]
CLOTH = 200
CLUB = dict(teal="6fe3cf 21a39f 14697c", coral="ffa07c ec5450 a92c50", royal="7fc0ff 3c74e6 2b429e", gold="ffe27a f0a92e ad6226",      # UI 색 밝음·기본·어두움
            violet="cf9cff 8d55dd 57349a", leaf="bfe86a 5cb23e 2c7444", rose="ffc0d4 f0709c a83a74", slate="a8b4cc 66718e 3c4460")
DYE = dict(teal="1f5a60", coral="9a2f2c", royal="2c4e9c", gold="b07a22", violet="613c8c", leaf="4c6e2c", rose="a84a6c", slate="5a6272")             # 캐릭터 옷감 색
RGB = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

PART = {0xff4040: "head", 0xffd040: "hair", 0xa040ff: "cape", 0x40a0ff: "far", 0x40e060: "near", 0xff80c0: "legl", 0x804020: "legr", 0x808080: "torso"}

# ── 고른 18명 + 우두머리 4종 + 해골 병사 (우두머리는 원본 56칸 -> 72칸, 나머지는 32 -> 48) ── 좌표는 원본 그림 칸. cloth = 구단 색이 되는 청록들
# eyes = 감으면 살색(skin)으로 덮고 맨 아랫줄에 속눈썹을 그을 눈 상자들 · mouth = 외칠 때 벌릴 입(x0, x1, y) · sh = 어깨 · rest = 앞손 · arm = 소매 밝음·어두움·소맷부리 · glove = 손 밝음·중간·어두움 · hold = 무기 쥐는 법
# turn = 굵은 팔은 새로 그리지 않고 팔 조각을 어깨에서 돌린다
C = {
"guard":    dict(hold="swing", eyes=[(14, 12, 16, 14), (20, 12, 21, 14)], skin="f3c5ab", mouth=(17, 18, 16), sh=(20, 19), rest=(21, 22), off=(12, 24), arm="767b7c 4e5760 424243", glove="8e979f 767b7c 4e5760", cloth="1c5259 173a44"),
"sword":    dict(hold="swing", eyes=[(15, 9, 17, 11), (20, 9, 21, 11)], skin="f5d8b0", mouth=(18, 19, 13), sh=(20, 17), rest=(22, 21), arm="245562 193c45 54392c", glove="f5d8b0 f3c198 c98f6c", cloth="245562 193c45"),
"berserk":  dict(hold="swing", eyes=[(13, 13, 16, 15), (19, 13, 20, 15)], skin="e8b4a0", mouth=(16, 18, 16), sh=(20, 19), rest=(21, 24), arm="c8b09a 5e4038 5e4038", glove="f0b8a4 e59c90 b0685e", cloth="1d5758 162b31"),
"spear":    dict(hold="thrust", eyes=[(15, 13, 16, 14), (19, 12, 20, 14)], skin="f6cfb4", mouth=(17, 18, 16), sh=(20, 20), rest=(21, 24), arm="b9a98c 8f8068 5c3428", glove="f6cfb4 eebc9c b8806a", cloth="1f6266 1b3e3f 122f34"),
"hammer":   dict(hold="swing", eyes=[(15, 9, 17, 10), (22, 9, 22, 10)], skin="ebb296", sh=(24, 15), rest=(25, 23), turn=1, glove="767b84 5a5e68 3c3f4a", cloth="28666d 17565c"),
"monk":     dict(hold="punch", eyes=[(14, 11, 16, 13), (19, 11, 20, 13)], skin="f6c896", mouth=(17, 18, 15), sh=(21, 18), rest=(24, 18), arm="3a3d42 2b2d30 1c1e22", glove="9a9c9e 6c6e70 505254", cloth="1b5352"),
"rogue":    dict(hold="swing", eyes=[(14, 11, 16, 13), (19, 11, 20, 13)], skin="f2cbb0", mouth=(17, 18, 14), sh=(20, 18), rest=(21, 22), arm="5a4e4c 3c3634 a88478", glove="f2cbb0 dca890 a87868", cloth="1a555a 18474d 0f3941 07252e"),
"duelist":  dict(hold="thrust", eyes=[(14, 12, 15, 14)], skin="f3cfa0", mouth=(17, 18, 15), sh=(20, 19), rest=(22, 23), arm="5a3a3c 33242a 175f61", glove="fffaf0 dccdb8 a89a84", cloth="175f61 13454a 123137"),
"archer":   dict(hold="bow", eyes=[(14, 12, 16, 14), (19, 12, 20, 14)], skin="f3d0a8", mouth=(17, 18, 16), sh=(20, 19), rest=(21, 23), arm="6d6040 4a4228 5c3428", glove="f3d0a8 e0a888 b08060", cloth="47736d 326665 255455 184141"),
"crossbow": dict(hold="aim", eyes=[(15, 12, 16, 12), (19, 12, 20, 13)], skin="f0b494", sh=(20, 19), rest=(21, 23), arm="2e575c 23494f 122c34", glove="f6c2a4 e0a48c b07860", cloth="2e575c 23494f 122c34"),
"bomber":   dict(hold="throw", eyes=[(14, 12, 16, 14), (19, 11, 20, 13)], skin="f2bca0", mouth=(16, 18, 15), sh=(19, 19), rest=(21, 23), arm="2e7a71 245f56 1c1f22", glove="6b6466 4c4142 352c33", cloth="2e7a71 245f56 2a493c"),
"trapper":  dict(hold="swing", eyes=[(13, 13, 15, 14), (19, 13, 20, 14)], skin="b46844", sh=(20, 19), rest=(21, 25), arm="235456 1c353a 1c353a", glove="a86c54 8f5c48 5a3a30", cloth="235456 204b4e 1c353a"),
"pyro":     dict(hold="staff", eyes=[(14, 11, 16, 12), (19, 11, 20, 12)], skin="e2b09c", mouth=(16, 17, 14), sh=(20, 18), rest=(21, 22), arm="6b3232 4a2430 3a1c22", glove="ecc6b4 e0a898 b07068", cloth="225856 1c4743 1b2e30 14272c"),
"cryo":     dict(hold="staff", eyes=[(13, 11, 15, 12), (18, 11, 20, 12)], skin="f2d4c0", mouth=(16, 17, 14), sh=(20, 18), rest=(21, 22), arm="34515c 19343e dfeaee", glove="f2c8b4 d8a490 a07060", cloth="275d68 34515c 19343e"),
"storm":    dict(hold="staff", eyes=[], sh=(21, 18), rest=(22, 22), arm="356669 1b474c 123338", glove="c48a70 a8705c 7a4c40", cloth="356669 2b5559 1b474c 123338"),
"priest":   dict(hold="staff", eyes=[(14, 11, 16, 13), (19, 11, 20, 13)], skin="f5c8b4", mouth=(17, 18, 14), sh=(22, 19), rest=(21, 21), arm="efe8d8 b8b09a a87830", glove="f5c8b4 e0a284 b07a60", cloth="1e7f65 0c7259 0e3f36 11302e"),
"bard":     dict(hold="lute", eyes=[], sh=(20, 19), rest=(20, 22), arm="296865 1d5353 b09078", glove="a8603f 8a4c34 6e3a2a", cloth="296865 1f5f5f 265746 1d5353 062f35"),
"necro":    dict(hold="staff", eyes=[(14, 11, 16, 12), (18, 11, 19, 12)], skin="ecc8b8", mouth=(16, 17, 14), sh=(20, 19), rest=(21, 22), arm="5c4c40 3a2c2c 5c4c40", glove="ecc8b8 c8a494 8a6c62", cloth="225856 173f41"),
"skeleton": dict(hold="swing", eyes=[], sh=(20, 20), rest=(21, 24), arm="cfc29a 8f8468 54484a", glove="d8cfb8 b0a484 7a7058", cloth="08333b 0b1b21 1f4f51 286263 365f67"),
"puppet":   dict(hold="swing", eyes=[], sh=(40, 32), rest=(43, 45), turn=1, glove="5c5450 443e3a 2c2826", cloth="05242b 1a4749", big=1),
"beast":    dict(hold="swing", eyes=[], sh=(41, 30), rest=(47, 40), turn=1, glove="d4a088 b27b68 6e463c", cloth="101e1f 264745", big=1),
"queen":    dict(hold="staff", eyes=[(25, 25, 27, 26), (30, 25, 31, 26)], skin="d6cfd0", mouth=(28, 29, 28), sh=(32, 34), rest=(35, 39), arm="2a5e68 163a46 dfeaee", glove="f0d0c4 b8aeb0 7a7078", cloth="", big=1),                   # 얼음빛 드레스는 구단 색으로 물들이지 않는다
"king":     dict(hold="swing", eyes=[], sh=(41, 34), rest=(43, 45), turn=1, glove="6e6660 4c4844 2e2c2a", cloth="152728 224445 284d4e", big=1),
}
# 앞팔 각도(수평 앞 0도, 위가 +). None = 대기 그림의 팔 그대로, "tuck" = 허리로 당긴다
AIM = dict(swing=(46, -12), thrust=("tuck", 0), bow=(0, 0), aim=(0, 0), throw=(35, 15), staff=(46, 5), lute=(None, None), punch=("tuck", 0))

def load(p): return np.array(Image.open(p).convert("RGBA"))
def lum(c): return c[..., :3].astype(float) @ (.3, .59, .11)
def rgb(h): return [(*RGB(c), 255) for c in h.split()]

def cloth(a, hexes):
    o = a.copy(); m = np.isin(a[..., 0]*65536+a[..., 1]*256+a[..., 2], [int(h, 16) for h in hexes.split()]) & (a[..., 3] > 0)
    o[m] = np.stack([a[..., :3].max(-1)]*3+[np.full(a.shape[:2], CLOTH)], -1)[m]; return o

def hero(cid):
    d = C[cid]; src = load(f"{SRC}/body/{cid}.png").astype(int); pm = load(f"{SRC}/parts/{cid}.png").astype(int); n = len(src); S = n+16; BASE = S-4; big = d.get("big", 0); k = 1+big
    foot = np.nonzero(src[..., 3].any(1))[0].max(); oy = BASE-1-foot; waist = n*3//4; px = src[src[..., 3] > 0]; dark = tuple(px[lum(px).argmin()]); P = {v: {} for v in PART.values()}
    for y, x in np.argwhere(src[..., 3] > 0): P[PART[pm[y, x, 0]*65536+pm[y, x, 1]*256+pm[y, x, 2]]][int(x), int(y)] = tuple(src[y, x])
    torso = dict(P["torso"]); L = [P["legl"], P["legr"]]; back = {}
    for name in ("head", "far", "near", "cape", "legl", "legr"):               # 조각이 움직이면 드러날 자리: 몸통 안쪽은 옆 색으로, 가장자리는 외곽선으로 메운다
        for x, y in P[name]:
            row = [i for i in range(n) if (i, y) in P["torso"]]; a = [i for i in row if i < x]; b = [i for i in row if i > x]; gap = min([x-i for i in a]+[i-x for i in b], default=99)
            if name in ("far", "near") and a and b: torso[x, y] = P["torso"][a[-1] if x-a[-1] < b[0]-x else b[0], y]
            elif gap <= 2*k and name not in ("far", "head"): (torso if name == "near" else back)[x, y] = dark      # 다리·망토 자리는 맨 뒤에 깐다 (앞에 깔면 망토가 가려진다)
            elif any(lum(np.array(P["torso"].get(q, dark))) > 30 for q in ((x-1, y), (x+1, y), (x, y+1))): torso[x, y] = dark
    planted = not L[0] or max(y for _, y in P["torso"]) >= foot                # 옷자락이 땅에 닿으면 허리 위만 오르내린다
    rest = np.array(d["rest"]); sh = np.array(d["sh"]); face = P["head"]
    shut = dict(face); yell = dict(face)
    for x0, y0, x1, y1 in d["eyes"]:
        for x in range(x0, x1+1):
            for y in range(y0, y1+1): shut[x, y] = rgb(d["skin"])[0]
            shut[x, y1] = dark
    if "mouth" in d:
        x0, x1, y = d["mouth"]
        for x in range(x0, x1+1): yell[x, y] = (74, 20, 24, 255); yell[x, y+1] = (190, 84, 76, 255)

    def limb(a, b, t, c=None):
        """어깨 a 에서 손 b 까지 소매 + 장갑 (c = 장갑 없는 위팔의 색)"""
        m = max(abs(b-a)); up = abs(b-a)[1] >= abs(b-a)[0]; o = {}; bare = c; c = c or rgb(d["arm"])
        for i in range(m+1):
            x, y = np.round(a+(b-a)*i/m).astype(int)
            for j in range(t): o[(x+j-(t > 3), y) if up else (x, y+j-(t > 3))] = c[2] if m-i == 2 else c[0 if j < t-1 else 1]
        g = rgb(d["glove"])
        if not bare: o.update({(int(b[0])+i, int(b[1])+j): g[0 if i+j < 0 else 1 if i+j < 1 else 2] for i in (-1, 0, 1) for j in (-1, 0, 1)})
        return {**{(x+i, y+j): dark for x, y in o for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **o}

    def frame(up=0, lean=0, sway=0, legs=((0, 0), (0, 0)), arm=None, near=(0, 0), head=face, nod=(0, 0)):
        """up = 몸통을 올린 칸(-면 내려앉음) · lean = 어깨가 앞으로 나간 칸(엉덩이는 절반) · arm = 앞팔 각도 (팔 길이는 어느 장면이나 같다)"""
        f = np.zeros((S, S, 4), int); top = min(y for _, y in P["torso"]); hip = int(lean/2)
        def put(o):
            for (x, y), c in o.items():
                assert 0 <= x+8 < S and 0 <= y+oy, f"{cid}: 그림이 칸 밖으로 나감"
                if y+oy < BASE: f[y+oy, x+8] = c
        def bend(y): return hip+round((lean-hip)*min(1, max(0, (waist-y)/(waist-top))*1.3))
        def hang(o, dx, dy, flow=0):
            """매달린 조각: 붙은 곳을 따라가고 아래로 갈수록 flow 만큼 흔들린다"""
            y0, y1 = min((y for _, y in o), default=0), max((y for _, y in o), default=0); return {(x+dx+round(flow*(y-y0)/max(1, y1-y0)), y+dy): c for (x, y), c in o.items()}
        def root(o): return bend(min((y for _, y in o), default=0))
        def trunk(o): return {(x+bend(y), y if planted and y >= waist else y-up): c for (x, y), c in sorted(o.items(), key=lambda t: -t[0][1])}
        body = trunk(torso)
        if planted and up > 0: body.update({(x+bend(y), y-1): c for (x, y), c in torso.items() if y == waist})
        lift = np.array((lean, -up)); hand = rest+(root(P["far"]), -up)
        put(trunk(back)); put(hang(P["hair"], lean+nod[0], nod[1]-up, sway))
        if arm is not None:
            a = sh+lift
            if arm == "tuck": hand = a+(0, 4*k)
            else:
                v = rest-sh; r = max(np.hypot(*v), n*5/32); t = -np.radians(arm); hand = a+np.round(r*np.array((np.cos(t), np.sin(t)))).astype(int)
                if d.get("turn"): put(limb(a, a+np.round((hand-a)*.6).astype(int), 4+big, rgb(d["glove"])[1:]*2)); put(swing(t-np.arctan2(v[1], v[0]), a))
                elif d["hold"] != "punch": put(limb(a, hand, 2+big))
                else: put({q: c for q, c in limb(a, hand, 3).items() if q[0] < hand[0]})
        for i in (1, 0):                                                       # 다리는 몸통 뒤에서 엉덩이까지 비스듬히 잇는다
            l, (dx, dy) = L[i], legs[i]; y0 = min((y for _, y in l), default=0)
            put({(x+dx+round((hip-dx)*e/(3*k)), y0+dy-e): c for e in range(3*k, 0, -1) for (x, y), c in l.items() if y == y0}); put(hang(l, dx, dy))
        put(hang(P["cape"], root(P["cape"]), 0 if planted else -up, sway)); put(body)
        if arm is None or d["hold"] == "punch": put(hang(P["far"], *(hand-rest)))
        put(hang(P["near"], root(P["near"])+near[0], near[1]-up))
        gap, _ = nd.label(f[..., 3] == 0); small = np.bincount(gap.ravel()) <= 6*k*k; small[0] = False; f[small[gap]] = dark                          # 조각 사이에 갇힌 작은 틈은 외곽선으로 막는다
        put(hang(head, lean+nod[0], nod[1]-up))
        ox, oy2 = d.get("off", (0, 0)); return f, hand, np.array((ox+bend(oy2), oy2-up))
    if d.get("turn"):
        q = P["far"]; x0, y0 = min(sh[0], *(x for x, _ in q))-1, min(sh[1], *(y for _, y in q))-1; a = np.zeros((n-y0, n-x0+8, 4), int)
        for (x, y), c in q.items(): a[y-y0, x-x0] = c
    def swing(t, at):
        g = turn(a, sh[0]-x0, sh[1]-y0, [t])[0]; r = len(g)//2; return {(int(x)-r+int(at[0]), int(y)-r+int(at[1])): tuple(g[y, x]) for y, x in np.argwhere(g[..., 3] > 0)}

    s = 2*k; w, st = AIM[d["hold"]]; o = {}; t = s if len({y for _, y in P["legl"]}) > 2 else 1      # 긴 옷은 발을 조금만 벌린다
    o["idle0"] = frame(); o["idle1"] = frame(up=-1, sway=-1); o["blink"] = frame(head=shut)
    for i, (u, l, r, j) in enumerate(((0, (t, 0), (-t, 0), 1), (1, (t-1, 0), (-t, -1), 1), (0, (0, 0), (0, -1), 0), (-1, (-1, 0), (1, -1), -1), (0, (-t, 0), (t, 0), -1), (1, (-t, -1), (t-1, 0), -1), (0, (0, -1), (0, 0), 0), (-1, (1, -1), (-1, 0), 1))):
        o[f"walk{i}"] = frame(up=u, legs=(l, r), sway=-1-(i % 4 == 0)+(i % 4 == 2), near=(-j, 0))
    o["wind"] = frame(lean=-s, sway=2, legs=((-t, 0), (0, 0)), arm=w, near=(0, 0))
    o["strike"] = frame(up=-1, lean=s, sway=-3, legs=((-t, 0), (t+1, 0)), arm=st, near=(-1, -1))
    o["hurt"] = frame(lean=-s, sway=2, legs=((-1, 0), (0, 0)), near=(0, -2), head=shut, nod=(0, 1))
    o["cast"] = frame(sway=-1, legs=((-1, 0), (1, 0)), arm=50, near=(-1, -1), head=yell); o["win"] = o["cast"]
    o["cheer"] = frame(up=-1, sway=1, legs=((-1, 0), (1, 0)), arm=35, near=(-1, -2), head=shut)
    o["fall"] = frame(lean=-s, sway=2, legs=((-1, -1), (0, 0)), near=(0, -2), head=shut, nod=(0, 1))
    if not L[0]:                                                               # 바닥까지 끌리는 자락은 접어야 누웠을 때 떠 보이지 않는다
        P["cape"].clear()
        for x, y in list(back):
            if (x+1, y) not in torso: del back[x, y]
    q = np.rot90(frame(head=shut, sway=-1)[0], 1); m = q[..., 3] > 0; ys, xs = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]                        # 쓰러짐: 눈 감은 그림을 눕힌다
    o["down"] = np.roll(q, (S-1-ys.max(), S//2-(xs.min()+xs.max())//2), (0, 1)), rest, rest
    y, x = np.nonzero(src[..., 3]); assert (o["idle0"][0][y+oy, x+8] == src[y, x]).all(), f"{cid}: 조각을 다시 맞춘 대기 장면이 고른 그림과 다름"
    g = [np.array(c) for c in rgb(d["glove"])]; P20 = [fist(g[0], g[1], np.array(dark), S, big) if f == "hand" else o[f][0] for f in FRAMES]
    return [cloth(f.astype(int), d["cloth"]) for f in P20], [{f: o[f][i]+(8-S//2, oy-BASE) for f in o} for i in (1, 2)]

def fist(light, mid, dark, S, big):
    o = np.zeros((S, S, 4), int); c = S//2
    for j, l in enumerate(("#####", "#lllmm#", "#llmm##", "#lmmmm#", "#mmm###", "#mmmmm#", "#####") if big else ("###", "#lmm#", "#mmm#", "###")):
        for i, k in enumerate(l): o[c-(3 if big else 2)+j, c-(len(l)//2)+i] = (*{"#": dark, "l": light, "m": mid}[k][:3], 255)
    return o

# 방패는 줄이거나 돌리면 십자가 뭉개져서 게임 크기로, 시계방향으로 기울여 든 모양 그대로 찍는다 (외곽선은 turn 이 두른다)
STEEL = {k: (*RGB(c), 255) for k, c in dict(s="b9bcc6", m="7f8490", d="4a4f5a", t="1f5a60", u="2a6f76", T="173f44", c="e6d2ac", C="b59f7c").items()} | {" ": (0, 0, 0, 0)}
SHIELD = [" ssm      ", " suussm   ", " suuuucmmd", " suuuuctTd", "scccuctTTd", "suuucccTTd", "suuutctCCd", "muutcttTd ", "muttctTd  ", " mttcTd   ", "  mmdd    "]
# ── 무기 ── art-src/weapons.png (boss = weapons_boss.png) 안의 자리(x0, y0, x1, y1)와 쥐는 점 g(그림 좌표). k = 배율, cut = 뺄 줄, dup = 되풀이해 길게 할 줄, flip = 좌우 뒤집기
W = {
"shortsword": dict(box=(33, 4, 45, 33), g=(38.5, 27.5), cut=(10, 16)), "greatsword": dict(box=(83, 0, 97, 48), g=(89.5, 38), cut=(8, 17)), "axe": dict(box=(131, 0, 145, 32), g=(141.5, 21), flip=1),
"spear": dict(box=(162, 0, 171, 32), g=(166.5, 24), dup=(20, 30)), "warhammer": dict(box=(4, 37, 21, 64), g=(12.5, 57), dup=(55, 61)), "dagger": dict(box=(111, 50, 119, 74), g=(115.5, 69), cut=(55, 60)),
"rapier": dict(box=(134, 37, 147, 75), g=(140.5, 69), cut=(44, 50)), "hook": dict(box=(132, 77, 150, 102), g=(140.5, 92), k=.85), "bow": dict(box=(240, 32, 250, 75), g=(246.5, 53.5), k=.74),
"crossbow": dict(box=(0, 70, 26, 96), g=(12.5, 88), k=.76), "bomb": dict(box=(56, 77, 73, 96), g=(64, 89), k=.8), "lute": dict(box=(32, 128, 46, 158), g=(38.5, 145), k=.8), "shield": dict(px=SHIELD),
"firestaff": dict(box=(186, 82, 200, 96), g=(192, 98), dup=(88, 96)), "icestaff": dict(box=(7, 102, 19, 128), g=(12, 128), dup=(116, 126)), "stormrod": dict(box=(83, 101, 96, 128), g=(89, 128), dup=(118, 128)),
"sunscepter": dict(box=(134, 102, 148, 128), g=(140, 129), dup=(118, 128)), "bonestaff": dict(box=(185, 103, 199, 128), g=(192, 128), dup=(116, 126)), "bossblade": dict(boss=1, box=(37, 4, 60, 125), g=(48, 104), k=.6, cut=(13, 30)), "bossaxe": dict(boss=1, box=(195, 3, 254, 125), g=(224, 103), k=.55, cut=(52, 78)),
"frostscepter": dict(boss=1, box=(5, 130, 28, 254), g=(16, 230), k=.6, cut=(185, 217)), "lionhammer": dict(boss=1, box=(192, 133, 224, 255), g=(208, 232), k=.7, cut=(182, 218)),
"arrow": dict(box=(162, 129, 171, 157), g=(166.5, 143), k=.7), "bolt": dict(box=(214, 129, 223, 157), g=(218.5, 143), k=.55),
}
def weapon(w):
    """32방향으로 돌린 그림들"""
    if "px" in w: a = np.array([[STEEL[c] for c in r] for r in w["px"]]); return turn(a, a.shape[1]//2, len(a)//2, np.arange(32)*np.pi/16)
    x0, y0, x1, y1 = w["box"]; a = load(f"{SRC}/weapons{'_boss' if w.get('boss') else ''}.png").astype(int)[y0:y1, x0:x1]; gx, gy = int(w["g"][0])-x0, int(w["g"][1])-y0; rows = list(range(y1-y0))
    if "cut" in w: p, q = w["cut"]; rows = [r for r in rows if not p <= r+y0 < q]; gy -= q-p
    if "dup" in w: p, q = w["dup"]; i = q-y0; rows[i:i] = range(p-y0, q-y0)
    a = a[rows].copy(); gr = a[..., 1] > a[..., 0]*1.2; gr &= a[..., 1] > a[..., 2]*1.6; a[gr] = (255, 214, 92, 255)      # 불씨에 섞인 초록은 노랑으로
    if w.get("flip"): a = a[:, ::-1]; gx = a.shape[1]-1-gx
    return turn(a, gx, gy, np.arange(32)*np.pi/16, w.get("k", 1.))

def turn(a, gx, gy, turns, k=1.):
    """(gx, gy) 가 가운데인 돌린 그림들. 검은 테두리는 벗겨 내고 돌린 뒤 다시 두른다"""
    solid = np.pad(a[..., 3] > 127, 1); rim = solid[1:-1, 1:-1] & ~(solid[:-2, 1:-1] & solid[2:, 1:-1] & solid[1:-1, :-2] & solid[1:-1, 2:]); m = a[..., 3] > 127; m &= ~(rim & (lum(a) < 45))
    pal, idx = np.unique(a[m], axis=0, return_inverse=True); pal = np.vstack([[[0, 0, 0, 255]], pal]); I = np.full(m.shape, -1, np.int16); I[m] = idx.ravel()+1
    R = int(np.ceil(max(np.hypot(x-gx, y-gy) for x in (0, a.shape[1]) for y in (0, a.shape[0]))*k))+2; out = []
    for p in spin(I, gx, gy, R, turns, k, 6 if k == 1 else 5): o = np.zeros((*p.shape, 4), int); o[p >= 0] = pal[p[p >= 0]]; out.append(o)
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
        J["chars"][cid] = dict(size=z, top=int(z-4-ys.min()), **{k: [[int(v) for v in h[f]] for f in FRAMES[:-1]] for k, h in zip(("hand", "off") if "off" in C[cid] else ("hand",), hands)})
        if pv: im = show(sh); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*3, im.height*3), 0).save(f"{pv}/{cid}.png")
    for wid, w in W.items():
        P = weapon(w)
        if wid == "shield": teal = [p[..., 1] > p[..., 0]*1.35 for p in P]; P = [np.where(t[..., None] & (p[..., 3:] > 0), np.stack([p[..., :3].max(-1)]*3+[np.full(t.shape, CLOTH)], -1), p) for p, t in zip(P, teal)]
        sh = sheet(P, 8); Image.fromarray(sh).save(f"{OUTDIR}/w_{wid}.png")
        if pv: z = P[0].shape[0]; im = show(sh[:z, :5*z]); bg = Image.new("RGB", im.size, "#b08a5e"); bg.paste(im, (0, 0), im); bg.resize((im.width*4, im.height*4), 0).save(f"{pv}/w_{wid}.png")
    json.dump(J, open(f"{OUTDIR}/chars.json", "w"), separators=(",", ":")); print(len(J["chars"]), "명", len(W), "무기")

if __name__ == "__main__": main()
