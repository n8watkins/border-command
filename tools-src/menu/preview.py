"""The start screen by itself, to look at on any device: the real page with a pretend game that takes about eight seconds.
python3 tools-src/menu/preview.py <folder> <picture of the country map>     Add ?phone to see what a phone is told."""
import json
import shutil
import sys
from pathlib import Path

import build

HEAD = """<style>#canvas { width: 100vw; height: 100vh; background: #14100e url(map.jpg) center / cover; }</style>
<script>
// pretends: 60 MB in four seconds, a fast line, then a game that needs four to start
const real = window.fetch.bind(window), size = 59871745;
window.fetch = (what, how) => {
  if (what !== "pretend.pck") return real(what, how);
  let left = size;
  return Promise.resolve(new Response(new ReadableStream({
    async pull(c) {
      if (!left) return c.close();
      await new Promise((r) => setTimeout(r, 40));
      const n = Math.min(left, Math.ceil(size / 100));
      left -= n;
      c.enqueue(new Uint8Array(n));
    },
  })));
};
if (!location.search.includes("phone")) {
  const ask = window.matchMedia.bind(window);
  window.matchMedia = (q) => (q === "(any-pointer: fine)" ? { matches: true } : ask(q));
}
</script>"""

GAME = """window.Engine = class {
  static getMissingFeatures() { return []; }
  async startGame() {
    const wait = (ms) => new Promise((r) => setTimeout(r, ms));
    await (await fetch("pretend.pck")).arrayBuffer();
    for (let i = 1; i <= 10; i++) {
      await wait(400);
      window.borderMenu.step(`Pretending, ${i} of 10`);
    }
    window.borderMenu.ready(async () => {
      await wait(100);
      window.borderMenu.music(0.5);
      window.borderMenu.shown();
    });
  }
};
"""

here = Path(__file__).resolve().parent
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
s = build.page()
s = build.put(s, "$GODOT_CONFIG", json.dumps({"args": [], "executable": "pretend", "fileSizes": {"pretend.pck": 59871745}}))
s = build.put(s, "$GODOT_HEAD_INCLUDE", HEAD).replace('"menu/', '"')
(out / "index.html").write_text(s)
(out / "pretend.js").write_text(GAME)
for f in (here / "film.mp4", here / "still.jpg", here.parent.parent / "walk/audio/bed.ogg"):
    shutil.copy(f, out)
shutil.copy(sys.argv[2], out / "map.jpg")
