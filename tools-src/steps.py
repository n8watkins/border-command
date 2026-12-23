"""Cuts and levels the boot sounds of walk/steps.gd from public domain (CC0) field recordings, and writes their credits.
Run: uv run --with numpy --with scipy python tools-src/steps.py walk
The recordings are fetched once into assets-src/steps (not in git). Each one's own page gives its license as CC0."""
import subprocess
import sys
import urllib.request
import wave
from pathlib import Path

import numpy as np
from scipy.ndimage import median_filter
from scipy.signal import butter, find_peaks, istft, sosfilt, stft

S = 32000
ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) / "audio" / "steps"
SRC = ROOT / "assets-src" / "steps"
TAKES = 6

# id on freesound.org: (author, account number in the file address, date on its page, title)
SOURCES = {
    "452633": ("kyles", 612689, "2018-12-11", "footsteps boots shoes dirt gravel walk short stop scuff.wav"),
    "632363": ("goochiano", 1185437, "2022-05-06", "Better Boots Dirt Path:Driveway.wav"),
    "564893": ("Nox_Sound", 9250976, "2021-03-26", "Footsteps_Mountain_Boots_Wet_Sand_Sequence_Mono.wav"),
    "556002": ("Nox_Sound", 9250976, "2021-01-29", "Footsteps_Mountain_Boots_Gravel_Mono.wav"),
    "827199": ("JW_Audio", 0, "2025-09-21", "FEETMisc_Outdoor, Croxall Lakes, Walking on Gravel, Boots, JW Audio"),
    "530589": ("Nox_Sound", 9250976, "2020-08-14", "Footsteps_Boots_Gritty_Ground_(Gravel).wav"),
    "563968": ("cabled_mess", 5450487, "2021-03-19", "20180208_Boots on asphalt in a parking garage.wav"),
    "456428": ("Frigus_XIII", 1505134, "2019-01-13", "footsteps on surfaced road in boots"),
    "459964": ("florianreichelt", 0, "2019-02-18", "Footsteps on concrete"),
    "543685": ("Nox_Sound", 0, "2020-11-09", "Footsteps_Wood_Walk_Mono.wav"),
    "463669": ("alec_mackay", 0, "2019-03-16", "footsteps boots wood planks loose.wav"),
    "150444": ("SpliceSound", 0, "2012-04-05", "Footsteps, Solid Wood Rug, Male Boots, Medium Pace and Scuffs.wav"),
    "777604": ("YannSauvin", 0, "2024-12-21", "Boots on metal stairs"),
    "749712": ("RFCaldas", 0, "2024-08-02", "Steps on metal stair Up and Down 1"),
    "398937": ("SoftDistortionFX", 0, "2017-08-04", "Metal Footsteps"),
    "770085": ("Vrymaa", 0, "2024-11-23", "Footsteps Rock - Wet boots, walk & run"),
    "452630": ("kyles", 612689, "2018-12-11", "footsteps boots int walk through melted ice on concrete and scuff.wav"),
    "149245": ("conleec", 0, "2012-03-18", "FOLEY_Footsteps_Wet_Gravel_001.wav"),
    "342932": ("ryansitz", 0, "2016-04-15", "Wading in Shallow Water.wav"),
    "106395": ("j1987", 0, "2010-10-11", "puddlewalk.wav"),
    "553238": ("NachtmahrTV", 0, "2021-01-04", "Walking through puddle"),
    "788342": ("xkeril", 0, "2025-02-08", "Clothes movements (walking foley)"),
    "378064": ("TRNGLE", 0, "2017-01-26", "Backpack movement foley and zipper"),
}
# set -> surface -> (recording, from second, to second, which steps in there or None)
SETS = {
    "a": {  # heavy boot
        "dirt": ("564893", 0, 26, None), "gravel": ("556002", 0, 12.6, None), "hard": ("563968", 0, 11.4, None),
        "wood": ("543685", 0, 25, [6, 7, 8, 12, 13, 14, 18, 19, 20]),  # its boots: the other steps are other shoes
        "metal": ("777604", 2, 40, None), "wet": ("770085", 0, 14.5, None), "water": ("342932", 0, 26.4, None),
    },
    "b": {  # softer and closer
        "dirt": ("632363", 8, 40, None), "gravel": ("827199", 0, 51, None), "hard": ("456428", 22, 42, None),
        "wood": ("463669", 6.5, 25, None), "metal": ("398937", 0, 40, None), "wet": ("452630", 0, 60, None), "water": ("106395", 0, 7, None),
    },
    "c": {  # crunchy
        "dirt": ("452633", 0, 60, None), "gravel": ("530589", 0, 11.4, None), "hard": ("459964", 0, 19.8, None),
        "wood": ("150444", 0, 14, None), "metal": ("749712", 2.5, 22, None), "wet": ("149245", 1.5, 31, None), "water": ("553238", 2, 13, None),
    },
}
LONG = {"water": 0.46, "wet": 0.38, "metal": 0.36}
# how loud each take is made: see loudness()
LEVEL = {"a": -24.0, "b": -25.0, "c": -24.0}


def address(i):
    who, account, _, _ = SOURCES[i]
    return f"https://freesound.org/people/{who}/sounds/{i}/"


def fetch(i):
    f = SRC / (i + ".mp3")
    if not f.exists():
        SRC.mkdir(parents=True, exist_ok=True)
        page = urllib.request.urlopen(urllib.request.Request(address(i), headers={"User-Agent": "Mozilla/5.0"}), timeout=60).read().decode()
        assert "creativecommons.org/publicdomain/zero/" in page, i + " is not marked CC0"
        url = page.split('data-mp3="')[1].split('-lq.mp3"')[0] + "-hq.mp3"
        assert f"/{i}_" in url
        f.write_bytes(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=120).read())
    return f


def band(x, f, kind, order=2):
    return sosfilt(butter(order, f, kind, fs=S, output="sos"), x)


_clean = {}


def recording(i, a, b):
    """From second a to second b of a recording, mono, with its steady background noise turned down."""
    if (i, a, b) not in _clean:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(fetch(i)), "-ac", "1", "-ar", str(S), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        x = band(np.frombuffer(raw, "<f4")[int(a * S) : int(b * S)].astype(float), 55, "high")
        _, _, z = stft(x, S, nperseg=1024, noverlap=768)
        mag = np.abs(z)
        power = mag.sum(0)
        live = power > power.max() * 1e-4  # digital silence says nothing about the noise
        noise = np.percentile(mag[:, live], 15, axis=1, keepdims=True) * 1.4
        gain = median_filter(np.clip(1 - 1.3 * noise / (mag + 1e-12), 0.12, 1), size=(3, 3))
        _clean[i, a, b] = istft(z * gain, S, nperseg=1024, noverlap=768)[1][: len(x)]
    return _clean[i, a, b]


def envelope(x, ms=5):
    k = S * ms // 1000
    n = len(x) // k
    return 10 * np.log10((x[: n * k].reshape(n, k) ** 2).mean(1) + 1e-10), k


def steps_in(x, long):
    """Every step in a stretch of recording, as (start, end) in samples."""
    e, k = envelope(x, 10)
    floor, top = np.percentile(e, 10), np.percentile(e, 99)
    peaks, _ = find_peaks(e, height=floor + (top - floor) * 0.45, distance=28, prominence=8)
    out = []
    for n, p in enumerate(peaks):
        at = p * k
        lo = max(0, at - int(0.16 * S))
        fine, f = envelope(x[lo : at + k], 2)
        loud = np.flatnonzero(fine > max(floor + 8, e[p] - 24))
        # the first of the loud samples that run into the peak: a quiet gap of 50 ms ends the run
        j = loud[-1]
        for q in loud[::-1]:
            if j - q > 25:
                break
            j = q
        # begin at the strike itself, so it lands with the camera: at most a breath of sole before it
        strike = np.flatnonzero(fine > fine.max() - 14)[0]
        start = max(0, lo + max(j, strike - 6) * f - int(0.004 * S))
        end = min(len(x), start + int(long * S))
        if n + 1 < len(peaks):
            end = min(end, peaks[n + 1] * k - int(0.07 * S))
        out.append((start, end))
    return out


def hits(t):
    """How many times a take strikes: heel and toe make two."""
    e, _ = envelope(t, 5)
    peaks, _ = find_peaks(np.r_[-100, e, -100], height=e.max() - 20, distance=9, prominence=5)
    return len(peaks)


def prompt(t):
    """No more than a breath of sole before the strike, so that it lands with the camera."""
    e, k = envelope(t, 2)
    return t[max(0, np.flatnonzero(e > e.max() - 14)[0] * k - int(0.012 * S)) :]


def fade(t, rise, fall):
    a, b = int(rise * S), min(len(t), int(fall * S))
    t = t.copy()
    t[:a] *= np.linspace(0, 1, a)
    t[len(t) - b :] *= np.linspace(1, 0, b) ** 2
    return t


def loudness(t):
    """Roughly as the ear hears it (the K weighting of broadcast loudness), over the loudest fifth of a second."""
    k = band(t, 60, "high")
    k = k + 0.6 * band(k, 1500, "high", 1)
    w = int(0.2 * S)
    c = np.r_[0, np.cumsum(np.r_[k, np.zeros(w)] ** 2)]
    return 10 * np.log10((c[w:] - c[:-w]).max() / w + 1e-12)


def level(t, target):
    """To one loudness, with the sharpest tips rounded off so that nothing clips."""
    top = 10 ** (-1.5 / 20)
    knee = top * 0.6
    g = 10 ** ((target - loudness(t)) / 20)
    for _ in range(6):
        y = t * g
        over = np.abs(y) > knee
        y[over] = np.sign(y[over]) * (knee + (top - knee) * np.tanh((np.abs(y[over]) - knee) / (top - knee)))
        g *= 10 ** ((target - loudness(y)) / 20)
    return y


def voice(t, which):
    """What sets the three pairs of boots apart, besides being other recordings."""
    if which == "a":  # weight: lower, with more under it
        t = np.interp(np.arange(0, len(t) - 1, 0.94), np.arange(len(t)), t)
        return t + 0.9 * band(t, 220, "low")
    if which == "b":  # soft and near: round edges, warm
        return fade(band(t, 4800, "low") + 0.5 * band(t, [180, 700], "band"), 0.012, 0.09)
    return band(t, 140, "high") + 1.1 * band(t, 2600, "high")  # crunch


def takes(which, surface):
    """Six steps of one pair of boots on one surface, and how many of them needed a toe added."""
    i, a, b, pick = SETS[which][surface]
    x = recording(i, a, b)
    long = LONG.get(surface, 0.32)
    found = [x[s:e] for s, e in steps_in(x, long)]
    if pick:
        found = [found[n] for n in pick if n < len(found)]
    found = [t for t in found if len(t) > 0.12 * S]
    assert len(found) >= TAKES, (which, surface, i, len(found))
    loud = np.array([loudness(t) for t in found])
    # ordinary steps: near the middle loudness, quiet at the end, and better with both heel and toe
    def worth(n):
        t = found[n]
        tail = 10 * np.log10((t[-int(0.02 * S) :] ** 2).mean() + 1e-12) - loud[n]
        return -abs(loud[n] - np.median(loud)) - max(0, tail + 12) * 0.6 + (4 if 2 <= hits(t) <= 3 else 0)
    best = sorted(sorted(range(len(found)), key=worth, reverse=True)[:TAKES])
    out, added = [], 0
    for n, k in enumerate(best):
        t = fade(prompt(found[k]), 0.004, 0.06)
        if hits(t) < 2 and surface not in ("water", "wet"):
            # only the heel was heard: lay the front of another of these steps after it, softer, as the toe
            other = found[best[(n + 2) % TAKES]][: int(0.11 * S)]
            gap = int((0.085 + 0.006 * n) * S)
            t = np.r_[t, np.zeros(max(0, gap + len(other) - len(t)))]
            t[gap : gap + len(other)] += fade(band(other, 250, "high"), 0.006, 0.05) * 0.42
            added += 1
        out.append(level(fade(prompt(voice(t, which)), 0.003, 0.05), LEVEL[which]))
    return out, added


def save(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(S)
        f.writeframes(np.round(np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def loop(x, k):
    f = np.linspace(0, 1, k)
    y = x[:-k].copy()
    y[:k] = x[:k] * f**0.5 + x[-k:] * (1 - f) ** 0.5
    return y


if __name__ == "__main__":
    for which in SETS:
        for surface in SETS[which]:
            made, added = takes(which, surface)
            for n, t in enumerate(made):
                save(f"{which}_{surface}{n}", t)
            print(which, surface, "lengths", [round(len(t) / S, 2) for t in made], "toe added to", added)
    # scuffs: a sole dragged over grit (556002 has a row of them) and over boards
    for name, i, a, b in [("grit", "556002", 38, 54), ("board", "150444", 17, 30.5)]:
        x = recording(i, a, b)
        found = [x[s:e] for s, e in steps_in(x, 0.42)]
        found = sorted((t for t in found if len(t) > 0.2 * S), key=loudness, reverse=True)[1:3]
        for n, t in enumerate(found):
            save(f"scuff_{name}{n}", level(fade(t, 0.02, 0.12), -27.0))
    # what you carry, moving: clothes, with a little of a backpack, as an endless loop
    cl = recording("788342", 10, 13.4)
    bag = recording("378064", 12, 15.4)
    mix = cl / np.sqrt((cl**2).mean()) + 0.35 * bag / np.sqrt((bag**2).mean())
    mix = band(band(mix, 250, "high"), 6000, "low")
    save("cloth", level(loop(mix, int(0.4 * S)), -30.0))

    used = sorted({v[0] for s in SETS.values() for v in s.values()} | {"788342", "378064", "556002", "150444"}, key=int)
    lines = ["# Credits for the boot sounds", "",
             "Every recording here is in the public domain (Creative Commons CC0 1.0, <https://creativecommons.org/publicdomain/zero/1.0/>), as stated on its own page.",
             "`tools-src/steps.py` fetched the high quality preview of each, turned down its background noise, cut single steps out of it and leveled them.",
             "The license was read on 2026-12-23. Dates are the upload dates on the pages.", "",
             "| Recording | Author | Address | Uploaded | Used for |", "|---|---|---|---|---|"]
    for i in used:
        who, _, date, title = SOURCES[i]
        use = [f"{s.upper()} {surface}" for s in SETS for surface, v in SETS[s].items() if v[0] == i]
        use += {"556002": ["scuff on grit"], "150444": ["scuff on boards"], "788342": ["clothes"], "378064": ["gear"]}.get(i, [])
        lines.append(f"| {title.replace('|', '/')} | {who} | <{address(i)}> | {date} | {', '.join(use)} |")
    (OUT / "CREDITS.md").write_text("\n".join(lines) + "\n")
