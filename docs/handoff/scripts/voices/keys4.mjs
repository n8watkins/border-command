// node keys4.mjs <web folder> <picture folder> <port> <seed>: with real keys and mouse, talk to three people in a family, tase someone in line, detain someone
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { openWindowsChrome } from "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const [web, out, port, seed] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const server = spawn("python3", ["/home/natkins/projects/apps/border-command/tools-src/web_serve.py", port, web], { stdio: "ignore" });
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
    const good = !!last && ok(last);
    if (!good) bad++;
    console.log(good ? "OK  " : "FAIL", name, good ? "" : JSON.stringify({ ...last, story: last?.story, near: last?.near?.slice(0, 6) }));
    return good;
  };
  const shot = (n) => page.screenshot({ path: `${out}/${n}.png`, timeout: 60000 }).catch((e) => console.log("      no picture", n, e.message.slice(0, 60)));
  const turnTo = (a) => Math.atan2(Math.sin(a), Math.cos(a));
  let mx = 800, my = 450;
  await page.goto(`http://localhost:${port}/`);
  await until("map", (t) => t.mode === "map" && t.fps > 20, 60);
  await page.mouse.click(697, 808);
  await until("Texas from above", (t) => t.mode === "area" && !t.zooming);
  await page.keyboard.press("Tab");
  await until("on the ground", (t) => t.mode === "ground" && !t.zooming && t.fps > 10);
  // the mouse turns the head until the point is in the middle
  const look = async (x, y, z) => {
    for (let i = 0; i < 20; i++) {
      const dx = x - last.x, dz = z - last.z, dy = y - last.eye;
      const a = turnTo(Math.atan2(-dx, -dz) - last.yaw), p = Math.atan2(dy, Math.hypot(dx, dz)) - last.pitch;
      if (Math.abs(a) < 0.03 && Math.abs(p) < 0.04) return true;
      const px = Math.max(-300, Math.min(300, -a / 0.0021 * 0.8)), py = Math.max(-200, Math.min(200, -p / 0.0021 * 0.8));
      mx += px; my += py;
      await page.mouse.move(mx, my, { steps: 3 });
      await wait(230);
    }
    return false;
  };
  const find = (f) => last.near.filter(f).sort((a, b) => Math.hypot(a[5] - last.x, a[7] - last.z) - Math.hypot(b[5] - last.x, b[7] - last.z))[0];
  const at = async (id, part, far = 1.9) => {
    for (let i = 0; i < 12; i++) {
      const q = find((n) => n[0] === id && n[1] === part);
      if (!q) return false;
      await look(q[5], q[6], q[7]);
      const d = Math.hypot(q[5] - last.x, q[7] - last.z);
      if (d <= far) return true;
      await page.keyboard.down("w");
      await wait(Math.min(1500, Math.max(120, (d - far) * 500)));
      await page.keyboard.up("w");
      await wait(350);
    }
    return false;
  };
  const line = (n) => n[8] < 0.1 && ( n[4] === "line" || n[4] === "coming" || n[4] === "check");
  // walk to where the line is, through the open gate
  const say = async (key, name, ok) => { await page.keyboard.press(key); await until(name, ok, 8); console.log("      heard:", last.said); };
  const go = async (u, v) => {
    for (let i = 0; i < 30; i++) {
      const du = u - last.u, dv = v - last.w, d = Math.hypot(du, dv);
      if (d < 0.5) break;
      await look(last.x + du * 9, last.eye, last.z - dv * 9);
      await page.keyboard.down("w"); await wait(Math.min(700, d * 300)); await page.keyboard.up("w"); await wait(200);
    }
    console.log("      now at", last.u, last.w);
  };
  await go(-4.4, 1.0); await go(-1.6, 0.9);
  await look(last.x + 9, last.eye, last.z);
  await shot("line");
  console.log("      near:", JSON.stringify(last.near.map((n) => n.slice(0, 5))));
  let fam = null;
  for (let i = 0; i < 700 && !fam; i++) {
    const near = find((n) => n[3] === 3 && line(n) && n[1] === 0);
    if (near) { fam = near[0]; break; }
    await wait(300);
  }
  console.log(fam ? "OK   a family of three comes" : (bad++, "FAIL no family of three"));
  if (fam) {
    for (const [part, who] of [[0, "mother"], [2, "father"], [1, "child"]]) {
      await at(fam, part, part === 0 ? 1.9 : 3.0);
      if (part === 0) {
        await until("the mother lights up: " + last.name + " / " + last.can, (t) => /Talk to/.test(t.can), 5);
        await page.keyboard.press("e");
      } else await page.keyboard.press("e");
      await until(`talking to the ${who}`, (t) => t.talk && t.who === part, 6);
      await wait(1800);
      if (part !== 1) await say("6", "questions for the " + who, (t) => t.talk);
      await page.keyboard.press("1");
      await wait(3200);
      console.log("      heard:", last.said);
      await shot("talk_" + who);
    }
    await page.keyboard.press("Escape"); await wait(400);
    if (last.halted) { await page.keyboard.press("Escape"); await wait(400); }
    if (last.talk) { await page.keyboard.press("e"); await wait(500); }
    await until("the talk is over", (t) => !t.talk && !t.halted, 5);
  }
  // tase someone in line
  await go(-1.8, 0.9); await look(last.x + 9, last.eye, last.z);
  const lone = () => find((n) => n[3] === 1 && n[2] !== "elder" && (n[4] === "line" || n[4] === "check") && n[8] === 0 && n[9] === 0);
  for (let i = 0; i < 200 && !lone(); i++) await wait(300);
  const inline = () => { const n = lone(); return n && n[4] === "line" ? n : find((n) => n[3] === 1 && n[2] !== "elder" && n[4] === "line" && n[8] === 0 && n[9] === 0); };
  let q = lone();
  if (!q) { bad++; console.log("FAIL nobody alone in line"); }
  else {
    const was = last.public;
    await page.keyboard.press("4");
    await until("the taser in your hand", (t) => t.tool === "taser", 4);
    let hit = false;
    for (let k = 0; k < 60 && !hit; k++) {
      q = inline() || lone();
      if (!q || !(await at(q[0], 0, 3.2)) || !/man/i.test(last.name) || /Child|Boy|Girl/.test(last.name)) { await wait(400); continue; }
      console.log("      aiming at:", last.name);
      await page.mouse.down(); await page.mouse.up();
      for (let i = 0; i < 25 && !hit; i++) { await wait(100); hit = last.near.some((n) => n[9] > 0); }
      if (!hit) { console.log("      missed:", last.can, last.name, last.said); await wait(12500); }
    }
    console.log(hit ? "OK   they are down" : (bad++, "FAIL never hit"), "trust", was, "to", last.public);
    await wait(900); await shot("tased"); await wait(4000); await shot("tased_after");
    console.log("      heard:", last.said, "/ flags", last.flags);
  }
  // detain someone else, and walk with them
  await go(-1.8, 0.9); await look(last.x + 9, last.eye, last.z);
  q = inline();
  for (let i = 0; i < 200 && !q; i++) { await wait(300); q = inline(); }
  if (q) {
    await page.keyboard.press("2");
    await until("handcuffs in your hand", (t) => t.tool === "cuffs", 4);
    for (let i = 0; i < 40; i++) {  // whoever it is may walk on before you are there
      if (q && await at(q[0], 0, 1.5) && last.name && !/Agent/.test(last.name)) break;
      await wait(500); q = inline();
    }
    console.log("      handcuffs for:", last.name);
    await page.mouse.down(); await page.mouse.up();
    await until("turn around", (t) => t.cuffing === "turn", 4);
    await wait(2300); await shot("cuff_one"); await wait(1300); await shot("cuff_two");
    await until("in custody", (t) => t.near.some((n) => n[4] === "custody"), 8);
    await until("your hands are free again", (t) => t.tool === "hands", 4);
    const c = last.near.find((n) => n[4] === "custody");
    if (c) { await at(c[0], c[1], 1.1); await shot("walk"); }
  }
  console.log("fps", last.fps, bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
