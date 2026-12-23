"""Fetches only the 64-bit Windows release program and the browser version out of Godot's 1 GB export kit. Run: python get_template.py <version> <out dir>"""
import io
import os
import sys
import urllib.request
import zipfile

ver, out = sys.argv[1:]
url = f"https://github.com/godotengine/godot/releases/download/{ver}-stable/Godot_v{ver}-stable_export_templates.tpz"


class Remote(io.RawIOBase):
    def __init__(self):
        with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as r:
            self.url, self.size = r.url, int(r.headers["Content-Length"])
        self.pos = 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, o, w=0):
        self.pos = o + (0, self.pos, self.size)[w]
        return self.pos

    def readinto(self, b):
        if self.pos >= self.size:
            return 0
        end = min(self.pos + len(b), self.size) - 1
        with urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{end}"})) as r:
            d = r.read()
        b[: len(d)] = d
        self.pos += len(d)
        return len(d)


os.makedirs(out, exist_ok=True)
with zipfile.ZipFile(io.BufferedReader(Remote(), 4 << 20)) as z:  # zipfile checks each file's checksum as it reads
    for name in ("templates/windows_release_x86_64.exe", "templates/web_nothreads_release.zip", "templates/version.txt"):
        with open(f"{out}/{name.split('/')[-1]}", "wb") as f:
            f.write(z.read(name))
print(sorted((f, os.path.getsize(f"{out}/{f}")) for f in os.listdir(out)))
