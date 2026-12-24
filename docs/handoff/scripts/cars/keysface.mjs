// node keysface.mjs <web folder> <picture folder> <seed>: real keys and mouse in Texas, people in cars:
// point at each of a family, talk to driver and passengers, ask them out, handcuffs for a driver, the taser on someone who stepped out
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, out, seed] = process.argv.slice(2);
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
    await r.fulfill({ response: res, body: (await res.text()).replace('"args":[]', `"args":["--","--trace","--mode=normal","--seed=${seed}"]`) });
  });
  let last = null;
  page.on("console", (m) => {
    const s = m.text();
    if (s.startsWith("TRACE ")) last = JSON.parse(s.slice(6));
    else if (/ERROR|rror/.test(s)) { bad++; console.log("  console:", s.slice(0, 250)); }
  });
  page.on("pageerror", (e) => console.log("  page error:", e.message.slice(0, 150)));
  const wait = (ms) => page.waitForTimeout(ms);
  const until = async (name, ok, sec = 25) => {
    for (let i = 0; i < sec * 10 && !(last && ok(last)); i++) await wait(100);
    const good = !!last && !!ok(last);
    if (!good) bad++;
    console.log(good ? "OK  " : "FAIL", name, good ? "" : JSON.stringify({ u: last?.u, w: last?.w, can: last?.can, name: last?.name, cuffing: last?.cuffing, talk: last?.talk, said: last?.said, near: last?.near?.slice(0, 5), cars: last?.cars }));
    return good;
  };
  const shot = (n) => page.screenshot({ path: `${out}/${n}.png`, timeout: 60000 }).catch(() => console.log("      no picture", n));
  const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
  let mx = 800, my = 450;
  const look = async (x, y, z) => {
    for (let i = 0; i < 20; i++) {
      const dx = x - last.x, dz = z - last.z, dy = y - last.eye;
      const a = wrap(Math.atan2(-dx, -dz) - last.yaw), p = Math.atan2(dy, Math.hypot(dx, dz)) - last.pitch;
      if (Math.abs(a) < 0.03 && Math.abs(p) < 0.04) return true;
      mx += Math.max(-300, Math.min(300, -a / 0.0021 * 0.8)); my += Math.max(-200, Math.min(200, -p / 0.0021 * 0.8));
      await page.mouse.move(mx, my, { steps: 3 });
      await wait(230);
    }
    return false;
  };
  const go = async (u, v, near = 0.35) => {
    for (let i = 0; i < 30; i++) {
      const du = u - last.u, dv = v - last.w, d = Math.hypot(du, dv);
      if (d < near) break;
      await look(last.x + du * 9, last.eye, last.z - dv * 9);
      await page.keyboard.down("w"); await wait(Math.min(700, Math.max(90, d * 330))); await page.keyboard.up("w"); await wait(200);
    }
    console.log("      now at", last.u, last.w);
  };
  const find = (id, part = 0) => last.near.find((n) => n[0] === id && n[1] === part);
  const face = async (id, part) => { const q = find(id, part); return q ? look(q[5], q[6], q[7]) : false; };
  await page.goto(`http://localhost:${port}/`);
  await until("map", (t) => t.mode === "map" && t.fps > 20, 60);
  await wait(1500);
  await page.mouse.click(697, 808);
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming);
  await wait(9000);
  await page.keyboard.press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming && t.fps > 10);
  await page.mouse.click(800, 450);
  await wait(400);
  await go(-9.6, -8.6, 0.7);
  await go(-9.6, -15.0, 0.6);
  // somebody at a window whose group is like this, and you beside the door
  const window_ = async (ok, side = 0.0) => {
    await go(-3.3 + side, -14.9, 0.35); // beside the window of the first lane, where the next one stops
    for (let k = 0; k < 1000; k++) {
      const w = last.cars.windows.filter((q) => q[1] > -17)[0];
      if (w) {
        const x = last.x + (w[0] - last.u), z = last.z - (w[1] - last.w);
        const q = last.near.filter((n) => n[1] === 0 && (n[4] === "line" || n[4] === "check") && Math.hypot(n[5] - x, n[7] - z) < 1.8 && ok(n))[0];
        const any = last.near.filter((n) => n[1] === 0 && Math.hypot(n[5] - x, n[7] - z) < 1.8)[0];
        if (any && any[0] !== told) { told = any[0]; console.log('      at the window', JSON.stringify(any)); }
        if (q && !seen[q[0]]) {
          seen[q[0]] = 1;
          if (Math.hypot(last.u - w[0] - side, last.w - w[1]) > 0.8) await go(w[0] + side, w[1], 0.3);
          if (find(q[0]) && ["line", "check"].includes(find(q[0])[4])) return q[0];
          console.log("      gone before I was there");
          await go(-3.3 + side, -14.9, 0.35);
        }
      }
      await wait(150);
    }
    return null;
  };
  const seen = {};
  let told = null;
  // 1. a family: each of them
  let id = await window_((n) => n[3] >= 2, -0.3);
  console.log(id === null ? (bad++, "FAIL no family by car") : `OK   a family at a window (${find(id)[3]})`);
  if (id !== null) {
    await face(id, 0);
    await until("the driver lights up", (t) => /Talk to/.test(t.can), 5);
    console.log("     ", last.name, "/", last.can);
    await shot("family_point");
    await page.keyboard.press("e");
    await until("you talk to the driver", (t) => t.talk && t.who === 0, 5);
    await wait(2500);
    console.log("      heard:", last.said);
    for (let part = 1; part < find(id)[3]; part++) {
      await face(id, part);
      await until(`you can turn to number ${part}`, (t) => /Talk to/.test(t.can), 5);
      await page.keyboard.press("e");
      await until(`and talk to them`, (t) => t.talk && t.who === part, 5);
      if (find(id, part)[2] !== "child") { await page.keyboard.press("6"); await wait(400); }
      await page.keyboard.press("1");
      await wait(3000);
      console.log("      heard:", last.said);
      await shot(`family_${part}`);
    }
    await face(id, 0);
    await page.keyboard.press("e");
    await until("back to the driver", (t) => t.talk && t.who === 0, 5);
    await page.keyboard.press("8");
    await wait(4200);
    await shot("family_out");
    const c = last.cars.windows.length;
    await page.keyboard.press("e");
    await until("the talk is over", (t) => !t.talk, 5);
    await wait(6000);
    await shot("family_in_again");
    console.log("      windows", c, last.cars.windows.length, find(id));
  }
  // 2. handcuffs for a driver who is alone
  id = await window_((n) => n[3] === 1, -0.3);
  if (id === null) { bad++; console.log("FAIL nobody alone in a car"); }
  else {
    await page.keyboard.press("2");
    await until("handcuffs in your hand", (t) => t.tool === "cuffs", 4);
    await wait(700);
    await face(id, 0);
    await shot("cuffs_point");
    await page.mouse.down(); await page.mouse.up();
    await until("out of the car", (t) => t.cuffing === "out" || t.cuffing === "turn", 4);
    await wait(700); await shot("cuffs_out");
    await until("they turn around", (t) => t.cuffing === "turn", 4);
    await wait(300); await face(id, 0);
    await wait(2000); await shot("cuffs_one");
    await until("in custody", (t) => t.near.some((n) => n[4] === "custody"), 8);
    await shot("cuffs_on");
    await page.keyboard.press("e");
    await until("you can hand them to an agent", (t) => t.talk, 4);
    await page.keyboard.press("2");
    await until("done", (t) => !t.talk, 4);
  }
  // 3. the taser, on someone who has stepped out
  id = await window_((n) => n[3] === 1 && n[2] !== "elder", -0.3);
  if (id === null) { bad++; console.log("FAIL nobody else alone in a car"); }
  else {
    await page.keyboard.press("4");
    await until("the taser in your hand", (t) => t.tool === "taser", 4);
    await wait(700);
    await face(id, 0);
    await page.keyboard.press("e");
    await until("you talk to them", (t) => t.talk, 5);
    await page.keyboard.press("8");
    await wait(3600);
    await face(id, 0);
    await shot("taser_out");
    const was = last.public;
    await page.keyboard.press("e");
    await wait(150);
    await face(id, 0);
    let hit = false;
    await page.mouse.down(); await page.mouse.up();
    for (let i = 0; i < 25 && !hit; i++) { await wait(100); hit = last.near.some((n) => n[9] > 0); }
    console.log(hit ? "OK   they are down" : (bad++, "FAIL not hit: " + last.said + " / " + last.can), "trust", was, "to", last.public);
    await wait(900); await shot("taser_down");
    if (hit) {
      await until("they get up again", (t) => !find(id) || find(id)[9] === 0, 25);
      await wait(5000); await shot("taser_after");
    }
  }
  console.log("fps", last.fps, bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
