// node pics.mjs <web folder> <port> <out folder> <WxH> "<extra args, comma free>" "<shot without its name>=<name>"...   pictures from the browser build
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, port, out, size, extra, ...shots] = process.argv.slice(2);
const [W, H] = size.split("x").map(Number);
mkdirSync(out, { recursive: true });
const server = spawn("python3", ["/home/natkins/worktrees/border-command-talk/tools-src/web_serve.py", port, web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const list = shots.map((s) => { const i = s.lastIndexOf("="); return [s.slice(i + 1), s.slice(0, i)]; });
const win = await openWindowsChrome({ width: W, height: H });
try {
  const ctx = await win.newContext({ viewport: { width: W, height: H } });
  const page = await ctx.newPage();
  const args = ["--", "--shot=" + list.map(([n, s]) => n + "," + s).join(";"), "--warm=8", ...extra.split(" ").filter(Boolean)];
  await page.route(/\/$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', '"args":' + JSON.stringify(args)) });
  });
  const queue = [];
  let done = false;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("SHOT ")) queue.push(s.split(" ")[1]);
    else if (s.startsWith("DONE")) done = true;
    else if (/BENCH|drawn:/.test(s)) console.log(s);
    else if (/ERROR|rror|WARN.*hader/.test(s)) console.log("console:", s.slice(0, 300));
  });
  page.on("pageerror", (e) => console.log("page error:", e.message.slice(0, 150)));
  await page.goto(`http://localhost:${port}/`);
  for (let i = 0; i < 950 && !(done && !queue.length); i++) {
    if (queue.length) {
      const n = queue.shift();
      await page.waitForTimeout(250);
      await page.screenshot({ path: `${out}/${n}.png` });
      console.log("picture", n);
    }
    await page.waitForTimeout(100);
  }
  if (!done) console.log("NOT DONE");
} finally {
  await win.close();
  server.kill();
}
process.exit(0);
