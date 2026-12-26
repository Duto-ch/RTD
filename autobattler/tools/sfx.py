#!/usr/bin/env python3
"""효과음 합성 → assets/sfx/*.wav (22050Hz 모노). 실행: python3 tools/sfx.py"""
import numpy as np, wave
from pathlib import Path
O = Path(__file__).resolve().parent.parent / 'assets/sfx'; O.mkdir(parents=True, exist_ok=True)
SR = 22050; rnd = np.random.RandomState(1)
def T(s): return np.arange(int(SR * s)) / SR
def env(n, a=0.004, d=8.0): t = np.arange(n) / SR; return np.minimum(1, t / a) * np.exp(-t * d)
def osc(f, s, kind='sq', duty=0.5):
    f = np.broadcast_to(f, (int(SR * s),)); p = np.cumsum(f) / SR % 1
    return {'sq': np.where(p < duty, 1., -1.), 'tri': 4 * np.abs(p - .5) - 1, 'saw': 2 * p - 1, 'sin': np.sin(2 * np.pi * p)}[kind]
def noise(s, lo=0.0, hi=1.0):  # 간단한 대역 잡음 (lo·hi = 0~1 나이퀴스트 비율)
    n = rnd.uniform(-1, 1, int(SR * s)); F = np.fft.rfft(n); k = np.linspace(0, 1, len(F)); F[(k < lo) | (k > hi)] = 0
    x = np.fft.irfft(F, len(n)); return x / (np.abs(x).max() + 1e-9)
def sweep(a, b, s, p=1.0): return a + (b - a) * (np.linspace(0, 1, int(SR * s)) ** p)
def mix(*xs):
    n = max(len(x) + o for x, o in [(x if isinstance(x, tuple) else (x, 0)) for x in xs]); out = np.zeros(n)
    for x in xs:
        x, o = x if isinstance(x, tuple) else (x, 0); out[o:o + len(x)] += x
    return out
def at(s): return int(SR * s)
def note(f, s, kind='tri', d=7, v=1.0): x = osc(f, s, kind); return x * env(len(x), 0.004, d) * v
def bell(f, s=0.5, d=7): return note(f, s, 'sin', d, .7) + note(f * 2.01, s, 'sin', d * 1.6, .3) + note(f * 3.02, s, 'sin', d * 2.4, .15)
def save(name, x, vol=0.7):
    x = np.tanh(x * 1.1); x = x / (np.abs(x).max() + 1e-9) * vol; k = min(200, len(x)); x[-k:] *= np.linspace(1, 0, k)
    with wave.open(str(O / f'{name}.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
N = {n: 440 * 2 ** ((i - 9) / 12) for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
def nt(s): return N[s[:-1]] * 2 ** (int(s[-1]) - 4)
def seq(ns, step, s=.4, kind='tri', d=6, v=.6): return mix(*[(note(nt(n), s, kind, d, v), at(i * step)) for i, n in enumerate(ns)])

save('click', mix(note(900, .05, 'sq', 60, .5), noise(.03, .3, .9) * env(at(.03), .001, 90) * .4), .35)
save('hover', note(1250, .03, 'tri', 80), .16)
save('deny', mix(note(180, .12, 'sq', 14, .6), (note(140, .14, 'sq', 14, .6), at(.09))), .35)
save('coin', mix(bell(nt('B5'), .12, 20), (bell(nt('E6'), .4, 9), at(.055))), .4)
save('buy', mix(bell(nt('B5'), .1, 20), (bell(nt('E6'), .3, 10), at(.05)), (noise(.08, .2, .7) * env(at(.08), .001, 40) * .5, 0)), .45)
save('sell', mix((bell(nt('E6'), .1, 18), 0), (bell(nt('B5'), .12, 16), at(.05)), (bell(nt('G5'), .3, 10), at(.1))), .42)
save('reroll', mix(*[(noise(.05, .25, .8) * env(at(.05), .002, 50) * (.5 + .1 * i), at(.045 * i)) for i in range(5)], (bell(nt('A5'), .2, 14) * .6, at(.23))), .45)
save('pick', mix(osc(sweep(300, 620, .08), .08, 'tri') * env(at(.08), .004, 14)), .4)
save('place', mix(note(150, .1, 'sin', 26), noise(.05, .02, .3) * env(at(.05), .001, 60) * .7), .55)
save('link', bell(nt('E5'), .45, 7) + np.pad(bell(nt('B5'), .38, 9) * .5, (at(.07), 0))[:at(.45)], .38)
save('merge', mix(seq(['E5', 'G5', 'B5', 'E6'], .07, .5, 'tri', 5), (bell(nt('E6'), .7, 5) * .5, at(.21)), (noise(.5, .5, 1) * env(at(.5), .1, 6) * .12, at(.1))), .55)
save('levelup', mix(seq(['C5', 'E5', 'G5', 'C6'], .08, .45, 'sq', 7, .35), (bell(nt('G6'), .5, 7) * .4, at(.3))), .5)
save('stamp', mix(note(85, .22, 'sin', 14), noise(.08, 0, .25) * env(at(.08), .001, 40) * 1.2, (noise(.12, .3, .7) * env(at(.12), .002, 30) * .3, at(.01))), .8)
save('paper', mix(noise(.18, .25, .85) * env(at(.18), .03, 14), (noise(.1, .4, .9) * env(at(.1), .02, 24) * .7, at(.09))), .35)
save('whoosh', noise(.32, .06, .4) * np.sin(np.linspace(0, np.pi, at(.32))) ** 2, .45)
# 전투
save('slash', mix(noise(.13, .25, .95) * env(at(.13), .012, 26), osc(sweep(900, 260, .1), .1, 'tri') * env(at(.1), .005, 24) * .4), .42)
save('hit', mix(noise(.07, .03, .5) * env(at(.07), .001, 45), note(170, .09, 'sin', 30, .9)), .45)
save('hitbig', mix(noise(.16, .02, .4) * env(at(.16), .001, 20), osc(sweep(190, 60, .2), .2, 'sin') * env(at(.2), .001, 13) * 1.2), .65)
save('crit', mix(noise(.1, .1, .9) * env(at(.1), .001, 34), osc(sweep(240, 80, .16), .16, 'sin') * env(at(.16), .001, 16), (bell(nt('A6'), .2, 18) * .5, 0)), .6)
save('shoot', mix(osc(sweep(1100, 420, .07), .07, 'tri') * env(at(.07), .002, 32), noise(.05, .4, 1) * env(at(.05), .001, 60) * .5), .3)
save('gun', mix(noise(.14, .02, .6) * env(at(.14), .001, 30), note(110, .1, 'sq', 34, .4)), .4)
save('magic', mix(osc(sweep(500, 1300, .16, 1.6), .16, 'sin') * env(at(.16), .01, 14), osc(sweep(760, 1900, .16), .16, 'sin') * env(at(.16), .02, 18) * .4), .28)
save('cast', mix(osc(sweep(260, 880, .3, 1.5), .3, 'tri') * np.linspace(0, 1, at(.3)) ** .5 * .6, (bell(nt('D6'), .4, 9) * .5, at(.2))), .4)
save('boom', mix(noise(.6, 0, .18) * env(at(.6), .002, 7) * 1.3, osc(sweep(130, 34, .45, .6), .45, 'sin') * env(at(.45), .002, 7), noise(.2, .1, .6) * env(at(.2), .001, 20) * .5), .75)
save('ice', mix(*[(bell(nt(n), .3, 12) * .4, at(.03 * i)) for i, n in enumerate(['E6', 'B6', 'G6', 'D7', 'A6'])], noise(.25, .55, 1) * env(at(.25), .004, 14) * .4), .4)
save('zap', mix(noise(.18, .3, 1) * env(at(.18), .001, 18) * (osc(70, .18, 'sq') * .5 + .5), osc(sweep(1700, 300, .14), .14, 'saw') * env(at(.14), .001, 20) * .35), .42)
save('fire', noise(.45, .02, .35) * np.sin(np.linspace(0, np.pi, at(.45))) * (1 + .4 * osc(23, .45, 'sin')), .5)
save('heal', mix(*[(bell(nt(n), .45, 8) * .5, at(.06 * i)) for i, n in enumerate(['G5', 'B5', 'D6', 'G6'])]), .32)
save('shield', mix(bell(nt('A4'), .35, 9), (bell(nt('E5'), .4, 9), at(.03)), noise(.06, .3, .8) * env(at(.06), .001, 40) * .4), .4)
save('stun', mix(*[(bell(nt(n), .2, 14) * .5, at(.05 * i)) for i, n in enumerate(['C6', 'A5', 'C6'])]), .3)
save('leap', osc(sweep(240, 900, .16), .16, 'tri') * np.sin(np.linspace(0, np.pi, at(.16))), .3)
save('pop', mix(osc(sweep(700, 160, .09), .09, 'sin') * env(at(.09), .001, 22), noise(.05, .2, .9) * env(at(.05), .001, 50) * .5), .45)
save('down', mix(osc(sweep(320, 90, .35, .7), .35, 'tri') * env(at(.35), .003, 6), (note(75, .15, 'sin', 20), at(.24))), .5)
save('revive', mix(seq(['C5', 'G5', 'C6', 'E6', 'G6'], .06, .7, 'sin', 4, .5), noise(.7, .6, 1) * np.linspace(0, 1, at(.7)) * np.linspace(1, 0, at(.7)) * .5), .5)
# 흐름
save('horn', mix(note(nt('G3'), .5, 'saw', 3, .5), note(nt('D4'), .5, 'saw', 3, .4), (note(nt('G4'), .8, 'saw', 3, .5), at(.32)), (note(nt('B4'), .8, 'saw', 3, .3), at(.32))), .4)
save('win', mix(seq(['G4', 'C5', 'E5', 'G5'], .11, .5, 'sq', 5, .3), *[(note(nt(n), 1.0, 'tri', 2.6, .4), at(.46)) for n in ['C5', 'E5', 'G5', 'C6']], (bell(nt('C7'), .8, 5) * .3, at(.5))), .55)
save('lose', mix(*[(note(nt(n), .55, 'tri', 3.4, .6), at(.24 * i)) for i, n in enumerate(['E4', 'D#4', 'D4', 'C#4'])], (note(nt('C#3'), .9, 'saw', 3, .3), at(.72))), .5)
save('debt', mix(note(60, .8, 'sin', 4), (note(60, .8, 'sin', 4), at(.36)), (note(nt('C3'), 1.0, 'saw', 2.4, .3), at(.72)), (note(nt('F#3'), 1.0, 'saw', 2.4, .25), at(.72))), .6)
save('clear', mix(seq(['C5', 'C5', 'C5', 'E5', 'G5', 'E5', 'G5', 'C6'], .13, .5, 'sq', 5, .3), *[(note(nt(n), 1.8, 'tri', 1.6, .4), at(1.1)) for n in ['C4', 'G4', 'C5', 'E5', 'G5', 'C6']], *[(bell(nt(n), .8, 5) * .25, at(1.1 + .09 * i)) for i, n in enumerate(['C6', 'E6', 'G6', 'C7', 'E7', 'G7'])]), .6)
save('tick', note(1600, .02, 'sq', 120), .16)
print(len(list(O.glob('*.wav'))), 'sfx')
