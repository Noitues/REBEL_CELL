// Breach raid: bot players for bench.js, mc.js and the checks (UMD). Bots only use legalMoves / applyMove.
//   random  : random bonuses, talents, perches, cells; never plans
//   greedy  : plans once at wave 1 (covers the route cells near the intel spots) and keeps its placement afterward
//   planner : like greedy but RE-PLACES every wave from scratch against that wave's routes (the re-place step), places funnel tools
//   smart   : planner plus a hill-climb on exact one-wave rollouts of the real rules
// opts.pkg = {bot, boost, car, roadblock, slow}: a fixed one-raid bonus package (mc.js) instead of the bot's own buying.
// R6 (BR7): stacks stand on any road / alley cell, so placement scans a window around each candidate roof, not the whole board.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./sim.js'));
  else root.BreachBots = factory(root.BreachSim);
})(this, function (Sim) {
  'use strict';
  const LV = Sim.LEVERS;
  const key = Sim.key, cheb = Sim.cheb;
  const TOOLS = ['roadblock', 'car', 'slow'];

  function bonusMove(S, pred) {
    const m = Sim.legalMoves(S, 'bonus').find(pred);
    return m ? Sim.applyMove(S, m.text).ok : false;
  }
  function pick(rng, a) { return a[Math.floor(rng() * a.length)]; }
  function cellText(c) { return c[0] + ',' + c[1]; }

  // ---- bonuses
  function mostPiecesType(S) {
    const tot = {}; S.stacks.forEach(function (s) { for (const t of Sim.TYPES) tot[t] = (tot[t] || 0) + (s.pieces[t] || 0); });
    return Sim.TYPES.slice().sort(function (a, b) { return (tot[b] || 0) - (tot[a] || 0); })[0];
  }
  function buyPackage(S, pkg) {
    if (S.wave !== 0) return;
    if (pkg.bot) bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === 'bot'; });
    if (pkg.boost) { const bt = mostPiecesType(S); bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === 'boost' && m.type === bt; }); }
    for (const t of TOOLS) if (pkg[t]) bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === t; });
  }

  // ---- random-legal: random bonuses, talents, perches and cells, then send
  function randomPlan(S, rng, opts) {
    opts = opts || {};
    const B = Sim.board(S.layout);
    if (S.wave === 0) {
      if (opts.pkg) buyPackage(S, opts.pkg);
      else {
        if (rng() < 0.4) bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === 'bot'; });
        if (rng() < 0.4) { const ms = Sim.legalMoves(S, 'bonus').filter(function (m) { return m.what === 'boost'; }); if (ms.length) Sim.applyMove(S, pick(rng, ms).text); }
      }
      for (const op of S.crew.slice()) while (Sim.pendingTalents(op) > 0) { const ms = Sim.legalMoves(S, 'talent').filter(function (m) { return m.kind === 'talent' && m.op === op.id; }); Sim.applyMove(S, pick(rng, ms).text); }
    }
    for (const op of S.crew) {
      if (S.wave > 0 && op.perch && rng() > 0.3) continue;
      Sim.applyMove(S, 'perch ' + op.id + ' ' + cellText(pick(rng, B.perches)));
      for (const s of S.stacks) if (s.op === op.id && !s.out && Sim.sumPieces(s.pieces)) Sim.applyMove(S, 'stack ' + s.id + ' ' + cellText(pick(rng, B.stackCells)));
    }
    for (const t of TOOLS) while (Sim.toolsLeft(S, t) > 0) {
      let done = false;
      for (let i = 0; i < 12 && !done; i++) { const c = pick(rng, B.stackCells); if (rng() < 0.6 && Sim.toolLegalAt(S, t, c)) done = Sim.applyMove(S, 'tool ' + t + ' ' + cellText(c)).ok; }
      if (!done) break;
    }
  }

  // ---- greedy: cover route cells near the intel spots; walls on route cells
  function weights(S) {
    const w = {}, onRoute = {};
    for (const u of Sim.wavePlan(S, S.wave)) {
      const n = u.path.length;
      for (let i = 0; i < n; i++) { const k = key(u.path[i]); w[k] = (w[k] || 0) + (1 + i / n); onRoute[k] = (onRoute[k] || 0) + 1; }
    }
    return { w: w, onRoute: onRoute, cov: {} };
  }
  function cover(W, c, r) {
    const ck = c[0] + ',' + c[1] + ',' + r;
    if (!(ck in W.cov)) { let v = 0; for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) v += W.w[(c[0] + dx) + ',' + (c[1] + dy)] || 0; W.cov[ck] = v; }
    return W.cov[ck];
  }
  function cellScore(W, c, s) {
    const cov = cover(W, c, 2), p = s.pieces;
    return (p.ATTACK || 0) * cov + (p.DEFEND ? 3 * (W.onRoute[key(c)] || 0) * cov / 4 : 0) + (p.STATUS || 0) * cov * 0.6 + (p.HEAL || 0) * 0.5;
  }
  function nearCells(B, p, r) {
    B._win = B._win || {};
    const ck = p[0] + ',' + p[1] + ',' + r;
    if (B._win[ck]) return B._win[ck];
    const out = [];
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) { const c = [p[0] + dx, p[1] + dy]; if (B.stackSet[key(c)]) { c.k = key(c); out.push(c); } }
    return (B._win[ck] = out);
  }
  function greedyPlace(S, onlyUnplaced, skip) {
    const B = Sim.board(S.layout), W = weights(S), blocked = Sim.blockedCells(S, S.wave);
    for (const t of S.tools) if (t.kind !== 'slow') for (const c of t.cells) blocked[key(c)] = 1;
    for (const op of S.crew) {
      const mine = S.stacks.filter(function (s) { return s.op === op.id && !s.out && Sim.sumPieces(s.pieces); });
      if (!mine.length || (skip && skip[op.id])) continue;
      if (onlyUnplaced && op.perch && mine.every(function (s) { return s.cell; })) continue;
      let best = null;
      const taken0 = {};
      S.stacks.forEach(function (s) { if (s.cell && s.op !== op.id) taken0[key(s.cell)] = 1; });
      const val = mine.map(function (s) { const d = {}; for (const c of B.stackCells) { const k = key(c); if (!taken0[k] && !blocked[k]) d[k] = cellScore(W, c, s); } return d; });
      const r = Sim.opReach(op);
      for (const p of B.perches) {
        if (S.crew.some(function (o) { return o.perch && cheb(o.perch, p) === 0 && o.id !== op.id; })) continue;
        const taken = {}, win = nearCells(B, p, r);
        let tot = 0; const plan = [];
        for (let si = 0; si < mine.length; si++) {
          let bc = null, bs = -1;
          for (const c of win) { const k = c.k, v = val[si][k]; if (v === undefined || taken[k]) continue; if (v > bs) { bs = v; bc = c; } }
          if (!bc) { tot -= 1000; continue; }
          taken[key(bc)] = 1; tot += bs; plan.push([mine[si].id, bc]);
        }
        if (!best || tot > best.tot) best = { tot: tot, p: p, plan: plan };
      }
      if (!best) continue;
      if (!(op.perch && cheb(op.perch, best.p) === 0)) Sim.applyMove(S, 'perch ' + op.id + ' ' + cellText(best.p));
      for (const pl of best.plan) Sim.applyMove(S, 'stack ' + pl[0] + ' ' + cellText(pl[1]));
    }
  }
  function greedyBrief(S, opts) {
    if (S.wave !== 0) return;
    opts = opts || {};
    if (opts.pkg) buyPackage(S, opts.pkg);
    else {
      bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === 'bot'; });
      const bt = mostPiecesType(S);
      bonusMove(S, function (m) { return m.kind === 'bonus' && m.what === 'boost' && m.type === bt; });
    }
    const pref = { GUNNER: 'mark', SAPPER: 'thorns', FIXER: 'heal', HACKER: 'virus' };
    for (const op of S.crew.slice()) while (Sim.pendingTalents(op) > 0) if (!bonusMove(S, function (m) { return m.kind === 'talent' && m.op === op.id && m.talent === pref[op.cls]; })) bonusMove(S, function (m) { return m.kind === 'talent' && m.op === op.id; });
  }

  // ---- scoring by one exact wave rollout
  function score(S) {
    const T = Sim.clone(S), hp0 = T.stacks.reduce(function (a, s) { return a + (s.out ? 0 : s.hp); }, 0);
    Sim.playWave(T, false);
    const hp1 = T.stacks.reduce(function (a, s) { return a + (s.out ? 0 : s.hp); }, 0);
    const broken = T.stacks.filter(function (s) { return s.out; }).length;
    return -1000 * (T.pulls - S.pulls) - 40 * broken + (hp1 - hp0) * 1.5 + hp1 * 0.3;
  }
  // ---- seal (R5): a DEFEND blocks only its own cell, so two DEFEND stacks, one per lane of a road, stop the wave.
  // The planner tries every such pair on a sample of the route cells (fresh placement + greedy for the rest) and keeps it when the rollout says so.
  function lanePairs(S) {
    const B = Sim.board(S.layout), seen = {}, pairs = [];
    for (const u of Sim.wavePlan(S, S.wave)) for (let i = 1; i + 2 < u.path.length; i++) {
      const a = u.path[i], b = u.path[i + 1];
      if (B.ch(a) !== '.' && B.ch(a) !== 'I') continue;
      const dx = b[0] - a[0], dy = b[1] - a[1];
      for (const d of [[-dy, dx], [dy, -dx]]) {
        const q = [a[0] + d[0], a[1] + d[1]];
        if (B.ch(q) !== '.' && B.ch(q) !== 'I') continue;
        const k = [key(a), key(q)].sort().join('|');
        if (seen[k]) continue;
        seen[k] = 1; pairs.push([a, q]);
      }
    }
    return pairs;
  }
  function perchFor(T, op, cells) {
    return Sim.board(T.layout).perches.find(function (p) {
      return !T.crew.some(function (o) { return o.perch && cheb(o.perch, p) === 0; }) && cells.every(function (c) { return cheb(p, c) <= Sim.opReach(op); });
    });
  }
  function trySeal(S) {
    const defs = S.stacks.filter(function (s) { return !s.out && s.pieces.DEFEND > 0; });
    if (defs.length < 2) return null;
    const all = lanePairs(S), step = Math.max(1, Math.floor(all.length / 3)), W = weights(S), B = Sim.board(S.layout);
    let best = null;
    for (let pi = 0; pi < all.length; pi += step) {
      const pr = all[pi];
      for (let i = 0; i < defs.length; i++) for (let j = i + 1; j < defs.length; j++) {
        const T = Sim.clone(S);
        for (const o of T.crew) o.perch = null;
        for (const q of T.stacks) q.cell = null;
        const s1 = T.stacks.find(function (q) { return q.id === defs[i].id; }), s2 = T.stacks.find(function (q) { return q.id === defs[j].id; });
        const o1 = Sim.opById(T, s1.op), o2 = Sim.opById(T, s2.op);
        const p1 = perchFor(T, o1, [pr[0]]);
        if (!p1) continue;
        o1.perch = p1; s1.cell = pr[0];
        const p2 = o2 === o1 ? (cheb(p1, pr[1]) <= Sim.opReach(o2) ? p1 : null) : perchFor(T, o2, [pr[1]]);
        if (!p2) continue;
        o2.perch = p2; s2.cell = pr[1];
        const skip = {}; skip[o1.id] = 1; skip[o2.id] = 1;
        // the sealing operatives' other stacks stand in their perch reach, best cell first
        for (const o of [o1, o2]) for (const q of T.stacks) if (q.op === o.id && !q.out && !q.cell && Sim.sumPieces(q.pieces)) {
          const cs = nearCells(B, o.perch, Sim.opReach(o)).filter(function (c) { return Sim.stackLegalAt(T, q.id, c); }).sort(function (a, b) { return cellScore(W, b, q) - cellScore(W, a, q); });
          if (cs.length) Sim.applyMove(T, 'stack ' + q.id + ' ' + cellText(cs[0]));
        }
        greedyPlace(T, false, skip);
        const sc = score(T);
        if (!best || sc > best.sc) best = { sc: sc, T: T };
      }
    }
    return best;
  }
  function sealPlan(S) {
    const b = trySeal(S);
    if (!b) return;
    if (b.sc > score(S)) { S.crew = b.T.crew; S.stacks = b.T.stacks; }
  }

  // ---- funnel tools (R6): candidate cells at 35 / 50 / 65 % of each route, tried against a greedy placement, kept when the rollout says so
  function toolCandidates(S, kind) {
    const out = [], seen = {};
    for (const u of Sim.wavePlan(S, S.wave)) for (const f of [0.35, 0.5, 0.65]) {
      const c = u.path[Math.floor(u.path.length * f)], k = key(c);
      if (seen[k]) continue;
      seen[k] = 1;
      if (Sim.toolLegalAt(S, kind, c)) out.push(c);
    }
    return out.slice(0, 7);
  }
  function placeTools(S) {
    for (const t of S.tools.slice()) Sim.applyMove(S, 'tool off ' + cellText(t.cell));
    for (const kind of TOOLS) while (Sim.toolsLeft(S, kind) > 0) {
      const cands = [null].concat(toolCandidates(S, kind));
      let best = null;
      for (const c of cands) {
        const T = Sim.clone(S);
        if (c) Sim.applyMove(T, 'tool ' + kind + ' ' + cellText(c));
        greedyPlace(T, false);
        const sc = score(T);
        if (!best || sc > best.sc) best = { sc: sc, c: c };
      }
      if (!best.c) break;
      Sim.applyMove(S, 'tool ' + kind + ' ' + cellText(best.c));
    }
  }

  // ---- smart: greedy start, then hill-climb on exact one-wave rollouts of the real rules
  function randomRelocate(T, rng) {
    const op = pick(rng, T.crew), B = Sim.board(T.layout);
    const mine = T.stacks.filter(function (s) { return s.op === op.id && !s.out && Sim.sumPieces(s.pieces); });
    const anchor = (mine.find(function (s) { return s.cell; }) || {}).cell || op.perch;
    if (anchor && (rng() < 0.5 || !op.perch)) {
      const ps = B.perches.filter(function (p) { return cheb(p, anchor) <= Sim.opReach(op) + 1; });
      if (ps.length) Sim.applyMove(T, 'perch ' + op.id + ' ' + cellText(pick(rng, ps)));
    }
    for (const s of mine) if (!s.cell || rng() < 0.7) {
      const base = s.cell || op.perch || pick(rng, B.stackCells);
      const cs = nearCells(B, base, 3).filter(function (c) { return Sim.stackLegalAt(T, s.id, c); });
      if (cs.length) Sim.applyMove(T, 'stack ' + s.id + ' ' + cellText(pick(rng, cs)));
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
    placeTools(S);
    greedyPlace(S, false);          // the re-place step: every defender and stack is placed again for THIS wave's routes
    sealPlan(S);                    // R5: or two DEFEND stacks across both lanes of a road, when the rollout likes it more
  }
  // ---- synergies (R7): for each pair of stacks that WOULD form a synergy if they stood within synRange, try moving the second one
  // beside the first (best route-coverage cells first, perch moved to keep its buff) and keep the move when the exact rollout likes it.
  function potentialLinks(S) {
    const keep = LV.synRange; LV.synRange = 99;
    try { return Sim.synLinks(S); } finally { LV.synRange = keep; }
  }
  function synergyPlan(S, tries) {
    const B = Sim.board(S.layout), W = weights(S);
    let cur = score(S);
    for (const L of potentialLinks(S)) {
      if (Sim.synLinks(S).some(function (x) { return x.id === L.id && x.a === L.a && x.b === L.b; })) continue;
      const p = S.stacks.find(function (q) { return q.id === L.a; });
      for (const mover of [L.b, L.a]) {
        const anchor = mover === L.b ? L.a : L.b;
        const ps = S.stacks.find(function (q) { return q.id === anchor; });
        const q0 = S.stacks.find(function (q) { return q.id === mover; });
        if (!ps || !ps.cell || !q0) continue;
        const cs = nearCells(B, ps.cell, LV.synRange).filter(function (c) { return Sim.stackLegalAt(S, mover, c); })
          .sort(function (a, b) { return cellScore(W, b, q0) - cellScore(W, a, q0); }).slice(0, tries || 5);
        let best = null;
        for (const c of cs) {
          const T = Sim.clone(S), op = Sim.opById(T, q0.op);
          if (!op.perch || cheb(op.perch, c) > Sim.opReach(op)) { const pc = perchFor(T, op, [c]); if (pc) Sim.applyMove(T, 'perch ' + op.id + ' ' + cellText(pc)); }
          Sim.applyMove(T, 'stack ' + mover + ' ' + cellText(c));
          const sc = score(T);
          if (sc > cur && (!best || sc > best.sc)) best = { sc: sc, T: T };
        }
        if (best) { cur = best.sc; S.crew = best.T.crew; S.stacks = best.T.stacks; break; }
      }
    }
  }
  function smartPlan(S, rng, iters, opts) {
    plannerPlan(S, opts);
    synergyPlan(S);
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
      else if (bot === 'greedy') { if (S.wave === 0) { greedyBrief(S, opts); placeTools(S); } greedyPlace(S, S.wave > 0); }
      else if (bot === 'planner') plannerPlan(S, opts);
      else smartPlan(S, rng, LV.smartIters || 40, opts);
      if (usage) for (const o of S.crew) if (o.perch) usage[key(o.perch)] = (usage[key(o.perch)] || 0) + 1;
      Sim.applyMove(S, 'send');
    }
    return S;
  }
  return { playRaid: playRaid, greedyPlace: greedyPlace, greedyBrief: greedyBrief, randomPlan: randomPlan, smartPlan: smartPlan,
    plannerPlan: plannerPlan, synergyPlan: synergyPlan, placeTools: placeTools, buyPackage: buyPackage, BOTS: ['random', 'greedy', 'planner', 'smart'] };
});
