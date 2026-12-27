"""효과음 합성 → assets/sfx/*.ogg   실행: python3 tools/audio/sfx.py"""
from concurrent.futures import ThreadPoolExecutor
from synth import *
S = {}
def add(*xs):                                          # (소리, 시작 초, 크기) 겹치기
    n = max(int(SR * t) + len(x) for x, t, _ in xs); o = np.zeros(n)
    for x, t, g in xs: i = int(SR * t); o[i:i + len(x)] += x * g
    return o
def sq(ph, w=.5): return np.where((ph / (2 * np.pi)) % 1 < w, 1.0, -1.0)
def tone(f, d, k=5, amps=(1, .4, .2, .1)): n = int(SR * d); return harm(f, n, amps) * dec(d, k) * np.clip(np.arange(n) / 90, 0, 1)
def bell(f, d, k=5): n = int(SR * d); t = T(d); return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-k * (1 + i * .7) * t / d) for i, (r, a) in enumerate([(1, 1), (2.76, .5), (5.4, .25), (8.9, .12)]))[:n]
def whoosh(d, lo, hi, k=2.2): n = noise(d); t = T(d) / d; e = np.sin(np.pi * t ** .6) ** 2; return bp(n, lo, hi) * e
def thud(f, d, k=7): return np.sin(sweep(f * 2.6, f, d, 14)) * dec(d, k)
def crack(d, lo=1500): return hp(noise(d), lo) * dec(d, 9)
def seq(fs, gap, d, f=tone, **kw): return add(*[(f(x, d, **kw), i * gap, 1) for i, x in enumerate(fs)])
def N(s): return 440 * 2 ** (({"c": -9, "d": -7, "e": -5, "f": -4, "g": -2, "a": 0, "b": 2}[s[0]] + ("#" in s) - ("b" in s[1:]) + 12 * (int(s[-1]) - 4)) / 12)

# ---- 화면
S["click"] = add((tone(900, .05, 6), 0, .7), (tone(1350, .06, 6), .02, .6)); S["hover"] = tone(1250, .03, 6); S["pick"] = add((tone(620, .05), 0, 1), (tone(930, .07), .03, .8)); S["drop"] = add((thud(150, .1), 0, 1), (tone(500, .06), .01, .4))
S["deny"] = seq([190, 150], .08, .12, amps=(1, .7, .5, .4)); S["coin"] = add((bell(N("b5"), .12), 0, .8), (bell(N("e6"), .45), .07, 1)); S["wipe"] = whoosh(.34, 500, 3500); S["event"] = seq([N(x) for x in ("e5", "a5", "c#6")], .09, .3, bell)
S["levelup"] = seq([N(x) for x in ("c5", "e5", "g5", "c6", "e6")], .07, .35); S["level"] = add((seq([N(x) for x in ("g5", "c6", "e6", "g6")], .05, .5, bell), 0, 1), (whoosh(.4, 2000, 9000), 0, .3)); S["train"] = add((thud(170, .14), 0, 1), (crack(.05), 0, .5), (thud(190, .14), .16, 1), (crack(.05), .16, .5), (thud(210, .18), .32, 1.1), (crack(.06), .32, .6))
# ---- 때리고 맞기: 낮은 몸통 + 날카로운 껍질 + 짧은 꼬리
S["swing"] = whoosh(.16, 900, 5200); S["swing_big"] = add((whoosh(.26, 280, 2400), 0, 1), (whoosh(.2, 1200, 5000), .04, .4)); S["whoosh"] = whoosh(.2, 700, 3600); S["thrust"] = whoosh(.11, 1500, 7000)
S["hit"] = add((thud(120, .16, 8), 0, 1), (bp(noise(.1), 700, 3800) * dec(.1, 8), 0, .9), (crack(.03, 3000), 0, .7)); S["hit_soft"] = add((thud(170, .1, 8), 0, .8), (bp(noise(.07), 500, 2600) * dec(.07, 7), 0, .7))
S["punch"] = add((thud(140, .11, 8), 0, 1), (bp(noise(.05), 400, 1900) * dec(.05, 6), 0, .8)); S["crit"] = add((thud(82, .32, 6), 0, 1.1), (bp(noise(.22), 600, 5200) * dec(.22, 6), 0, 1), (crack(.05, 3500), 0, 1), (bell(1900, .3), .01, .25))
S["block"] = add((bell(820, .16, 7), 0, .8), (thud(180, .1), 0, .8), (crack(.03), 0, .5)); S["parry"] = add((bell(2350, .5, 6), 0, 1), (bell(3150, .4, 7), .012, .6), (crack(.03, 4000), 0, .8)); S["shield"] = add((bell(520, .5), 0, .7), (tone(780, .5, 4), .03, .4), (whoosh(.35, 1200, 5000), 0, .4))
S["ko"] = add((thud(58, .6, 5), 0, 1.3), (bp(noise(.4), 200, 2600) * dec(.4, 6), 0, 1), (crack(.06, 2500), 0, 1), (sq(sweep(900, 140, .4, 3)) * dec(.4, 4), .05, .16))
S["stun"] = np.sin(sweep(700, 500, .3) + 3 * np.sin(2 * np.pi * 11 * T(.3))) * dec(.3, 4)
# ---- 쏘고 던지기
S["bow"] = add((np.sin(sweep(420, 170, .13, 5)) * dec(.13, 7), 0, .8), (whoosh(.15, 1800, 8000), .02, .7)); S["xbow"] = add((thud(230, .08), 0, .9), (crack(.03, 1800), 0, .7), (whoosh(.13, 1200, 7000), .02, .7)); S["throw"] = whoosh(.22, 350, 1700)
S["magic"] = add((np.sin(sweep(500, 1300, .2, 3)) * dec(.2, 4), 0, .7), (whoosh(.18, 2500, 9000), 0, .35)); S["rain"] = add(*[(whoosh(.13, 1600, 7500), i * .055, .5 + .4 * rng.random()) for i in range(12)]); S["hook"] = add(*[(bell(1500 + 260 * (i % 3), .05), i * .035, .5) for i in range(8)], (whoosh(.3, 400, 3000), 0, .8))
# ---- 원소
def boom(d, f, hi): return add((thud(f, d, 5), 0, 1.3), (lp(noise(d), hi) * dec(d, 5), 0, 1.4), (crack(.05, 1500), 0, .7))
S["boom"] = boom(.5, 60, 1500); S["boom_big"] = add((boom(1.1, 38, 1200), 0, 1.2), (boom(.6, 55, 2200), .05, .6)); S["quake"] = add((boom(.9, 34, 700), 0, 1.2), (lp(noise(.9), 300) * dec(.9, 3), .06, 2)); S["fire"] = add((bp(noise(.34), 300, 2600) * dec(.34, 4) * (1 + .4 * np.sin(2 * np.pi * 24 * T(.34))), 0, 1), (thud(90, .2), 0, .6))
S["ice"] = add(*[(bell(2100 * 2 ** (rng.integers(0, 10) / 12), .22, 6), i * .022, .5) for i in range(7)], (crack(.12, 3000), 0, .9)); z = noise(.24); S["zap"] = add((sq(sweep(1700, 240, .24, 3) + 6 * np.cumsum(lp(z, 900)) / 40) * dec(.24, 4), 0, .45), (crack(.1, 2500), 0, .7))
S["thunder"] = add((crack(.12, 1500), 0, 1), (lp(noise(.9), 900) * dec(.9, 4), .02, 1.8), (thud(48, .7), .02, 1)); S["fall"] = np.sin(sweep(1500, 260, .75, 1.4)) * np.linspace(.2, 1, len(T(.75))) * .7 + lp(noise(.75), 2200) * np.linspace(0, .5, len(T(.75))) ** 1.5
S["wind"] = bp(noise(1.5), 250, 1500) * np.sin(np.pi * T(1.5) / 1.5) ** 1.5 * (1 + .5 * np.sin(2 * np.pi * 2.6 * T(1.5))); S["whirl"] = add(*[(whoosh(.18, 500 + 160 * i, 3600), i * .11, .8) for i in range(6)])
# ---- 필살·호령·상태
S["cast"] = add((seq([N(x) for x in ("a5", "e6", "a6")], .04, .22), 0, .7), (whoosh(.3, 1500, 7000), 0, .5)); S["ready_skill"] = seq([N("e6"), N("b6")], .05, .2, bell); S["cutin"] = add((whoosh(.3, 300, 6000), 0, 1), (thud(70, .4, 5), .14, 1.2), (bell(N("a5"), .6), .15, .5), (bell(N("e6"), .6), .17, .4))
S["heal"] = seq([N(x) for x in ("c6", "e6", "g6")], .06, .3, bell); S["holy"] = add(*[(bell(N(x), 1.1, 4), i * .05, .7) for i, x in enumerate(("c5", "g5", "c6", "e6", "g6"))]); S["summon"] = add((np.sin(sweep(130, 420, .5, 2) + 2 * np.sin(2 * np.pi * 7 * T(.5))) * np.sin(np.pi * T(.5) / .5), 0, .8), (bp(noise(.5), 300, 1200) * dec(.5, 3), 0, .5))
def growl(d, f): return lp(sq(sweep(f * 1.5, f, d, 3) + 1.4 * np.sin(2 * np.pi * 31 * T(d)), .4) + .8 * noise(d), 900) * np.sin(np.pi * (T(d) / d) ** .5)
S["roar"] = add((growl(.7, 78), 0, 1), (thud(60, .5), 0, .7)); S["dash"] = add((whoosh(.3, 300, 4200), 0, 1), (thud(95, .16), 0, .7)); S["blink"] = add((np.sin(sweep(1700, 320, .14, 3)) * dec(.14, 3), 0, .5), (np.sin(sweep(320, 1500, .16, 3)) * dec(.16, 3), .12, .5), (whoosh(.26, 2000, 8000), 0, .5))
def horn(f, d): n = int(SR * d); return lp(harm(f, n, [1, .8, .7, .5, .4, .3, .2, .15], .15), 2200) * adsr(n - 2205, .04, .1, .8, .05)[:n]
S["horn"] = add((horn(N("g3"), .2), 0, .8), (horn(N("c4"), .7), .16, 1), (horn(N("g4"), .7), .16, .6)); S["gong"] = sum(a * np.sin(2 * np.pi * f * T(2)) * np.exp(-k * T(2)) for f, a, k in ((98, 1, 1.6), (147, .7, 2), (233, .5, 2.6), (311, .4, 3), (470, .3, 4), (742, .2, 6))) + lp(noise(2), 3000) * np.exp(-9 * T(2)) * .6
S["ready"] = add(*[(thud(110, .2), i * .16, .7 + .15 * i) for i in range(3)]); 
def crowd(d, up): n = int(SR * d); e = np.sin(np.pi * np.linspace(0, 1, n) ** up); v = sum(bp(noise(d), f, f * 1.5) * (1 + .5 * np.sin(2 * np.pi * r * T(d) + p)) for f, r, p in ((420, 3.1, 0), (700, 4.3, 1), (1100, 5.7, 2), (1700, 7.1, 3))); return v * e
def claps(d, n): return add(*[(bp(noise(.02), 900, 3200) * dec(.02, 4), rng.random() * d, .3 + .7 * rng.random()) for _ in range(n)])
S["cheer"] = add((crowd(1.7, .5), 0, 1), (claps(1.4, 90), .1, .5), *[(np.sin(sweep(1300 + 300 * i, 2300 + 200 * i, .3, 1.5)) * np.sin(np.pi * T(.3) / .3), .15 + i * .3, .08) for i in range(3)]); S["crowd"] = add((crowd(3, .8), 0, 1), (claps(2.6, 130), .1, .4))
S["win"] = add(*[(horn(N(x), d), t, g) for x, t, d, g in (("c4", 0, .16, .7), ("e4", 0, .16, .6), ("g4", 0, .16, .7), ("c4", .18, .16, .7), ("e4", .18, .16, .6), ("g4", .18, .16, .7), ("f4", .36, .3, .7), ("a4", .36, .3, .7), ("c5", .36, .3, .8), ("g4", .7, 1.3, .8), ("c5", .7, 1.3, .8), ("e5", .7, 1.3, .9))], *[(bell(N(x), 1, 4), .7 + i * .06, .3) for i, x in enumerate(("c6", "e6", "g6", "c7"))])
S["lose"] = add(*[(horn(N(x), .5), i * .3, .7) for i, x in enumerate(("e4", "eb4", "d4"))], (horn(N("c#4"), 1.2), .9, .7), (horn(N("g3"), 1.2), .9, .5))
if __name__ == "__main__":
    with ThreadPoolExecutor(4) as ex: list(ex.map(lambda k: save(k, S[k], rms=.27), S))
    print(len(S), "개")
