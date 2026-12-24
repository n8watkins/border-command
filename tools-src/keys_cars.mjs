// People in cars and the patrol car, with real keys and a mouse, in the browser version:
// node tools-src/keys_cars.mjs <part> [web folder] [picture folder] [seed]
// Parts: family (point at each of a family in a car, talk to each, ask them out), cuffs (a driver who is alone), taser (on someone who
// stepped out), drive (the patrol car). Each starts the game anew, so they can run side by side. Ends with KEYS OK, or BAD and exit 1.
// The processor draws, in a small window: slow, and it says nothing about speed. All waiting goes by the game's own clock.
// CHROME_PATH says where Chrome is, when it is not in a usual place.
import { spawn } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright-core";
const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const [part, web = join(root, "build/web"), out = join(root, "shots/keys"), seed = "3"] = process.argv.slice(2);
const [width, height] = [480, 270];
const at = (x, y) => [(x * width) / 1600, (y * height) / 900];
mkdirSync(out, { recursive: true });
const port = 9000 + (process.pid % 800);
const server = spawn("python3", [join(root, "tools-src/web_serve.py"), String(port), web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const chrome = [process.env.CHROME_PATH, "/usr/bin/google-chrome", "/usr/bin/chromium"].find((p) => p && existsSync(p));
const win = await chromium.launch({ executablePath: chrome, args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--mute-audio", "--no-sandbox"] });
let bad = 0;
try {
  const page = await (await win.newContext({ viewport: { width, height } })).newPage();
  await page.addInitScript((k) => localStorage.setItem(k, '{"picture":"low","mouse":2.0,"sway":0.0}'), "border-command"); // less to draw
  await page.route(/\/$/, async (r) => {
    const res = await r.fetch();
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', `"args":["--","--trace","--mode=normal","--seed=${seed}"]`) });
  });
  let last = null, seenFrames = 0;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("TRACE ")) { last = JSON.parse(s.slice(6)); seenFrames++; }
    else if (/ERROR|rror/.test(s)) { bad++; console.log("  console:", s.slice(0, 250)); }
  });
  page.on("pageerror", (e) => console.log("  page error:", e.message.slice(0, 150)));
  const nap = (ms) => page.waitForTimeout(ms);
  const frames = async (n) => { const to = seenFrames + n; for (let i = 0; i < 1200 && seenFrames < to; i++) await nap(25); };
  // seconds of the game, not of the clock on the wall
  const wait = async (sec) => { const to = last.clock + sec; for (let i = 0; i < 6000 && last.clock < to; i++) await nap(50); };
  const begun = Date.now();
  const say = (ok, name, more = "") => {
    if (!ok) bad++;
    console.log(ok ? "OK  " : "FAIL", name, more, `[${Math.round((Date.now() - begun) / 1000)} s, game ${last?.clock}]`);
    return ok;
  };
  const until = async (name, ok, sec = 20, quiet = false) => {
    const t0 = Date.now(), c = last ? last.clock : 0;
    while (!(last && ok(last)) && (last ? last.clock - c < sec : true) && Date.now() - t0 < Math.max(90, sec * 15) * 1000) await nap(50);
    const good = !!last && !!ok(last);
    if (good && quiet) return good;
    return say(good, name, good ? "" : JSON.stringify({ mode: last?.mode, u: last?.u, w: last?.w, can: last?.can, cuffing: last?.cuffing, talk: last?.talk, said: last?.said, near: last?.near?.slice(0, 4), cars: last?.cars }));
  };
  const shot = (n) => page.screenshot({ path: `${out}/${part}_${n}.png`, timeout: 90000 }).catch(() => console.log("      no picture", n));
  const press = async (k) => { await page.keyboard.down(k); await frames(2); await page.keyboard.up(k); await frames(1); };
  const click = async (x, y) => { await page.mouse.move(x, y); await frames(2); await page.mouse.down(); await frames(2); await page.mouse.up(); await frames(1); };
  const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
  const TURN = (0.0042 * 1600) / width; // how far one pixel turns you: main.gd, at twice the usual mouse speed, in a picture of 1600
  let mx = width / 2, my = height / 2;
  const inside = (x, y) => x > 4 && x < width - 4 && y > 4 && y < height - 4;
  const turn = async (px, py) => {
    if (!inside(mx + px, my + py)) { // at the edge of the table: lift the mouse while the game is paused
      await press("Escape");
      await until("pause", (t) => t.halted, 5, true);
      mx = px > 0 ? 8 : width - 8;
      my = py > 0 ? 40 : height - 40;
      await page.mouse.move(mx, my);
      await frames(2);
      await press("Escape");
      await until("go on", (t) => !t.halted, 5, true);
    }
    mx = Math.max(5, Math.min(width - 5, mx + px));
    my = Math.max(5, Math.min(height - 5, my + py));
    await page.mouse.move(mx, my);
    await frames(2);
  };
  const look = async (x, y, z) => {
    for (let i = 0; i < 12; i++) {
      const dx = x - last.x, dz = z - last.z, dy = y - last.eye;
      const a = wrap(Math.atan2(-dx, -dz) - last.yaw), p = Math.atan2(dy, Math.hypot(dx, dz)) - last.pitch;
      if (Math.abs(a) < 0.03 && Math.abs(p) < 0.04) return true;
      await turn(-a / TURN, -p / TURN);
    }
    console.log("      could not look there", x, y, z, "yaw", last.yaw, "pitch", last.pitch);
    return false;
  };
  const go = async (u, v, near = 0.45) => {
    for (let i = 0; i < 25; i++) {
      const du = u - last.u, dv = v - last.w, d = Math.hypot(du, dv);
      if (d < near) return true;
      if (process.env.SLOWLY) console.log("      from", last.u, last.w, "to", u, v, "facing", last.yaw, "speed", last.v, "game", last.clock);
      await look(last.x + du * 9, last.eye, last.z - dv * 9);
      const [su, sw] = [last.u, last.w];
      await page.keyboard.down("w");
      for (let k = 0; k < Math.min(40, 4 + d * 4); k++) { // let go in time: at a few frames per second a step is long
        await frames(1);
        const gone = Math.hypot(last.u - su, last.w - sw);
        if (gone + last.v * 0.5 > d - near / 2) break;
      }
      await page.keyboard.up("w");
      for (let k = 0; k < 20 && last.v > 0.1; k++) await frames(1);
    }
    console.log("      did not get to", u, v, "but to", last.u, last.w);
    return false;
  };
  const find = (id, i = 0) => last.near.find((n) => n[0] === id && n[1] === i);
  const face = async (id, i = 0) => { const q = find(id, i); return q ? look(q[5], q[6], q[7]) : false; };
  await page.goto(`http://localhost:${port}/`);
  const t0 = Date.now();
  while (!(last && last.mode === "map") && Date.now() - t0 < 120000) await nap(200);
  say(last?.mode === "map", "map");
  await frames(6);
  if (part !== "drive") { // cars drive up while the map is open, which is quicker to draw
    await click(...at(1540, 46)); // 3x
    const c = last.clock;
    await until("some time goes by", (t) => t.clock > c + 45, 90);
    await click(...at(1477, 46)); // 1x
  }
  await shot("map");
  await click(...at(697, 808)); // Take command, Texas
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming);
  console.log("      frames per second", last.fps);
  await shot("above");
  if (part !== "drive") {
    await until("cars wait at the booths", (t) => t.cars.windows?.length > 0, 60);
  }
  await press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming);
  await click(width / 2, height / 2);
  await frames(3);

  /** Somebody at a window whose group is like this, with you beside the door. */
  const seen = {};
  const window_ = async (ok, side = -0.3) => {
    const c = last.clock, wall = Date.now();
    while (last.clock - c < 240 && Date.now() - wall < 500000) {
      const w = last.cars.windows.filter((q) => q[1] > -17 && q[0] < -1.5)[0];
      if (w) {
        const x = last.x + (w[0] - last.u), z = last.z - (w[1] - last.w);
        const q = last.near.filter((n) => n[1] === 0 && (n[4] === "line" || n[4] === "check") && Math.hypot(n[5] - x, n[7] - z) < 1.8 && ok(n))[0];
        if (q && !seen[q[0]]) {
          seen[q[0]] = 1;
          await go(w[0] + side, w[1], 0.5);
          if (["line", "check"].includes(find(q[0])?.[4])) return q[0];
          console.log("      gone before I was there");
        }
      }
      if (Math.hypot(last.u + 3.6, last.w + 14.9) > 0.9) await go(-3.6, -14.9, 0.6);
      else await frames(2);
    }
    return null;
  };
  if (part !== "drive") {
    await go(-9.6, -8.6, 0.8);
    await go(-9.6, -15.0, 0.8);
  }
  if (part === "family") {
    const id = await window_((n) => n[3] >= 2);
    if (say(id !== null, "a family at a window", id !== null ? `of ${find(id)[3]}: ${last.near.filter((n) => n[0] === id).map((n) => n[2])}` : "")) {
      await face(id);
      await until("the driver can be talked to", (t) => /Talk to/.test(t.can), 5);
      await shot("point");
      await press("e");
      await until("you talk to the driver", (t) => t.talk && t.who === 0, 5);
      await wait(2.5);
      for (let i = 1; i < find(id)[3]; i++) {
        await face(id, i);
        await until(`you can turn to number ${i}, ${find(id, i)[2]}`, (t) => /Talk to/.test(t.can), 5);
        await press("e");
        await until("and talk to them", (t) => t.talk && t.who === i, 5);
        await wait(2);
        await shot(`person_${i}`);
      }
      await face(id, 0);
      await press("e");
      await until("back to the driver", (t) => t.talk && t.who === 0, 5);
      const was = last.near.filter((n) => n[0] === id).map((n) => [n[5], n[7]]);
      await press("8");
      await wait(6);
      const now = last.near.filter((n) => n[0] === id);
      say(now.length === was.length && now.every((n, i) => Math.hypot(n[5] - was[i][0], n[7] - was[i][1]) > 0.3), "everybody stepped out");
      const far = now.map((n) => Math.hypot(n[5] - last.x, n[7] - last.z));
      say(Math.min(...far) > 0.6, "and stands clear of you", far.map((d) => d.toFixed(2)).join(", ") + " m");
      await shot("out");
      await press("e");
      await until("the talk is over", (t) => !t.talk, 5);
      await wait(8);
      await shot("in_again");
      const back = last.near.filter((n) => n[0] === id);
      say(back.length === 0 || last.cars.windows.length > 0, "and they are back in the car, or gone");
    }
  }
  if (part === "cuffs") {
    const id = await window_((n) => n[3] === 1);
    if (say(id !== null, "somebody alone in a car")) {
      await press("2");
      await until("handcuffs in your hand", (t) => t.tool === "cuffs", 5);
      await wait(0.8);
      await face(id);
      await shot("point");
      await page.mouse.down();
      await frames(2);
      await page.mouse.up();
      await until("they have to get out first", (t) => t.cuffing === "out" || t.cuffing === "turn", 5);
      await until("they turn around", (t) => t.cuffing === "turn", 8);
      await shot("turn");
      await face(id);
      await until("in custody", (t) => t.near.some((n) => n[0] === id && n[4] === "custody"), 10);
      await shot("on");
      await face(id);
      await press("e");
      await until("you can hand them to an agent", (t) => t.talk, 5);
      await press("2");
      await until("done", (t) => !t.talk, 5);
    }
  }
  if (part === "taser") {
    const id = await window_((n) => n[3] === 1 && n[2] !== "elder");
    if (say(id !== null, "somebody alone in a car")) {
      await press("4");
      await until("the taser in your hand", (t) => t.tool === "taser", 5);
      await wait(0.8);
      await face(id);
      await until("through the window it is not allowed", (t) => !/aser/.test(t.can), 3);
      await press("e");
      await until("you talk to them", (t) => t.talk, 5);
      await press("8");
      await wait(5);
      await face(id);
      await shot("out");
      const was = last.public;
      let down = false;
      for (let k = 0; k < 6 && !down && find(id); k++) { // the agent of this lane often stands in between, and one shot in twelve misses
        await page.keyboard.down("e"); // the talk is over: only from here on "name" is who you really point at
        await frames(1);
        await page.keyboard.up("e");
        for (let n = 0; n < 24 && find(id); n++) {
          if (last.name && !/^Agent/.test(last.name) && !last.talk && !/Loading/.test(last.said)) break;
          const key = n % 6 < 3 ? "a" : "d";
          await page.keyboard.down(key);
          await frames(1);
          await page.keyboard.up(key);
          await face(id);
        }
        console.log("      in your sights:", last.name, "| state:", find(id)?.[4]);
        if (last.name && !/^Agent/.test(last.name)) {
          await page.mouse.down();
          await frames(1);
          await page.mouse.up();
          const c = last.clock; // the wires need a moment
          while (last.clock < c + 3 && !(find(id)?.[9] > 0)) await frames(1);
          down = find(id)?.[9] > 0;
          console.log("      seconds on the ground:", find(id)?.[9], "trust", was, "to", last.public, "|", last.said);
        }
        if (!down && find(id)) { // ask them out once more
          await face(id);
          await press("e");
          await until("talk again", (t) => t.talk, 4, true);
          await press("8");
          await wait(4);
        }
      }
      say(down, "they are down");
      await wait(1);
      await shot("down");
      say(last.public < was, "and it costs you trust", `${was} to ${last.public}`);
      await until("they get up again", (t) => !find(id) || find(id)[9] <= 0, 30);
    }
  }
  if (part === "drive") {
    await go(-11.5, 10, 0.9);
    await go(...last.cars.door, 0.9);
    const c = last.cars.at;
    await look(last.x + (c[0] - last.u) * 5, last.eye, last.z - (c[1] - last.w) * 5);
    await until("you can drive", (t) => t.can === "Drive", 5);
    await press("e");
    await until("at the wheel", (t) => t.cars.on, 5);
    await page.keyboard.down("w");
    await until("W drives", (t) => t.cars.speed > 6, 15);
    await shot("seat");
    await press("v");
    await wait(1);
    await shot("behind");
    await page.keyboard.up("w");
    await page.keyboard.down("Space");
    await until("Space brakes", (t) => t.cars.speed === 0, 10);
    await page.keyboard.up("Space");
    await press("e");
    await until("E gets out", (t) => !t.cars.on, 8);
    await shot("out");
  }
  console.log(bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
