"""Packs build/web into build/online, the way the public site serves it. Run after web.sh: python3 -I tools-src/online.py

Cloudflare takes files of at most 25 MiB, so the two big ones are compressed and cut into pieces, and the page (menu/menu.js)
puts them back together. A piece is named after what is in it, so a browser keeps it until it changes."""
import gzip
import hashlib
import json
import shutil
from pathlib import Path

PIECE = 20 * 1024 * 1024
root = Path(__file__).resolve().parent.parent / "build"
web, out = root / "web", root / "online"

if out.exists():
    shutil.rmtree(out)
(out / "data").mkdir(parents=True)
parts, size = {}, 0
for f in sorted(web.iterdir()):
    if f.is_dir():
        shutil.copytree(f, out / f.name)
        continue
    if f.suffix not in (".pck", ".wasm"):
        shutil.copy2(f, out / f.name)
        continue
    packed = gzip.compress(f.read_bytes(), 9, mtime=0)
    size += len(packed)
    parts[f.name] = []
    for at in range(0, len(packed), PIECE):
        piece = packed[at:at + PIECE]
        name = f"{f.stem}-{f.suffix[1:]}-{hashlib.sha256(piece).hexdigest()[:16]}.bin"
        (out / "data" / name).write_bytes(piece)
        parts[f.name].append(name)
assert set(parts) == {"index.pck", "index.wasm"}, parts

page = (out / "index.html").read_text()
old, new = "const PARTS = null;", f"const PARTS = {json.dumps({**parts, 'size': size})};"
assert page.count(old) == 1, old
page = page.replace(old, new)
(out / "index.html").write_text(page)
(out / "_headers").write_text("/data/*\n  Cache-Control: public, max-age=31536000, immutable\n/*\n  X-Content-Type-Options: nosniff\n")
big = max(f.stat().st_size for f in out.rglob("*") if f.is_file())
assert big < 25 * 1024 * 1024, big
print(f"build/online: {size / 1e6:.0f} MB to download in {sum(map(len, parts.values()))} pieces, the biggest file {big / 1e6:.0f} MB")
