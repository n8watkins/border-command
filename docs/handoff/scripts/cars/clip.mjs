// node keyscars.mjs <web folder> <picture folder>: real keys and mouse in Texas: talk at a car window, then drive
import { spawn } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, out] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const port = 8156;
const server = spawn("python3", ["/home/natkins/worktrees/border-command-cars/tools-src/web_serve.py", String(port), web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const win = await openWindowsChrome({ width: 1280, height: 720 });
let bad = 0;
try {
  const ctx = await win.newContext({ viewport: { width: 1280, height: 720 } });
  const page = await ctx.newPage();
  await page.route(/\/$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', '"args":["--","--trace","--seed=3"]') });
  });
  let last = null;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("TRACE ")) last = JSON.parse(s.slice(6));
    else if (/ERROR|rror/.test(s)) { bad++; console.log("  console:", s.slice(0, 250)); }
  });
  page.on("pageerror", (e) => { if (!/Pointer Lock/.test(e.message)) bad++; console.log("  page error:", e.message.slice(0, 150)); });
  const say = (ok, name, more = "") => { if (!ok) bad++; console.log(ok ? "OK  " : "FAIL", name, more); };
  const until = async (name, ok, sec = 25) => {
    for (let i = 0; i < sec * 10 && !(last && ok(last)); i++) await page.waitForTimeout(100);
    say(!!last && ok(last), name, last ? `mode ${last.mode} fps ${last.fps} can "${last.can}" ${JSON.stringify(last.cars || {})}`.slice(0, 260) : "");
  };
  const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
  let mx = 800, my = 450, walking = false;
  const mouse = async (px) => {
    const py = Math.max(-60, Math.min(60, (last.pitch + 0.08) * 200));
    if (mx + px < 30 || mx + px > 1250 || my + py < 30 || my + py > 690) { // out of table: lift the mouse while the menu is open
      await page.keyboard.up("w");
      await page.keyboard.press("Escape");
      await page.waitForTimeout(250);
      mx = px > 0 ? 100 : 1180;
      my = 450;
      await page.mouse.move(mx, my);
      await page.waitForTimeout(150);
      await page.keyboard.press("Escape");
      await page.waitForTimeout(250);
      if (walking) await page.keyboard.down("w");
      return;
    }
    mx += px;
    my += py;
    await page.mouse.move(mx, my, { steps: 3 });
    await page.waitForTimeout(120);
  };
  const turn = async (want) => {
    for (let i = 0; i < 60; i++) {
      const d = wrap(want - last.yaw);
      if (Math.abs(d) < 0.06 && Math.abs(last.pitch + 0.08) < 0.08) return;
      await mouse(Math.max(-90, Math.min(90, -d * 220)));
    }
  };
  const walk = async (to, near, sec = 40) => {
    const t0 = Date.now();
    walking = true;
    await page.keyboard.down("w");
    while (Date.now() - t0 < sec * 1000) {
      const [u, v] = to();
      const du = u - last.u, dv = v - last.w;
      if (Math.hypot(du, dv) < near) break;
      const d = wrap(Math.atan2(-du, dv) - last.yaw);
      if (Math.abs(d) > 0.05) await mouse(Math.max(-80, Math.min(80, -d * 200)));
      else await page.waitForTimeout(100);
    }
    walking = false;
    await page.keyboard.up("w");
    await page.waitForTimeout(400);
    console.log("     walked to", last.u, last.w);
  };
  await page.goto(`http://localhost:${port}/`);
  await until("map", (t) => t.mode === "map" && t.fps > 20, 60);
  await page.keyboard.press("1");
  await page.waitForTimeout(1500);
  await page.mouse.click(558, 646);
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming && t.fps > 20);
  await page.keyboard.press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming);
  await page.mouse.click(640, 400);
  await page.waitForTimeout(500);
  await walk(() => [-6, 0.3], 0.7, 15);
  await walk(() => [4, 0.2], 0.7, 20);
  await walk(() => [12, -6.5], 0.8, 30);
  await walk(() => [33, -8.8], 0.8, 40);
  await turn(Math.PI / 2 + 0.22);
  await page.keyboard.press("g");
  await until("a queue", (t) => /car/.test(t.cars.waiting) && parseInt(t.cars.waiting) >= 8, 110);
  await page.keyboard.press("g");
  await page.waitForTimeout(3000);
  await page.evaluate(() => {
    const c = document.querySelector("canvas");
    const r = new MediaRecorder(c.captureStream(30), { mimeType: "video/webm;codecs=vp8", videoBitsPerSecond: 24000000 });
    window.parts = [];
    r.ondataavailable = (e) => window.parts.push(e.data);
    r.start(500);
    window.rec = r;
  });
  await page.keyboard.down("w");
  await page.waitForTimeout(9000);
  await page.keyboard.up("w");
  await page.waitForTimeout(700);
  await page.keyboard.press("Tab");
  await page.waitForTimeout(9000);
  const b64 = await page.evaluate(() => new Promise((ok) => {
    window.rec.onstop = async () => {
      const b = new Uint8Array(await new Blob(window.parts).arrayBuffer());
      let s = "";
      for (let i = 0; i < b.length; i += 32768) s += String.fromCharCode(...b.subarray(i, i + 32768));
      ok(btoa(s));
    };
    window.rec.stop();
  }));
  writeFileSync(out + "/clip.webm", Buffer.from(b64, "base64"));
  say(b64.length > 1000000, "clip", String(b64.length));
  console.log(bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
