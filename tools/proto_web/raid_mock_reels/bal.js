// Balance bots for Mock N (Hold and Nudge). They play through the sim's public API (no DOM). Usage: node bal.js [deals=12] [--json] [--lev KEY=VALUE ...] [--only random|greedy|smart]
// random: random rooftops and types, random holds and nudges. greedy: busy corridor rooftops, balanced types, picks the hold + nudge row with the most landed strength (no lookahead).
// smart: hill-climbs the layout and types with the sim as its oracle, then at each pause searches every hold set x nudge sequence and every type change.
// Prints win rate overall and by path (HOLD / ROUT / BURN THE UPLINK), holds used, jackpot rows chosen, how spread the smart bot's installations are, and how often its best line is not the least bad corp wedge.
// Targets (MOCKS.md Mock N): random wins under 15%; smart wins 50-90%; each path is >= 15% of smart's wins; smart's best line differs from "least bad corp wedge" in most pauses.
'use strict';
const S = require('./reels_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
/** Lower is better: a win beats everything (a quicker win is the same), else less evidence lost, then a later arrival. */
const costOf = r => r.win ? -10000 : r.lost * 1000 - r.tick;
const cost = s => costOf(S.outcome(s));
/** What a player can judge at a pause: the layout and the spin in front of them are known, the later spins are not. Mean cost over imagined later spins (other spin seeds). */
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }
/** How bad a corp wedge is for the player (the "least bad corp wedge" rule of thumb a player could apply without reading the rest of the row). */
const BAD = { LULL: 0, RUSH: 1, SIGHT: 1, ARMOR: 2, HACK: 2, REINFORCE: 3, EMP: 3 };
const badness = s => BAD[S.coreName(s.core)];

const posKey = s => S.OPR.map(o => s.pos[o]).join(',') + '/' + s.cpos;
/** Every row reachable this pause: each hold set (none, one reel, two reels) with each nudge sequence (AIM wedges extend the budget). Distinct rows keep the cheapest way (fewest holds, fewest nudges). */
function candidates(s) {
  const out = new Map(), sets = [[]]; S.OPR.forEach((a, i) => { sets.push([a]); S.OPR.forEach((b, j) => { if (j > i) sets.push([a, b]); }); });
  sets.forEach(h => {
    const base = S.clone(s); h.forEach(o => S.hold(base, o));
    (function dfs(c, seq) { const k = posKey(c), cur = out.get(k), cost = h.length * 10 + seq.length; if (!cur || cur.cost > cost) out.set(k, { holds: h, seq, cost }); if (S.nudgesLeft(c) <= 0) return; [1, -1].forEach(d => { const n = S.clone(c); if (S.nudge(n, d) !== '') return; dfs(n, seq.concat([d])); }); })(base, []);
  });
  return [...out.values()];
}
const applyCand = (s, c) => { c.holds.forEach(o => S.hold(s, o)); c.seq.forEach(d => S.nudge(s, d)); };
/** Corridor coverage per block: how many corp routes (every entry of the pool, every unit type) run along its streets. */
function cover(s) {
  const c = []; for (let b = 0; b < S.NB; b++) c[b] = 0;
  S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t, S.CACHES[0]); for (let i = 0; i + 1 < p.length; i++) S.SEGBLOCKS[S.segBetween(p[i], p[i + 1])].forEach(b => c[b]++); }));
  return c;
}
const TYPES = ['A', 'D', 'S', 'H'];
function greedyPlace(s, rnd) {
  const c = cover(s), van = S.SEGBLOCKS[s.van.seg] || [], rank = c.map((v, b) => ({ b, v: v + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  for (let i = 0; i < s.n; i++) S.place(s, rank[i], TYPES[i % 4]);
}
/** The static value of the row if it landed: strength of the wedge on every type that has installations, minus the corp wedge's badness. Never counts what a sim would say. */
function lineValue(s) { let v = 0; TYPES.forEach(t => { const n = s.insts.filter(i => s.itype[i] === t && s.ops[i] !== null).length; if (n && !(s.hackType === t)) v += S.reelRows(s, S.ringOfType(s, t))[1].str * (1 + 0.2 * Math.min(n, 3)); }); v += 2 * S.jackpots(s).length; v -= badness(s); return v; }
const rec = { pauses: 0, holds: 0, holdPauses: 0, jackChosen: 0, jackAvail: 0, notLeastBad: 0, jackRows: 0, rows: 0 };
const BOTS = {
  random(s, rnd) {
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i), rnd); for (let i = 0; i < s.n; i++) S.place(s, blocks[i], TYPES[Math.floor(rnd() * 4)]); S.startRaid(s);
    while (s.phase !== 'done') { const hs = Math.floor(rnd() * 3); shuffle(S.OPR, rnd).slice(0, hs).forEach(o => S.hold(s, o)); const k = Math.floor(rnd() * 4); for (let i = 0; i < k; i++) S.nudge(s, rnd() < 0.5 ? 1 : -1); if (rnd() < 0.5) S.convert(s, s.insts[Math.floor(rnd() * s.n)], TYPES[Math.floor(rnd() * 4)]); S.resume(s); }
  },
  greedy(s) {
    greedyPlace(s); S.startRaid(s);
    while (s.phase !== 'done') { let best = null; candidates(s).forEach(r => { const c = S.clone(s); applyCand(c, r); const v = lineValue(c); if (!best || v > best.v) best = { v, c: r }; }); applyCand(s, best.c); S.resume(s); }
  },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
function smart(s, rnd, o) {
  greedyPlace(s, rnd);
  // hill-climb the setup: each installation tries every type and a spread of rooftops, kept when the raid's outcome (default pauses) improves
  const free = () => { const used = new Set(s.insts.map(i => s.ops[i])); return Array.from({ length: S.NB }, (_, b) => b).filter(b => !used.has(b)); };
  const sweeps = o.sweeps === undefined ? 1 : o.sweeps, tryN = o.tryBlocks === undefined ? 5 : o.tryBlocks;
  let base = foresight(s);
  for (let sw = 0; sw < sweeps; sw++) {
    let changed = false;
    shuffle(s.insts.slice(), rnd || (() => 0.5)).forEach(id => {
      const b0 = s.ops[id], t0 = s.itype[id]; let best = base, pick = null;
      TYPES.forEach(t => { if (t === t0) return; const c = S.clone(s); c.itype[id] = t; const v = foresight(c); if (v < best) { best = v; pick = { b: b0, t }; } });
      shuffle(free(), rnd || (() => 0.5)).slice(0, tryN).forEach(b => TYPES.forEach(t => { const c = S.clone(s); c.ops[id] = b; c.itype[id] = t; const v = foresight(c); if (v < best) { best = v; pick = { b, t }; } }));
      if (pick) { s.ops[id] = pick.b; s.itype[id] = pick.t; base = best; changed = true; }
    });
    if (!changed) break;
  }
  S.startRaid(s);
  while (s.phase !== 'done') {
    const cs = candidates(s).map(c => { const d = S.clone(s); applyCand(d, c); return { c, d, v: foresight(d), bad: badness(d), jack: S.jackpots(d).length }; });
    let best = null; cs.forEach(x => { if (!best || x.v < best.v) best = x; });
    const lapse = o.lapse === undefined ? 0.4 : o.lapse; if (rnd && rnd() < lapse) best = cs[Math.floor(rnd() * cs.length)]; // a human lapse: sometimes the row is picked without searching
    const minBad = Math.min.apply(null, cs.map(x => x.bad));
    rec.pauses++; rec.holds += best.c.holds.length; if (best.c.holds.length) rec.holdPauses++; if (best.jack) rec.jackChosen++; rec.jackAvail += cs.some(x => x.jack) ? 1 : 0; if (best.bad > minBad) rec.notLeastBad++; rec.rows += cs.length; rec.jackRows += cs.filter(x => x.jack).length;
    applyCand(s, best.c);
    let cv = best.v, pick = null;
    s.insts.forEach(id => TYPES.forEach(t => { if (t === s.itype[id]) return; const c = S.clone(s); S.convert(c, id, t); const v = foresight(c); if (v < cv) { cv = v; pick = [id, t]; } }));
    if (pick) S.convert(s, pick[0], pick[1]);
    S.resume(s);
  }
}
/** How spread out the installations are: mean pairwise block distance (in blocks), and how many sit in the densest 2x2. */
function spread(s) {
  const ps = s.insts.map(i => [Math.floor(s.ops[i] / S.NBC), s.ops[i] % S.NBC]); let d = 0, n = 0; for (let i = 0; i < ps.length; i++) for (let j = i + 1; j < ps.length; j++) { d += Math.abs(ps[i][0] - ps[j][0]) + Math.abs(ps[i][1] - ps[j][1]); n++; }
  return { dist: d / n, dense: S.densest2x2(s).length };
}
function play(name, seed, variant, decks, opts) {
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1); BOTS[name](s, rnd, opts && opts.bot); const sp = spread(s);
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, jackpots: Object.keys(s.jackFired).reduce((a, k) => a + s.jackFired[k], 0), dist: sp.dist, dense: sp.dense };
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win), by = {}; ['hold', 'rout', 'uplink'].forEach(k => { by[k] = w.filter(r => r.kind === k).length; }); const m = k => rs.reduce((a, r) => a + r[k], 0) / n; return { n, wins: w.length, rate: w.length / n, by, lost: m('lost'), jackpots: m('jackpots'), dist: m('dist'), dense: m('dense') }; }
function metrics(N, o) {
  o = o || {}; const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i), 0; const only = o.only;
  const m = {}; ['random', 'greedy', 'smart'].forEach(b => { if (only && only !== b) return; Object.keys(rec).forEach(k => { if (b === 'smart') rec[k] = 0; }); m[b] = stats(seeds.map(sd => play(b, sd, 0, undefined, { bot: o }))); });
  if (m.smart) m.rec = Object.assign({}, rec);
  return m;
}
function targets(m) {
  const w = (m.smart && m.smart.wins) || 1, t = {};
  if (m.random) t.random = m.random.rate < 0.15; if (m.smart) { t.smart = m.smart.rate >= 0.5 && m.smart.rate <= 0.9; t.paths = ['hold', 'rout', 'uplink'].every(k => m.smart.by[k] / w >= 0.15); t.notLeastBad = m.rec.notLeastBad / m.rec.pauses > 0.5; } return t;
}
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', f = x => x.toFixed(2), m = metrics(N, o), t = targets(m), row = (n, x) => n.padEnd(7) + 'win ' + pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')  HOLD ' + x.by.hold + '  ROUT ' + x.by.rout + '  UPLINK ' + x.by.uplink + '  evidence lost ' + f(x.lost) + '  jackpots/raid ' + f(x.jackpots) + '  spread ' + f(x.dist) + ' blocks, ' + f(x.dense) + ' in densest 2x2';
  console.log('Hold and Nudge over ' + N + ' deals (' + L.SQUAD_AT.length + ' pauses).'); ['random', 'greedy', 'smart'].forEach(b => { if (m[b]) console.log(row(b, m[b])); });
  if (m.rec) { const r = m.rec; console.log('smart pauses: holds used ' + f(r.holds / r.pauses) + ' per pause (' + pc(r.holdPauses / r.pauses) + ' of pauses use a hold); jackpot row chosen in ' + pc(r.jackChosen / r.pauses) + ' of pauses (one was reachable in ' + pc(r.jackAvail / r.pauses) + '; ' + pc(r.jackRows / r.rows) + ' of reachable rows are jackpots); best line is not the least bad corp wedge in ' + pc(r.notLeastBad / r.pauses) + ' of ' + r.pauses + ' pauses'); }
  console.log('targets: ' + [['random wins <15%', t.random], ['smart wins 50-90%', t.smart], ['each path >=15% of smart wins', t.paths], ['best line differs from least-bad corp wedge in most pauses', t.notLeastBad]].filter(x => x[1] !== undefined).map(x => x[0] + ' ' + (x[1] ? 'MET' : 'MISSED')).join('; '));
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ N, m, t }));
  return Object.keys(t).every(k => t[k]);
}
module.exports = { BOTS, play, stats, metrics, report, candidates, costOf, targets, spread };
if (require.main === module) { const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='); L[kv[0]] = JSON.parse(kv[1]); } }); const oi = raw.indexOf('--only'), si = raw.indexOf('--sweeps'), li = raw.indexOf('--lapse'); const a = raw.filter((x, i) => !x.startsWith('--') && raw[i - 1] !== '--lev' && raw[i - 1] !== '--only' && raw[i - 1] !== '--sweeps' && raw[i - 1] !== '--lapse'); const o = {}; if (oi >= 0) o.only = raw[oi + 1]; if (si >= 0) o.sweeps = +raw[si + 1]; if (li >= 0) o.lapse = +raw[li + 1]; const ok = report(+a[0] || 12, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
