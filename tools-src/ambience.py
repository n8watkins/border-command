"""Makes the beds and the odd noises of each place for walk/ambience.gd, from public domain (CC0) recordings, and writes their credits.
Run: uv run --with numpy --with scipy python tools-src/ambience.py walk
The ferry's hum and the radio chatter are made from nothing here: no recording, and no words.
Every loop comes out at one loudness (BED), every odd noise at another (SHOT); how loud each is heard is set in ambience.gd."""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

sys.path.insert(0, str(Path(__file__).resolve().parent))
import steps  # noqa: E402: the same fetching, filtering and leveling as the boots

S = steps.S
RATE = 22050
OUT = Path(sys.argv[1]) / "audio" / "beds"
BED = -24.0  # K weighted level of a whole loop
SHOT = -20.0  # loudest fifth of a second of an odd noise

# name -> (recording, from second, loop length in seconds, low cut, high cut)
BEDS = {
    "desert": ("697217", 6, 14, 70, 6000),
    "crickets": ("651241", 22, 12, 700, 9000),
    "surf": ("629944", 12, 17, 60, 8000),
    "harbor": ("574869", 4, 13, 90, 7000),
    "rigging": ("360633", 20, 13, 150, 8000),
    "murmur": ("637466", 8, 13, 120, 3400),  # the top taken off: no word can be made out
    "roof": ("457594", 10, 9, 90, 7000),
}
# name -> (recording, [(from, to)]) or (recording, "auto", how many, longest)
SHOTS = {
    "gull": [("861350", 0.0, 0.7), ("738675", 8.9, 10.1), ("738675", 24.3, 25.6)],
    "fence": [("189220", 2.3, 3.9), ("189220", 6.2, 7.5), ("189220", 8.8, 10.4)],
    "horn": [("261846", 0.0, 4.6)],
    "stamp": [("470710", 0.1, 1.1), ("461875", 4.75, 5.45)],
    "paper": [("463682", 1.3, 2.5), ("463682", 30.0, 31.3), ("463682", 34.0, 35.2)],
}


def raw(i, a, b):
    """From second a to second b of a recording, mono, with nothing taken out."""
    data = subprocess.run(["ffmpeg", "-v", "error", "-i", str(steps.fetch(i)), "-ac", "1", "-ar", str(S), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(data, "<f4")[int(a * S) : int(b * S)].astype(float)
    assert len(x) > 0.9 * (b - a) * S, (i, a, b, len(x) / S)
    return x


def klevel(x):
    k = steps.band(x, 60, "high")
    k = k + 0.6 * steps.band(k, 1500, "high", 1)
    return 10 * np.log10((k**2).mean() + 1e-12)


def limit(y):
    """The sharpest tips rounded off, so that nothing clips."""
    top = 10 ** (-1.5 / 20)
    knee = top * 0.6
    over = np.abs(y) > knee
    y = y.copy()
    y[over] = np.sign(y[over]) * (knee + (top - knee) * np.tanh((np.abs(y[over]) - knee) / (top - knee)))
    return y


def bed(x):
    g = 10 ** ((BED - klevel(x)) / 20)
    for _ in range(4):
        y = limit(x * g)
        g *= 10 ** ((BED - klevel(y)) / 20)
    return y


def looped(i, a, length, low, high):
    fade = 1.5
    x = raw(i, a, a + length + fade)
    x = steps.band(steps.band(x, low, "high"), high, "low", 4)
    # even out slow swells a little, so that the seam and the whole loop do not call attention to themselves
    w = S // 2
    power = np.convolve(x**2, np.ones(w) / w, "same")
    x = x * (np.median(power) / (power + 1e-12)) ** 0.2
    return steps.loop(x, int(fade * S))


def hum(seconds=8.0):
    """A ferry's engines heard across water: a low drone with a slow beat, made to close on itself."""
    t = np.arange(int(seconds * S)) / S
    rng = np.random.default_rng(7)
    y = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(46.0, 1.0, 0.0), (69.0, 0.55, 1.0), (92.25, 0.4, 2.0), (138.0, 0.22, 0.5), (184.5, 0.12, 1.7)])
    y *= 1 + 0.22 * np.sin(2 * np.pi * 1.5 * t) + 0.1 * np.sin(2 * np.pi * 7.25 * t)
    rumble = steps.band(steps.band(rng.standard_normal(len(t) + S), 260, "low", 4), 60, "high")[S:]
    rumble = np.r_[rumble, rumble[: S // 2]]
    return y + 4.0 * steps.loop(rumble, S // 2)


def chatter(seed):
    """Someone on a radio, too far off and too broken up to have words: pitched buzz through moving resonances, in syllables."""
    rng = np.random.default_rng(seed)
    out = []
    pitch = rng.uniform(95, 190)
    for _ in range(rng.integers(5, 11)):
        n = int(rng.uniform(0.07, 0.2) * S)
        f = pitch * rng.uniform(0.85, 1.2) * np.linspace(1.0, rng.uniform(0.85, 1.1), n)
        buzz = 2 * (np.cumsum(f / S) % 1.0) - 1 + 0.35 * rng.standard_normal(n)
        v = sum(g * steps.band(buzz, [c * 0.85, c * 1.15], "band") for c, g in [(rng.uniform(300, 800), 1.0), (rng.uniform(900, 2100), 0.6), (2600, 0.25)])
        out.append(v * np.sin(np.pi * np.arange(n) / n) ** 0.6)
        out.append(np.zeros(int(rng.uniform(0.01, 0.09) * S)))
    y = np.concatenate(out)
    y = y / np.abs(y).max()
    y = np.tanh(2.5 * y) + 0.03 * rng.standard_normal(len(y))  # an overdriven radio, and its hiss
    y = steps.band(steps.band(y, 450, "high", 4), 2900, "low", 4)
    click = steps.band(rng.standard_normal(int(0.035 * S)), [800, 3000], "band") * np.linspace(1, 0, int(0.035 * S))
    return np.r_[click * 0.7, np.zeros(S // 40), y, np.zeros(S // 30), click]


def save(name, x, loop=False):
    OUT.mkdir(parents=True, exist_ok=True)
    y = resample_poly(x, 441, 640, padtype="wrap" if loop else "constant")  # 32000 to 22050; a loop's ends are each other's neighbors
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(np.round(np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / S, 2), "s")


def shot(name, x):
    x = steps.fade(x, 0.006, min(0.25, len(x) / S / 3))
    save(name, steps.level(x, SHOT))


if __name__ == "__main__":
    for name, (i, a, length, low, high) in BEDS.items():
        save(name, bed(looped(i, a, length, low, high)), True)
    save("ferry", bed(hum()), True)
    # breathing hard after a run, as a loop
    pant = steps.band(raw("395563", 0.6, 9.8), 120, "high")
    save("pant", bed(steps.loop(pant, int(0.35 * S))), True)
    for name, cuts in SHOTS.items():
        for n, (i, a, b) in enumerate(cuts):
            x = steps.band(raw(i, a, b), {"gull": 700, "fence": 250, "horn": 80, "stamp": 90, "paper": 300}[name], "high")
            shot(f"{name}{n}", x)
    for n in range(3):
        shot(f"radio{n}", chatter(11 + n))

    used = {}
    for name, v in BEDS.items():
        used.setdefault(v[0], []).append(name)
    for name, cuts in SHOTS.items():
        for i, _, _ in cuts:
            if name not in used.setdefault(i, []):
                used[i].append(name)
    used["395563"] = ["out of breath"]
    lines = ["# Credits for the sounds of the places", "",
             "Every recording here is in the public domain (Creative Commons CC0 1.0, <https://creativecommons.org/publicdomain/zero/1.0/>), as stated on its own page.",
             "`tools-src/ambience.py` fetched the high quality preview of each, cut, filtered, looped and leveled it.",
             "The ferry's hum and the radio chatter are made by that script from nothing, so they have no source.",
             "The license was read on 2026-12-23. Dates are the upload dates on the pages.", "",
             "| Recording | Author | Address | Uploaded | Used for |", "|---|---|---|---|---|"]
    for i in sorted(used, key=int):
        who, _, date, title = steps.SOURCES[i]
        lines.append(f"| {title.replace('|', '/')} | {who} | <{steps.address(i)}> | {date} | {', '.join(used[i])} |")
    (OUT / "CREDITS.md").write_text("\n".join(lines) + "\n")
