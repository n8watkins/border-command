"""Tells Godot to import smaller pictures and voices in the browser copy of the project. Run by web.sh: python web_slim.py <project copy>"""
import json
import re
import sys
from array import array
from pathlib import Path

root = Path(sys.argv[1])
if (root / "../../walk").resolve() == root.resolve():
    sys.exit("this must run on the copy, not on the game itself")


def limit(name):
    """The longest side a picture may have in the browser."""
    if name.startswith("people/"):
        return 1024 if "ortiz_body_d" in name else 512  # the ortiz sleeve is also yours, right in front of the camera
    if name.startswith("scan/"):
        return 512
    if name.endswith(".hdr"):
        return 2048 if name == "sky.hdr" else 0
    if name.startswith(("dirt", "gravel")):
        return 512 if "_arm" in name else 1024
    if name.startswith("car_"):
        return 2048 if "parts" in name else 1024  # number plates and tires, right in front of you
    if name.startswith(("rocky", "rust")):
        return 512
    return 0


n = 0
for f in (root / "tex").rglob("*.import"):
    name = str(f.relative_to(root / "tex")).removesuffix(".import")
    k = limit(name)
    s = f.read_text()
    if "compress/mode=2" in s and not name.endswith(".hdr"):  # a tenth of the download; the card unpacks it to more memory
        s = s.replace("compress/mode=2", "compress/mode=1")
        s, hit = re.subn(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.8", s)
        assert hit == 1, name
    if k:
        s, hit = re.subn(r"process/size_limit=\d+", f"process/size_limit={k}", s)
        assert hit == 1, name
        f.write_text(s)
        n += 1
for f in (root / "audio" / "voice").glob("*.import"):  # speech at a fifth of the size
    s, hit = re.subn(r"compress/mode=\d", "compress/mode=2", f.read_text())
    assert hit == 1, f.name
    f.write_text(s)
for area in ("tx", "fl"):  # the ground in a sixth of the size, the way world.py's grid16 writes it and World._unpack reads it
    w = root / "data" / area / "world.json"
    data = json.loads(w.read_text())
    for part in ("near", "far"):
        info = data[part]
        raw = array("f", (w.parent / f"{part}.bin").read_bytes())
        nx, ns = info["nx"], info["ns"]
        assert len(raw) == nx * ns * 6
        low, unit = -40.0, 0.0025
        high = [round((v - low) / unit) for v in raw[0::6]]
        assert min(high) > 0 and max(high) < 65536, (area, part, min(high), max(high))
        rows = array("f")  # where the road and the fence are, for each row
        for j in range(ns):
            rows.extend((info["x0"] - raw[j * nx * 6 + 4], info["x0"] - raw[j * nx * 6 + 5]))
        turn = [array("b", (round(v * 127) for v in raw[k::6])) for k in (1, 3)]
        (w.parent / f"{part}.bin").write_bytes(rows.tobytes() + array("H", high).tobytes() + turn[0].tobytes() + turn[1].tobytes())
        info.update(low=low, unit=unit)
    w.write_text(json.dumps(data, separators=(",", ":")))
presets = root / "export_presets.cfg"  # the page gets web_head.html, which shortens the first load, and web_calls.html, which shortens every frame
s = presets.read_text()
assert s.count('html/head_include=""') == 1
head = "".join((Path(__file__).parent / f).read_text() for f in ("web_head.html", "web_calls.html")).replace("\\", "\\\\").replace('"', '\\"')
assert s.count('html/custom_html_shell=""') == 1  # and the start screen is the page, see menu/
presets.write_text(s.replace('html/head_include=""', f'html/head_include="{head}"').replace('html/custom_html_shell=""', 'html/custom_html_shell="res://start.html"'))
for f in (root / "audio").glob("bed.ogg*"):  # the page plays the music itself
    f.unlink()
print(n, "pictures limited")
