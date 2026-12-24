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
