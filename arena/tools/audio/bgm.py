"""배경음 다섯 곡 합성 → assets/bgm/*.ogg   실행: python3 tools/audio/bgm.py [곡 이름...]
곡 = 화음 줄 + 가락 줄(음:박). 꼬리(잔향)는 앞으로 접어 넣어 이음매 없이 반복된다"""
import sys
from concurrent.futures import ProcessPoolExecutor
from synth import *
STEP = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
def midi(s): return 12 * (int(s[-1]) + 1) + STEP[s[0]] + s.count("#") - s[1:].count("b")
def hz(m): return 440 * 2 ** ((m - 69) / 12)
CH = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "M7": (0, 4, 7, 11), "sus": (0, 5, 7), "dim": (0, 3, 6)}
def chord(s):                                          # "Am/E" -> (저음, 화음들)
    s, _, b = s.partition("/"); k = 2 if len(s) > 1 and s[1] in "#b" else 1; r = midi(s[:k].lower() + "3"); low = midi(b.lower() + "2") if b else r - 12; return low, [r + i for i in CH[s[k:]]]

# ---- 악기 (음, 길이 초) -> 소리
def pluck(m, d, bright=.55):
    f = hz(m); N = int(SR / f); n = int(SR * min(2.2, d + .9)); x = np.zeros(n); x[:N] = lp(rng.uniform(-1, 1, N), 1500 + 6500 * bright); a = np.zeros(N + 2); a[0] = 1; g = .996 - .0016 * max(0, (m - 60) / 12); a[N] = a[N + 1] = -.5 * g; y = lfilter([1.0], a, x); y[-2000:] *= np.linspace(1, 0, 2000); return y * 1.6
def flute(m, d): n = int(SR * d); e = adsr(n, .035, .1, .85, .09); L = len(e); return (harm(hz(m), L, [1, .22, .12, .04], .22) + bp(noise(L / SR + .01)[:L], hz(m) * .9, hz(m) * 3) * .10) * e * .75
def accordion(m, d): n = int(SR * d); e = adsr(n, .03, .1, .8, .07); L = len(e); A = [1, .55, .6, .3, .32, .16, .16, .09, .08]; return (harm(hz(m), L, A) + .7 * harm(hz(m), L, A, 0, .0042)) * e * .32
def lead(m, d): n = int(SR * d); e = adsr(n, .008, .12, .62, .06); L = len(e); return harm(hz(m), L, [abs(np.sin(np.pi * k * .25)) / k * 1.3 for k in range(1, 26)], .25) * e * .7
def brass(m, d): n = int(SR * d); e = adsr(n, .045, .12, .75, .08); L = len(e); b = np.clip(np.arange(L) / (SR * .09), .25, 1); return (harm(hz(m), L, [1, .8, .65], .12) + b * harm(hz(m), L, [0, 0, 0, .5, .4, .3, .22, .16, .1], .12)) * e * .42
def strings(m, d): n = int(SR * d); e = adsr(n, .12, .2, .85, .25); L = len(e); A = [1 / k for k in range(1, 14)]; return lp(sum(harm(hz(m), L, A, .1, dt) for dt in (-.004, 0, .0045)), 2600) * e * .2
def bass(m, d): n = int(SR * d); e = adsr(n, .006, .14, .6, .05); L = len(e); return lp(harm(hz(m), L, [1, .55, .35, .25, .16, .1]), 900) * e * .95
def bell(m, d): t = T(1.4); f = hz(m); return (np.sin(2 * np.pi * f * t) * np.exp(-3.5 * t) + .4 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-9 * t)) * .6
def kick(v=1): d = .28; return (np.sin(sweep(170, 46, d, 12)) * dec(d, 5)) * 1.1
def snare(v=1): d = .2; return bp(noise(d), 900, 7000) * dec(d, 6) * .8 + np.sin(sweep(300, 180, d, 9)) * dec(d, 9) * .5
def hat(v=1): return hp(noise(.05), 7000) * dec(.05, 5) * .5
def tamb(v=1): return hp(noise(.1), 5200) * dec(.1, 5) * (1 + .5 * np.sin(2 * np.pi * 60 * T(.1))) * .4
def taiko(v=1): d = .5; return np.sin(sweep(130, 58, d, 9)) * dec(d, 5) * 1.3 + lp(noise(d), 500) * dec(d, 12) * .8
def shaker(v=1): return bp(noise(.07), 4500, 11000) * np.sin(np.pi * T(.07) / .07) * .3
def crash(v=1): return hp(noise(1.4), 3500) * dec(1.4, 5) * .5
DR = {"k": kick, "s": snare, "h": hat, "t": tamb, "o": taiko, "x": shaker, "c": crash}

class Song:
    def __init__(s, bpm, bars, beats=4): s.q = 60 / bpm; s.beats = beats; s.n = int(SR * s.q * beats * bars); s.b = np.zeros((s.n + SR * 4, 2)); s.bars = bars
    def put(s, x, beat, g=1.0, pan=0.0):
        i = int(beat * s.q * SR); x = x[: len(s.b) - i]; s.b[i:i + len(x), 0] += x * g * np.sqrt((1 - pan) / 2) * 1.2; s.b[i:i + len(x), 1] += x * g * np.sqrt((1 + pan) / 2) * 1.2
    def melody(s, inst, text, at=0, g=1.0, pan=0.0, up=0, gate=.93):
        t = at * s.beats
        for w in text.replace("|", " ").split():
            n, _, d = w.partition(":"); d = float(d or 1)
            if n != "-": s.put(inst(midi(n) + up, d * s.q * gate), t, g, pan)
            t += d
        assert abs((t / s.beats) % 1) < 1e-6, f"박이 안 맞음 {t} {text[:40]}"
        return t / s.beats
    def drums(s, pat, a, b, g=1.0):                     # pat = {"k": "x...x..."} 한 마디를 칸으로 나눔
        for bar in range(a, b):
            for k, p in pat.items():
                for i, c in enumerate(p):
                    if c != ".": s.put(DR[k](), bar * s.beats + i * s.beats / len(p), g * {"x": 1, "o": .55, "-": .3}[c], {"h": .3, "x": -.35, "t": .25}.get(k, 0))
    def out(s, name, wet=.2, size=1.3):
        ir = np.stack([noise(size) * dec(size, 6), noise(size) * dec(size, 6)], 1); ir = np.stack([lp(ir[:, i], 5200) for i in (0, 1)], 1); ir /= np.sqrt((ir ** 2).sum(0)); d = np.stack([hp(s.b[:, i], 180) for i in (0, 1)], 1); w = np.stack([fftconvolve(d[:, i], ir[:, i])[: len(s.b)] for i in (0, 1)], 1); x = s.b + w * wet
        o = x[: s.n].copy(); tail = x[s.n:]; o[: len(tail)] += tail; o = np.tanh(o / np.percentile(np.abs(o), 99.9) * .8); save(name, o, "bgm", .42, 4); return name, round(s.n / SR, 1)

def arp(s, inst, ch, pat, bar, g, pan=0, up=0, div=8):
    _, n = ch; n = n + [n[0] + 12, n[1] + 12, n[2] + 12]
    for i, c in enumerate(pat):
        if c != ".": s.put(inst(n[int(c)] + up, s.beats / div * s.q * 1.5), bar * s.beats + i * s.beats / div, g, pan)

def title():
    s = Song(126, 24); C = "C G/B Am F C/E F Dm7 G C G/B Am F Dm7 G C C7 F G Em Am Dm7 G Gsus G".split()
    for b, c in enumerate(C):
        ch = chord(c); arp(s, pluck, ch, "02132413" if b < 16 else "01234543", b, .34, -.35, 12); 
        for i, v in enumerate((1, 0, .7, .8)): s.put(bass(ch[0] + (0 if i < 3 else 7), .8 * s.q), b * 4 + i, .62 * v) if v else None
        for n in ch[1]: s.put(strings(n + 12, 4 * s.q), b * 4, .30, .15)
    A = "g4:1 c5:1 d5:.5 e5:1.5 | d5:1.5 b4:.5 g4:2 | a4:1 c5:1 e5:1 d5:.5 c5:.5 | c5:1.5 a4:.5 f4:1 g4:.5 a4:.5"
    s.melody(brass, A + "| g4:1 c5:1 e5:.5 g5:1.5 | a5:1 g5:.5 f5:.5 e5:1 c5:1 | d5:1.5 e5:.5 f5:1 a4:1 | b4:1 d5:1 g5:2", 0, .62)
    s.melody(brass, A + "| f5:1 e5:.5 d5:.5 c5:1 a4:1 | b4:1 c5:1 d5:1 g5:1 | c5:3 g4:.5 a4:.5 | bb4:2 c5:1 d5:1", 8, .62)
    s.melody(flute, "a5:1.5 g5:.5 f5:1 c5:1 | b4:1 d5:1 g5:1.5 f5:.5 | e5:1 g5:1 b5:1 g5:1 | a5:2 e5:1 c5:1 | f5:1.5 e5:.5 d5:1 a4:1 | b4:1 c5:.5 d5:.5 e5:1 f5:1 | g5:3 a5:.5 b5:.5 | g5:2 g4:.5 a4:.5 b4:1", 16, .8, .2)
    s.melody(bell, "-:4|" * 7 + "g6:.5 a6:.5 b6:.5 d7:.5 g6:2 |" + "c7:1 g6:1 e6:1 g6:1 | b6:1 g6:1 d6:2 | c7:1 a6:1 e6:2 | a6:1 f6:1 c6:2", 0, .26, .4)
    s.drums({"k": "x...x...", "s": "..x...x.", "h": "xoxoxoxo", "t": "..o...o."}, 0, 16, .42); s.drums({"k": "x..xx...", "s": "..x...xo", "x": "xoxoxoxo"}, 16, 24, .42); s.drums({"s": "x-x-xoxx"}, 23, 24, .3)
    for b in (0, 8, 16): s.put(crash(), b * 4, .3)
    return s.out("title", .22)
def camp():
    s = Song(152, 32, 3); C = "G D/F# Em C G C D D7 G D/F# Em C Am D7 G G Em Bm C G C G/B Am D Em Bm C G Am D7 G G".split()
    for b, c in enumerate(C):
        ch = chord(c); s.put(pluck(ch[0], 1.6 * s.q, .3), b * 3, .8); s.put(bass(ch[0], 1.2 * s.q), b * 3, .3)
        for i in (1, 2):
            for j, n in enumerate(ch[1][-3:]): s.put(pluck(n + 12, .8 * s.q, .4), b * 3 + i + j * .03, .26, -.35)
        if b >= 16:
            for n in ch[1]: s.put(strings(n + 12, 3 * s.q), b * 3, .2, .2)
    A = "d5:1.5 b4:.5 g4:1 | a4:1 d5:1 a4:1 | b4:1.5 c5:.5 b4:1 | g4:2 e4:1"
    s.melody(accordion, A + "| g4:1 b4:1 d5:1 | e5:1.5 d5:.5 c5:1 | a4:3 | -:1 d4:1 g4:1", 0, .62, .1); s.melody(accordion, A + "| c5:1.5 b4:.5 a4:1 | f#4:1 a4:1 c5:1 | b4:1 g4:2 | -:1 g4:.5 a4:.5 b4:1", 8, .62, .1)
    s.melody(flute, "g5:2 f#5:1 | d5:2 b4:1 | c5:1 e5:1 g5:1 | d5:3 | e5:1.5 d5:.5 c5:1 | b4:1 d5:1 g5:1 | e5:1.5 d5:.5 c5:1 | a4:3 | g5:2 a5:1 | b5:1.5 a5:.5 f#5:1 | g5:1 e5:1 c5:1 | d5:2 b4:1 | c5:1.5 b4:.5 a4:1 | f#4:1 a4:1 d5:1 | g4:3 | -:3", 16, .8, .25)
    s.melody(bell, "-:3|" * 6 + "a5:.5 d6:.5 f#6:.5 a6:.5 d6:1 | -:3 |" + "-:3|" * 6 + "g5:.5 b5:.5 d6:.5 g6:.5 b6:1 | -:3", 0, .3, .45)
    s.drums({"x": "x.oxo.", "t": "....o."}, 0, 32, .5); s.drums({"k": "x....."}, 8, 32, .3); return s.out("camp", .24)
def battle():
    s = Song(156, 32); C = "Am F G Am Am F G E7 Am F G C Dm Am Bdim E7 F G Em Am F G C C7 F G E7 Am Dm Am E7 E7".split()
    for b, c in enumerate(C):
        ch = chord(c)
        for i in range(8): s.put(bass(ch[0] + (12 if i in (3, 6) else 0), .42 * s.q), b * 4 + i * .5, .66)
        arp(s, pluck, ch, "0121031210213121" if b < 16 else "0123432101234321", b, .24, -.4, 12, 16)
        for t, d in ((0, .4), (1.5, .4), (3, .8)) if b % 2 == 0 else ((0, .4), (1.5, .9)):
            for n in ch[1][:3]: s.put(brass(n + 12, d * s.q), b * 4 + t, .2, .3)
        if b >= 16:
            for n in ch[1][:3]: s.put(strings(n + 12, 4 * s.q), b * 4, .24, -.1)
    A = "e5:.5 a5:1 e5:.5 c5:.5 d5:.5 e5:1 | f5:.5 e5:.5 c5:1 a4:1 c5:1 | d5:.5 g5:1 d5:.5 b4:.5 c5:.5 d5:1 | c5:.5 b4:.5 a4:3"
    s.melody(lead, A + "| e5:.5 a5:1 e5:.5 a5:.5 b5:.5 c6:1 | a5:.5 g5:.5 f5:1 c5:1 f5:1 | g5:.5 d5:.5 g5:.5 a5:.5 b5:1 g5:1 | g#5:1.5 e5:.5 b4:1 e5:1", 0, .5, .05); s.melody(lead, A.replace("c5:.5 b4:.5 a4:3", "e5:.5 d5:.5 c5:1 e5:1 g5:1") + "| a5:1 f5:.5 d5:.5 a4:1 d5:1 | c5:.5 e5:.5 a5:1 e5:1 c5:1 | d5:.5 f5:.5 a5:.5 b5:.5 a5:1 f5:1 | e5:1 g#5:1 b5:1 d6:1", 8, .5, .05)
    B = "c6:1.5 a5:.5 f5:1 a5:1 | b5:1.5 g5:.5 d5:1 g5:1 | g5:1 b5:.5 a5:.5 g5:1 e5:1 | a5:3 e5:.5 g5:.5"
    s.melody(brass, B + "| a5:1.5 c6:.5 a5:1 f5:1 | g5:1.5 b5:.5 d6:1 b5:1 | c6:3 g5:1 | bb5:2 g5:1 e5:1", 16, .55); s.melody(brass, B.replace("g5:1 b5:.5 a5:.5 g5:1 e5:1", "g#5:1 b5:.5 a5:.5 g#5:1 e5:1") + "| f5:1 a5:1 d6:1 a5:1 | c6:1 b5:.5 a5:.5 e5:2 | g#5:1 b5:1 e6:1 d6:1 | b5:1 g#5:1 e5:1 -:1", 24, .55)
    s.melody(lead, ("a5:.5 f5:.5 c5:.5 f5:.5 a5:.5 f5:.5 c5:.5 f5:.5 | b5:.5 g5:.5 d5:.5 g5:.5 b5:.5 g5:.5 d5:.5 g5:.5 |") * 1, 16, .2, -.3)
    s.drums({"k": "x..x..x.x.x...x.", "s": "....x.......x..-", "h": "x.x.x.x.x.x.x.x."}, 0, 16, .5); s.drums({"k": "x...x...x...x...", "s": "....x.......x...", "h": "xoxoxoxoxoxoxoxo", "t": "..x...x...x...x."}, 16, 32, .5)
    for b in (7, 15, 23, 31): s.drums({"s": "........x-xoxxxx", "o": "x...x...x...x..."}, b, b + 1, .4)
    for b in (0, 8, 16, 24): s.put(crash(), b * 4, .35)
    return s.out("battle", .16, 1.0)
def boss():
    s = Song(168, 24); C = "Dm Dm Bb A7 Dm Dm Eb A7 Dm Dm Bb A7 Gm Dm Eb A7 Bb C Dm Dm Gm Bb A7 A7".split()
    for b, c in enumerate(C):
        ch = chord(c)
        for i, k in enumerate("0010010300100312"): s.put(bass(ch[0] + {"0": 0, "1": 12, "2": 13, "3": 7}[k], .22 * s.q), b * 4 + i * .25, .5 if k == "0" else .62)
        for t in (0, .75, 1.5, 2.5, 3.25):
            for n in ch[1][:3]: s.put(brass(n, .3 * s.q), b * 4 + t, .3, .25)
        for n in ch[1][:3]: s.put(strings(n + 12, 4 * s.q), b * 4, .3, -.15)
    A = "d5:1.5 f5:.5 e5:1 d5:1 | a5:2 g#5:1 a5:1 | bb5:1.5 a5:.5 g5:1 f5:1 | e5:2 c#5:1 e5:1"
    s.melody(brass, A + "| d5:1.5 f5:.5 a5:1 d6:1 | c6:1 bb5:1 a5:1 f5:1 | g5:1.5 bb5:.5 eb6:1 d6:1 | c#6:2 a5:2", 0, .6); s.melody(brass, A + "| g5:1 bb5:1 d6:1 bb5:1 | a5:1.5 f5:.5 d5:2 | eb5:1 g5:1 bb5:1 g5:1 | a5:1 c#6:1 e6:2", 8, .6); s.melody(lead, A + "| g5:1 bb5:1 d6:1 bb5:1 | a5:1.5 f5:.5 d5:2 | eb5:1 g5:1 bb5:1 g5:1 | a5:1 c#6:1 e6:2", 8, .26, -.3, 12)
    s.melody(lead, "f5:.5 d5:.5 bb4:.5 d5:.5 f5:.5 bb5:.5 f5:.5 d5:.5 | g5:.5 e5:.5 c5:.5 e5:.5 g5:.5 c6:.5 g5:.5 e5:.5 | a5:.5 f5:.5 d5:.5 f5:.5 a5:.5 d6:.5 a5:.5 f5:.5 | d6:1 c#6:1 d6:1 e6:1 | bb5:.5 g5:.5 d5:.5 g5:.5 bb5:.5 d6:.5 bb5:.5 g5:.5 | f6:1 d6:1 bb5:1 f5:1 | e5:.5 a5:.5 c#6:.5 e6:.5 c#6:.5 a5:.5 e5:.5 c#5:.5 | a4:.5 c#5:.5 e5:.5 g5:.5 a5:2", 16, .5)
    s.drums({"o": "x.....x.x...x...", "k": "x..x..x.x..x..x.", "s": "....x.......x.x-", "h": "xoxoxoxoxoxoxoxo"}, 0, 24, .46)
    for b in (7, 15, 23): s.drums({"o": "x.x.x.x.xxxxxxxx"}, b, b + 1, .4)
    for b in (0, 8, 16): s.put(crash(), b * 4, .4)
    return s.out("boss", .18, 1.2)
def ready():
    s = Song(118, 8); C = "G F C G G F Am7 D".split()
    for b, c in enumerate(C):
        ch = chord(c)
        for i in range(4): s.put(bass(ch[0] + (7 if i == 3 else 0), .5 * s.q), b * 4 + i, .6)
        for t in (0, 1.5, 2.5):
            for n in ch[1][:3]: s.put(pluck(n + 12, .5 * s.q, .6), b * 4 + t, .3, -.3)
    s.melody(brass, "g4:.75 g4:.25 b4:1 d5:1 b4:1 | c5:.75 c5:.25 a4:1 f4:2 | e4:.75 g4:.25 c5:1 e5:1 c5:1 | d5:1.5 c5:.5 b4:2 | g4:.75 g4:.25 b4:1 d5:1 g5:1 | f5:1 e5:.5 d5:.5 c5:1 a4:1 | c5:1 e5:1 g5:1 e5:1 | d5:1 f#5:1 a5:1 -:1", 0, .5)
    s.drums({"s": "x..-x.x-x..-x-xx", "o": "x.......x......."}, 0, 8, .34); return s.out("ready", .2)
ALL = {"title": title, "camp": camp, "battle": battle, "boss": boss, "ready": ready}
def run(k): return ALL[k]()
if __name__ == "__main__":
    with ProcessPoolExecutor(2) as ex:
        for r in ex.map(run, sys.argv[1:] or ALL): print(*r)
