// Real page, real keys, through the start screen: start, Normal, Texas, on foot, walk, F3, Esc.
// node menu.mjs <folder with the build>
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const S = "/tmp/claude-1000/s/765598874429/scratchpad/speed/";
const web = process.argv[2];
mkdirSync(S + "menu", { recursive: true });
const server = spawn("python3", ["-I", "/home/natkins/worktrees/border-command-speed/tools-src/web_serve.py", "8189", web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const win = await openWindowsChrome({ width: 2560, height: 1440 });
let bad = 0;
try {
  const ctx = await win.newContext({ viewport: { width: 2560, height: 1440 } });
  const page = await ctx.newPage();
  await page.addInitScript(() => {
    window.locks = [];
    const was = Element.prototype.requestPointerLock;
    Element.prototype.requestPointerLock = function (...a) {
      window.locks.push([Math.round(performance.now()), !!document.querySelector("#menu:not(.gone)")]);
      return was.apply(this, a);
    };
  });
  await page.route(/\/(\?.*)?$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', '"args":["--","--trace"]') });
  });
  let last = null;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("TRACE ")) last = JSON.parse(s.slice(6));
    else if (/rror/i.test(s)) (bad++, console.log("console:", s.slice(0, 250)));
  });
  page.on("pageerror", (e) => (bad++, console.log("page error:", e.message.slice(0, 200))));
  const say = async (what) => {
    await page.screenshot({ path: `${S}menu/${what}.png` });
    console.log(what, JSON.stringify(last).slice(0, 330));
  };
  const t = Date.now();
  await page.goto("http://localhost:8189/?menu");
  await page.waitForSelector("#menu.is-ready", { timeout: 90000 });
  console.log("ready after", (Date.now() - t) / 1000, "s; the call filter is in:", await page.evaluate(() => !!document.querySelector("#canvas").getContext("webgl2")?.remembers), "; mouse asked for:", await page.evaluate(() => JSON.stringify(window.locks)));
  await say("start");
  await page.click('[data-do="start"]');
  await page.waitForTimeout(3000);
  await say("choice");
  await page.keyboard.press("1", { delay: 100 });
  await page.waitForTimeout(2000);
  await say("map");
  await page.keyboard.press("w", { delay: 100 });
  await page.waitForTimeout(5000);
  await say("area");
  await page.keyboard.press("Tab", { delay: 100 });
  await page.waitForTimeout(5000);
  await say("ground");
  const from = last.z + last.x;
  await page.keyboard.down("w");
  await page.waitForTimeout(1500);
  await page.keyboard.up("w");
  await page.keyboard.press("F3", { delay: 100 });
  await page.waitForTimeout(2500);
  await say("walked");
  console.log("moved", from !== last.z + last.x, "; mouse asked for:", await page.evaluate(() => JSON.stringify(window.locks)), "; start screen gone:", await page.evaluate(() => !document.querySelector("#menu")), "; problems", bad);
} finally {
  await win.close();
  server.kill();
}
