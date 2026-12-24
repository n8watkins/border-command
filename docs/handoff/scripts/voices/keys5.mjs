// node keys4.mjs <web folder> <picture folder> <port> <seed>: with real keys and mouse, talk to three people in a family, tase someone in line, detain someone
import { spawn } from "node:child_process";
import { mkdirSync } from "node:fs";
import { createRequire } from "node:module";
const require_ = createRequire(import.meta.url);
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
  // ---- one lie and one honest mistake, followed to the end
  const ASK = { family: ["you", "name", "birthday", "with", "okay"], child: ["you", "birthday", "with", "going", "okay"], alone: ["you", "trip", "why", "okay"] };
  const WHO = { birthday: ["par", "birthday"], uncle: ["par", "with"], coached: ["kid", "with"], school: ["kid", "okay"], trip: ["par", "with"], notdad: ["kid", "with"], afraid: ["par", "okay"], address: ["self", "why"], hands: ["self", "why"], boss: ["self", "why"], years: ["self", "trip"], date: ["self", "trip"], name: ["self", "you"], money: ["self", "why"], pills: ["self", "okay"], ticket: ["self", "why"], learned: ["self", "why"] };
  const heard = [];
  let old = "";
  const listen = setInterval(() => { if (last && last.said !== old) { old = last.said; heard.push(old); } for (const q of last?.reports || []) if (!reports.includes(q)) reports.push(q); }, 60);
  const reports = [];
  const tap = async (k, ms) => { const n = heard.length; await page.keyboard.press(k); await wait(ms); return heard.slice(n); };
  await until("the first voice has come", (t) => t.voices[0].length > 0, 40);
  console.log("      voices so far:", JSON.stringify(last.voices));
  await go(-4.4, 1.0); await go(-1.6, 0.9);
  const seen = {}, done = {};
  const wantLie = async () => {
    for (let k = 0; k < 160 && !(done.lie && done.honest); k++) {
      const n = find((q) => q[1] === 0 && q[8] < 0.1 && (q[4] === "line" || q[4] === "check") && !seen[q[0]] && q[2] !== "reporter");
      if (!n) { await wait(1200); if (k % 12 === 11) await go(-1.7, 0.9); continue; }
      const id = n[0];
      seen[id] = true;
      const near = await at(id, 0, 2.1);
      if (!near) { console.log('      lost', n.slice(0, 5)); delete seen[id]; continue; }
      await page.keyboard.press("e");
      await wait(500);
      if (!last.talk) { console.log('      no talk with', n.slice(0, 5), last.name, last.can); delete seen[id]; await go(-1.7, 0.9); continue; }
      await page.keyboard.press('6'); await wait(500);
      const odd = last.odd.find((o) => o[0] === id);
      console.log('      talking to', last.name, JSON.stringify(odd || 'nothing odd'));
      const side = odd ? (odd[2] ? "lie" : "honest") : "";
      const now = last.near.find((q) => q[0] === id);
      if (!odd || done[side] || !now || !/line|check/.test(now[4])) { await page.keyboard.press("9"); await wait(200); await page.keyboard.press("e"); await wait(400); continue; }
      const [who, q] = WHO[odd[1]], kid = who === "kid";
      console.log(`\n--- ${side}: "${odd[1]}", nerves ${JSON.stringify(odd[3])}`);
      await wait(4200);
      let menu = ASK[n[3] > 1 ? "family" : "alone"];
      if (kid) {
        await at(id, 1, 2.6);
        await page.keyboard.press("e"); await wait(900);
        menu = ASK.child;
      }
      else if (last.who !== 0) { await at(id, 0, 2.1); await page.keyboard.press('e'); await wait(900); if (!last.odd.length) await wait(500); await page.keyboard.press('6'); }
      await wait(300);
      const key = String(menu.indexOf(q) + 1);
      const talk = async (name, k, ms) => console.log(`      ${name}:`, JSON.stringify(await tap(k, ms)), "nerves", JSON.stringify(last.odd.find((o) => o[0] === id)?.[3]));
      await talk("ask", key, 8000);
      await shot(`${side}_first`);
      await talk("press", kid ? "6" : "7", 7000);
      for (let i = 0; i < 3; i++) await talk("a kind word", "6", 5000);
      await talk("ask again", key, 9000);
      await shot(`${side}_again`);
      if (kid) { await at(id, 0, 2.2); await page.keyboard.press("e"); await wait(700); } else { await page.keyboard.press("9"); await wait(400); }
      await talk("verdict", side === "lie" ? "2" : "1", 2500);
      if (last.talk) console.log('      still talking: they were decided about already'); else done[side] = odd[1];
      if (last.talk) { await page.keyboard.press('e'); await wait(400); }
    }
  };
  await wantLie();
  console.log("      at the end:", last.hour, JSON.stringify(last.near.map((n) => n.slice(0, 5))));
  console.log("\nfollowed:", JSON.stringify(done));
  for (const s of ["lie", "honest"]) if (!done[s]) { bad++; console.log("FAIL never met", s); }

  // how it turned out: wait for it from above
  const text = require_("fs").readFileSync("/home/natkins/worktrees/border-command-talk/walk/truth.gd", "utf8");
  const was = (k, lie) => JSON.parse("[" + text.slice(text.indexOf(`"${k}": {"for"`)).match(/"was": \[(.*?)\]\}/s)[1] + "]")[lie ? 1 : 0];
  const want = { lie: was(done.lie || "date", true), honest: was(done.honest || "date", false) };
  await page.keyboard.press("m"); await wait(3500);
  await page.mouse.click(1555, 45); await wait(300);
  for (let i = 0; i < 1500; i++) { if (Object.keys(done).every((k) => reports.some((t) => t.includes(want[k])))) break; await wait(100); }
  for (const k in done) {
    const t = reports.find((t) => t.includes(want[k]));
    if (!t) bad++;
    console.log(t ? "OK  " : "FAIL", `how the ${k} turned out:`, t || "not heard");
  }
  await wait(300);
  await shot("outcome");
  console.log("voices:", JSON.stringify(last.voices));
  if (last.voices[1]) { bad++; console.log("FAIL sentences without a recording"); }
  clearInterval(listen);
  console.log("fps", last.fps, bad ? `BAD ${bad}` : "KEYS OK");
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
