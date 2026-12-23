"""Turns the Rocketbox textures of the cast into game textures, and repaints the uniforms for the fictional Border Command.
Run after get_people.py: python people_tex.py <walk dir> [person]..."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
SRC = HERE.parent / "assets-src" / "rocketbox" / "Assets" / "Avatars"
WALK = Path(sys.argv[1])
OUT = WALK / "tex" / "people"
OUT.mkdir(parents=True, exist_ok=True)
OLIVE = np.array([0.93, 1.0, 0.62])
font = lambda s: ImageFont.truetype(str(next((WALK / "fonts").glob("*Bold*.ttf"), next((WALK / "fonts").glob("*.ttf")))), s)


def label(im, center, size, flip=False, text="BORDER COMMAND"):
    """Cover an old label with nearby cloth and print ours."""
    w, h = size
    x, y = center[0] - w // 2, center[1] - h // 2
    im.paste(im.crop((x, y + h + 6, x + w, y + 2 * h + 6)).filter(ImageFilter.GaussianBlur(3)), (x, y))
    t = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(t)
    s = h
    while d.textlength(text, font(s)) > w * 0.94:
        s -= 1
    d.text((w / 2, h / 2), text, font=font(s), fill=(226, 196, 98, 235), anchor="mm")
    im.paste(t.rotate(180) if flip else t, (x, y), t.rotate(180) if flip else t)


def patch(im, center, r):
    """A round shoulder patch: gold rim, teal field, a hill and a sun."""
    k = 4
    t = Image.new("RGBA", (2 * r * k, 2 * r * k))
    d = ImageDraw.Draw(t)
    n = 2 * r * k
    d.ellipse((0, 0, n - 1, n - 1), fill=(206, 164, 62))
    inner = Image.new("RGBA", (n, n), (24, 74, 78, 255))
    e = ImageDraw.Draw(inner)
    e.ellipse((n * 0.36, n * 0.26, n * 0.64, n * 0.54), fill=(236, 190, 88))
    e.polygon([(0, n * 0.62), (n * 0.3, n * 0.44), (n * 0.55, n * 0.62), (n * 0.78, n * 0.48), (n, n * 0.64), (n, n), (0, n)], fill=(120, 72, 44))
    m = Image.new("L", (n, n))
    ImageDraw.Draw(m).ellipse((n * 0.09, n * 0.09, n * 0.91, n * 0.91), fill=255)
    t.paste(inner, (0, 0), m)
    t = t.resize((2 * r, 2 * r), Image.LANCZOS)
    im.paste(t, (center[0] - r, center[1] - r), t)


def olive(im, gain, blue_only):
    a = np.asarray(im.convert("RGB"), float) / 255
    lum = a @ [0.3, 0.55, 0.15]
    sat = a.max(2) - a.min(2)
    if blue_only:
        m = np.clip((a[..., 2] - a[..., 0] - 0.03) / 0.06, 0, 1)
    else:
        m = np.clip((0.10 - sat) / 0.04, 0, 1) * np.clip((0.42 - lum) / 0.1, 0, 1) * (lum > 0.02)
    new = np.clip(lum[..., None] * gain[0] + gain[1], 0, 1) * OLIVE
    return Image.fromarray((np.clip(a * (1 - m[..., None]) + new * m[..., None], 0, 1) * 255).astype(np.uint8)), m


cast = json.loads((HERE / "cast.json").read_text())["people"]
if sys.argv[2:]:  # only these people
    cast = {k: cast[k] for k in sys.argv[2:]}
for who, c in cast.items():
    for f in sorted(next(SRC.glob(f"*/{c['model']}/Textures")).glob("*")):
        part, kind = f.stem.split("_")[1:3]
        im = Image.open(f)
        big = 2048 if who == "ortiz" and part == "body" else 1024
        if kind == "normal":
            im = im.convert("RGB")
            im.thumbnail((big, big), Image.LANCZOS)
            im.save(OUT / f"{who}_{part}_n.jpg", quality=90)
            continue
        if kind != "color":
            continue
        if who == "ortiz" and part in ("body", "head"):
            im = im.convert("RGB")
            if part == "body":
                for x, y, w, h in ((230, 1020, 140, 90), (1670, 1000, 140, 140)):  # the old flag and badge
                    im.paste(im.crop((x, y + h + 20, x + w, y + 2 * h + 20)), (x, y))
            im, _ = olive(im, (0.74, 0.0), True)
            if part == "body":
                patch(im, (298, 1062), 56)
                patch(im, (1737, 1069), 56)
        if who == "bell" and part in ("body", "hat"):
            im = im.convert("RGB")
            if part == "body":
                boots = im.crop((740, 1650, 1300, 2048))
                label(im, (1024, 505), (330, 100), flip=True)
                label(im, (830, 991), (110, 50))
                im, _ = olive(im, (1.75, 0.07), False)
                im.paste(boots, (740, 1650))
            else:
                label(im, (1225, 807), (300, 84))
                im, _ = olive(im, (1.75, 0.07), False)
        if who == "cole" and part in ("body", "head"):
            im = im.convert("RGB")
            if part == "body":
                shoes = im.crop((480, 1740, 1560, 2048))
                label(im, (1144, 944), (90, 34))
                im, _ = olive(im, (1.15, 0.05), False)
                im.paste(shoes, (480, 1740))
                patch(im, (315, 1071), 60)
                patch(im, (1757, 1071), 60)
            else:  # only the cap, not the gray hair
                cap, _ = olive(im.crop((730, 1180, 2048, 2048)), (1.3, 0.06), False)
                im.paste(cap, (730, 1180))
        im.thumbnail((big, big), Image.LANCZOS)
        if im.mode == "RGBA":
            im.save(OUT / f"{who}_{part}_d.png")
        else:
            im.convert("RGB").save(OUT / f"{who}_{part}_d.jpg", quality=90)
print(len(list(OUT.glob("*.*g"))), "textures", sum(f.stat().st_size for f in OUT.glob("*.*g")) >> 20, "MB")
