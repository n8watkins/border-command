// node page.mjs: the clips page as a phone sees it, from disk; do the clips play?
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
import { createServer } from "node:http";
import { readFileSync } from "node:fs";
const S = "/tmp/claude-1000/s/765598874429/scratchpad/talk/voices_page";
const server = createServer((q, r) => { try { const f = q.url === "/" ? "/index.html" : q.url; const b = readFileSync(S + f); r.writeHead(200, { "content-type": f.endsWith("mp3") ? "audio/mpeg" : "text/html", "content-length": b.length }); r.end(b); } catch { r.writeHead(404); r.end(); } }).listen(8163);
const win = await openWindowsChrome({ width: 390, height: 844 });
const ctx = await win.newContext({ viewport: { width: 390, height: 844 } });
const page = await ctx.newPage();
await page.goto("http://localhost:8163/");
console.log(JSON.stringify(await page.evaluate(async () => {
  const out = [];
  for (const a of document.querySelectorAll("audio")) { a.preload = "metadata"; a.load(); await new Promise((r) => { a.onloadedmetadata = r; a.onerror = r; }); out.push(Math.round(a.duration * 10) / 10); }
  return { seconds: out, wide: document.documentElement.scrollWidth };
})));
await page.screenshot({ path: "/tmp/claude-1000/s/765598874429/scratchpad/talk/keys/page.png" });
await win.close();
server.close();
process.exit(0);
