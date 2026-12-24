"""Speaks every line in walk/data/lines.json with Kokoro. Needs kokoro-onnx, soundfile and scipy.
Run: python voices.py <folder with kokoro-v1.0.onnx and voices-v1.0.bin> <walk dir> [line ...]   all lines, or only those
     python voices.py <model folder> --sample <out dir> <voice>...   the opening line in several voices"""
import json
import os
import sys

import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro
from scipy.signal import butter, sosfilt

# who -> voice, speed, heard over the radio
CAST = {"vega": ("af_sarah", 1.04, True), "seven": ("am_michael", 0.98, False), "ortiz": ("am_onyx", 1.0, False), "bell": ("af_nova", 1.02, False),
        "dalton": ("am_adam", 0.98, True), "reyes": ("am_eric", 1.05, True), "hayes": ("bf_emma", 1.0, True), "mother": ("af_bella", 0.98, False), "elder": ("am_fenrir", 0.88, False),
        "youth": ("am_puck", 1.02, False), "worker": ("am_echo", 0.98, False), "reporter": ("af_heart", 1.08, False)}
model, dest, *rest = sys.argv[1:]
kokoro = Kokoro(f"{model}/kokoro-v1.0.onnx", f"{model}/voices-v1.0.bin")


def speak(text, voice, speed, radio, seed=0):
    x, rate = kokoro.create(text, voice=voice, speed=speed, lang="en-us")
    x = np.asarray(x, float)
    loud = np.flatnonzero(np.abs(x) > 0.01)
    x = x[max(0, loud[0] - rate // 20) : loud[-1] + rate // 8]
    if radio:  # small speaker: no lows or highs, squashed, with a bed of static
        noise = np.random.default_rng(seed).normal(size=len(x))
        band = butter(3, [380, 3100], "band", fs=rate, output="sos")
        x = sosfilt(band, x / np.abs(x).max())
        x = np.tanh(x * 3.2) * 0.8 + sosfilt(band, noise) * 0.022
        x = sosfilt(butter(2, 3600, "low", fs=rate, output="sos"), x)
    x = x / np.abs(x).max() * 0.85
    fade = np.linspace(0, 1, rate // 100)
    x[: len(fade)] *= fade
    x[-len(fade) :] *= fade[::-1]
    return x, rate


if dest == "--sample":
    out, *voices = rest
    text = json.load(open(os.path.join(os.path.dirname(__file__), "../walk/data/lines.json")))["open_1"]["text"]
    for v in voices:
        sf.write(f"{out}/{v}.wav", *speak(text, v, 1.04, v[1] == "f"), subtype="PCM_16")
else:
    os.makedirs(f"{dest}/audio/voice", exist_ok=True)
    for i, (key, line) in enumerate(json.load(open(f"{dest}/data/lines.json")).items()):
        if rest and key not in rest:
            continue
        x, rate = speak(line["text"], *CAST[line["who"]], seed=i)
        sf.write(f"{dest}/audio/voice/{key}.wav", x, rate, subtype="PCM_16")
        print(f"{key}: {len(x) / rate:.1f} s")
