/* Border Command rules, one tick per second. No drawing here, so it can be tested alone. */
const Sim = (() => {
  const DEMAND = [[15, 15, 15], [42, 38, 22], [23, 26, 47], [39, 43, 31]];
  const NAMES = ['Southern California', 'El Paso', 'Miami'];
  const OPENING = 120, TURN = 120, TRANSIT = 30, PAYROLL = 600000;
  const COST = { tower: 100000, lane: 125000, generator: 250000, conveyor: 175000, deep: 350000, fast: 350000, repair: 100000 };
  // "tight" is the suggested balance, "prd" is PRD v2 as written
  const MODES = {
    tight: { limit: 6, win: 60, grant: 700000 },
    prd: { limit: 12, win: 1, grant: 1000000 }
  };

  const create = mode => ({
    mode, t: 0, turn: 0, cash: 1500000, conf: 75, research: 1, unlocked: {}, installed: 1100000,
    termOpen: 1500000, frozen: false, boosted: false, voucher: true, trust: 50, pledge: null, loan: -1, loanUsed: false,
    power: true, ferry: null, ferryT: 0, stormFixed: false, over: null, stats: { built: 0, moves: 0, walks: 0 },
    reserve: { at: -1, to: -1, eta: 0, from: -1 },
    regions: NAMES.map((name, i) => ({ name, i, q: 0, credit: 0, morale: 75, cond: 80, over: 0, towers: [false, false], lane: false,
      generator: false, scanner: i === 1 ? 'basic' : null }))
  });

  const rules = s => MODES[s.mode];
  const turnLeft = s => s.turn === 0 ? OPENING - s.t : TURN - (s.t - OPENING) % TURN;
  const bill = s => PAYROLL + Math.round(s.installed * 0.02);
  const money = n => (n < 0 ? '-' : '') + '$' + (Math.abs(n) >= 1e6 ? (Math.abs(n) / 1e6).toFixed(2) + 'M' : Math.round(Math.abs(n) / 1000) + 'K');

  function capacity(s, i, withReserve = s.reserve.at === i) {
    const r = s.regions[i];
    const staff = 30 + (withReserve ? 10 : 0) + (s.loan === i ? 10 : 0);
    let c = Math.min(staff, r.lane ? 40 : 30);
    if (r.scanner === 'fast') c += 5;
    if (r.cond < 60 && !r.generator) c -= 5;
    if (r.morale < 50) c -= 5;
    return Math.max(0, c);
  }

  // Jobs expected to be left at the review if nothing changes
  function forecast(s, i) {
    const r = s.regions[i], left = s.turn ? turnLeft(s) : 0;
    let work = r.credit;
    if (s.reserve.to === i && s.reserve.eta < left)
      work += capacity(s, i, false) * s.reserve.eta / 120 + capacity(s, i, true) * (left - s.reserve.eta) / 120;
    else work += capacity(s, i) * left / 120;
    return Math.max(0, r.q - Math.floor(work + 1e-6));
  }

  function goals(s) {
    const L = rules(s).limit, f = s.regions.map((_, i) => forecast(s, i)), sum = f[0] + f[1] + f[2];
    if (s.turn <= 2) return [
      { text: `Every queue at ${L} or below`, now: `worst is heading for ${Math.max(...f)}`, ok: Math.max(...f) <= L },
      { text: '$250K left after the bill', now: `on course for ${money(s.cash - bill(s))}`, ok: s.cash - bill(s) >= 250000 },
      { text: 'Bonus: clear every queue', now: `heading for ${sum} left`, ok: sum === 0, bonus: true }];
    const low = Math.min(...s.regions.map((r, i) => Math.min(100, r.morale + (f[i] ? -5 : 5))));
    return [
      { text: 'All queues together at 20 or below', now: `heading for ${sum}`, ok: sum <= 20 },
      { text: 'Deep scanner running in El Paso', now: s.regions[1].scanner === 'deep' ? 'online' : 'not built', ok: s.regions[1].scanner === 'deep' },
      { text: 'Bonus: morale at 60 or higher', now: `lowest will be ${low}`, ok: low >= 60, bonus: true }];
  }

  function startTurn(s, out) {
    s.turn++; s.boosted = false; s.loan = -1;
    if (s.turn === 1) { s.power = true; if (!s.ferry) { s.ferry = 'A'; s.ferryT = s.t; } }
    if (s.turn === 3) { s.regions[2].cond -= 25; s.loanUsed = false; }
    s.regions.forEach((r, i) => { r.q += DEMAND[s.turn - 1][i]; r.credit = 0; });
    out.push({ type: 'turn', turn: s.turn });
  }

  function review(s, out) {
    const lines = [], add = (text, n) => { lines.push({ text, n }); return n; };
    const qs = s.regions.map(r => r.q), sum = qs[0] + qs[1] + qs[2], L = rules(s).limit, before = s.conf;
    let d = 0;
    s.regions.forEach(r => { r.morale = r.q ? Math.max(0, r.morale - 5) : Math.min(100, r.morale + 5); });
    const paid = bill(s); s.cash -= paid;
    if (s.cash < 0) { s.cash = 0; s.frozen = true; d += add('The bill could not be paid', -30); }
    if (s.turn <= 2) {
      const worst = Math.max(...qs);
      d += add(`Every queue at ${L} or below (worst was ${worst})`, worst <= L ? 10 : -15);
      d += add(`$250K left after the bill (${money(s.cash)})`, s.cash >= 250000 ? 10 : -15);
      if (!sum) d += add('Bonus: every queue cleared', 3);
    } else {
      d += add(`All queues together at 20 or below (${sum} left)`, sum <= 20 ? 10 : -15);
      d += add('Deep scanner running in El Paso', s.regions[1].scanner === 'deep' ? 10 : -15);
      if (Math.min(...s.regions.map(r => r.morale)) >= 60) d += add('Bonus: morale at 60 or higher', 3);
    }
    if (s.turn === 3 && s.regions[2].cond >= 60) { s.stormFixed = true; d += add('Miami storm damage repaired', 8); }
    s.regions.forEach(r => {
      // Two reviews in a row above 30 costs 20 once; it can only happen again after the queue clears
      if (r.q > 30) { if (++r.over === 2) d += add(`${r.name} overwhelmed twice running`, -20); }
      else if (!r.q || r.over < 2) r.over = 0;
    });
    if (s.turn === 2 && s.pledge === 'yes') {
      const kept = s.reserve.at === 0; s.trust += kept ? 10 : -10; s.pledge = kept ? 'kept' : 'broken';
      lines.push({ text: kept ? 'Promise to California kept, trust up 10' : 'Promise to California broken, trust down 10', n: 0 });
    }
    if ((s.turn === 2 || s.turn === 4) && s.cash > s.termOpen) d += add('Ended the term with more cash than it began', 5);
    s.conf = Math.max(0, Math.min(100, s.conf + d));
    const rep = { type: 'review', turn: s.turn, lines, before, after: s.conf, paid, qs, cash: s.cash };
    if (s.conf <= 0) s.over = 'lost';
    else if (s.turn === 4) s.over = s.conf >= rules(s).win ? 'won' : 'lost';
    else {
      s.research++;
      rep.grant = Math.round(rules(s).grant * (s.conf < 40 ? 0.8 : s.conf >= 80 ? 1.2 : 1));
      s.cash += rep.grant; s.frozen = false;
      if (s.turn === 2) s.termOpen = s.cash;
    }
    out.push(rep);
  }

  function tick(s) {
    const out = [];
    if (s.over) return out;
    s.t++;
    if (s.turn) s.regions.forEach((r, i) => {
      if (!r.q) { r.credit = 0; return; }
      r.credit += capacity(s, i) / 120;
      while (r.credit >= 1 - 1e-9 && r.q) { r.q--; r.credit = Math.max(0, r.credit - 1); }
      if (!r.q) r.credit = 0;
    });
    const v = s.reserve;
    if (v.to >= 0 && --v.eta <= 0) { v.at = v.to; v.to = -1; v.eta = 0; out.push({ type: 'arrived', region: v.at }); }
    if (s.t >= OPENING && (s.t - OPENING) % TURN === 0) {
      if (s.turn) review(s, out);
      if (!s.over) startTurn(s, out);
    }
    return out;
  }

  function skipOpening(s) { if (s.turn) return []; s.t = OPENING - 1; return tick(s); }

  // Null if the button may be used, otherwise the reason it may not
  function blocked(s, a, i, pad = 0) {
    const r = s.regions[i], pay = c => s.frozen ? 'Spending is frozen' : s.cash < c ? `Needs ${money(c)}` : null;
    const know = k => !s.unlocked[k] && s.research < 1 ? 'Needs a research point' : null;
    if (s.over) return 'Game over';
    switch (a) {
      case 'reserve': return s.reserve.at === i ? 'On site' : s.reserve.to >= 0 ? `On the road, ${s.reserve.eta}s` : null;
      case 'boost': return !s.turn ? 'Starts with turn 1' : s.boosted ? 'Used this turn' : !r.q ? 'No queue here' : null;
      case 'tower': return r.towers[pad] ? 'Built' : s.voucher ? null : pay(COST.tower);
      case 'lane': return r.lane ? 'Open' : pay(COST.lane);
      case 'generator': return r.generator ? 'Running' : !r.lane ? 'Open the lane first' : know('generator') || pay(COST.generator);
      case 'conveyor': return r.scanner !== 'basic' ? 'Installed' : pay(COST.conveyor);
      case 'deep': case 'fast': return r.scanner === a ? 'Online' : r.scanner === 'basic' ? 'Add the conveyor first' : know(a) || pay(COST[a]);
      case 'repair': return r.cond >= 80 ? 'No damage' : pay(COST.repair);
      case 'loan': return s.trust < 60 ? 'Needs 60 trust' : s.loanUsed ? 'Used this term' : !s.turn ? 'Starts with turn 1' : null;
      case 'power': return s.power ? 'Fixed' : null;
    }
    return 'Unknown';
  }

  function act(s, a, i, pad = 0) {
    if (blocked(s, a, i, pad)) return false;
    const r = s.regions[i], buy = c => { s.cash -= c; s.installed += c; s.stats.built++; };
    const learn = k => { if (!s.unlocked[k]) { s.unlocked[k] = true; s.research--; } };
    switch (a) {
      case 'reserve': s.reserve = { at: -1, to: i, eta: TRANSIT, from: s.reserve.at }; s.stats.moves++; break;
      case 'boost': r.q = Math.max(0, r.q - 5); if (!r.q) r.credit = 0; s.boosted = true; break;
      case 'tower': r.towers[pad] = true; if (s.voucher) { s.voucher = false; s.stats.built++; } else buy(COST.tower); break;
      case 'lane': buy(COST.lane); r.lane = true; break;
      case 'generator': learn(a); buy(COST.generator); r.generator = true; break;
      case 'conveyor': buy(COST.conveyor); r.scanner = 'belt'; break;
      case 'deep': case 'fast': learn(a); buy(COST[a]); r.scanner = a; break;
      case 'repair': s.cash -= COST.repair; r.cond = Math.min(100, r.cond + 25); break;
      case 'loan': s.loan = i; s.loanUsed = true; break;
      case 'power': s.power = true; break;
    }
    return true;
  }
  return { create, tick, act, blocked, capacity, forecast, goals, bill, money, turnLeft, skipOpening, rules, COST, DEMAND, NAMES };
})();
if (typeof module !== 'undefined') module.exports = Sim;
