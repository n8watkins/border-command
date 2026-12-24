// node bench.mjs <web folder> <port> <width> <height>: the game's own --bench in Texas, in the real browser
import { spawn } from "node:child_process";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, port, w, h] = process.argv.slice(2);
const server = spawn("python3", ["/home/natkins/worktrees/border-command-cars/tools-src/web_serve.py", port, web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const win = await openWindowsChrome({ width: +w, height: +h });
try {
  const ctx = await win.newContext({ viewport: { width: +w, height: +h } });
  const page = await ctx.newPage();
  await page.route(/\/$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', '"args":["--","--bench=tx","--seed=3"]') });
  });
  let n = 0;
  page.on("console", (m) => { const s = m.text(); if (/BENCH|rror/.test(s)) { console.log(s.slice(0, 200)); if (/BENCH/.test(s)) n++; } });
  await page.goto(`http://localhost:${port}/`);
  for (let i = 0; i < 1000 && n < 4; i++) await page.waitForTimeout(100);
  console.log("canvas", await page.evaluate(() => { const c = document.querySelector("canvas"); return c.width + "x" + c.height; }));
} finally { await win.close(); server.kill(); }
