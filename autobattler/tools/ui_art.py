#!/usr/bin/env python3
"""UI 도트 그림: 판·버튼·아이콘·말풍선·로고. 실행: python3 tools/ui_art.py (autobattler/ 에서)"""
import re, json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = Path(__file__).resolve().parent.parent
RTD = HERE.parent
O = HERE / 'assets/ui'; O.mkdir(parents=True, exist_ok=True)

def hx(s, a=255): s = s.lstrip('#'); return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (a,)
INK = hx('2a1820')

def nine(name, w, h, layers, cut=2):
    """layers = [(안쪽 여백 l,t,r,b, 색)] 를 바깥부터. 모서리는 cut 도트 깎음"""
    im = Image.new('RGBA', (w, h)); px = im.load()
    for (l, t, r, b, col, c) in layers:
        for y in range(t, h - b):
            for x in range(l, w - r):
                dx = min(x - l, w - r - 1 - x); dy = min(y - t, h - b - 1 - y)
                if dx + dy < c: continue
                px[x, y] = col
    im.save(O / f'{name}.png'); return im

# 판
nine('paper', 24, 24, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx('a9814f'), 2), (2, 2, 2, 3, hx('fff3d6'), 1), (3, 3, 3, 4, hx('f1dfb8'), 1)])
nine('wood', 24, 24, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx('8a5836'), 2), (2, 2, 2, 2, hx('5d3828'), 1), (3, 3, 3, 3, hx('4a2b24'), 1)])
nine('dark', 16, 16, [(0, 0, 0, 0, hx('120b14', 235), 2), (1, 1, 1, 1, hx('54394a', 235), 2), (2, 2, 2, 2, hx('241620', 235), 1)])
nine('glass', 12, 12, [(0, 0, 0, 0, hx('140c16', 170), 2)])
nine('slot', 16, 16, [(0, 0, 0, 0, hx('120b14', 150), 2), (1, 1, 1, 1, hx('f3e4c2', 60), 2), (2, 2, 2, 2, hx('20141c', 140), 1)])
nine('bubble', 16, 16, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx('ffffff'), 2)])
# 버튼 (보통·올림·누름·꺼짐)
for n, (hi, mid, lo) in {'green': ('b6e36a', '7fbf45', '4c7f32'), 'gold': ('ffe48a', 'f2b838', 'a86a1c'), 'red': ('ff9a7a', 'd9503f', '8a2a30'), 'plain': ('fff3d6', 'e3cda0', 'a08058'), 'blue': ('a8dcff', '5a9fe0', '32599a')}.items():
    nine(f'btn_{n}', 16, 18, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx(lo), 2), (1, 1, 1, 4, hx(hi), 2), (1, 2, 1, 4, hx(mid), 1)])
    nine(f'btn_{n}_h', 16, 18, [(0, 0, 0, 0, hx('fffbe8'), 2), (1, 1, 1, 1, hx(lo), 2), (1, 1, 1, 4, hx(hi), 2), (1, 3, 1, 4, tuple(min(255, c + 18) for c in hx(mid)[:3]) + (255,), 1)])
    nine(f'btn_{n}_p', 16, 18, [(0, 2, 0, 0, INK, 2), (1, 3, 1, 1, hx(lo), 2), (1, 4, 1, 2, hx(mid), 1)])
nine('btn_off', 16, 18, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx('5c4c52'), 2), (1, 1, 1, 4, hx('8d7d80'), 2)])
# 등급 카드: 위 그림 칸 + 아래 글 칸
G = {1: ('d5dae3', 'a2a9b8', '656b7d'), 2: ('a6ea94', '63bd62', '35764a'), 3: ('9fd2ff', '4f97e2', '2c5596'), 4: ('fff0a0', 'f5bd35', 'a8671a')}
for g, (hi, mid, lo) in G.items():
    im = nine(f'card{g}', 32, 40, [(0, 0, 0, 0, INK, 2), (1, 1, 1, 1, hx(mid), 2), (1, 1, 1, 37, hx(hi), 2), (2, 2, 2, 2, hx(lo), 1), (3, 3, 3, 3, hx('f7e9c9'), 1)])
# 전장 칸
im = Image.new('RGBA', (36, 26)); d = ImageDraw.Draw(im)
d.rounded_rectangle((0, 0, 35, 25), 7, fill=(255, 255, 255, 34), outline=(255, 255, 255, 110)); im.save(O / 'cell.png')
im = Image.new('RGBA', (24, 10)); d = ImageDraw.Draw(im); d.ellipse((0, 0, 23, 9), fill=(10, 6, 20, 90)); d.ellipse((3, 1, 20, 8), fill=(10, 6, 20, 120)); im.save(O / 'shadow.png')
im = Image.new('RGBA', (9, 9)); d = ImageDraw.Draw(im); d.ellipse((0, 0, 8, 8), fill=(255, 255, 255, 60)); d.ellipse((2, 2, 6, 6), fill=(255, 255, 255, 170)); d.ellipse((3, 3, 5, 5), fill=(255, 255, 255, 255)); im.save(O / 'orb.png')
# 못·핀
im = Image.new('RGBA', (7, 7)); d = ImageDraw.Draw(im); d.ellipse((0, 0, 6, 6), fill=INK); d.ellipse((1, 1, 5, 5), fill=hx('d9503f')); d.point((2, 2), hx('ffd0b0')); im.save(O / 'pin.png')

# 아이콘: x = 흰색(고도에서 물들임), y = 옅은 회색
def icon(name, rows):
    w = max(map(len, rows)); im = Image.new('RGBA', (w, len(rows))); px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == 'x': px[x, y] = (255, 255, 255, 255)
            elif c == 'y': px[x, y] = (150, 150, 160, 255)
    im.save(O / f'i_{name}.png')
src = (RTD / 'src/ui/theme.js').read_text(); i = src.index('const ICONS = {'); block = src[i:src.index('\n};', i)]
for n, body in re.findall(r"^\s+(\w+): \[([^\]]*)\]", block, re.M):
    rows = re.findall(r"'([^']*)'", body)
    if n.startswith('trait_') or n in ('lock', 'star', 'home', 'play', 'pause', 'speed', 'menu', 'swap', 'cross', 'refresh', 'heart', 'shield', 'sword', 'bag', 'up', 'unlock', 'crown', 'clock', 'anvil'): icon(n, rows)
icon('skull', ['.xxxxx.', 'xxxxxxx', 'x..x..x', 'xxxxxxx', '.xx.xx.', '.xxxxx.', '.x.x.x.'])
icon('hourglass', ['xxxxxxx', '.x...x.', '..xxx..', '...x...', '..x.x..', '.xxxxx.', 'xxxxxxx'])
icon('dice', ['xxxxxxx', 'x.xxx.x', 'xxxxxxx', 'xxx.xxx', 'xxxxxxx', 'x.xxx.x', 'xxxxxxx'])
icon('lock2', ['..xxx..', '.x...x.', '.x...x.', 'xxxxxxx', 'xxx.xxx', 'xxx.xxx', 'xxxxxxx'])
icon('unlock2', ['..xxx..', '.x...x.', '.x.....', 'xxxxxxx', 'xxx.xxx', 'xxx.xxx', 'xxxxxxx'])
icon('people', ['.xx.xx.', '.xx.xx.', '.......', 'xxxxxxx', 'xxxxxxx', 'xxxxxxx', '.xx.xx.'])
icon('link', ['.xx....', 'x..x...', 'x..xx..', '.xx..x.', '..xx..x', '...x..x', '....xx.'])
icon('arrow', ['...x...', '...xx..', 'xxxxxx.', 'xxxxxxx', 'xxxxxx.', '...xx..', '...x...'])
icon('gear', ['..x.x..', '.xxxxx.', 'xx...xx', '.x...x.', 'xx...xx', '.xxxxx.', '..x.x..'])
icon('star5', ['...x...', '...x...', 'xxxxxxx', '.xxxxx.', '..xxx..', '.xx.xx.', '.x...x.'])
def pal_icon(name, rows, pal):
    im = Image.new('RGBA', (max(map(len, rows)), len(rows))); px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in pal: px[x, y] = hx(pal[c])
    im.save(O / f'{name}.png')
P = {'k': '2a1820', 'o': 'a8671a', 'y': 'f5bd35', 'w': 'fff0a0', 'W': 'ffffff'}
pal_icon('coin', ['...kkkk...', '..kyyyyk..', '.kywwyyok.', 'kywyooyyok', 'kywyoyyyok', 'kyyyoyyyok', 'kyyyooyyok', '.kyyyyyok.', '..kooook..', '...kkkk...'], P)
pal_icon('star_on', ['...k...', '..kyk..', 'kkkwkkk', 'kywyyyk', '.kyyyk.', 'kyyoyyk', 'kok.kok'], P)
R = {'k': '2a1820', 'r': 'd9503f', 'd': '8a2a30', 'h': 'ff9a7a'}
pal_icon('heart_off', ['.kk.kk.', 'khrkrrk', 'krrrrdk', 'krrrddk', '.krddk.', '..kdk..', '...k...'], R)

# 로고
def logo():
    f = ImageFont.truetype(str(HERE / 'assets/fonts/Galmuri14.ttf'), 15); txt = '외상 용병단'
    m = Image.new('L', (200, 24)); ImageDraw.Draw(m).text((2, 2), txt, 255, font=f, fontmode='1' if False else None)
    m = m.point(lambda v: 255 if v > 127 else 0)
    # 획을 두껍게: 2배로 키운 뒤 오른쪽·아래로 한 도트씩
    m = m.resize((m.width * 2, m.height * 2), 0); m = Image.fromarray(__import__('numpy').maximum.reduce([__import__('numpy').roll(__import__('numpy').array(m), s, (0, 1)) for s in ((0, 0), (0, 1), (1, 0), (1, 1))])); m = m.crop(m.getbbox())
    K = 2; big = m.resize((m.width * K, m.height * K), 0); W, H = big.width + 16, big.height + 18
    base = Image.new('L', (W, H)); base.paste(big, (7, 6))
    out = Image.new('RGBA', (W, H)); px = out.load(); b = base.load()
    def near(x, y, r):
        return any(0 <= x + i < W and 0 <= y + j < H and b[x + i, y + j] for i in range(-r, r + 1) for j in range(-r, r + 1) if i * i + j * j <= r * r + 1)
    top, bot = hx('fff6c8'), hx('f0982c')
    for y in range(H):
        for x in range(W):
            if b[x, y]:
                t = (y - 6) / big.height; t = round(t * 5) / 5
                c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
                if y and not b[x, y - 1]: c = hx('ffffff')
                elif y + 1 < H and not b[x, y + 1]: c = hx('a8501c')
                px[x, y] = c
            elif near(x, y, 2): px[x, y] = hx('3a1626')
            elif near(x, y - 4, 2): px[x, y] = hx('1c0a16')
    out.save(O / 'logo.png'); print('logo', out.size)
logo()
ic = Image.open(HERE / 'assets/ui/coin.png').resize((40, 40), 0); a = Image.new('RGBA', (48, 48), hx('4a2b24')); a.alpha_composite(ic, (4, 4)); a.resize((192, 192), 0).save(HERE / 'assets/icon.png')
print(len(list(O.glob('*.png'))), 'ui')
# 명당 칸 그림 (전장 바닥에 놓임)
S = {'k': '2a1820', 'w': 'ffffff', 'c': '6af4ff', 'C': 'd8ffff', 'm': 'e05ad8', 'M': 'ffc0fa', 'p': 'f08ac0', 'y': 'ffd84a', 'g': '5fae4a', 'G': '2f6a3a', 'o': 'a8671a',
     'r': 'd9402f', 'R': 'ff8a6a', 's': '7a6a92', 'S': 'b8a8d0', 'v': 'b48aff', 'V': 'f0e0ff', 'P': 'ffb8a0', 'W': 'fff0dc', 'b': '7ab0ff'}
for n, rows in {
    'field': ['..p.....y....', '.pwp...ywy...', '..p..b..y....', '..g.bwb.g.r..', '.gg..b..grwr.', '..g..g..g.r..', '..gg.g.gg.g..', '...ggggggg...'],
    'cave': ['......c......', '.....cCc.....', '.....cCc..m..', '..c..cCc.mMm.', '.cCc.cCc.mMm.', '.cCc.cCc.mMm.', '.cCcccCcmmMm.', '..cCcCCcmMm..', '...cccccmm...'],
    'swamp': ['......p......', '..p..ppp..p..', '..pp.pwp.pp..', '...ppwywpp...', '.pp.pwywp.pp.', '..pppwywppp..', 'gg.ppppppp.gg', '.ggGgggggGgg.', '...ggggggg...'],
    'canyon': ['...k.........', '...krrrrrr...', '...krRRRrrr..', '...krRRrr....', '...krrrrrrr..', '...k.........', '...k.........', '.ooyoo.......', 'ooyyyooo.....'],
    'grave': ['....sssss....', '...sSSSSSs...', '...sSSkSSs...', '...sSkkkSs...', '...sSSkSSs...', '...sSSkSSs...', '...sSSSSSs...', '.ggsSSSSSsgg.', '..ggggggggg..'],
    'witch': ['....vvvvv....', '..vv..V..vv..', '.v...V.V...v.', 'v..VVVVVVV..v', 'v...V...V...v', 'v..V..V..V..v', '.v.VV...VV.v.', '..vv.....vv..', '....vvvvv....'],
    'beach': ['....WWWWW....', '..WWPWPWPWW..', '.WPWPWPWPWPW.', '.WPWPWPWPWPW.', '..WPWPWPWPW..', '...WPWPWPW...', '....WPWPW....', '...WWWWWWW...'],
    'vault': ['....oooo.....', '...oyyyyo....', '...oooooo....', '.ooooyyyyo...', 'oyyyyoooooo..', 'ooooooyyyyo..', 'oyyyyooooooo.', 'oooooooyyyyo.', '.oooo..oooo..']}.items():
    pal_icon('spot_' + n, rows, S)
C = {'k': '2a1820', 'y': 'f5bd35', 'o': 'a8671a', 'W': 'fff3d6', 'r': 'd9402f', 'b': '3f6fb0', 's': 'c9b08c'}
pal_icon('../relics/compass', ['....kkkk....', '..kkyyyykk..', '.kyyWWWWyyk.', '.kyWWWWrWyk.', 'kyWWWWrrWWyk', 'kyWWWrrWWWyk', 'kyWWWbbWWWok', 'kyWWbbWWWWok', '.kyWbWWWsok.', '.kyoWWWsook.', '..kkooookk..', '....kkkk....'], C)
