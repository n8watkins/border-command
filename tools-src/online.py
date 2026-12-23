"""Packs build/web into build/online, the way the public site serves it. Run after web.sh: python3 -I tools-src/online.py

Cloudflare takes files of at most 25 MiB, so the two big ones are compressed and cut into pieces, and the page puts them
back together. A piece is named after what is in it, so a browser keeps it until it changes."""
import gzip
import hashlib
import json
import shutil
from pathlib import Path

PIECE = 20 * 1024 * 1024
root = Path(__file__).resolve().parent.parent / "build"
web, out = root / "web", root / "online"

ICON = """<link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Cpath fill='%23b8451f' d='M0 0h32v32H0z'/%3E%3Cpath stroke='%23f6ece6' stroke-width='4' d='M6 5v22M13 5v22M20 5v22M27 5v22'/%3E%3C/svg%3E">"""
LOADER = """<script>
// The two big files arrive as compressed pieces; the engine asks for them by their old names and gets them whole.
(() => {
  const PARTS = %s, get = window.fetch;
  // On a phone or tablet nothing big is downloaded until you say so: the game needs a keyboard and a mouse.
  const ready = matchMedia("(any-pointer: fine)").matches ? Promise.resolve() : new Promise((go) => addEventListener("DOMContentLoaded", () => {
    const box = document.createElement("div");
    box.style.cssText = "position:fixed;inset:0;z-index:9;display:grid;place-content:center;justify-items:center;gap:20px;padding:24px;background:#14100e;color:#f6ece6;font:18px/1.5 system-ui,sans-serif;text-align:center";
    box.innerHTML = '<h1 style="margin:0;font-size:32px">Border Command</h1><p style="margin:0;max-width:34ch">This game needs a keyboard and a mouse, so open it on a computer. It downloads %d MB.</p>';
    const b = document.createElement("button");
    b.textContent = "Load it here anyway";
    b.style.cssText = "min-height:48px;padding:0 22px;border:0;background:#f4b740;color:#14100e;font:inherit";
    b.onclick = () => { box.remove(); go(); };
    box.append(b);
    document.body.append(box);
  }));
  const piece = async (name) => {
    for (let n = 1; ; n++) {
      try {
        const r = await get("data/" + name);
        if (!r.ok) throw new Error("The game could not be downloaded. Reload the page to try again.");
        return new Uint8Array(await r.arrayBuffer());
      } catch (e) {
        if (n === 4) throw e;
        await new Promise((go) => setTimeout(go, 1000 * n));
      }
    }
  };
  window.fetch = (what, how) => {
    const names = PARTS[String(what).split("/").pop()];
    if (!names) return get(what, how);
    return ready.then(() => {
      const all = names.map(piece);  // all at once
      all.forEach((p) => p.catch(() => {}));
      let i = 0;
      const body = new ReadableStream({
        async pull(to) {
          if (i === all.length) return to.close();
          to.enqueue(await all[i]);
          all[i++] = null;
        },
      }).pipeThrough(new DecompressionStream("gzip"));
      return new Response(body, { headers: { "Content-Type": String(what).endsWith(".wasm") ? "application/wasm" : "application/octet-stream" } });
    });
  };
})();
</script>
"""

if out.exists():
    shutil.rmtree(out)
(out / "data").mkdir(parents=True)
parts, size = {}, 0
for f in sorted(web.iterdir()):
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
for old, new in (
    ("<title>Border Command - Bodycam Walk</title>", "<title>Border Command</title>\n\t\t<meta name=\"description\" content=\"Run the border in California, Texas and Florida, from the map down to your own two feet.\">\n\t\t" + ICON),
    ("\t</head>", LOADER % (json.dumps(parts), round(size / 1e6)) + "\t</head>"),
):
    assert page.count(old) == 1, old
    page = page.replace(old, new)
(out / "index.html").write_text(page)
(out / "_headers").write_text("/data/*\n  Cache-Control: public, max-age=31536000, immutable\n/*\n  X-Content-Type-Options: nosniff\n")
big = max(f.stat().st_size for f in out.rglob("*") if f.is_file())
assert big < 25 * 1024 * 1024, big
print(f"build/online: {size / 1e6:.0f} MB to download in {sum(map(len, parts.values()))} pieces, the biggest file {big / 1e6:.0f} MB")
