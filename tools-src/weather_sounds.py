"""Rain, a sandy gale and two rolls of distant thunder, made from noise. Run: python weather_sounds.py <walk dir>"""
import sys
import wave

import numpy as np
from scipy.signal import butter, sosfilt

W = sys.argv[1]
R = np.random.default_rng(12)
S = 32000


def band(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, hi], "band", fs=S, output="sos"), x)


def low(x, f, o=2):
    return sosfilt(butter(o, f, "low", fs=S, output="sos"), x)


def save(name, x, g):
    x = x / np.abs(x).max() * g
    with wave.open(f"{W}/audio/{name}.wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(S)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def loop(x):
    k = S
    f = np.linspace(0, 1, k)
    y = x[:-k].copy()
    y[:k] = x[:k] * f**0.5 + x[-k:] * (1 - f) ** 0.5
    return y


def swell(n, sec, lo):
    m = max(2, int(n / S / sec))
    return lo + (1 - lo) * np.interp(np.arange(n), np.linspace(0, n, m), R.random(m))


# rain: a soft wash, and thousands of single drops on dirt and tin close by
n = S * 11
drops = np.zeros(n)
for _ in range(9000):
    m = int(S * R.uniform(0.002, 0.012))
    p = R.integers(0, n - m)
    t = np.arange(m) / S
    drops[p : p + m] += np.sin(2 * np.pi * R.uniform(900, 5200) * t) * np.exp(-t * R.uniform(400, 1400)) * R.random() ** 3
wash = band(R.normal(size=n), 700, 9000, 1) * swell(n, 0.8, 0.75) + 0.8 * band(R.normal(size=n), 150, 700) * swell(n, 1.4, 0.6)
save("rain", loop(wash / wash.std() * 0.16 + drops / drops.std() * 0.11), 0.6)

# a gale with sand in it: a howl that wanders, and hissing grains
n = S * 13
t = np.arange(n) / S
howl = np.zeros(n)
for f0, q in ((210, 0.9), (330, 0.6), (510, 0.35)):
    x = R.normal(size=n)
    howl += q * band(x, f0 * 0.86, f0 * 1.16) * swell(n, 1.7, 0.1) ** 1.5
hiss = band(R.normal(size=n), 2200, 8000) * swell(n, 0.45, 0.1) ** 2
body = band(R.normal(size=n), 60, 400) * swell(n, 1.1, 0.35)
save("gale", loop(howl / howl.std() + 0.30 * hiss / hiss.std() + 1.0 * body / body.std()), 0.6)

# thunder far away: no crack, only a roll that comes back off the clouds
for i in range(2):
    n = int(S * 6.5)
    t = np.arange(n) / S
    x = np.zeros(n)
    for _ in range(9 + 3 * i):
        p = R.beta(1.3, 2.6) * 4.2
        e = np.clip((t - p) / R.uniform(0.06, 0.25), 0, 1) * np.exp(-np.clip(t - p, 0, None) * R.uniform(0.9, 2.2))
        x += low(R.normal(size=n), R.uniform(70, 230)) * e * R.uniform(0.3, 1)
    x *= np.clip((6.5 - t) / 1.5, 0, 1)
    save(f"thunder{i}", np.tanh(x / np.abs(x).max() * 2.2), 0.7)
