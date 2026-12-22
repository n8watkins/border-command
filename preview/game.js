/* Screens, controls, cameras and radio calls. The rules live in sim.js, the scenery in world.js. */
{
  const $ = id => document.getElementById(id), body = document.body, M = Sim.money, C = Sim.COST;
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const SHORT = ['California', 'El Paso', 'Miami'], PIN = [[17.4, 71], [35.8, 78], [80.5, 91]];
  let S = Sim.create('tight'), region = 0, speed = 0, playing = false, walking = false, sheetOpen = false, resume = 1, acc = 0, hudT = 0, clock = 0;
  let calls = [], call = null, callAge = 0, log = [], fired = {}, use = null, places = [], onTower = null;

  // ---------- 3D set-up ----------
  let renderer;
  try { renderer = new THREE.WebGLRenderer({ canvas: $('view'), antialias: true, powerPreference: 'high-performance' }); }
  catch (e) { $('go').textContent = 'This browser cannot show 3D'; throw e; }
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.75));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(45, 1, .5, 700);
  scene.fog = new THREE.Fog(0xa9dcef, 200, 520); scene.background = new THREE.Color(0xa9dcef);
  const hemi = new THREE.HemisphereLight(0xffffff, 0xc9a477, .56), sun = new THREE.DirectionalLight(0xfff0d2, .58);
  sun.castShadow = true; sun.shadow.mapSize.setScalar(Math.min(innerWidth, innerHeight) < 600 ? 1024 : 2048); sun.shadow.bias = -.0006; sun.shadow.normalBias = .25;
  scene.add(hemi, sun, sun.target);
  const hero = World.person(0, true); hero.scale.setScalar(1.15); hero.visible = false; scene.add(hero);
  const eye = { x: 4, z: 21, dist: 100, yaw: .5, pitch: .82 }, me = { x: 6, z: 20, yaw: 0, look: .5, tilt: .24 };
  const stick = { x: 0, y: 0 }, keys = {};
  function size() { renderer.setSize(innerWidth, innerHeight, false); cam.aspect = innerWidth / innerHeight; cam.fov = cam.aspect < .8 ? 58 : 45; cam.updateProjectionMatrix(); }
  addEventListener('resize', size); size();

  // ---------- small helpers ----------
  let toastT; const toast = t => { $('toast').textContent = t; $('toast').hidden = false; clearTimeout(toastT); toastT = setTimeout(() => $('toast').hidden = true, 2600); };
  const set = (el, t) => { if (el.textContent !== String(t)) el.textContent = t; };
  const mmss = n => `${Math.floor(n / 60)}:${String(n % 60).padStart(2, '0')}`;
  function setSpeed(n) { speed = n; document.querySelectorAll('[data-speed]').forEach(b => b.setAttribute('aria-pressed', +b.dataset.speed === n)); }
  function sheet(html, buttons, wide) {
    if (!sheetOpen) resume = speed || resume || 1;
    sheetOpen = true; $('sheetBox').className = wide ? 'wide' : ''; $('sheetBox').innerHTML = html + '<div class="btns"></div>';
    buttons.forEach(([t, f], k) => { const b = document.createElement('button'); b.textContent = t; if (!k) b.className = 'main'; b.onclick = f; $('sheetBox').lastChild.append(b); });
    $('sheet').hidden = false; $('sheetBox').scrollTop = 0; $('sheetBox').querySelector('.main').focus({ preventScroll: true });
  }
  const closeSheet = () => { sheetOpen = false; $('sheet').hidden = true; $('view').focus({ preventScroll: true }); };

  // ---------- actions ----------
  const DONE = { tower: 'Watchtower built', lane: 'Second lane open', generator: 'Backup generator running', conveyor: 'Conveyor installed', deep: 'Deep scanner online', fast: 'Fast scanner online', repair: 'Storm damage repaired', boost: 'Crew cleared up to five jobs', loan: 'State squad on site for this turn', power: 'Lights back on at Tower 07' };
  function act(a, i = region, pad = 0) {
    const why = Sim.blocked(S, a, i, pad);
    if (why) { toast(why); return false; }
    Sim.act(S, a, i, pad);
    toast(a === 'reserve' ? `Reserve squad heading to ${SHORT[i]}, 30 seconds` : DONE[a]);
    if (a === 'power') { drop('dalton'); say({ id: 'thanks', who: 'Dalton', r: 1, text: 'There she goes. First truck is rolling. Thanks, Director.' }); }
    if (a === 'tower') drop('vega');
    hud(); return true;
  }
  function go(i, keep) { if (walking) walk(false); region = i; places.forEach((p, k) => p.g.visible = k === i); if (!keep) { eye.x = 4; eye.z = 21; eye.dist = innerWidth < innerHeight ? 125 : 100; } $('cards').scrollLeft = 0; hud(); }

  // ---------- radio ----------
  const FACE = { Vega: ['vega.jpg', 'Mara Vega', 'Southern California'], Dalton: ['dalton.jpg', 'Jack Dalton', 'El Paso'], Reyes: ['reyes.jpg', 'Sofia Reyes', 'Miami'], Hayes: ['hayes.jpg', 'Director Hayes', 'Washington'] };
  function say(c) { if (fired[c.id]) return; fired[c.id] = 1; calls.push(c); if (!call) nextCall(); }
  function nextCall() {
    call = calls.shift() || null; callAge = 0; $('radio').hidden = !call; if (!call) return;
    const f = FACE[call.who]; $('rImg').src = f[0]; set($('rWho'), f[1]); set($('rWhere'), f[2]); set($('rText'), call.text);
    $('rActs').replaceChildren(...(call.acts || []).map(([t, fn]) => { const b = document.createElement('button'); b.textContent = t; b.onclick = () => { const c = call; if (fn() !== false && call === c) end(); }; return b; }));
    log.unshift({ who: f[1], where: f[2], text: call.text });
  }
  function end() { nextCall(); }
  function drop(id) { calls = calls.filter(c => c.id !== id); if (call && call.id === id) end(); }
  $('rClose').onclick = end;

  function script() {
    const t = S.t;
    if (!S.turn) {
      if (t >= 5) say({ id: 'vega', who: 'Vega', r: 0, hold: 1, text: 'Director, see the curve in the road? Put a tower beside it and we can see the next convoy coming.', acts: [['Build it, free', () => { if (region) go(0); return act('tower', 0, 0); }]] });
      if (t >= 25 && !fired.dalton && S.power) { S.power = false; say({ id: 'dalton', who: 'Dalton', r: 1, hold: 1, text: "Power's out at Tower 07. Send my engineers over before these trucks back up.", acts: [['Send engineers', () => { if (region !== 1) go(1); return act('power', 1); }], ['Show me', () => { go(1); return false; }]] }); }
      if (t >= 65) say({ id: 'reyes', who: 'Reyes', r: 2, hold: 1, text: 'Two ferries, one open berth. The white one unloads fast. The blue one has been waiting longest. Which docks first?', acts: [['White ferry', () => ferry('A')], ['Blue ferry', () => ferry('B')]] });
      if (t >= 100) say({ id: 'hayes', who: 'Hayes', r: -1, text: `Keep every queue at ${S.mode === 'prd' ? 'twelve' : 'six'} or below. I need a quarter million in reserve at review.` });
    }
    const into = 120 - Sim.turnLeft(S);
    if (S.turn === 1 && into > 6) say({ id: 'tip', who: 'Vega', r: 0, text: 'Quiet turn. Get the reserve squad moving and open a second lane here before the next surge. Extra staff need a lane to work in.' });
    if (S.turn === 2 && into > 4) say({ id: 'gov', who: 'Vega', r: 0, hold: 1, text: 'The governor wants your reserve squad in California when this turn ends. Promise it? Keeping your word earns a state squad later.', acts: [['Promise', () => { S.pledge = 'yes'; toast('Promise made: reserve in California at the end of turn 2'); }], ['Decline', () => { S.pledge = 'no'; }]] });
    if (S.turn === 2 && into > 55) say({ id: 'warn', who: 'Hayes', r: 1, text: 'Heads up. If the election goes the other way, they will want a deep scanner in El Paso. Conveyor and scanner together cost $525K.' });
    if (S.turn === 3 && into > 4) say({ id: 'storm', who: 'Reyes', r: 2, hold: 1, text: 'The storm took out our power lines. We are working slower until it is repaired, and there are 47 jobs on the way.', acts: [['Repair, $100K', () => { if (region !== 2) go(2); return act('repair', 2); }], ['Show me', () => { go(2); return false; }]] });
    if (S.turn === 4 && into > 4) say({ id: 'last', who: 'Dalton', r: 1, text: 'Everything is landing at once, Director. Biggest queue is mine. Final review is in two minutes.' });
    // Forget requests that have already been dealt with
    if (S.voucher === false || S.turn) drop('vega'); if (S.power && fired.dalton) drop('dalton'); if (S.ferry) drop('reyes'); if (S.turn > 2) drop('gov'); if (S.turn !== 3 || S.regions[2].cond >= 80) drop('storm');
  }
  function ferry(k) { S.ferry = k; S.ferryT = S.t; go(2); eye.z = 45; eye.x = 16; toast(`${k === 'A' ? 'White' : 'Blue'} ferry is coming in`); }

  function handle(events) {
    for (const e of events) {
      if (e.type === 'arrived') toast(`Reserve squad has reached ${SHORT[e.region]}`);
      if (e.type === 'review') review(e);
      if (e.type === 'turn' && !sheetOpen) toast(`Turn ${e.turn} begins`);
    }
  }
  const sgn = n => n > 0 ? `<td class="up">+${n}</td>` : n < 0 ? `<td class="down">${n}</td>` : '<td></td>';
  function review(e) {
    const rows = e.lines.map(l => `<tr><td>${l.text}</td>${sgn(l.n)}</tr>`).join('') + `<tr class="total"><td>Confidence, from ${e.before}</td><td>${e.after}</td></tr>`;
    const money = `<p>Paid ${M(e.paid)} in wages and upkeep.${e.grant ? ` Washington sent ${M(e.grant)}, so you have ${M(S.cash)}.` : ` You finish with ${M(e.cash)}.`}</p>`;
    if (S.over) {
      const won = S.over === 'won', need = Sim.rules(S).win;
      const why = won ? 'You ran all three regions through an election, a storm and the final surge.' : S.conf <= 0 ? 'Confidence hit zero, so Washington has replaced you.' : `You needed ${need} confidence and finished on ${S.conf}.`;
      return sheet(`<h2 id="sheetTitle">${won ? 'You kept the job' : 'You lost the job'}</h2><p>${why}</p><table class="sum">${rows}</table>${money}<p>You made ${S.stats.built} builds, moved the reserve ${S.stats.moves} times and walked the ground ${S.stats.walks} times.</p>`,
        [['Play again', () => { closeSheet(); start(S.mode); }], ['Title screen', () => { closeSheet(); title(); }]]);
    }
    sheet(`<h2 id="sheetTitle">Turn ${e.turn} review</h2><table class="sum">${rows}</table>${money}<p>You also earned one research point.</p>`, [[e.turn === 2 ? 'See the election result' : `Start turn ${e.turn + 1}`, () => e.turn === 2 ? election() : closeSheet()]]);
  }
  function election() {
    sheet(`<h2 id="sheetTitle">A new administration</h2><p>The election is over and your goals have changed. Everything you built carries on, and so do the queues.</p><table class="sum"><tr><td>All three queues together at 20 or below</td><td>10 or -15</td></tr><tr><td>A deep scanner running in El Paso. It costs $525K with the conveyor.</td><td>10 or -15</td></tr><tr><td>Bonus: morale at 60 or higher everywhere</td><td>3</td></tr></table><p>A storm is also closing in on Miami.</p>`, [['Start turn 3', closeSheet]]);
  }

  // ---------- heads-up display ----------
  $('tabs').innerHTML = SHORT.map((n, i) => `<button data-go="${i}"><span>${n}</span><em></em><strong></strong></button>`).join('');
  $('tabs').onclick = e => { const b = e.target.closest('button'); if (b) go(+b.dataset.go); };
  const cards = {};
  function cardList() {
    const r = S.regions[region], pad = r.towers.indexOf(false), L = [];
    L.push(['reserve', 'Send reserve', 'Adds 10 jobs a turn. Needs a second lane.', 'Takes 30s', S.reserve.at === region]);
    L.push(['boost', 'Crew push', 'Clears 5 jobs now. One region each turn.', 'Free']);
    L.push(['lane', 'Second lane', 'Room for 40 jobs a turn if you have staff.', M(C.lane), r.lane]);
    if (r.cond < 80) L.push(['repair', 'Repair damage', 'Gets back 5 jobs a turn.', M(C.repair)]);
    if (S.trust >= 60) L.push(['loan', 'Borrow state squad', 'Adds 10 staff for this turn.', 'Free', S.loan === region]);
    if (region === 1) {
      if (r.scanner === 'basic') L.push(['conveyor', 'Scanner conveyor', 'Needed before either scanner.', M(C.conveyor)]);
      else { L.push(['deep', 'Deep scanner', 'The new administration wants this.', M(C.deep), r.scanner === 'deep']); L.push(['fast', 'Fast scanner', '5 more jobs a turn. Replaces deep.', M(C.fast), r.scanner === 'fast']); }
    }
    L.push(['tower', 'Watchtower', "Shows next turn's arrivals here.", S.voucher ? 'First one free' : M(C.tower), pad < 0, Math.max(0, pad)]);
    L.push(['generator', 'Backup generator', 'Ignores storm damage.', M(C.generator), r.generator]);
    return L;
  }
  function hud() {
    if (!playing) return;
    set($('turnName'), S.turn ? `Turn ${S.turn} of 4` : 'Opening'); set($('clock'), mmss(Sim.turnLeft(S))); set($('cash'), M(S.cash)); set($('conf'), S.conf); set($('research'), S.research);
    $('confBox').classList.toggle('low', S.conf < Math.max(40, Sim.rules(S).win));
    [...$('tabs').children].forEach((b, i) => {
      const r = S.regions[i], f = Sim.forecast(S, i); b.setAttribute('aria-current', i === region); b.classList.toggle('hot', r.q > 0 && f > Sim.rules(S).limit);
      b.classList.toggle('alert', (i === 1 && !S.power) || r.cond < 60); set(b.children[2], S.turn ? r.q : '');
      set(b.children[1], !S.turn ? (i === 1 && !S.power ? 'No power' : 'Quiet') : S.reserve.to === i ? `Squad in ${S.reserve.eta}s` : r.q ? `${f} left at end` : 'Clear');
    });
    const g = Sim.goals(S), known = S.turn || S.t >= 100;
    set($('goalsHead'), known ? `Goals, ${g.filter(x => x.ok && !x.bonus).length} of 2 on track` : 'Opening: look around');
    const gl = known ? g.map(x => `<li class="${x.ok ? 'ok' : ''} ${x.bonus ? 'bonus' : ''}">${x.text}<small>${S.turn ? x.now : ''}</small></li>`).join('') : '<li class="bonus">Nothing is scored yet. Answer the calls, or drop in and walk.</li>';
    if ($('goalList').dataset.h !== gl) { $('goalList').dataset.h = gl; $('goalList').innerHTML = gl; }
    $('skip').hidden = !!S.turn;
    const r = S.regions[region], next = Sim.DEMAND[S.turn], line = `<b>${r.name}</b>${S.turn ? `${r.q} waiting, serving ${Sim.capacity(S, region)} a turn.` : 'No scored queue yet.'}${r.cond < 60 ? ' Storm damaged.' : ''}${r.towers.some(Boolean) && next ? ` Tower sees ${next[region]} coming next turn.` : ''}`;
    if ($('regionLine').dataset.h !== line) { $('regionLine').dataset.h = line; $('regionLine').innerHTML = line; }
    const live = new Set(); let prev = null;
    for (const [k, name, text, price, done, pad] of cardList()) {
      live.add(k); let b = cards[k];
      if (!b) { b = cards[k] = document.createElement('button'); b.innerHTML = '<b></b><span></span><strong></strong>'; b.onclick = () => act(k, region, +b.dataset.pad || 0); }
      if ((prev ? prev.nextSibling : $('cards').firstChild) !== b) $('cards').insertBefore(b, prev ? prev.nextSibling : $('cards').firstChild);
      prev = b; const why = Sim.blocked(S, k, region, pad || 0); b.dataset.pad = pad || 0;
      set(b.children[0], name); set(b.children[1], text); set(b.children[2], why || price); b.setAttribute('aria-disabled', !!why); b.classList.toggle('done', !!done);
      b.classList.toggle('nudge', (k === 'repair' && !why) || (k === 'tower' && S.voucher && region === 0));
    }
    for (const k in cards) if (!live.has(k)) cards[k].remove();
  }

  // Labels that float over places in the overhead view
  const marks = {}, v3 = new THREE.Vector3();
  function markList() {
    const r = S.regions[region], p = places[region].P, L = [];
    p.pads.forEach(([x, z], k) => r.towers[k] ? L.push(['t' + k, x, 17, z, 'Climb tower', () => { me.x = x; me.z = z + 5; walk(true, true); climb(k); }]) : (k === 0 || !S.voucher) && L.push(['p' + k, x, 3, z, S.voucher ? 'Build tower, free' : `Build tower, ${M(C.tower)}`, () => act('tower', region, k), S.voucher && region === 0 ? 'urgent' : 'info']));
    L.push(['gate', -4, 10, 0, S.turn ? `Gate, ${r.q} waiting` : 'Walk to the gate', () => { me.x = 6.2; me.z = 13; me.look = 0; walk(true, true); }, 'info']);
    if (region === 1 && !S.power) L.push(['gen', World.GEN[0], 4, World.GEN[1], 'Restart power', () => act('power', 1), 'urgent']);
    if (S.reserve.to === region) L.push(['res', 13 + S.reserve.eta / 30 * 8, 5, -9 - S.reserve.eta * 3.5, `Reserve, ${S.reserve.eta}s away`, () => {}, 'info']);
    return L;
  }
  function drawMarks() {
    const on = new Set();
    if (playing && !walking) for (const [k, x, y, z, text, fn, cls] of markList()) {
      let b = marks[k]; if (!b) { b = marks[k] = document.createElement('button'); $('marks').append(b); }
      set(b, text); b.onclick = fn; b.className = cls || ''; v3.set(x, y, z).project(cam);
      const sx = (v3.x + 1) / 2 * innerWidth, sy = (1 - v3.y) / 2 * innerHeight; if (v3.z > 1 || sx < -50 || sx > innerWidth + 50 || sy < 60 || sy > innerHeight) continue;
      on.add(k); const w = b.offsetWidth || 120, left = Math.max(6, Math.min(innerWidth - w - 6, sx - w / 2)); b.style.transform = `translate(${left | 0}px,${(sy - 48) | 0}px)`;
    }
    for (const k in marks) { const h = !on.has(k); if ((marks[k].style.visibility === 'hidden') !== h) marks[k].style.visibility = h ? 'hidden' : ''; }
  }

  // ---------- on foot ----------
  const hit = (x, z) => { const p = places[region]; if (Math.abs(x) > 150 || z > 215 || z < -145) return true; if (p.wet(x, z)) return true; return p.solids.some(s => x > s[0] - .5 && x < s[1] + .5 && z > s[2] - .5 && z < s[3] + .5); };
  function walk(on, here) {
    if (on === walking) return; walking = on; body.classList.toggle('walk', on); onTower = null; stick.x = stick.y = 0; for (const k in keys) keys[k] = false;
    if (on) {
      S.stats.walks++;
      if (!here) { me.x = eye.x; me.z = eye.z; me.look = eye.yaw > 1.2 || eye.yaw < -1.2 ? 0 : eye.yaw * .4; }
      for (let r = 0; hit(me.x, me.z) && r < 60; r += .5) for (let a = 0; a < 12; a++) { const x = me.x + Math.cos(a * .524) * r, z = me.z + Math.sin(a * .524) * r; if (!hit(x, z)) { me.x = x; me.z = z; break; } }
      me.yaw = me.look; me.tilt = .2; snap = true;
    } else snap = true;
    hero.visible = on; hud();
  }
  let snap = true;
  function climb(k) { onTower = k; const [x, z] = places[region].P.pads[k]; me.x = x; me.z = z; me.look = Math.PI + .3; me.tilt = .22; hero.visible = false; snap = true; }
  function comeDown() { onTower = null; me.z += 5; hero.visible = true; snap = true; }
  function findUse() {
    const r = S.regions[region], pl = places[region], near = (x, z, d) => Math.hypot(me.x - x, me.z - z) < d;
    if (onTower !== null) return ['Climb down', comeDown];
    if (region === 1 && !S.power && near(World.GEN[0], World.GEN[1], 6)) return ['Restart power', () => act('power', 1)];
    for (let k = 0; k < 2; k++) if (near(...pl.P.pads[k], 7)) return r.towers[k] ? ['Climb tower', () => climb(k)] : [S.voucher ? 'Build tower, free' : `Build tower, ${M(C.tower)}`, () => { if (act('tower', region, k)) { const [x, z] = pl.P.pads[k]; if (near(x, z, 4.2)) me.z = z + 5; } }];
    if (near(5, 7, 8) && !r.lane) return [`Open lane, ${M(C.lane)}`, () => act('lane')];
    if (near(0, 4, 11) && S.turn && !S.boosted && r.q) return ['Crew push, clear 5', () => act('boost')];
    if (region === 1 && near(-18, 6, 11)) { if (r.scanner === 'basic') return [`Add conveyor, ${M(C.conveyor)}`, () => act('conveyor')]; if (r.scanner === 'belt') return [`Deep scanner, ${M(C.deep)}`, () => act('deep')]; }
    return null;
  }
  function footHud() {
    use = findUse(); $('useBtn').hidden = !use; if (use) set($('useBtn'), use[0]);
    const n = places[region].nearest(me.x, me.z); let t = '';
    if (onTower !== null) { const d = Sim.DEMAND[S.turn]; t = `${S.turn ? S.regions[region].q + ' waiting below.' : 'The road is clear.'} ${d ? d[region] + ' more expected next turn.' : 'Nothing more is coming.'}`; }
    else if (n && S.turn && n.n <= S.regions[region].q) { const c = Sim.capacity(S, region); t = `${n.label} is number ${n.n} in line, about ${Math.max(1, Math.round((n.n - S.regions[region].credit) * 120 / c))}s from the gate`; }
    else if (region === 1 && !S.power) t = 'Power is out. Find the green generator beside Tower 07.';
    $('near').hidden = !t; set($('near'), t);
  }
  $('useBtn').onclick = () => { if (use) use[1](); footHud(); };
  $('backBtn').onclick = () => walk(false);
  $('walkBtn').onclick = () => walk(true);

  // ---------- input ----------
  const ptr = new Map(); let pinch = 0, stickId = null, sx0 = 0, sy0 = 0;
  const cv = $('view');
  cv.addEventListener('pointerdown', e => {
    cv.setPointerCapture(e.pointerId); cv.focus({ preventScroll: true }); ptr.set(e.pointerId, { x: e.clientX, y: e.clientY, b: e.button });
    if (walking && e.pointerType !== 'mouse' && stickId === null && e.clientX < innerWidth * .45 && e.clientY > innerHeight * .4) { stickId = e.pointerId; const r = $('stick').getBoundingClientRect(); sx0 = Math.hypot(e.clientX - r.x - 58, e.clientY - r.y - 58) < 80 ? r.x + 58 : e.clientX; sy0 = sx0 === e.clientX ? e.clientY : r.y + 58; moveStick(e); }
    pinch = 0;
  });
  function moveStick(e) { let x = (e.clientX - sx0) / 46, y = (e.clientY - sy0) / 46; const l = Math.hypot(x, y); if (l > 1) { x /= l; y /= l; } stick.x = x; stick.y = y; $('stick').firstChild.style.transform = `translate(${x * 34}px,${y * 34}px)`; }
  cv.addEventListener('pointermove', e => {
    const p = ptr.get(e.pointerId); if (!p) return; const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
    if (e.pointerId === stickId) return moveStick(e);
    if (walking) { me.look -= dx * .0055; me.tilt = Math.max(-.25, Math.min(.9, me.tilt + dy * .004)); return; }
    if (ptr.size === 2) { const [a, b] = [...ptr.values()], d = Math.hypot(a.x - b.x, a.y - b.y); if (pinch) zoom(pinch / d); pinch = d; }
    if (p.b === 2) { eye.yaw -= dx * .006; return; }
    const k = eye.dist * 2 * Math.tan(cam.fov * Math.PI / 360) / innerHeight / ptr.size, c = Math.cos(eye.yaw), s = Math.sin(eye.yaw), dz = dy / Math.sin(eye.pitch);
    pan(-(dx * c + dz * s) * k, -(-dx * s + dz * c) * k);
  });
  const pan = (x, z) => { eye.x = Math.max(-75, Math.min(75, eye.x + x)); eye.z = Math.max(-80, Math.min(140, eye.z + z)); };
  const zoom = f => { eye.dist = Math.max(32, Math.min(175, eye.dist * f)); };
  const lift = e => { ptr.delete(e.pointerId); pinch = 0; if (e.pointerId === stickId) { stickId = null; stick.x = stick.y = 0; $('stick').firstChild.style.transform = ''; } };
  cv.addEventListener('pointerup', lift); cv.addEventListener('pointercancel', lift);
  cv.addEventListener('contextmenu', e => e.preventDefault());
  cv.addEventListener('wheel', e => { e.preventDefault(); if (!walking) zoom(Math.exp(Math.max(-60, Math.min(60, e.deltaY)) * .002)); }, { passive: false });
  const MOVE = { w: 'up', arrowup: 'up', s: 'down', arrowdown: 'down', a: 'left', arrowleft: 'left', d: 'right', arrowright: 'right' };
  addEventListener('keydown', e => {
    if (!playing || sheetOpen || e.ctrlKey || e.metaKey || e.altKey) return; const k = e.key.toLowerCase(), free = document.activeElement === cv || document.activeElement === body;
    if (MOVE[k]) { keys[MOVE[k]] = true; e.preventDefault(); return; }
    if (e.repeat) return;
    if (k === 'tab' && free) { e.preventDefault(); walk(!walking); } else if (k === 'e' && walking && use) { use[1](); footHud(); } else if (k === ' ' && free) { e.preventDefault(); setSpeed(speed ? 0 : resume || 1); } else if ('123'.includes(k)) go(+k - 1); else if (k === 'm') mapSheet(); else if (k === 'escape') walking ? walk(false) : call && end();
  });
  addEventListener('keyup', e => { const k = MOVE[e.key.toLowerCase()]; if (k) keys[k] = false; });
  addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
  document.querySelector('.speeds').onclick = e => { const b = e.target.closest('button'); if (b) { const n = +b.dataset.speed; if (!n && speed) resume = speed; setSpeed(n); } };
  $('skip').onclick = () => { handle(Sim.skipOpening(S)); calls = []; if (call) end(); hud(); };
  $('callsBtn').onclick = () => sheet(`<h2 id="sheetTitle">Radio calls</h2><ul class="log">${log.length ? log.map(l => `<li><b>${l.who}</b>, ${l.where}<br>${l.text}</li>`).join('') : '<li>No calls yet.</li>'}</ul>`, [['Close', closeSheet]]);
  $('mapBtn').onclick = mapSheet;
  function mapSheet() {
    sheet(`<h2 id="sheetTitle">National view</h2><p>${S.reserve.at >= 0 ? `Your reserve squad is in ${SHORT[S.reserve.at]}.` : S.reserve.to >= 0 ? `Your reserve squad reaches ${SHORT[S.reserve.to]} in ${S.reserve.eta} seconds.` : 'Your reserve squad is waiting for orders.'} The game is paused while this is open.</p><div class="mapArt"><img src="map.jpg" alt="Map of the United States"><div class="pins">${PIN.map(([x, y], i) => `<button data-pin="${i}" style="left:${x}%;top:${y}%">${SHORT[i]}${S.turn ? ', ' + S.regions[i].q : ''}</button>`).join('')}</div></div>`, [['Close', closeSheet]], true);
    $('sheetBox').querySelectorAll('[data-pin]').forEach(b => b.onclick = () => { closeSheet(); go(+b.dataset.pin); });
  }

  // ---------- starting and stopping ----------
  document.querySelector('#titleScreen .pins').innerHTML = PIN.map(([x, y], i) => `<span style="left:${x}%;top:${y}%">${SHORT[i]}</span>`).join('');
  function rebuild() { places.forEach(p => { scene.remove(p.g); p.g.traverse(o => { if (o.geometry && o.type === 'Mesh') o.geometry.dispose(); }); }); places = [0, 1, 2].map(i => { const p = World.makePlace(i); p.g.visible = false; scene.add(p.g); return p; }); }
  let used = false;
  function start(mode, saved) {
    if (used) rebuild(); used = true; if (walking) walk(false);
    S = saved ? saved.S : Sim.create(mode); calls = []; call = null; $('radio').hidden = true; log = saved ? saved.log : []; fired = saved ? saved.fired : {}; acc = 0; resume = 1; playing = true;
    body.classList.remove('title'); $('goals').open = innerWidth > 900 && innerHeight > 560; if (saved) places.forEach((p, i) => p.settle(S.regions[i]));
    snap = true; go(saved ? saved.region : 0); setSpeed(1); cv.focus({ preventScroll: true });
  }
  function title() { playing = false; if (walking) walk(false); body.classList.add('title'); setSpeed(0); }
  $('go').onclick = () => start(document.querySelector('[name=mode]:checked').value);

  // ---------- every frame ----------
  const want = new THREE.Vector3(), aim = new THREE.Vector3(), look = new THREE.Vector3(), skyC = new THREE.Color(), grey = new THREE.Color(0x71818c);
  let last = performance.now();
  function step(dt) {
    clock += dt; const run = playing && !sheetOpen && !S.over ? speed : 0;
    acc += dt * run; while (acc >= 1) { acc--; const ev = Sim.tick(S); if (ev.length) handle(ev); if (S.over || sheetOpen) { acc = 0; break; } }
    if (run) { script(); if (call && !call.hold && (callAge += dt) > 11) end(); else if (call && call.hold && (callAge += dt) > 40) end(); }
    let mood = {}; places.forEach((p, i) => { const m = p.update(S, dt, clock, run); if (i === region) mood = m; });
    if (walking) {
      let fx = stick.x + (keys.right ? 1 : 0) - (keys.left ? 1 : 0), fy = stick.y + (keys.down ? 1 : 0) - (keys.up ? 1 : 0), l = Math.hypot(fx, fy); if (l > 1) { fx /= l; fy /= l; l = 1; }
      const moving = l > .12 && onTower === null;
      if (moving) {
        const c = Math.cos(me.look), s = Math.sin(me.look), v = 11 * dt, dx = (fx * c + fy * s) * v, dz = (-fx * s + fy * c) * v;
        if (!hit(me.x + dx, me.z)) me.x += dx; if (!hit(me.x, me.z + dz)) me.z += dz;
        let d = Math.atan2(-dx, -dz) - me.yaw; d = Math.atan2(Math.sin(d), Math.cos(d)); me.yaw += d * Math.min(1, dt * 12);
      }
      hero.position.set(me.x, .16, me.z); hero.rotation.y = me.yaw; World.stride(hero, moving, dt * (.6 + l * .5));
      if (onTower !== null) { want.set(me.x, 10.8, me.z); aim.set(me.x - Math.sin(me.look) * 10, 10.8 - Math.tan(me.tilt) * 10, me.z - Math.cos(me.look) * 10); }
      else { const D = 7.2, h = Math.max(.7, 2.2 + Math.sin(me.tilt) * D), f = Math.cos(me.tilt) * D; want.set(me.x + Math.sin(me.look) * f + Math.cos(me.look) * .9, h, me.z + Math.cos(me.look) * f - Math.sin(me.look) * .9); aim.set(me.x + Math.cos(me.look) * .9, 2.2, me.z - Math.sin(me.look) * .9); }
    } else {
      const q = eye.dist * dt * .7; if (playing) { const c = Math.cos(eye.yaw), s = Math.sin(eye.yaw), x = (keys.right ? q : 0) - (keys.left ? q : 0), z = (keys.down ? q : 0) - (keys.up ? q : 0); if (x || z) pan(x * c + z * s, -x * s + z * c); }
      const c = Math.cos(eye.pitch) * eye.dist; want.set(eye.x + Math.sin(eye.yaw) * c, Math.sin(eye.pitch) * eye.dist, eye.z + Math.cos(eye.yaw) * c); aim.set(eye.x, 0, eye.z);
    }
    const k = snap || calm ? 1 : Math.min(1, dt * (walking ? 14 : 12)); snap = false; cam.position.lerp(want, k); look.lerp(aim, k); cam.lookAt(look);
    const near = walking ? 48 : Math.min(130, 30 + eye.dist * .8), sc = sun.shadow.camera; if (sc.right !== near) { sc.left = sc.bottom = -near; sc.right = sc.top = near; sc.near = 10; sc.far = 420; sc.updateProjectionMatrix(); }
    sun.target.position.set(aim.x, 0, aim.z); sun.position.set(aim.x - 90, 150, aim.z + 70);
    skyC.setHex(World.PLACES[region].sky); if (mood.storm) skyC.copy(grey); scene.background.copy(skyC); scene.fog.color.copy(skyC); scene.fog.near = walking ? 110 : 210; scene.fog.far = walking ? 380 : 540;
    hemi.intensity = mood.storm ? .46 : .56; sun.intensity = mood.storm ? .28 : .58;
    const pr = places[region]; if (pr && pr.rain) pr.rain.position.set(aim.x, 0, aim.z);
    if ((hudT += dt) > .15) { hudT = 0; hud(); if (walking) footHud(); }
    cam.updateMatrixWorld(); drawMarks();
  }
  function frame(now) { const dt = Math.min(.1, (now - last) / 1000); last = now; if (playing && !document.hidden) { step(dt); renderer.render(scene, cam); } requestAnimationFrame(frame); }

  // Used for testing from the console
  window.preview = { get S() { return S; }, step, go, walk, act, eye, me, climb, setSpeed, info: () => renderer.info.render, draw: () => renderer.render(scene, cam) };

  const boot = d => setTimeout(() => {
    rebuild(); $('go').disabled = false; $('go').textContent = 'Start';
    window.claude?.hot?.snapshot(() => playing ? { S, region, log, fired } : {});
    if (d && d.S && !d.S.over) start(d.S.mode, d); requestAnimationFrame(frame);
  }, 60);
  window.claude?.hot?.ready ? window.claude.hot.ready(boot) : boot(window.claude?.hot?.data ?? {});
}
