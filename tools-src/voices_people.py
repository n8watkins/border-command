"""Speaks every sentence people can say in person with Kokoro, and packs each voice into walk/data/voices/<voice>.bin.
The list comes from the game itself:
  godot --headless --path walk -s res://say_list.gd -- say.json
Run: python voices_people.py <folder with kokoro-v1.0.onnx and voices-v1.0.bin> <walk dir> say.json <work folder> [voice ...]
Sentences already in the work folder are kept, so only new ones are spoken. With --add at the end, so are those already in
walk/data/voices, for when the work folder is on another computer: the new ones are put behind them. Needs kokoro-onnx, scipy and ffmpeg with libvorbis.

How a sentence is read ("calm", "nervous", "upset") is set by the sentence, and is the same in the honest and the untrue version.
Every recording is Ogg Vorbis, mono. Their first pages are the same bytes, so a voice keeps them once ("head").
A file is: how long the list is (4 bytes), the list (JSON: where each sentence is, its seconds, its loudness for the lips), the recordings."""
import hashlib
import json
import os
import struct
import subprocess
import sys

import numpy as np
from scipy.signal import resample_poly

RATE = 24000
# voice -> (Kokoro voice, speed, how much higher, language of the greeting)
CAST = {"ana": ("af_bella", 0.98, 1.0, ""), "dora": ("ef_dora", 0.98, 1.0, "es"), "fenn": ("am_fenrir", 0.88, 1.0, ""),
        "puck": ("am_puck", 1.02, 1.0, ""), "eko": ("am_echo", 0.98, 1.0, ""), "marco": ("em_alex", 0.98, 1.0, "es"),
        "hart": ("af_heart", 1.08, 1.0, ""), "liam": ("am_liam", 1.04, 1.0, ""), "onyx": ("am_onyx", 1.0, 1.0, ""), "nova": ("af_nova", 1.02, 1.0, ""),
        "vega": ("af_sarah", 1.0, 1.0, ""), "dalton": ("am_adam", 0.98, 1.0, ""), "reyes": ("am_eric", 1.02, 1.0, ""),
        "girl": ("af_jessica", 0.90, 1.27, ""), "boy": ("af_heart", 0.90, 1.22, "")}
OWN = {"Buenos días.", "Buenas tardes.", "Buenas noches."}
READ = {"": 1.0, "calm": 0.95, "nervous": 1.07, "upset": 1.13}
LEVEL = -20.0  # dB, the loud parts of every sentence
TOP = 0.89
OUT, BITS = 16000, "20k"  # what the recordings keep: the voice of someone in front of you, without the highest hiss


def rms_db(x):
    """Loudness of the parts where somebody speaks."""
    n = RATE // 50
    r = np.sqrt((x[: len(x) // n * n].reshape(-1, n) ** 2).mean(1) + 1e-12)
    return 20 * np.log10(np.sqrt((r[r > r.max() * 0.1] ** 2).mean()))


def speak(kokoro, voice, text, reading):
    name, speed, up, lang = CAST[voice]
    x, rate = kokoro.create(text, voice=name, speed=speed * READ[reading] / up ** 0.6, lang=lang if text in OWN else "en-us")
    assert rate == RATE
    x = np.asarray(x, float)
    if up != 1.0:  # a smaller throat: everything higher, and that much shorter
        x = resample_poly(x, 100, round(100 * up))
    loud = np.flatnonzero(np.abs(x) > np.abs(x).max() * 0.02)
    x = x[max(0, loud[0] - RATE // 40) : loud[-1] + RATE // 12]
    x = x * 10 ** ((LEVEL - rms_db(x)) / 20)
    top = np.abs(x).max()
    if top > TOP:  # only the few peaks are rounded off
        knee = 0.6
        over = np.abs(x) > knee
        x[over] = np.sign(x[over]) * (knee + (TOP - knee) * np.tanh((np.abs(x[over]) - knee) / (TOP - knee)))
    fade = np.linspace(0, 1, RATE // 125)
    x[: len(fade)] *= fade
    x[-len(fade) * 3 :] *= np.linspace(1, 0, len(fade) * 3)
    return x


def ogg(x, path):
    x = resample_poly(x, OUT // 1000, RATE // 1000)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(OUT), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-c:a", "libvorbis", "-b:a", BITS, "-serial_offset", "7", path], input=x.astype("<f4").tobytes(), check=True)


def head_of(b):
    """How many bytes the pages take that hold the three Vorbis headers: everything before the first page with sound."""
    at = 0
    while True:
        assert b[at : at + 4] == b"OggS"
        n = b[at + 26]
        size = 27 + n + sum(b[at + 27 : at + 27 + n])
        if struct.unpack_from("<q", b, at + 6)[0] > 0:
            return at
        at += size


def sound_setup(head):
    """What the sound is decoded with: the first pages without the name of the program that wrote them."""
    at, out = 0, b""
    while at < len(head):
        n = head[at + 26]
        size = 27 + n + sum(head[at + 27 : at + 27 + n])
        out += head[at + 27 + n : at + size]
        at += size
    return out[:30], out[out.index(b"\x05vorbis") :]


def recorded(path):
    """The head, the list and the sound of a voice that is there already."""
    if not os.path.exists(path):
        return b"", {}, b""
    b = open(path, "rb").read()
    at = 4 + struct.unpack_from("<I", b)[0]
    d, b = json.loads(b[4:at]), b[at:]
    return b[: d["head"]], d["say"], b[d["head"] :]


def loudness(x):
    """Twenty digits a second, for the lips."""
    n = RATE // 20
    x = np.pad(x, (0, -len(x) % n))
    r = np.sqrt((x.reshape(-1, n) ** 2).mean(1))
    return "".join(str(int(min(9, v / 0.16 * 9))) for v in r)


def main():
    add = "--add" in sys.argv
    model, walk, list_, work, *only = [a for a in sys.argv[1:] if a != "--add"]
    say = json.load(open(list_))
    os.makedirs(f"{walk}/data/voices", exist_ok=True)
    kokoro = None
    for voice in only or say:
        os.makedirs(f"{work}/{voice}", exist_ok=True)
        head, out, blob = recorded(f"{walk}/data/voices/{voice}.bin") if add else (b"", {}, b"")
        if add and not set(say[voice]) - set(out):
            continue
        for text, reading in sorted(say[voice].items()):
            if text in out:
                continue
            key = hashlib.sha1(repr((CAST[voice], READ[reading], LEVEL, text)).encode()).hexdigest()[:16]
            f = f"{work}/{voice}/{key}"
            if not os.path.exists(f + ".npy"):
                if kokoro is None:
                    import onnxruntime as rt
                    from kokoro_onnx import Kokoro
                    o = rt.SessionOptions()
                    o.intra_op_num_threads = 2  # it is a long job, and the PC is used for other things
                    kokoro = Kokoro.from_session(rt.InferenceSession(f"{model}/kokoro-v1.0.onnx", o, providers=["CPUExecutionProvider"]), f"{model}/voices-v1.0.bin")
                x = speak(kokoro, voice, text, reading)
                np.save(f + ".npy", x.astype("f4"))
            x = np.load(f + ".npy")
            f += f"_{OUT}_{BITS}"
            if not os.path.exists(f + ".ogg"):
                ogg(x, f + ".tmp.ogg")
                os.rename(f + ".tmp.ogg", f + ".ogg")
            b = open(f + ".ogg", "rb").read()
            h = head_of(b)
            assert not head or sound_setup(b[:h]) == sound_setup(head), f"{voice}: the first pages differ in {text!r}"
            head = head or b[:h]
            out[text] = [len(head) + len(blob), len(b) - h, round(len(x) / RATE, 3), loudness(x)]
            blob += b[h:]
        list_of = json.dumps({"head": len(head), "say": out}, ensure_ascii=False, separators=(",", ":")).encode()
        open(f"{walk}/data/voices/{voice}.bin", "wb").write(struct.pack("<I", len(list_of)) + list_of + head + blob)
        print(f"{voice}: {len(out)} sentences, {sum(q[2] for q in out.values()):.0f} s, {(len(head) + len(blob)) / 1000:.0f} kB", flush=True)


main()
