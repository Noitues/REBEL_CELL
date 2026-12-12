// Breach raid: bot players for bench.js, mc.js and the checks (UMD). Bots only use legalMoves / applyMove.
//   random  : random bonuses, talents, perches, cells; never plans
//   greedy  : plans once at wave 1 (covers the route cells near the intel spot) and keeps its placement afterward
//   planner : like greedy but RE-PLACES every wave from scratch against that wave's exact routes (the re-place step)
//   smart   : planner plus a hill-climb on exact one-wave rollouts of the real rules
// opts.pkg = {bot, boost, car}: a fixed one-raid bonus package (mc.js) instead of the bot's own buying.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./sim.js'));
  else root.BreachBots = factory(root.BreachSim);
})(this, function (Sim) {
  'use strict';
  const LV = Sim.LEVERS;
  const key = Sim.key, cheb = Sim.cheb;

  function mv(S, pred) {
    // the move kind is read off the predicate so legalMoves only builds that part of the list (speed)
    const src = String(pred), km = src.match(/m.kind === '(w+)'/), kind = km ? km[1] : (/m.what/.test(src) ? 'bonus' : undefined);
    const m = Sim.legalMoves(S, kind).find(pred);
    if (!m) return false;
    return Sim.applyMove(S, m.text).ok;
  }
  function pick(rng, a) { return a[Math.floor(rng() * a.length)]; }

  // ---- bonuses
  function mostPiecesType(S) {
    const tot = {}; S.stacks.forEach(function (s) { for (const t of Sim.TYPES) tot[t] = (tot[t] || 0) + (s.pieces[t] || 0); });
    return Sim.TYPES.slice().sort(function (a, b) { return (tot[b] || 0) - (tot[a] || 0); })[0];
  }
  function buyPackage(S, pkg) {
    if (S.wave !== 0) return;
    if (pkg.bot) mv(S, function (m) { return m.what === 'bot'; });
    if (pkg.boost) { const bt = mostPiecesType(S); mv(S, function (m) { return m.what === 'boost' && m.type === bt; }); }
    if (pkg.car) mv(S, function (m) { return m.what === 'car'; });
  }

  // ---- random-legal: random bonuses, talents, perches and cells, then send
  function randomPlan(S, rng, opts) {
    opts = opts || {};
    if (S.wave === 0) {
      if (opts.pkg) buyPackage(S, opts.pkg);
      else {
        if (rng() < 0.4) mv(S, function (m) { return m.what === 'bot'; });
        if (rng() < 0.4) { const ms = Sim.legalMoves(S, 'bonus').filter(function (m) { return m.what === 'boost'; }); if (ms.length) Sim.applyMove(S, pick(rng, ms).text); }
      }
      for (const op of S.crew.slice()) while (Sim.pendingTalents(op) > 0) { const ms = Sim.legalMoves(S, 'talent').filter(function (m) { return m.kind === 'talent' && m.op === op.id; }); Sim.applyMove(S, pick(rng, ms).text); }
    }
    for (const op of S.crew) {
      if (S.wave > 0 && op.perch && rng() > 0.3) continue;
      const ms = Sim.legalMoves(S, 'perch').filter(function (m) { return m.kind === 'perch' && m.op === op.id; });
      if (ms.length) Sim.applyMove(S, pick(rng, ms).text);
      for (const s of S.stacks) if (s.op === op.id && !s.out && Sim.sumPieces(s.pieces)) {
        const cs = Sim.legalMoves(S, 'stack').filter(function (m) { return m.kind === 'stack' && m.stack === s.id; });
        if (cs.length) Sim.applyMove(S, pick(rng, cs).text);
      }
    }
    if (S.bought.car) {
      const cars = Sim.legalMoves(S, 'car').filter(function (m) { return m.kind === 'car' && m.cell; });
      if (cars.length && rng() < 0.6) Sim.applyMove(S, pick(rng, cars).text);
    }
  }

  // ---- greedy: cover route cells near the intel spot; walls on route cells
  function weights(S) {
    const w = {}, onRoute = {};
    for (const u of Sim.wavePlan(S, S.wave)) {
      const n = u.path.length;
      for (let i = 0; i < n; i++) { const k = key(u.path[i]); w[k] = (w[k] || 0) + (1 + i / n); onRoute[k] = (onRoute[k] || 0) + 1; }
    }
    return { w: w, onRoute: onRoute };
  }
  function cellScore(W, c, s) {
    let cov = 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) cov += W.w[(c[0] + dx) + ',' + (c[1] + dy)] || 0;
    const p = s.pieces;
    return (p.ATTACK || 0) * cov + (p.DEFEND ? 3 * (W.onRoute[key(c)] || 0) * cov / 4 : 0) + (p.STATUS || 0) * cov * 0.6 + (p.HEAL || 0) * 0.5;
  }
  function greedyPlace(S, onlyUnplaced) {
    const B = Sim.board(S.layout), W = weights(S);
    for (const op of S.crew) {
      const mine = S.stacks.filter(function (s) { return s.op === op.id && !s.out && Sim.sumPieces(s.pieces); });
      if (!mine.length) continue;
      if (onlyUnplaced && op.perch && mine.every(function (s) { return s.cell; })) continue;
      let best = null;
      const taken0 = {};
      S.stacks.forEach(function (s) { if (s.cell && s.op !== op.id) taken0[key(s.cell)] = 1; });
      const scored = mine.map(function (s) { return B.stackCells.filter(function (c) { return !taken0[key(c)]; }).map(function (c) { return { c: c, k: key(c), v: cellScore(W, c, s) }; }); });
      for (const p of B.perches) {
        if (S.crew.some(function (o) { return o.perch && cheb(o.perch, p) === 0 && o.id !== op.id; })) continue;
        const r = Sim.opReach(op), taken = {};
        let tot = 0; const plan = [];
        for (let si = 0; si < mine.length; si++) {
          const s = mine[si];
          let bc = null, bs = -1;
          for (const e of scored[si]) {
            if (cheb(e.c, p) > r || taken[e.k]) continue;
            if (e.v > bs) { bs = e.v; bc = e.c; }
          }
          if (!bc) { tot -= 1000; continue; }
          taken[key(bc)] = 1; tot += bs; plan.push([s.id, bc]);
        }
        if (!best || tot > best.tot) best = { tot: tot, p: p, plan: plan };
      }
      if (!best) continue;
      if (!(op.perch && cheb(op.perch, best.p) === 0)) mv(S, function (m) { return m.kind === 'perch' && m.op === op.id && cheb(m.cell, best.p) === 0; });
      for (const pl of best.plan) mv(S, function (m) { return m.kind === 'stack' && m.stack === pl[0] && cheb(m.cell, pl[1]) === 0; });
    }
  }
  function greedyBrief(S, opts) {
    if (S.wave !== 0) return;
    opts = opts || {};
    if (opts.pkg) buyPackage(S, opts.pkg);
    else {
      mv(S, function (m) { return m.what === 'bot'; });
      const bt = mostPiecesType(S);
      mv(S, function (m) { return m.what === 'boost' && m.type === bt; });
    }
    const pref = { GUNNER: 'mark', SAPPER: 'thorns', FIXER: 'heal', HACKER: 'virus' };
    for (const op of S.crew.slice()) while (Sim.pendingTalents(op) > 0) if (!mv(S, function (m) { return m.kind === 'talent' && m.op === op.id && m.talent === pref[op.cls]; })) mv(S, function (m) { return m.kind === 'talent' && m.op === op.id; });
  }

  // ---- scoring by one exact wave rollout
  function score(S) {
    const T = Sim.clone(S), hp0 = T.stacks.reduce(function (a, s) { return a + (s.out ? 0 : s.hp); }, 0);
    Sim.playWave(T, false);
    const hp1 = T.stacks.reduce(function (a, s) { return a + (s.out ? 0 : s.hp); }, 0);
    const broken = T.stacks.filter(function (s) { return s.out; }).length;
    return -1000 * (T.pulls - S.pulls) - 40 * broken + (hp1 - hp0) * 1.5 + hp1 * 0.3;
  }
  // the Burning Car: try a few lit cells (and none) against a greedy placement, keep the best by rollout
  function placeCar(S) {
    if (!S.bought.car) return;
    const cars = Sim.legalMoves(S, 'car').filter(function (m) { return m.kind === 'car' && m.cell; });
    const cands = [null], step = Math.max(1, Math.ceil(cars.length / 6));
    for (let i = 0; i < cars.length; i += step) cands.push(cars[i]);
    let best = null;
    for (const m of cands) {
      const T = Sim.clone(S); T.car = m ? m.cell : null;
      greedyPlace(T, false);
      const sc = score(T);
      if (!best || sc > best.sc) best = { sc: sc, m: m };
    }
    if (best.m) Sim.applyMove(S, best.m.text);
    else if (S.car) Sim.applyMove(S, 'car off');
  }

  // ---- smart: greedy start, then hill-climb on exact one-wave rollouts of the real rules
  function randomRelocate(T, rng) {
    const op = pick(rng, T.crew);
    const ps = Sim.legalMoves(T, 'perch').filter(function (m) { return m.kind === 'perch' && m.op === op.id; });
    if (ps.length && (rng() < 0.5 || !op.perch)) Sim.applyMove(T, pick(rng, ps).text);
    for (const s of T.stacks) if (s.op === op.id && !s.out && Sim.sumPieces(s.pieces) && (!s.cell || rng() < 0.7)) {
      const cs = Sim.legalMoves(T, 'stack').filter(function (m) { return m.kind === 'stack' && m.stack === s.id; });
      if (cs.length) Sim.applyMove(T, pick(rng, cs).text);
    }
    return T;
  }
  function splitKits(S) {
    // kit splits for level 3+ operatives: try each option, keep the best after a greedy placement
    for (const op of S.crew.slice()) if (op.lv >= 3 && op.cls !== 'BOT') {
      let best = null;
      const opts = Sim.splitOptions(op);
      for (const p of [null].concat(opts)) {
        const T = Sim.clone(S);
        if (p) Sim.applyMove(T, 'split ' + op.id + ' ' + Object.keys(p).map(function (t) { return t + '=' + p[t]; }).join(','));
        greedyPlace(T, false);
        const sc = score(T);
        if (!best || sc > best.sc) best = { sc: sc, p: p };
      }
      if (best.p) Sim.applyMove(S, 'split ' + op.id + ' ' + Object.keys(best.p).map(function (t) { return t + '=' + best.p[t]; }).join(','));
    }
  }
  function plannerPlan(S, opts) {
    if (S.wave === 0) { greedyBrief(S, opts); splitKits(S); }
    placeCar(S);
    greedyPlace(S, false);          // the re-place step: every defender and stack is placed again for THIS wave's routes
  }
  function smartPlan(S, rng, iters, opts) {
    plannerPlan(S, opts);
    let cur = score(S);
    for (let i = 0; i < iters; i++) {
      const T = randomRelocate(Sim.clone(S), rng), sc = score(T);
      if (sc >= cur) { cur = sc; S.crew = T.crew; S.stacks = T.stacks; }
    }
  }

  /** Play a whole raid with a bot ('random' | 'greedy' | 'planner' | 'smart'). Returns S. usage: perch cell counts. */
  function playRaid(S, bot, rng, usage, opts) {
    while (S.phase !== 'over') {
      if (bot === 'random') randomPlan(S, rng, opts);
      else if (bot === 'greedy') { if (S.wave === 0) { greedyBrief(S, opts); placeCar(S); } greedyPlace(S, S.wave > 0); }
      else if (bot === 'planner') plannerPlan(S, opts);
      else smartPlan(S, rng, LV.smartIters || 40, opts);
      if (usage) for (const o of S.crew) if (o.perch) usage[key(o.perch)] = (usage[key(o.perch)] || 0) + 1;
      Sim.applyMove(S, 'send');
    }
    return S;
  }
  return { playRaid: playRaid, greedyPlace: greedyPlace, greedyBrief: greedyBrief, randomPlan: randomPlan, smartPlan: smartPlan,
    plannerPlan: plannerPlan, placeCar: placeCar, buyPackage: buyPackage, BOTS: ['random', 'greedy', 'planner', 'smart'] };
});
