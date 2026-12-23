"""Tells Godot to import smaller pictures and voices in the browser copy of the project. Run by web.sh: python web_slim.py <project copy>"""
import re
import sys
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
    if name.startswith(("rocky", "rust")):
        return 512
    return 0


n = 0
for f in (root / "tex").rglob("*.import"):
    name = str(f.relative_to(root / "tex")).removesuffix(".import")
    k = limit(name)
    s = f.read_text()
    if k:
        s, hit = re.subn(r"process/size_limit=\d+", f"process/size_limit={k}", s)
        assert hit == 1, name
        f.write_text(s)
        n += 1
for f in (root / "audio" / "voice").glob("*.import"):  # speech at a fifth of the size
    s, hit = re.subn(r"compress/mode=\d", "compress/mode=2", f.read_text())
    assert hit == 1, f.name
    f.write_text(s)
presets = root / "export_presets.cfg"  # the page gets web_head.html, which shortens the first load
s = presets.read_text()
assert s.count('html/head_include=""') == 1
head = (Path(__file__).parent / "web_head.html").read_text().replace("\\", "\\\\").replace('"', '\\"')
presets.write_text(s.replace('html/head_include=""', f'html/head_include="{head}"'))
print(n, "pictures limited")
