// Plays the browser version with real keys and a mouse: node tools-src/keys.mjs [web folder] [picture folder]
// It goes through the start screen, into Texas, walks in every direction, looks around and pauses. Ends with KEYS OK, or BAD and exit 1.
// By default the processor draws, in a small window, so it works without a graphics card. That is slow, and says nothing about speed.
// BROWSER_HELPER=<module with openWindowsChrome()> uses a real graphics card instead, at 1600x900.
// CHROME_PATH says where Chrome is, when it is not in a usual place.
import { spawn } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const [web = join(root, "build/web"), out = join(root, "shots/keys")] = process.argv.slice(2);
const soft = !process.env.BROWSER_HELPER;
const [width, height] = soft ? [640, 360] : [1600, 900];
const at = (x, y) => [(x * width) / 1600, (y * height) / 900];
const fast = soft ? 0 : 20; // frames per second to wait for
const slow = soft ? 5 : 1; // how much longer everything may take
async function open() {
  if (!soft) return (await import(process.env.BROWSER_HELPER)).openWindowsChrome({ width, height });
  const { chromium } = await import("playwright-core");
  const chrome = [process.env.CHROME_PATH, "/usr/bin/google-chrome", "/usr/bin/chromium"].find((p) => p && existsSync(p));
  return chromium.launch({ executablePath: chrome, args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--mute-audio", "--no-sandbox"] });
}
mkdirSync(out, { recursive: true });
const port = 8100 + (process.pid % 800);
const server = spawn("python3", [join(root, "tools-src/web_serve.py"), String(port), web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const win = await open();
let bad = 0;
try {
  const ctx = await win.newContext({ viewport: { width, height } });
  const page = await ctx.newPage();
  await page.route(/\/(\?menu)?$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', '"args":["--","--trace"]') });
  });
  let last = null;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("TRACE ")) last = JSON.parse(s.slice(6));
    else if (/ERROR|rror/.test(s)) { bad++; console.log("  console:", s.slice(0, 250)); }
  });
  page.on("pageerror", (e) => console.log("  page error:", e.message.slice(0, 150)));
  const until = async (name, ok, sec = 25) => {
    for (let i = 0; i < sec * 10 * slow && !(last && ok(last)); i++) await page.waitForTimeout(100);
    const good = !!last && ok(last);
    if (!good) bad++;
    console.log(good ? "OK  " : "FAIL", name, last && `mode ${last.mode} fps ${last.fps} fund ${last.fund} built ${JSON.stringify(last.built)}`);
    await page.waitForTimeout(600);
  };
  await page.goto(`http://localhost:${port}/?menu`);
  await page.waitForTimeout(1500);
  await page.screenshot({ path: out + "/menu.png", timeout: 90000 });
  await page.click(`[data-do="how"]`);
  await page.waitForTimeout(600);
  await page.screenshot({ path: out + "/how.png", timeout: 90000 });
  await page.click(`#v-how [data-do="menu"]`);
  await page.click(`[data-do="start"]`);
  await page.waitForTimeout(700);
  await page.screenshot({ path: out + "/wait.png", timeout: 90000 });
  await until("map", (t) => t.mode === "map" && t.asks && t.fps > fast, 70);
  await page.screenshot({ path: out + "/map.png", timeout: 90000 });
  await page.keyboard.press("1"); // Normal
  await page.waitForTimeout(1500);
  await page.screenshot({ path: out + "/map2.png", timeout: 90000 });
  await page.mouse.click(...at(697, 808)); // Take command, Texas
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming && t.fps > fast);
  await page.keyboard.press("b");
  await page.waitForTimeout(700);
  await page.screenshot({ path: out + "/build.png", timeout: 90000 });
  await page.keyboard.press("b");
  await page.waitForTimeout(400);
  await page.keyboard.press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming && t.fps > fast);
  await page.screenshot({ path: out + "/ground.png", timeout: 90000 });
  const hold = async (keys, ms, f, r) => {
    await page.waitForTimeout(500 * slow);
    const a = last;
    const moved = () => {
      const dx = last.x - a.x, dz = last.z - a.z, c = Math.cos(a.yaw), n = Math.sin(a.yaw);
      return [-dx * n - dz * c, dx * c - dz * n];
    };
    const far = () => { const [w, d] = moved(); return (!f || Math.abs(w) > 0.7) && (!r || Math.abs(d) > 0.7); };
    for (const k of keys) await page.keyboard.down(k);
    await page.waitForTimeout(ms);
    if (soft) for (let i = 0; i < 300 && !far(); i++) await page.waitForTimeout(100); // at one frame per second a step takes a while
    const v = last;
    for (const k of keys) await page.keyboard.up(k);
    await page.waitForTimeout(600);
    if (soft) for (let i = 0; i < 150 && last.v >= 0.3; i++) await page.waitForTimeout(100);
    const [fw, ri] = moved();
    const good = (f ? Math.sign(fw) === f && Math.abs(fw) > 0.5 : Math.abs(fw) < 0.6) && (r ? Math.sign(ri) === r && Math.abs(ri) > 0.5 : Math.abs(ri) < 0.6) && last.v < 0.3;
    if (!good) bad++;
    console.log(good ? "OK  " : "FAIL", keys.join("+"), "forward", fw.toFixed(2), "right", ri.toFixed(2), "fps", v.fps, "stops", last.v);
  };
  await hold(["w"], 1500, 1, 0);
  await hold(["s"], 1500, -1, 0);
  await hold(["a"], 1500, 0, -1);
  await hold(["d"], 1500, 0, 1);
  await hold(["w", "d"], 1200, 1, 1);
  await hold(["Shift", "w"], 1200, 1, 0);
  const y = last.yaw;
  await page.mouse.move(...at(800, 450));
  await page.mouse.move(...at(1100, 450), { steps: 15 });
  await page.waitForTimeout(500 * slow);
  console.log(Math.abs(last.yaw - y) > 0.2 ? "OK  " : (bad++, "FAIL"), "mouse turns you", y, last.yaw);
  await page.mouse.move(...at(800, 450), { steps: 15 }); // and back, or the last walk ends at a wall
  await page.waitForTimeout(500 * slow);
  await page.keyboard.press("e");
  await page.waitForTimeout(600);
  await page.screenshot({ path: out + "/e.png", timeout: 90000 });
  await page.keyboard.press("Escape");
  await until("pause", (t) => t.halted, 5);
  await page.keyboard.press("Escape");
  await until("go on", (t) => !t.halted, 5);
  await hold(["w"], 1200, 1, 0);
  console.log(bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
