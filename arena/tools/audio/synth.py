"""작은 신시사이저 — 배경음(bgm.py)과 효과음(sfx.py)이 같이 쓴다. 의존: numpy·scipy·ffmpeg"""
import os, subprocess, numpy as np
from scipy.signal import lfilter, butter, fftconvolve
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets")
rng = np.random.default_rng(7)
def T(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, f, o=2): b, a = butter(o, min(f, SR * .45) / (SR / 2)); return lfilter(b, a, x)
def hp(x, f, o=2): b, a = butter(o, f / (SR / 2), "high"); return lfilter(b, a, x)
def bp(x, lo, hi): return hp(lp(x, hi), lo)
def adsr(n, a, d, s, r):
    a, d, r = (max(1, int(SR * v)) for v in (a, d, r)); e = np.full(n + r, float(s)); k = min(a, n); e[:k] = np.linspace(0, 1, a)[:k]
    if n > a: m = min(d, n - a); e[a:a + m] = np.linspace(1, s, d)[:m]
    e[n:] = e[n - 1] * np.linspace(1, 0, r) ** 2; return e
def sweep(f0, f1, d, k=4.0):                          # 음높이가 미끄러지는 위상
    t = T(d); return 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-k * t / d)) / SR
def dec(d, k=5.0): return np.exp(-k * T(d) / d)
def harm(f, n, amps, vib=0.0, detune=0.0):             # 배음 더하기 (고음이 깨지지 않게 상한)
    t = np.arange(n) / SR; ph = 2 * np.pi * f * (1 + detune) * t + (vib * np.sin(2 * np.pi * 5.6 * t) * np.clip(t * 4 - .8, 0, 1) if vib else 0); o = np.zeros(n)
    for i, a in enumerate(amps, 1):
        if f * i > SR * .4: break
        o += a * np.sin(ph * i)
    return o
def save(name, x, kind="sfx", peak=.85, q=5, rms=None):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * peak
    if rms: w = 2205; e = max(np.sqrt((x[i:i + w] ** 2).mean()) for i in range(0, max(1, len(x) - w // 2), w // 2)); x *= min(1.0, rms / e)      # 유난히 큰 소리만 낮춘다
    p = os.path.join(OUT, kind); os.makedirs(p, exist_ok=True); ch = 1 if x.ndim == 1 else 2
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), f"{p}/{name}.ogg"], input=(x * 32767).astype("<i2").tobytes(), check=True)
