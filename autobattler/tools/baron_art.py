#!/usr/bin/env python3
"""빚쟁이 대공(고블린 대부업자) 그림: python3 tools/baron_art.py → assets/chars/baron.png"""
from PIL import Image, ImageDraw
import os
W, H = 56, 60
OUT = (38, 20, 30, 255)
def c(h, a=255): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)
G = [c('2f5a2c'), c('4d8a38'), c('74b548'), c('a4d860')]          # 살
F = [c('3b1f4a'), c('5b2f6e'), c('7f479a'), c('a56cc0')]          # 외투
Y = [c('9a5a14'), c('d99524'), c('ffd24a'), c('fff2a8')]          # 금
K = [c('1f1a2a'), c('342c44'), c('50456a')]                      # 모자
R = [c('8c2030'), c('c83a3f'), c('f0705a')]
im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
# 다리·신발
for x in (19, 30): d.rectangle((x, 50, x + 6, 55), fill=K[0]); d.rectangle((x - 1, 54, x + 7, 57), fill=c('6a3a22')); d.line((x, 54, x + 6, 54), fill=c('9a5c34'))
# 배불뚝이 외투
d.ellipse((12, 30, 43, 55), fill=F[1]); d.ellipse((13, 30, 40, 50), fill=F[2]); d.ellipse((15, 32, 28, 44), fill=F[3]); d.ellipse((16, 34, 40, 53), fill=F[2])
d.pieslice((18, 32, 38, 58), 200, 340, fill=c('f4e2c0')); d.ellipse((21, 35, 35, 53), fill=c('f4e2c0')); d.ellipse((23, 44, 35, 53), fill=c('dcbf94'))
d.line((28, 37, 28, 52), fill=c('b8925e'))
for y in (39, 44, 49): d.rectangle((27, y, 28, y + 1), fill=Y[2]); d.point((27, y), fill=Y[3])
# 털 깃
for i, x in enumerate(range(13, 42, 4)): d.ellipse((x, 29 + (abs(x - 27) < 8) * 2, x + 6, 35 + (abs(x - 27) < 8) * 2), fill=c('e8dcd0') if i % 2 else c('fff8ee'))
# 나비넥타이
d.polygon(((22, 33), (27, 35), (22, 38)), fill=R[1]); d.polygon(((34, 33), (29, 35), (34, 38)), fill=R[1]); d.rectangle((27, 34, 29, 37), fill=R[2])
# 귀
for s in (0, 1):
    m = lambda x: W - 1 - x if s else x
    d.polygon(((m(15), 18), (m(1), 12), (m(4), 20), (m(14), 27)), fill=G[1]); d.polygon(((m(14), 19), (m(4), 14), (m(7), 20), (m(14), 25)), fill=c('d98a7a')); d.line((m(1), 12, m(14), 18), fill=G[2])
d.rectangle((4, 20, 5, 22), fill=Y[2]); d.point((4, 23), fill=Y[1])
# 얼굴
d.ellipse((11, 10, 44, 33), fill=G[1]); d.ellipse((12, 10, 42, 31), fill=G[2]); d.ellipse((15, 12, 28, 21), fill=G[3]); d.ellipse((14, 14, 41, 31), fill=G[2])
# 눈 (왼쪽을 봄)
d.rectangle((16, 19, 21, 24), fill=c('fff8d8')); d.rectangle((17, 20, 19, 24), fill=c('a01c28')); d.point((17, 20), fill=c('ffffff')); d.rectangle((17, 22, 18, 23), fill=OUT)
d.line((14, 17, 22, 19), fill=G[0], width=2)
d.ellipse((28, 16, 38, 26), fill=Y[1]); d.ellipse((29, 17, 37, 25), fill=c('dff6ff')); d.rectangle((30, 19, 33, 24), fill=c('a01c28')); d.rectangle((31, 21, 32, 23), fill=OUT); d.line((34, 18, 36, 20), fill=c('ffffff')); d.line((29, 15, 38, 14), fill=G[0], width=2)
for i, p in enumerate(((38, 24), (40, 27), (41, 30), (40, 33))): d.point(p, fill=Y[2 - i % 2]); d.point((p[0], p[1] + 1), fill=Y[1])
# 코·입·금니
d.polygon(((22, 21), (14, 27), (17, 30), (26, 27)), fill=G[2]); d.line((22, 21, 14, 27), fill=G[3]); d.line((15, 29, 25, 28), fill=G[0]); d.point((18, 28), fill=G[0])
d.arc((17, 22, 37, 32), 15, 140, fill=c('4a1420'), width=2); d.rectangle((24, 30, 25, 32), fill=Y[2]); d.rectangle((30, 29, 31, 31), fill=c('fff8d8'))
# 모자
d.rectangle((10, 9, 45, 11), fill=K[1]); d.rectangle((9, 10, 46, 11), fill=K[0]); d.rectangle((17, 0, 38, 9), fill=K[1]); d.rectangle((17, 0, 22, 9), fill=K[2]); d.rectangle((34, 0, 38, 9), fill=K[0]); d.rectangle((17, 6, 38, 8), fill=Y[1]); d.rectangle((17, 6, 24, 7), fill=Y[2]); d.rectangle((26, 5, 29, 9), fill=Y[2]); d.point((27, 6), fill=Y[3])
# 팔: 왼손 장부, 오른손 돈주머니
d.ellipse((8, 34, 18, 43), fill=F[1]); d.ellipse((9, 34, 16, 40), fill=F[2]); d.rectangle((2, 34, 13, 47), fill=R[0]); d.rectangle((3, 34, 12, 46), fill=R[1]); d.rectangle((4, 47, 13, 48), fill=c('fff3d6')); d.rectangle((5, 38, 10, 41), fill=Y[2]); d.point((7, 39), fill=Y[0]); d.ellipse((9, 41, 15, 46), fill=G[2]); d.point((11, 42), fill=G[3])
d.ellipse((37, 34, 47, 43), fill=F[1]); d.ellipse((40, 40, 54, 55), fill=c('8a5a30')); d.ellipse((41, 40, 52, 52), fill=c('b87c42')); d.ellipse((42, 41, 47, 46), fill=c('dca866')); d.rectangle((44, 37, 49, 41), fill=c('8a5a30')); d.line((43, 41, 50, 41), fill=Y[2]); d.rectangle((46, 45, 48, 50), fill=Y[2]); d.line((45, 46, 49, 46), fill=Y[1]); d.line((45, 49, 49, 49), fill=Y[1]); d.ellipse((42, 36, 47, 41), fill=G[2]); d.point((43, 37), fill=G[3])
# 외곽선
o = Image.new('RGBA', (W + 2, H + 2)); o.paste(im, (1, 1), im); a = o.split()[3]; q = o.copy(); p = q.load(); A = a.load()
for y in range(H + 2):
    for x in range(W + 2):
        if not A[x, y] and any(0 <= x + i < W + 2 and 0 <= y + j < H + 2 and A[x + i, y + j] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): p[x, y] = OUT
R_ = os.path.join(os.path.dirname(__file__), '..', 'assets', 'chars', 'baron.png'); q.save(R_); print(q.size)
