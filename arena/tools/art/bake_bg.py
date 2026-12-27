"""art-src/*.webp -> assets/arenas(전장 도트: 경기장 960x408, 막사·타이틀 480x270)·assets/icons(UI 도트). 실행: python3 tools/art/bake_bg.py"""
import os, numpy as np
from multiprocessing import Pool
from PIL import Image
from snap import comps, order, snap, lab, palettize
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); SRC, DST = ROOT+'/art-src/', ROOT+'/assets/'
ICONS = 'coins swords shield heart trophy laurel calendar scroll market tent dummy lens horn star boot fist spark target chest chest_open potion whistle gear crown'.split()

def derare(o, n=4):
    """몇 픽셀 안 쓰인 섞인 색은 이웃의 가장 흔한 색으로"""
    m = o[..., 3] > 0; u, inv, c = np.unique(o[m][:, :3], axis=0, return_inverse=True, return_counts=True)
    idx = np.full(m.shape, -1); idx[m] = inv.ravel()
    for y, x in np.argwhere(m & np.isin(idx, np.where(c < n)[0])):
        w = idx[max(0, y-1):y+2, max(0, x-1):x+2].ravel(); w = w[(w >= 0) & (w != idx[y, x])]; w = w[c[w] >= n] if (c[w] >= n).any() else w
        if len(w): idx[y, x] = np.bincount(w).argmax()
    o[m, :3] = u[idx[m]]; return o

def quant(a, n):
    """OKLab k-means — 적은 초록·주황도 살아남도록 색마다 무게를 제곱근으로"""
    u, inv, c = np.unique(a.reshape(-1, 3)//4*4+2, axis=0, return_inverse=True, return_counts=True); L = lab(u); w = c**.5
    rng = np.random.default_rng(3); cen = [L[c.argmax()]]
    for _ in range(n-1):
        d = np.min(((L[:, None]-np.array(cen)[None])**2).sum(2), 1)*w; cen.append(L[d.argmax()])
    cen = np.array(cen)
    for _ in range(14):
        g = ((L[:, None]-cen[None])**2).sum(2).argmin(1)
        for k in range(n):
            q = g == k
            if q.any(): cen[k] = (L[q]*w[q, None]).sum(0)/w[q].sum()
    col = np.array([(u[g == k]*c[g == k, None]).sum(0)/max(1, c[g == k].sum()) for k in range(n)]).round().astype(np.uint8)
    return col[g][inv.ravel()].reshape(a.shape)

def arena(n):
    im = Image.open(SRC+f'arena_{n}.webp').convert('RGB'); k = 4
    if im.width == 2560: im = im.resize((1920, 1080), Image.BOX)
    w, h = im.width//k, im.height//k
    a = np.array(im).reshape(h, k, w, k, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, k*k, 3)
    Image.fromarray(quant(np.median(a, 2).astype(np.uint8), 64)).save(DST+f'arenas/{n}.png', optimize=True)

def icon(job):
    b, i = job; o = derare(palettize(snap(Image.open(SRC+'icons.webp').convert('RGBA').crop(b), 8.6), 14)[0], 2); Image.fromarray(o).save(DST+f'icons/{i}.png', optimize=True)

if __name__ == '__main__':
    for d in ('arenas', 'icons'): os.makedirs(DST+d, exist_ok=True)
    bs = [tuple(int(v) for v in b) for b in order(comps(Image.open(SRC+'icons.webp').convert('RGBA'), merge=12), 4)]
    with Pool(4) as p: p.map(arena, ['sand', 'harbor', 'crown', 'village', 'camp', 'title']); p.map(icon, list(zip(bs, ICONS)))
