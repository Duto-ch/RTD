"""pixelbanana 결과(1x PNG) → RTD 캐릭터 몸·무기 시안 (2026-12-11)
pixelbanana(제미나이 + 체크무늬 캔버스, 사용자 PC 로컬에서만)로 그린 그림을 RTD 규칙에 맞춰 넣고, 지금 28프레임 동작으로 미리 본다.
게임에는 넣지 않는다 — 결과가 마음에 들면 data/ 를 docs/drafts/psd-import/data/ 에 합치는 건 사용자 결정 뒤.

  python3 docs/drafts/pixelbanana/pb_import.py body   <png> --id bern          → data/bodies/bern.png (24x24)
  python3 docs/drafts/pixelbanana/pb_import.py weapon <png> --id bern --type bow [--grip x,y]
                                                                               → data/weapons/bern.png (쥐는 점·각도는 overrides.json)
  python3 docs/drafts/pixelbanana/pb_import.py preview --id bern              → preview_bern.gif · preview_bern.png

맞추는 규칙 (docs/drafts/psd-import/psd_overrides.py 가 읽는 형식 그대로):
  - 배경: 투명이 아니면 네 귀퉁이 색을 배경으로 보고 지운다 · 반투명은 알파 128 기준으로 불투명/투명
  - 몸: 24x24 캔버스, 발끝 = 맨 아래 줄(23), 가로 가운데 = 11.5 (지금 몸들과 같은 자리). 16x14 보다 크면 경고
        (지금 몸은 약 14x13 — 머리 7~9줄 + 몸 5~6줄, 팔 없음: 손은 게임이 둥근 손으로 따로 그린다)
  - 색: 몸 12색 · 무기 7색 이하로 가까운 색끼리 합침, 가장 진한 외곽 색은 RTD 외곽선 #2b1d2f
  - 무기: 테두리 1칸 여유를 두고 자름. 쥐는 점(--grip, 잘린 그림 기준)이 없으면 활 = 가운데 · 나머지 = 왼쪽 아래 끝에서 25%
          그린 각도 = 대기 각도(활 -30° = 위로 세워 왼쪽으로 30° · 나머지 45° = 왼쪽 아래 손잡이 → 오른쪽 위 끝)
"""
import os, sys, json, math, argparse
from collections import Counter
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, 'data')
OUTLINE = (0x2b, 0x1d, 0x2f)
IDLE_TILT = {'bow': -30, 'spear': 45, 'staff': 25, 'sword': 45, 'axe': 45, 'dagger': 45, 'hammer': 45, 'gun': 45, 'crossbow': 45}


def load(path):
    im = Image.open(path).convert('RGBA')
    px = im.load()
    W, H = im.size
    corners = [px[0, 0], px[W - 1, 0], px[0, H - 1], px[W - 1, H - 1]]
    if all(c[3] == 255 for c in corners):          # 배경색이 칠해진 그림 → 귀퉁이에서 같은 색을 지워 나간다
        bg = Counter(c[:3] for c in corners).most_common(1)[0][0]
        seen, stack = set(), [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]
        while stack:
            x, y = stack.pop()
            if (x, y) in seen or not (0 <= x < W and 0 <= y < H):
                continue
            seen.add((x, y))
            if sum(abs(a - b) for a, b in zip(px[x, y][:3], bg)) <= 12:
                px[x, y] = (0, 0, 0, 0)
                stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            px[x, y] = p[:3] + (255,) if p[3] >= 128 else (0, 0, 0, 0)
    bb = im.getbbox()
    if not bb:
        raise SystemExit(f'{path}: 그림이 비어 있다')
    return im.crop(bb)


def reduce_colors(im, n):
    """가까운 색끼리 합쳐 n 색 이하로 (적게 쓰인 색을 가장 가까운 많이 쓰인 색으로). 가장 진한 색 = RTD 외곽선"""
    px = im.load()
    cnt = Counter(px[x, y][:3] for y in range(im.height) for x in range(im.width) if px[x, y][3])
    dist = lambda a, b: sum((p - q) ** 2 for p, q in zip(a, b))
    keep = dict(cnt)
    while len(keep) > n:
        weak = min(keep, key=lambda c: keep[c])
        near = min((c for c in keep if c != weak), key=lambda c: dist(c, weak))
        keep[near] += keep.pop(weak)
    darkest = min(keep, key=sum)
    to = {c: (OUTLINE if (k := min(keep, key=lambda q: dist(q, c))) == darkest and sum(darkest) < 200 else k) for c in cnt}
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                px[x, y] = to[px[x, y][:3]] + (255,)
    return im, len(set(to.values()))


def meta_load():
    p = os.path.join(DATA, 'overrides.json')
    return json.load(open(p)) if os.path.exists(p) else {'bodies': {}, 'weapons': {}, 'wtype': {}}


def meta_save(m):
    os.makedirs(DATA, exist_ok=True)
    json.dump(m, open(os.path.join(DATA, 'overrides.json'), 'w'), ensure_ascii=False, indent=1)


def cmd_body(a):
    fig, n = reduce_colors(load(a.png), 12)
    if fig.width > 16 or fig.height > 14:
        print(f'⚠️ 그림 {fig.width}x{fig.height} — 지금 몸(약 14x13, 최대 16x14)보다 크다. 팔·무기가 들어갔거나 칸 수가 크면 16칸으로 다시 그릴 것')
    body = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    x0 = math.floor(12 - fig.width / 2)          # 가운데 11.5 (홀수 폭은 왼쪽으로 반 칸 — 지금 몸들과 같은 자리)
    body.alpha_composite(fig, (max(0, x0), max(0, 24 - fig.height)))
    sys.path.insert(0, os.path.join(HERE, '..', 'psd-import'))
    from import_psd import analyse_body       # 눈(깜빡임)·피부색 찾기 — PSD 가져오기와 같은 규칙
    eyes, _, skin = analyse_body(body)
    os.makedirs(os.path.join(DATA, 'bodies'), exist_ok=True)
    body.save(os.path.join(DATA, 'bodies', f'{a.id}.png'))
    m = meta_load()
    m['bodies'][a.id] = {'eyes': eyes, 'split': None, 'skin': skin}
    meta_save(m)
    print(f'body {a.id}: {fig.width}x{fig.height} · 색 {n} · 눈 {eyes or "못 찾음(깜빡임 없음)"} · 피부 {skin}')


def cmd_weapon(a):
    fig, n = reduce_colors(load(a.png), 7)
    img = Image.new('RGBA', (fig.width + 2, fig.height + 2), (0, 0, 0, 0))
    img.alpha_composite(fig, (1, 1))
    if a.grip:
        gx, gy = (int(v) + 1 for v in a.grip.split(','))
    elif a.type == 'bow':
        gx, gy = img.width // 2, img.height // 2
    else:   # 왼쪽 아래 끝(손잡이)에서 끝 쪽으로 25%
        gx, gy = round(1 + (fig.width - 1) * 0.25), round(img.height - 2 - (fig.height - 1) * 0.25)
    os.makedirs(os.path.join(DATA, 'weapons'), exist_ok=True)
    img.save(os.path.join(DATA, 'weapons', f'{a.id}.png'))
    m = meta_load()
    m['weapons'][a.id] = {'pivot': [gx, gy], 'deg': IDLE_TILT[a.type], 'name': a.type}
    m['wtype'][a.id] = a.type
    meta_save(m)
    print(f'weapon {a.id}: {a.type} {img.width}x{img.height} · 색 {n} · 쥐는 점 ({gx},{gy}) · 그린 각도 {IDLE_TILT[a.type]}°')


def cmd_preview(a):
    """지금 게임과 같은 코드(roster_art + anim28)로 대기 28 + 공격 28 프레임을 그린다 — 이 캐릭터만 data/ 의 몸·무기로 바꿔서"""
    sys.path.insert(0, os.path.join(HERE, '..', 'roster-art'))
    sys.path.insert(0, os.path.join(HERE, '..', 'anim28'))
    sys.path.insert(0, os.path.join(HERE, '..', 'psd-import'))
    import roster_art as R
    import anim28 as A28
    import psd_overrides as OV
    A = R.A
    OV.DATA = DATA                  # 이 시안 폴더의 몸·무기만 쓴다 (게임 쪽 PSD 데이터는 건드리지 않음)
    OV._meta = meta_load()
    OV._cache.clear()
    R.fire = A28.install()
    OV.install(R, A)
    c = {x['id']: x for x in R.ROSTER}.get(a.id)
    if not c or c.get('original'):
        raise SystemExit(f'{a.id}: roster_art 로 그리는 캐릭터만 미리 볼 수 있다 (시안 출신 카이라·엘린 등은 아직 안 됨)')
    r = R.animate(c)
    frames = r['idle'] + r['attack']
    Z = 6
    big = [f.resize((f.width * Z, f.height * Z), Image.NEAREST) for f, _ in frames]
    bg = (246, 241, 228, 255)
    out = []
    for b in big:
        o = Image.new('RGBA', b.size, bg)
        o.alpha_composite(b)
        out.append(o.convert('RGB'))
    out[0].save(os.path.join(HERE, f'preview_{a.id}.gif'), save_all=True, append_images=out[1:], duration=[ms for _, ms in frames], loop=0)
    picks = [0, 7, 14, 21] + [28 + k for k in (0, 6, 10, 15, 20, 27)]
    sheet = Image.new('RGBA', (len(picks) * big[0].width, big[0].height), bg)
    for i, k in enumerate(picks):
        sheet.alpha_composite(big[k], (i * big[0].width, 0))
    sheet.convert('RGB').save(os.path.join(HERE, f'preview_{a.id}.png'))
    print(f'preview {a.id}: 대기 {len(r["idle"])} · 공격 {len(r["attack"])} 프레임 → preview_{a.id}.gif · .png')


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['body', 'weapon', 'preview'])
    ap.add_argument('png', nargs='?')
    ap.add_argument('--id', required=True)
    ap.add_argument('--type', choices=sorted(IDLE_TILT), default='sword')
    ap.add_argument('--grip')
    a = ap.parse_args()
    {'body': cmd_body, 'weapon': cmd_weapon, 'preview': cmd_preview}[a.cmd](a)
