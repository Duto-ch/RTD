"""UI 9조각 틀 (UI 도트). 흰 카드 + 주황 강조 — 월드 플리퍼처럼 깔끔한 판에 도트 아이콘. 실행: python3 bake_ui.py -> assets/ui/*.png"""
import os, numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui"); os.makedirs(OUT, exist_ok=True)
H = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4)); INK = H("3b2b45"); S = 24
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
card("panel", H("fffdf7"), shade=H("e9ddcc"), top=H("ffffff"), drop=2); card("panel_in", H("f6eee2"), edge=H("dccdb9"), shade=H("f6eee2"), lip=0, r=3)
card("dark", H("3b2b45"), edge=H("241a2e"), shade=H("2f2238"), top=H("54405f"), r=4); card("glass", H("2a1f35"), edge=H("2a1f35"), lip=0, r=3)
card("tip", H("fffdf7"), edge=H("ff8a3c"), shade=H("ffe6cf"), r=3)
for n, (f, s, t) in dict(orange=("ff9640", "d9622a", "ffc07a"), white=("fffdf7", "dccdb9", "ffffff"), teal=("36bdb4", "1d8089", "7fe6d8"), coral=("f2625c", "b8344f", "ffa28c"), gold=("ffd04a", "d9962a", "ffeb99")).items():
    f, s, t = H(f), H(s), H(t); hi = tuple(min(255, v+14) for v in f)
    card("b_"+n, f, shade=s, top=t, lip=3); card("b_"+n+"_h", hi, shade=s, top=H("ffffff"), lip=3); card("b_"+n+"_p", tuple(int(v*.94) for v in f), shade=s, lip=1, press=2)
card("b_off", H("ddd3cc"), edge=H("9a8f98"), shade=H("c2b6b2"), lip=3)
card("slot", H("efe4d4"), edge=H("cbb9a2"), shade=H("fffaf0"), lip=1, r=3); card("slot_on", H("fff0d8"), edge=H("ff8a3c"), shade=H("ffd9a8"), lip=1, r=3); card("card", H("fffdf7"), edge=H("cbb9a2"), shade=H("eadfce"), r=3); card("card_h", H("ffffff"), edge=H("ff8a3c"), shade=H("ffd9a8"), r=3)
card("bar_bg", H("4a3a55"), edge=INK, lip=0, r=2, h=S); card("tab", H("e9ddcc"), edge=INK, shade=H("d5c4ae"), r=4); card("tab_on", H("ff9640"), edge=INK, shade=H("d9622a"), top=H("ffc07a"), r=4)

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
from bake_chars import FIX, CLUB, SKIN
P = {k: H(v) for k, v in FIX.items()}; P.update(zip("xyz", CLUB["teal"])); P.update(zip("som", SKIN["light"])); P.update(M=H("4fc46a"), D=H("ee4e50"), C=H("5c8fd0"))
for n, a in SMALL.items():
    L = a.strip("\n").split("\n"); w = max(map(len, L)); o = np.zeros((len(L)+2, w+2, 4), np.uint8)
    for y, l in enumerate(L):
        for x, c in enumerate(l):
            if c != ".": o[y+1, x+1] = (*P[c], 255)
    m = o[..., 3] > 0; e = np.zeros_like(m); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; o[e & ~m] = (*INK, 255)
    Image.fromarray(o).save(f"{OUT}/../icons/s_{n}.png")
