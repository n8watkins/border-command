"""Downloads characters and moves from Microsoft Rocketbox (MIT, github.com/microsoft/Microsoft-Rocketbox) into assets-src/rocketbox.
Run: python get_people.py            the cast and moves listed in cast.json
     python get_people.py --sheet    every character's picture, for choosing the cast"""
import json
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "assets-src" / "rocketbox"
REPO = "microsoft/Microsoft-Rocketbox"


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "border-command-build"}), timeout=120).read()


def tree():
    f = OUT / "tree.json"
    if not f.exists():
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(get(f"https://api.github.com/repos/{REPO}/git/trees/master?recursive=1"))
    return [e["path"] for e in json.loads(f.read_text())["tree"] if e["type"] == "blob"]


def fetch(path):
    f = OUT / path
    if not f.exists():
        f.parent.mkdir(parents=True, exist_ok=True)
        part = f.with_name(f.name + ".part")
        part.write_bytes(get(f"https://raw.githubusercontent.com/{REPO}/master/{urllib.parse.quote(path)}"))
        part.rename(f)
    return f


paths = tree()
if "--sheet" in sys.argv:
    want = [p for p in paths if p.startswith("Assets/Avatars/") and p.endswith(".png") and p.count("/") == 4]
else:
    cast = json.loads((HERE / "cast.json").read_text())
    people = {c["model"] for c in cast["people"].values()}
    want = ["LICENSE.md" if "LICENSE.md" in paths else next(p for p in paths if p.upper().startswith("LICENSE"))]
    for p in paths:
        q = p.split("/")
        if p.startswith("Assets/Avatars/") and q[3] in people and (p.endswith(f"{q[3]}.fbx") or ("/Textures/" in p and "specular" not in p)):
            want.append(p)
        if p.startswith("Assets/Animations/") and q[-1].removesuffix(".max.fbx") in cast["moves"].values():
            want.append(p)
with ThreadPoolExecutor(8) as ex:
    files = list(ex.map(fetch, want))
print(len(files), "files,", sum(f.stat().st_size for f in files) >> 20, "MB")
