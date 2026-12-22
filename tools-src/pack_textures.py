"""Copies the scanned ground and rust textures into the game at sensible sizes. Run: python pack_textures.py <assets-src> <walk/tex>"""
import glob
import os
import shutil
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

src, out = sys.argv[1:]
for folder, name in (("dirt_floor", "dirt"), ("gravelly_sand", "gravel"), ("dry_ground_rocks", "rocky"), ("rust_coarse_01", "rust")):
    for part, tag in (("Diffuse", "d"), ("nor_gl", "n"), ("arm", "arm")):
        im = Image.open(f"{src}/{folder}/{part}.jpg").convert("RGB")
        if im.width > 2048 and (tag == "arm" or name == "rocky"):
            im = im.resize((2048, 2048), Image.LANCZOS)
        im.save(f"{out}/{name}_{tag}.jpg", quality=88)
shutil.copy(f"{src}/evening_road_01_puresky.hdr", f"{out}/sky.hdr")

# one shared color and normal map per scan; leaf cut-outs go into the color map's alpha
os.makedirs(f"{out}/scan", exist_ok=True)
for path in glob.glob(f"{src}/*/textures/*_diff_*.jpg"):
    folder = path.split("/")[-3]
    tex = f"{src}/{folder}/textures"
    Image.open(glob.glob(f"{tex}/*_nor_gl_*.jpg")[0]).convert("RGB").save(f"{out}/scan/{folder}_n.jpg", quality=88)
    im = Image.open(f"{tex}/dry.bin" if os.path.exists(f"{tex}/dry.bin") else path).convert("RGB")
    if not os.path.exists(f"{tex}/alpha.png"):
        im.save(f"{out}/scan/{folder}_d.jpg", quality=88)
        continue
    a = np.asarray(Image.open(f"{tex}/alpha.png"), float)  # some of these are 16-bit
    a = (a[..., 0] if a.ndim == 3 else a)[..., None]
    a = a / a.max()
    c = np.asarray(im, float)
    # spread leaf color past the edges so shrunken copies do not pick up a dark rim
    spread = gaussian_filter(c * a, (14, 14, 0)) / (gaussian_filter(a, (14, 14, 0)) + 1e-3)
    mean = (c * a).sum((0, 1)) / a.sum()
    spread = np.where(gaussian_filter(a, (14, 14, 0)) > 0.01, spread, mean)
    solid = a > 0.6
    rgba = np.concatenate([np.where(solid, c, spread), a * 255], -1).clip(0, 255).astype("uint8")
    Image.fromarray(rgba).save(f"{out}/scan/{folder}_d.png")
    print(folder, "leaf color", mean.round(), "cover", a.mean().round(2))
