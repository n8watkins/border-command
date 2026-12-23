"""The bed under the start screen and the country map: a low drone, desert wind and now and then a far, dull hit. Made with code.
Everything is laid on a circle of LONG seconds, so the end runs into the beginning without a seam.
The file has a second before the circle and a second after it, because compression is least exact at the two ends of a file:
play it from 0, and at second 49 go back to second 1. The two passes are not compressed exactly alike, so whoever plays it
blends the last tenth of a second before 49 into the one before 1 (menu.js does; Godot does it by itself).
Run: uv run --with numpy --with scipy python tools-src/music.py walk/audio/bed.ogg     It also prints what it measures."""
import subprocess
import sys

import numpy as np

S, LONG = 44100, 48
N = S * LONG
R = np.random.default_rng(7)
t = np.arange(N) / S
turn = 2 * np.pi * t / LONG  # once around the loop


def wave(hz, phase=0.0):
    """A tone that fits the loop a whole number of times."""
    return np.sin(turn * round(hz * LONG) + phase)


def noise(shape):
    """Noise with this loudness at each frequency; made from a spectrum, so it repeats without a seam."""
    f = np.fft.rfftfreq(N, 1 / S)
    x = np.fft.irfft(shape(np.maximum(f, 1e-3)) * np.exp(2j * np.pi * R.random(len(f))), N)
    return x / x.std()


def swell(*parts):
    """Slow rise and fall between 0 and 1: (times around the loop, phase)."""
    x = sum(np.cos(turn * k + p) for k, p in parts)
    return (x - x.min()) / (x.max() - x.min())


def bump(f, mid, wide):
    return np.exp(-(np.log2(f / mid) / wide) ** 2)


def around(x, seconds):
    return np.roll(x, int(seconds * S))


def drone(side):
    x = np.zeros(N)
    for hz, loud, k in ((36.71, 1.0, 1), (55.0, 0.55, 2), (73.42, 0.5, 1), (110.0, 0.30, 3), (146.83, 0.22, 2), (174.61, 0.13, 3), (220.0, 0.09, 5)):  # D and A, a dark F far above
        apart = 0.11 * side * (hz / 73)
        beat = 0.62 + 0.38 * np.cos(turn * k + hz + side)
        x += loud * beat * (wave(hz + apart, hz) + 0.6 * wave(hz - 0.13 - apart, 2 * hz))
    return np.tanh(x * 0.9)  # a little grit


def hits():
    """Two far drum hits, each with a long dark tail that wraps around the loop."""
    x = np.zeros(N)
    s = np.arange(int(9 * S)) / S
    tail = noise(lambda f: bump(f, 130, 0.9))[: len(s)]
    one = np.sin(2 * np.pi * (43 * s + 5 * (1 - np.exp(-s * 16)))) * np.exp(-s * 2.2) + 0.10 * tail * np.exp(-s * 0.75) * (1 - np.exp(-s * 30))
    one *= np.clip((9 - s) / 2, 0, 1) * (1 - np.exp(-s * 300))
    for at, loud in ((11.0, 1.0), (12.4, 0.45), (35.0, 0.9)):
        y = np.zeros(N)
        y[: len(s)] = one * loud
        x += around(y, at)
    return x


wind = [noise(lambda f: bump(f, 420, 1.1)) * (0.12 + swell((2, 0.6 + k), (5, 1.0)) ** 2) + 0.5 * noise(lambda f: bump(f, 1500, 0.8)) * swell((3, 2 + k), (7, 0.4)) ** 3 for k in (0.0, 0.35)]
air = [noise(lambda f: bump(f, 880, 0.035)) * swell((1, 3.0 + k)) ** 4 for k in (0.0, 0.5)]  # a thin whistle, once a loop
far = hits()
mix = np.stack([0.30 * drone(side) + 0.085 * w + 0.012 * a + 0.34 * far for side, w, a in zip((-1, 1), wind, air)])
mix -= mix.mean()
mix *= 10 ** (-6 / 20) / np.abs(mix).max()

raw = (np.concatenate([mix[:, -S:], mix, mix[:, :S]], 1).T * 32767).astype("<i2").tobytes()
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(S), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", sys.argv[1]], input=raw, check=True)

# what comes out again, since nobody listened while it was made
back = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-f", "s16le", "-"], capture_output=True, check=True).stdout, "<i2").reshape(-1, 2) / 32768
db = lambda v: 20 * np.log10(max(v, 1e-9))
print(f"length {len(back)} samples, meant {N + 2 * S}")
k = S // 10
ramp = np.linspace(0, 1, k)[:, None]
back = np.concatenate([back[S:S + N - k], back[S + N - k:S + N] * (1 - ramp) + back[S - k:S] * ramp])  # the part that goes round
print(f"peak {db(np.abs(back).max()):.1f} dB, average {db(np.sqrt((back ** 2).mean())):.1f} dB")
sec = np.sqrt((back[: N // S * S].reshape(-1, S * 2) ** 2).mean(1))
print(f"quietest second {db(sec.min()):.1f} dB, loudest {db(sec.max()):.1f} dB")
step = np.abs(np.diff(back, axis=0)).max(1)
seam = np.abs(back[0] - back[-1]).max()
print(f"step over the seam {seam:.5f}; between neighboring samples elsewhere: middle {np.median(step):.5f}, 99 in 100 under {np.quantile(step, 0.99):.5f}, most {step.max():.5f}")
high = np.fft.irfft(np.where(np.fft.rfftfreq(4096, 1 / S) > 4000, np.fft.rfft(np.concatenate([back[-2048:], back[:2048]])[:, 0] * np.hanning(4096)), 0))
rest = [np.abs(np.fft.irfft(np.where(np.fft.rfftfreq(4096, 1 / S) > 4000, np.fft.rfft(back[i:i + 4096, 0] * np.hanning(4096)), 0))).max() for i in range(0, len(back) - 4096, 4096)]
print(f"sharpest thing above 4 kHz at the seam {np.abs(high).max():.5f}; in the rest: middle {np.median(rest):.5f}, most {max(rest):.5f}")
spec = np.abs(np.fft.rfft(back[:, 0])) ** 2
f = np.fft.rfftfreq(len(back), 1 / S)
print("share of the power:", ", ".join(f"{a}-{b} Hz {100 * spec[(f >= a) & (f < b)].sum() / spec.sum():.1f}%" for a, b in ((20, 60), (60, 120), (120, 300), (300, 1000), (1000, 4000), (4000, 20000))))
