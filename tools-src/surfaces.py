"""Boot print, tire tread, cactus skin and noise textures, plus every sound. Run: python surfaces.py <walk dir>"""
import sys
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as gf, zoom
from scipy.signal import butter, sosfilt

W = sys.argv[1]
R = np.random.default_rng(3)


def normal(h, k):
    gy, gx = np.gradient(h)
    n = np.stack([-gx * k, gy * k, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype("uint8")


# boot print: a left foot, mirrored in the engine for the right
w, h = 512, 1280
im = Image.new("L", (w, h), 0)
d = ImageDraw.Draw(im)
t = np.linspace(0, 2 * np.pi, 120)
d.polygon([(256 + 150 * np.sin(a) * (1 + 0.08 * np.cos(a)) + 18 * np.cos(a), 400 - 330 * np.cos(a)) for a in t], fill=255)
d.polygon([(170, 640), (350, 640), (355, 860), (165, 860)], fill=255)
d.polygon([(262 + 118 * np.sin(a), 1010 - 190 * np.cos(a)) for a in t], fill=255)
mask = (np.asarray(im.filter(ImageFilter.GaussianBlur(10)), float) / 255 > 0.5).astype(float)
lug = Image.new("L", (w, h), 0)
d = ImageDraw.Draw(lug)
for y in range(110, 700, 74):
    for x0, x1, k in ((110, 236, 1), (276, 410, -1)):
        d.polygon([(x0, y + k * 16), (x1, y - k * 16), (x1, y + 34 - k * 16), (x0, y + 34 + k * 16)], fill=255)
for y in range(860, 1190, 66):
    d.rectangle([150, y, 376, y + 32], fill=255)
d.ellipse([200, 330, 312, 442], fill=255)
d.ellipse([222, 352, 290, 420], fill=0)
lug = np.asarray(lug, float) / 255 * gf(mask, 3)
arch = np.ones((h, w))
arch[660:850] = 0.35
arch = gf(arch, 20)
depth = gf(mask, 7) * 0.45 * arch + gf(lug, 3) * 0.55 * arch
rim = np.clip(gf(mask, 22) - gf(mask, 7), 0, None) * 1.1
crumb = zoom(R.random((h // 8, w // 8)), 8, order=1)[:h, :w]
hgt = -depth + rim * (0.6 + 0.8 * crumb) + 0.05 * gf(R.random((h, w)), 2) * gf(mask, 8)
Image.fromarray(normal(gf(hgt, 1.2), 9)).resize((256, 640)).save(f"{W}/tex/boot_n.png")
alpha = np.clip(gf(mask, 14) * 1.05 + rim * 0.9 + gf(lug, 3) * 0.3, 0, 1)
tone = 0.60 - 0.30 * gf(lug, 3) + 0.45 * rim
rgba = np.stack([tone * 0.92 * 255, tone * 0.71 * 255, tone * 0.52 * 255, alpha * 195], -1)
Image.fromarray(rgba.clip(0, 255).astype("uint8")).resize((256, 640)).save(f"{W}/tex/boot_a.png")
Image.open(f"{W}/tex/boot_a.png").transpose(Image.FLIP_LEFT_RIGHT).save(f"{W}/tex/boot_a_r.png")
Image.fromarray(normal(gf(hgt[:, ::-1], 1.2), 9)).resize((256, 640)).save(f"{W}/tex/boot_n_r.png")

# tire tread, tiles along the road; alpha holds tread depth
n = 512
yy, xx = np.mgrid[0:n, 0:n] / n
tr = np.zeros((n, n))
for c, wd in ((0.18, 0.13), (0.5, 0.15), (0.82, 0.13)):
    slant = np.abs(xx - c) * 3 if c == 0.5 else (xx - c) * 2 * (1 if c < 0.5 else -1)
    tr += ((np.abs(xx - c) < wd) & ((yy * 8 + slant) % 1 > 0.28)).astype(float)
tr = gf(tr, 2.5, mode="wrap") * (0.75 + 0.5 * gf(R.random((n, n)), 18, mode="wrap"))
bump = normal(-tr + 0.3 * gf(R.random((n, n)), 3, mode="wrap"), 7)
Image.fromarray(np.dstack([bump, (tr.clip(0, 1) * 255).astype("uint8")])).save(f"{W}/tex/tread.png")


def tn(s):
    x = gf(R.random((n, n)), s, mode="wrap")
    return (x - x.min()) / (x.max() - x.min())


Image.fromarray((np.dstack([tn(28) * 0.6 + tn(9) * 0.4, tn(4), tn(50)]) * 255).astype("uint8")).save(f"{W}/tex/noise.png")

# cactus skins: one rib wide, four spine clusters tall
g = 0.55 + 0.45 * np.sin(np.pi * xx)
a = np.exp(-((xx - 0.5) ** 2 / 0.004 + (((yy * 4) % 1 - 0.5) ** 2) / 0.02))[..., None]
col = np.stack([0.36 * g + 0.06, 0.45 * g + 0.06, 0.24 * g + 0.05], -1) * (0.8 + 0.4 * tn(12))[..., None]
Image.fromarray(((col * (1 - a) + np.array([0.74, 0.65, 0.48]) * a).clip(0, 1) * 255).astype("uint8")).save(f"{W}/tex/saguaro.png")
y9 = (yy * 9) % 1
x9 = (xx * 9 + 0.5 * (np.floor(yy * 9) % 2)) % 1
a = np.exp(-((x9 - 0.5) ** 2 + (y9 - 0.5) ** 2) / 0.007)[..., None]
col = np.stack([0.46 + 0.1 * tn(30), 0.55 + 0.06 * tn(20), 0.31 + 0 * xx], -1) * (0.75 + 0.5 * tn(8))[..., None]
Image.fromarray(((col * (1 - a) + np.array([0.62, 0.46, 0.27]) * a).clip(0, 1) * 255).astype("uint8")).save(f"{W}/tex/pear.png")

# ---- sounds
S = 44100


def bp(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, hi], "band", fs=S, output="sos"), x)


def lp(x, f, o=2):
    return sosfilt(butter(o, f, "low", fs=S, output="sos"), x)


def save(name, x, g=0.8):
    x = x / np.abs(x).max() * g
    with wave.open(f"{W}/audio/{name}.wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(S)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def loop(x):
    k = min(S, len(x) // 4)
    f = np.linspace(0, 1, k)
    y = x[:-k].copy()
    y[:k] = x[:k] * f**0.5 + x[-k:] * (1 - f) ** 0.5
    return y


N = S * 16


def swell(sec, lo):
    m = int(16 / sec)
    return lo + (1 - lo) * np.interp(np.arange(N), np.linspace(0, N, m), R.random(m))


save("wind", loop(bp(R.normal(size=N), 60, 420) * swell(1.6, 0.25) + 0.35 * bp(R.normal(size=N), 500, 1600) * swell(0.9, 0.05)), 0.55)
save("mic", loop(lp(R.normal(size=N), 110) * swell(0.35, 0) ** 3), 0.6)
for i in range(6):
    m = int(S * 0.34)
    t = np.arange(m) / S
    x = np.zeros(m)
    for _ in range(70):
        p = int(R.beta(1.6, 3.4) * m * 0.8)
        q = min(int(S * R.uniform(0.002, 0.009)), m - p)
        x[p : p + q] += R.normal(size=q) * np.exp(-np.linspace(0, 5, q)) * R.uniform(0.2, 1)
    x = bp(x, 700, 6500) * 0.8 + bp(R.normal(size=m), 300, 2400) * np.exp(-(((t - 0.09) / 0.06) ** 2)) * 0.10
    save(f"step{i}", x + np.sin(2 * np.pi * 70 * t) * np.exp(-t * 32) * 0.25, 0.6)
for i in range(3):
    m = int(S * 0.3)
    t = np.linspace(0, 1, m)
    save(f"gear{i}", bp(R.normal(size=m), 1200, 5200) * np.sin(np.pi * t) ** 2 * (0.5 + 0.5 * np.sin(t * R.uniform(20, 50))), 0.4)
m = int(S * 3.6)
t = np.arange(m) / S
b = np.sin(np.pi * np.clip(t / 1.4, 0, 1)) ** 2 + 0.8 * np.sin(np.pi * np.clip((t - 1.7) / 1.7, 0, 1)) ** 2
save("breath", bp(R.normal(size=m), 350, 1500) * b, 0.4)


def squelch(sec):
    m = int(S * sec)
    return bp(R.normal(size=m), 700, 3200) * np.exp(-np.linspace(0, 3, m))


b = np.sin(2 * np.pi * 1250 * np.arange(int(S * 0.07)) / S) * 0.5
save("radio_on", np.r_[squelch(0.12), b, np.zeros(400)], 0.5)
save("radio_off", np.r_[b[:1500] * 0.5, squelch(0.22), np.zeros(400)], 0.5)
# a garbled voice through a radio; the words are in the subtitles
syl = np.concatenate([np.ones(int(S * R.uniform(0.07, 0.2))) * R.choice([0, 1, 1, 1, 0.7]) for _ in range(46)])
m = len(syl)
knots = np.arange(0, m, S // 9)
v = np.cumsum(np.interp(np.arange(m), knots, 190 + 45 * R.normal(size=len(knots)))) / S % 1 - 0.5
v = bp(v, 420, 2600) * gf(syl, 500) + 0.02 * R.normal(size=m)
save("radio_talk", bp(np.tanh(v * 7), 500, 2800), 0.32)
