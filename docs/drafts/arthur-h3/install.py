"""아서 대기 8·공격 16 시안을 게임 시트로 (시험) — python3 docs/drafts/arthur-h3/install.py
시트 = 대기 8 + 공격 16 + 지금 정지 프레임(still). 베기 궤적은 지금 시트 타격 프레임(43)의 궤적 색만 같은 자리에 몸 뒤로 깐다 (비교 GIF 처럼 4px 옮기면 프레임 왼쪽 끝에서 잘린다).
지금 시트는 git main 에서 읽어 여러 번 돌려도 결과가 같다. 되돌리기: git checkout origin/main -- public/assets/custom
"""
import io, json, os, subprocess
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..', '..', '..')
CUSTOM = os.path.join(ROOT, 'public', 'assets', 'custom')
W, H = 56, 40
SMEAR = {(255, 244, 214), (255, 210, 122)}      # char-13/anim.py SMEAR·SMEAR2

show = lambda p: subprocess.check_output(['git', 'show', f'origin/main:public/assets/custom/{p}'], cwd=ROOT)
old = Image.open(io.BytesIO(show('chars/arthur.png'))).convert('RGBA')
entry = json.loads(show('manifest.json'))['sprites']['char_arthur']
load = lambda d, n: (Image.open(os.path.join(HERE, d, n + '.png')).convert('RGBA'), json.load(open(os.path.join(HERE, d, n + '.json'))))
(idle, ij), (atk, aj) = load('idle8', 'arthur_idle8'), load('attack16', 'arthur_attack16')
ni, na = len(ij['ms']), len(aj['ms'])
cell = lambda im, k: im.crop((k * W, 0, k * W + W, H))

old_hit = cell(old, entry['animations']['attack']['frames'][entry['animations']['attack']['hit']])
trail = Image.new('RGBA', (W, H))
for y in range(H):
    for x in range(W):
        p = old_hit.getpixel((x, y))
        if p[:3] in SMEAR and p[3]:
            trail.putpixel((x, y), p)
assert trail.getbbox(), '궤적 색을 못 찾음'

sheet = Image.new('RGBA', ((ni + na + 1) * W, H))
for k in range(ni):
    sheet.alpha_composite(cell(idle, k), (k * W, 0))
for k in range(na):
    if k == aj['hit']:
        sheet.alpha_composite(trail, ((ni + k) * W, 0))
    sheet.alpha_composite(cell(atk, k), ((ni + k) * W, 0))
sheet.alpha_composite(cell(old, entry['still']), ((ni + na) * W, 0))
sheet.save(os.path.join(CUSTOM, 'chars', 'arthur.png'))

entry['animations'] = {'idle': {'frames': list(range(ni)), 'ms': ij['ms'], 'loop': True},
                       'attack': {'frames': list(range(ni, ni + na)), 'ms': aj['ms'], 'hit': aj['hit']}}
entry['still'] = ni + na
entry['rig']['frames'] = ij['rigFrames'] + aj['rigFrames']
mp = os.path.join(CUSTOM, 'manifest.json')
mf = json.load(open(mp))
mf['sprites']['char_arthur'] = entry
json.dump(mf, open(mp, 'w'), ensure_ascii=False, indent=2)
print('arthur', sheet.size, 'trail', trail.getbbox())
