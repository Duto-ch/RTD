"""chars.py·bosses.py·weapons.py -> assets/chars/*.png (색 번호 그림) + chars.json.
월드 플리퍼 제작 방식: 부품(머리·몸통·발)을 조합해 몇 장 안 되는 자세를 만들고, 외곽선은 조합한 뒤 한 번만 두른다.
PNG 의 R = 색 번호 * 7. 실제 색은 게임의 셰이더가 팔레트로 칠한다(단복·피부·머리·눈 색을 바꿀 수 있음).
실행: python3 bake_chars.py  (PREVIEW=<폴더> 면 색칠한 확대 시트도 저장)"""
import json, os, numpy as np
from PIL import Image
from chars import CHARS; from bosses import BOSSES; from weapons import WEAPONS

KEYS = "#abcdsomxyzeiwgGlLqrtuvnNRPfFkBYOV"          # 0 = 외곽선
IDX = {c: i for i, c in enumerate(KEYS)}
HEX = lambda s: [tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) for h in s.split()]
HAIR = dict(brown=HEX("d99a54 b06a35 7d4329 542a24"), gold=HEX("fff0a0 fbcf58 dd9638 a5602c"), orange=HEX("ffc05c f98a38 d15a28 8f3426"),
            red=HEX("ff7d6b d93a48 9c2442 641a38"), silver=HEX("ffffff d3dcf2 98a5cd 666f9e"), white=HEX("ffffff e8e6ee b9b6cb 85829f"),
            dark=HEX("6d5a78 453a55 2e2640 1d1829"), violet=HEX("9a7bc4 65498f 45306a 2c1f48"), flame=HEX("ffe066 ff9a35 ee4e30 a82838"),
            pink=HEX("ffd0dc f58fae c95a86 8a3560"), mint=HEX("c8f5dc 6fcfa8 3a9484 246060"))
SKIN = dict(light=HEX("ffe3c6 f4a878 b0553c"), tan=HEX("f3bd8c d2844f 88422c"), dark=HEX("b8744c 8c4c34 552a22"), pale=HEX("f6e6e6 d8a9b5 97607a"))
EYE = dict(blue=HEX("27357c 4f9af0"), green=HEX("1d4a3a 4fc46a"), red=HEX("6a1b2e e8483e"), gold=HEX("6b3a1a f2b43c"), violet=HEX("3b1f6b a86cf0"), brown=HEX("4a2420 a5643c"))
CLUB = dict(teal=HEX("6fe3cf 21a39f 14697c"), coral=HEX("ffa07c ec5450 a92c50"), royal=HEX("7fc0ff 3c74e6 2b429e"), gold=HEX("ffe27a f0a92e ad6226"),
            violet=HEX("cf9cff 8d55dd 57349a"), leaf=HEX("bfe86a 5cb23e 2c7444"), rose=HEX("ffc0d4 f0709c a83a74"), slate=HEX("a8b4cc 66718e 3c4460"))
FIX = dict(g="ffd84d", G="c98526", l="b9743f", L="7a4630", q="f1f5ff", r="b2bed6", t="6f7b9c", u="fffaf0", v="cfc4d0", n="8a4d35", N="5b2f2b", R="ea4343",
           P="a8455a", f="a5683f", F="6f412f", k="000000", B="8fe0ff", Y="fff08a", O="f0843a", V="b46cff", w="ffffff")
OUT = "0c0810"
FACE = 5                    # 왼쪽 눈이 놓이는 칸. 발이 5~9칸이라 턱이 몸통 바로 위에 온다
LOOK = dict(guard="gold light blue", sword="pink light green", berserk="orange light blue", spear="gold light blue", hammer="dark light brown", monk="dark light brown", rogue="silver light red",
            duelist="red light green", archer="brown light green", crossbow="brown light gold", bomber="orange light blue", trapper="dark dark gold", pyro="flame light red", cryo="silver pale blue",
            storm="white light blue", priest="brown light violet", bard="dark dark green", necro="violet pale violet", skeleton="white light red",
            puppet="gold light gold", beast="dark tan red", queen="silver pale blue", king="orange tan gold")
FRAMES = ["idle0", "idle1", "blink", "walk0", "walk1", "walk2", "walk3", "wind", "strike", "hurt", "cast", "win", "down"]

def grid(s):
    r = s.strip("\n").split("\n"); w = max(map(len, r)); return [l.ljust(w, ".") for l in r]

def raw(rows):
    return np.array([[-1 if c == "." else IDX[c] for c in l] for l in rows], np.int8)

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
    m = a >= 0; e = np.zeros_like(m)
    e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    o = a.copy(); o[e & ~m] = 0; return o

def frames(cid):
    boss = cid in BOSSES; d = (BOSSES if boss else CHARS)[cid]; S = 48 if boss else 32
    head, torso = grid(d["head"]), grid(d["torso"]); T = raw(torso); hh, th = len(head), len(torso)
    fw, fh, bx, fx = (3, 3, 6, 13) if boss else (2, 2, 5, 8)
    if cid == "queen": fw, fh, bx, fx = 2, 1, 8, 14
    a, b = "uu" if cid == "skeleton" else d.get("legs", "nN"); cx = bx+(fx+fw-bx)/2; ox = int(S/2-cx); base = S-4      # base = 발바닥 아래 줄
    H = {k: raw(face(head, shut=k == "shut", wow=k == "wow")) for k in ("open", "shut", "wow")}
    x1 = next((l.index("1") for l in head if "1" in l), FACE); back = FACE-x1      # 얼굴이 몸보다 앞에 있으면 거북목처럼 보인다 → 모두 같은 칸으로 당긴다
    col = np.arange(T.shape[1]); hair = np.isin(T, [IDX[c] for c in "abcd"]) | (T >= 0) & (col < d.get("veil", 0))      # 등 뒤로 내려온 머리카락·두건(veil 칸까지)은 머리를 따라간다
    tail = np.where(hair, T, -1); nape = np.where(hair & (col < 7), IDX["d"], -1); T = np.where(hair, -1, T)               # nape = 옮긴 자리에 비치는 그늘진 뒷머리
    def pose(hx=0, hy=0, tx=0, ty=0, B=(0, 0), F=(0, 0), eye="open"):
        c = np.full((S, S), -1, np.int8); ty0 = base-fh-th+ty
        for (dx, dy), x in ((B, bx), (F, fx)):            # 발: 몸통 밑에서 발바닥까지 채운다
            bot = base+dy
            for y in range(ty0+th-1, bot):
                for k in range(fw): c[y, ox+x+dx+k] = IDX[b if y == bot-1 else a]
        put(c, nape, ox+tx, ty0); put(c, tail, ox+tx+back, ty0); put(c, T, ox+tx, ty0); put(c, H[eye], ox+hx+back, ty0-hh+hy); return c
    L = 2 if boss else 1
    P = [pose(), pose(hy=1), pose(eye="shut"),
         pose(ty=0, B=(-L, 0), F=(L, -1)), pose(ty=-1), pose(ty=0, B=(-L, -1), F=(L, 0)), pose(ty=-1, hy=1),
         pose(hx=-L, hy=1, tx=0, ty=0, B=(-L, 0), F=(0, 0)), pose(hx=L, hy=1, tx=L, B=(-L, 0), F=(2*L, 0)),
         pose(hx=-2*L, hy=0, tx=-L, F=(1, -1), eye="shut"), pose(hy=-1 if th > 3 else 0, eye="shut"), pose(ty=-3, B=(0, -3), F=(1, -4), eye="wow")]
    lay = np.rot90(pose(eye="shut"), 1); ys, xs = np.nonzero(lay >= 0); l2 = np.full((S, S), -1, np.int8)
    put(l2, lay[ys.min():ys.max()+1, xs.min():xs.max()+1], (S-(xs.max()-xs.min()+1))//2, base-(ys.max()-ys.min()+1)); P.append(l2)
    return [outline(p) for p in P]

def epx(a):
    """Scale2x: 도트 모양을 지키며 두 배"""
    p = np.pad(a, 1, mode="edge"); C = p[1:-1, 1:-1]; U, D, L, R = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; o = np.repeat(np.repeat(a, 2, 0), 2, 1)
    k = (U != D) & (L != R)
    o[::2, ::2] = np.where(k & (L == U), L, C); o[::2, 1::2] = np.where(k & (U == R), R, C); o[1::2, ::2] = np.where(k & (L == D), L, C); o[1::2, 1::2] = np.where(k & (D == R), R, C); return o

def spin(w, n=32):
    """안쪽만 8배로 키워 돌린 뒤 칸마다 가장 많은 색 -> 외곽선은 돌린 다음에. 어느 각도든 선이 깔끔하다. 쥐는 점이 칸 가운데"""
    a = raw(grid(w["art"])); h, W = a.shape; gx, gy = W/2, w["grip"]+.5; b = epx(epx(epx(a)))
    R = int(np.ceil(max(np.hypot(x-gx, y-gy) for x in (0, W) for y in (0, h))))+2; out = []
    k = (np.arange(2*R*4)+.5)/4-R; X, Y = np.meshgrid(k, k)
    for i in range(n):
        t = i*2*np.pi/n; c, s = np.cos(t), np.sin(t); U = (X*c+Y*s+gx)*8; V = (-X*s+Y*c+gy)*8; ok = (U >= 0) & (V >= 0) & (U < W*8) & (V < h*8)
        p = np.full(X.shape, -1, np.int8); p[ok] = b[V[ok].astype(int), U[ok].astype(int)]; p = p.reshape(2*R, 4, 2*R, 4).transpose(0, 2, 1, 3).reshape(2*R, 2*R, 16)
        o = np.full((2*R, 2*R), -1, np.int8)
        for y, x in np.argwhere((p >= 0).sum(2) >= 8): o[y, x] = np.bincount(p[y, x][p[y, x] >= 0]).argmax()
        out.append(outline(o))
    return out, R

def sheet(P, cols):
    S = P[0].shape[0]; n = -(-len(P)//cols); c = np.full((n*S, cols*S), -1, np.int8)
    for i, p in enumerate(P): c[i//cols*S:i//cols*S+S, i % cols*S:i % cols*S+S] = p
    return c

def save(a, path):
    o = np.zeros((*a.shape, 4), np.uint8); m = a >= 0; o[m] = 255; o[..., 0] = np.where(m, a*7, 0); o[..., 1] = o[..., 2] = o[..., 0]; Image.fromarray(o).save(path)

def color(a, cid, club="teal"):
    p = {k: HEX(v)[0] for k, v in FIX.items()}; h, s, e = LOOK[cid].split(); p["#"] = HEX(OUT)[0]
    p.update(zip("abcd", HAIR[h])); p.update(zip("som", SKIN[s])); p.update(zip("ei", EYE[e])); p.update(zip("xyz", CLUB[club]))
    lut = np.array([(*p[c], 255) for c in KEYS]+[(0, 0, 0, 0)], np.uint8); return lut[a]

def main():
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/chars"); os.makedirs(out, exist_ok=True); pv = os.environ.get("PREVIEW")
    hexs = lambda T: {k: ["%02x%02x%02x" % c for c in v] for k, v in T.items()}
    J = dict(keys=KEYS, frames=FRAMES, fix={**FIX, "#": OUT}, hair=hexs(HAIR), skin=hexs(SKIN), eye=hexs(EYE), club=hexs(CLUB), look=LOOK, chars={}, weapons={}); prev = []
    for cid in (*CHARS, *BOSSES):
        P = frames(cid); S = P[0].shape[0]; save(sheet(P, len(P)), f"{out}/{cid}.png"); ys = np.nonzero((P[0] >= 0).any(1))[0]
        J["chars"][cid] = dict(size=S, top=int(S-4-ys.min())); prev.append((cid, sheet(P, len(P))))
    for wid, w in WEAPONS.items():
        P, R = spin(w); save(sheet(P, 8), f"{out}/w_{wid}.png"); J["weapons"][wid] = dict(r=R, len=w["grip"])
    hand = outline(np.pad(raw(["ss", "so"]), 1, constant_values=-1)); save(hand, f"{out}/hand.png")
    json.dump(J, open(f"{out}/chars.json", "w"), ensure_ascii=False)
    if pv:
        H = sum(p.shape[0] for _, p in prev); W = max(p.shape[1] for _, p in prev); c = Image.new("RGB", (W, H), (236, 198, 138)); y = 0
        for cid, p in prev: im = Image.fromarray(color(p, cid)); c.paste(im, (0, y), im); y += p.shape[0]
        c.crop((0, 0, 13*32, 10*32)).resize((13*32*4, 10*32*4), 0).save(pv+"/fr1.png"); c.crop((0, 19*32, W, H)).resize((W*3, (H-19*32)*3), 0).save(pv+"/fr2.png")

if __name__ == "__main__": main()
