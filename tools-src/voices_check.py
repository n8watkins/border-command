"""Measures the recordings in walk/data/voices as they are heard, because nobody listens to three thousand of them:
length, loudness, clipping, clean starts and ends, and how high each voice is. Run: python voices_check.py <walk dir>
Needs numpy and ffmpeg."""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 16000


def decode(b):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-"], input=b, stdout=subprocess.PIPE, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def pitch(x):
    """The middle pitch of the parts with a voice, by autocorrelation."""
    out = []
    n = RATE // 20
    for i in range(0, len(x) - n, n // 2):
        w = x[i : i + n] - x[i : i + n].mean()
        if np.sqrt((w * w).mean()) < 0.03:
            continue
        c = np.correlate(w, w, "full")[n - 1 :]
        lo, hi = RATE // 450, RATE // 70
        k = lo + int(c[lo:hi].argmax())
        if c[k] > 0.5 * c[0]:
            out.append(RATE / k)
    return float(np.median(out)) if out else 0.0


bad = 0
for f in sorted(Path(sys.argv[1], "data/voices").glob("*.bin")):
    b = f.read_bytes()
    at = 4 + int.from_bytes(b[:4], "little")
    d, b = json.loads(b[4:at]), b[at:]
    level, tops, pitches, odd = [], [], [], []
    for text, (at, size, sec, _loud) in d["say"].items():
        x = decode(b[: d["head"]] + b[at : at + size])
        r = np.sqrt((x[: len(x) // 320 * 320].reshape(-1, 320) ** 2).mean(1) + 1e-12)
        db = 20 * np.log10(np.sqrt((r[r > r.max() * 0.1] ** 2).mean()))
        top = np.abs(x).max()
        level.append(db)
        tops.append(top)
        flat = np.abs(x) > 0.985
        why = []
        if abs(len(x) / RATE - sec) > 0.06:
            why.append(f"length {len(x) / RATE:.2f} not {sec:.2f}")
        if abs(db + 20) > 2.5:
            why.append(f"loudness {db:.1f}")
        if (flat[:-2] & flat[1:-1] & flat[2:]).any():
            why.append(f"clipped, top {top:.2f}")
        if np.abs(x[:40]).max() > 0.05 or np.abs(x[-40:]).max() > 0.05:
            why.append("a click at the start or the end")
        speed = len(text) / sec
        if len(text) > 15 and not 7 < speed < 28:
            why.append(f"{speed:.0f} letters a second")
        if why:
            odd.append(f"  {text!r}: {', '.join(why)}")
        if len(pitches) < 60 and sec > 0.7:
            pitches.append(pitch(x))
    bad += len(odd)
    print(f"{f.stem}: {len(level)} sentences, {len(b) / 1e6:.2f} MB, loudness {min(level):.1f} to {max(level):.1f} dB, highest peak {max(tops):.2f}, pitch {np.median(pitches):.0f} Hz, {len(odd)} odd", flush=True)
    print("\n".join(odd[:6]) + ("\n" if odd else ""), end="")
print("VOICES OK" if not bad else f"VOICES {bad} ODD")
