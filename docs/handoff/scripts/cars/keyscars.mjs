// node keyscars.mjs <web folder> <picture folder>: real keys and mouse in Texas: talk at a car window, then drive
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, out] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const port = 8152;
const server = spawn("python3", ["/home/natkins/worktrees/border-command-cars/tools-src/web_serve.py", String(port), web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const win = await openWindowsChrome({ width: 1600, height: 900 });
let bad = 0;
try {
  const ctx = await win.newContext({ viewport: { width: 1600, height: 900 } });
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
    if (mx + px < 30 || mx + px > 1570 || my + py < 30 || my + py > 870) { // out of table: lift the mouse while the menu is open
      await page.keyboard.up("w");
      await page.keyboard.press("Escape");
      await page.waitForTimeout(250);
      mx = px > 0 ? 100 : 1500;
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
  await page.mouse.click(697, 808);
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming && t.fps > 20);
  await page.waitForTimeout(15000); // cars come up the road
  await page.screenshot({ path: out + "/above.png" });
  await page.keyboard.press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming);
  await page.mouse.click(800, 450);
  await page.waitForTimeout(500);
  console.log("at", last.u, last.w, "yaw", last.yaw, JSON.stringify(last.cars));
  await walk(() => [-9.6, -8.6], 0.8);
  await until("somebody at a window", (t) => t.cars.windows.length > 0, 40);
  const lane = (last.cars.windows[0] || [-1, -14.6])[1];
  let w = [-2.2, lane];
  await walk(() => [-9.6, lane], 0.4);
  await until("somebody at that window", (t) => t.cars.windows.some((q) => Math.abs(q[1] - lane) < 0.8), 40);
  await walk(() => (w = last.cars.windows.find((q) => Math.abs(q[1] - lane) < 0.8) || w), 0.7, 12);
  for (const a of [0, -0.5, 0.5, -1, 1]) if (last.can !== "Talk to them") await turn(a);
  await until("E says you can talk", (t) => t.can === "Talk to them", 3);
  await page.screenshot({ path: out + "/window.png" });
  await page.keyboard.press("e");
  await until("you talk to the driver", (t) => t.talk, 5);
  await page.waitForTimeout(1500);
  await page.screenshot({ path: out + "/talk.png" });
  await page.keyboard.press("4");
  await page.waitForTimeout(1800);
  await page.screenshot({ path: out + "/papers.png" });
  await page.keyboard.press("Escape");
  await page.waitForTimeout(500);
  await page.keyboard.press("1");
  await until("and decide", (t) => !t.talk, 5);
  await walk(() => [-9.6, lane], 0.7, 20);
  await walk(() => [-11.5, -9], 0.9, 20);
  await walk(() => [-11.5, 10], 0.9, 20);
  await walk(() => last.cars.door, 0.6, 12);
  const c = last.cars.at;
  await turn(Math.atan2(-(c[0] - last.u), c[1] - last.w));
  await until("E says you can drive", (t) => t.can === "Drive", 5);
  await page.screenshot({ path: out + "/suv.png" });
  await page.keyboard.press("e");
  await until("at the wheel", (t) => t.cars.on, 5);
  await page.keyboard.down("w");
  await page.waitForTimeout(3500);
  await page.screenshot({ path: out + "/seat.png" });
  say(last.cars.speed > 6, "W drives", `${(last.cars.speed * 3.6).toFixed(0)} km/h, fps ${last.fps}`);
  await page.keyboard.press("v");
  await page.waitForTimeout(1200);
  await page.screenshot({ path: out + "/behind.png" });
  await page.keyboard.up("w");
  await page.keyboard.down("Space");
  await until("Space brakes", (t) => t.cars.speed === 0, 6);
  await page.keyboard.up("Space");
  await page.keyboard.press("e");
  await until("E gets out", (t) => !t.cars.on, 5);
  await page.waitForTimeout(600);
  await page.screenshot({ path: out + "/out.png" });
  console.log(bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
