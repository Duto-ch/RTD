"""UI 9조각 틀 (UI 도트). 양피지 + 참나무 틀 + 쇠 모서리, 강조는 꼭두서니 빨강 (사용자 결정 2026-12-28: 중세 느낌 강하게). 실행: python3 bake_ui.py -> assets/ui/*.png"""
import os, numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui"); os.makedirs(OUT, exist_ok=True)
H = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4)); INK = H("2b1c12"); S = 24
CUT = {0: 0, 1: 1, 2: 2, 3: 3, 4: 4}
def mask(w, h, x0, y0, x1, y1, r):
    """도트 모서리: 줄마다 정해진 만큼 깎는다"""
    m = np.zeros((h, w), bool); m[y0:y1, x0:x1] = True; cut = {2: [1], 3: [2, 1], 4: [3, 1, 1], 5: [4, 2, 1, 1]}.get(r, [])
    for i, c in enumerate(cut):
        for y in (y0+i, y1-1-i): m[y, x0:x0+c] = False; m[y, x1-c:x1] = False
    return m
def save(n, a): Image.fromarray(a).save(f"{OUT}/{n}.png")
def card(n, face, edge=INK, shade=None, top=None, r=4, lip=2, drop=0, press=0, h=S):
    a = np.zeros((h, S, 4), np.uint8); y0 = press; y1 = h-drop
    a[mask(S, h, 0, y0, S, y1, r)] = (*edge, 255); inn = mask(S, h, 1, y0+1, S-1, y1-1, max(2, r-1)); a[inn] = (*(shade or face), 255)
    f = mask(S, h, 1, y0+1, S-1, y1-1-lip, max(2, r-1)); a[f] = (*face, 255)
    if top: t = f.copy(); t[y0+2:] = False; a[t] = (*top, 255)
    if drop: m = mask(S, h, 0, drop, S, h, r) & (a[..., 3] == 0); a[m] = (*INK, 60)
    save(n, a)
OAK, OAK_L, OAK_D, IRON, IRON_L, IRON_D, PAPER = (H(c) for c in ("7a5230", "a87a48", "553619", "7f858c", "b9bfc4", "4a4e57", "ecdcb6"))
def framed(n, face, line, drop=2):
    """참나무 틀 + 쇠 모서리 + 양피지. 모서리 8칸 안에서 끝나야 9조각으로 늘어난다"""
    a = np.zeros((S, S, 4), np.uint8); y1 = S-drop; a[mask(S, S, 0, 0, S, y1, 2)] = (*INK, 255)
    a[1:y1-1, 1:S-1] = (*OAK, 255); a[1, 1:S-1] = a[1:y1-1, 1] = (*OAK_L, 255); a[y1-2, 1:S-1] = a[2:y1-1, S-2] = (*OAK_D, 255)
    a[3:y1-3, 3:S-3] = (*face, 255); a[3, 3:S-3] = a[3:y1-3, 3] = (*line, 255)
    for y, x, fy, fx in ((0, 0, 1, 1), (0, S-1, 1, -1), (y1-1, 0, -1, 1), (y1-1, S-1, -1, -1)):      # 쇠 모서리: ㄱ자 판 + 못
        for i in range(6):
            for k in (1, 2):
                for u, v in ((k, i), (i, k)):
                    if u+v > 1 and max(u, v) > 0 and min(u, v) > 0: a[y+fy*u, x+fx*v] = (*(IRON_L if min(u, v) == 1 else IRON_D if max(u, v) == 5 else IRON), 255)
        a[y+fy*2, x+fx*2] = (*IRON_D, 255)
    if drop: m = mask(S, S, 0, drop, S, S, 2) & (a[..., 3] == 0); a[m] = (*INK, 90)
    save(n, a)
framed("panel", PAPER, H("cdb684")); card("panel_in", H("dfcb9d"), edge=H("a98a57"), shade=H("dfcb9d"), top=H("c4aa76"), lip=0, r=2)
framed("dark", H("2f2219"), H("1f150f"), drop=0); card("glass", H("20160f"), edge=H("20160f"), lip=0, r=2)
card("tip", PAPER, edge=H("8f2a22"), shade=H("cdb684"), r=2)
for n, (f, s, t) in dict(orange=("9c2f26", "5f171a", "c9604a"), white=("e2cf9f", "a98a57", "f5e8c4"), teal=("2f6a66", "183d40", "5f9c8e"), coral=("7a2738", "471426", "ab4c56"), gold=("cc9a38", "80561b", "ecc970")).items():
    f, s, t = H(f), H(s), H(t); hi = tuple(min(255, v+14) for v in f)
    card("b_"+n, f, shade=s, top=t, lip=3, r=2); card("b_"+n+"_h", hi, shade=s, top=H("f5e8c4"), lip=3, r=2); card("b_"+n+"_p", tuple(int(v*.9) for v in f), shade=s, lip=1, press=2, r=2)
card("b_off", H("a8987c"), edge=H("5b4a38"), shade=H("85765d"), lip=3, r=2)
card("slot", H("d8c493"), edge=H("8b6b41"), shade=H("e8d7ac"), lip=1, r=2); card("slot_on", H("f0dca6"), edge=H("9c2f26"), shade=H("d9a95a"), lip=1, r=2); card("card", H("f0e2be"), edge=H("8b6b41"), shade=H("cdb684"), r=2); card("card_h", H("f8edce"), edge=H("9c2f26"), shade=H("d9a95a"), r=2)
card("bar_bg", H("3a2a1f"), edge=INK, lip=0, r=2, h=S); card("tab", H("cdb684"), edge=INK, shade=H("a98a57"), r=2); card("tab_on", H("9c2f26"), edge=INK, shade=H("5f171a"), top=H("c9604a"), r=2)

# ---- 작은 아이콘 (11~12칸, 글자 옆·머리 위). 큰 아이콘을 줄이면 도트가 깨지므로 따로 찍는다
SMALL = {
"crown": """
.g...Y...g.
gYg.gYg.gYg
.gYgYYYgYg.
.gYYYYYYYg.
.gYRYBYRYg.
.gGGGGGGGg.
""", "horn": """
........gY.
......gYYY.
gg..gYYYYg.
gYYYYYYYYg.
gGGYYYYYYg.
gG.gGGYYYg.
.G....GGGg.
........GG.
""", "coin": """
..YYYY..
.YgggGG.
YggYYggG
YgYggGgG
YgYggGgG
YggGGggG
.GggggG.
..GGGG..
""", "heart": """
.RR..RR.
RwRRRRRR
RwRRRRRP
RRRRRRRP
.RRRRRP.
..RRRP..
...RP...
""", "heart_off": """
.vv..vv.
vvvvvvvv
vvvvvvvv
vvvvvvvv
.vvvvvv.
..vvvv..
...vv...
""", "star": """
....Y....
...YYg...
YYYYYYggg
.YYYYggg.
..YYYgg..
..YYgGg..
.YYg.gGg.
.Yg...Gg.
""", "sword": """
......qq
.....qqr
....qqr.
g..qqr..
.gqqr...
.lgr....
ll.g....
l.......
""", "shield": """
gggggggg
gyyyyyyg
gyxyyyzg
gyxyyyzg
gyyyyzzg
.gyyzzg.
..gyzg..
...gg...
""", "fan": """
..ss....
.ssss.ss
.ssss.ss
..ss....
.yyyy.xx
yyyyyyxx
yyyyyyxx
""", "up": """
...M...
..MMM..
.MMMMM.
MMMMMMM
..MMM..
..MMM..
""", "down": """
..DDD..
..DDD..
DDDDDDD
.DDDDD.
..DDD..
...D...
""", "good": """
.YYYYYY.
YYkYYkYg
YYkYYkYg
YYYYYYYg
YkYYYYkg
YYkkkkYg
.gggggg.
""", "mid": """
.YYYYYY.
YYkYYkYg
YYkYYkYg
YYYYYYYg
YYkkkkYg
YYYYYYYg
.gggggg.
""", "bad": """
.BBBBBB.
BBkBBkBC
BBkBBkBC
BBBBBBBC
BBkkkkBC
BkBBBBkC
.CCCCCC.
""", "relic": """
...BB...
..BwBB..
.BwBBBC.
BwBBBBCC
BBBBBCCC
.BBBCCC.
..BCCC..
...CC...
"""}
import sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake_chars import CLUB
FIX = dict(g="d8ab3e", G="99691f", l="94613a", L="5c3a26", q="dfe3e6", r="9ea6b0", t="626b7a", u="f0e8d8", v="b8aea6", n="6f4630", N="46281f", R="b8322f",
           P="843f49", f="85552f", F="54331f", k="000000", B="8fd0ea", Y="f5e08a", O="d8742f", V="9a5cd0", w="ffffff")
P = {k: H(v) for k, v in FIX.items()}; P.update(zip("xyz", map(H, CLUB["teal"].split()))); P.update(zip("som", map(H, ("ffe3c6", "f4a878", "b0553c")))); P.update(M=H("4fc46a"), D=H("ee4e50"), C=H("5c8fd0"))
for n, a in SMALL.items():
    L = a.strip("\n").split("\n"); w = max(map(len, L)); o = np.zeros((len(L)+2, w+2, 4), np.uint8)
    for y, l in enumerate(L):
        for x, c in enumerate(l):
            if c != ".": o[y+1, x+1] = (*P[c], 255)
    m = o[..., 3] > 0; e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; o[e & ~m] = (*INK, 255)
    Image.fromarray(o).save(f"{OUT}/../icons/s_{n}.png")
