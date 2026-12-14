// Balance bots for Mock M (Concentric Wheels). They play through the sim's public API (no DOM). Usage: node bal.js [deals=12] [--json] [--rounds N]
// random: random rooftops and types, random nudges. greedy: busy corridor rooftops, balanced types, picks the needle line with the most strength (no lookahead).
// smart: hill-climbs the layout and types with the sim as its oracle, then at each pause searches every reachable needle line and every type change.
// Prints win rate overall and by path (HOLD / ROUT / BURN THE UPLINK), evidence lost, and the best-vs-worst nudge effect per pause.
// Targets (MOCKS.md Mock M): random wins under 15%; smart wins 50-80%; each path is >= 15% of smart's wins; best vs worst nudge changes the result in most pauses.
'use strict';
const S = require('./rings_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
/** Lower is better: a win beats everything (a quicker win is the same), else less evidence lost, then a later arrival. */
const costOf = r => r.win ? -10000 : r.lost * 1000 - r.tick;
const cost = s => costOf(S.outcome(s));
/** What a player can judge at a pause: the layout and the spin in front of them are known, the later spins are not. Mean cost over imagined later spins (other spin seeds). */
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; t += costOf(S.outcome(d)); }); return t / ALT.length; }

/** Every needle line reachable this pause with the nudge sequence that gets there (AIM wedges extend the budget). */
function reachable(s) {
  const seen = new Map(); seen.set(s.g, []);
  (function dfs(c, seq) { if (S.nudgesLeft(c) <= 0) return; [1, -1].forEach(d => { const n = S.clone(c); if (S.nudge(n, d) !== '') return; const q = seq.concat([d]); if (!seen.has(n.g) || seen.get(n.g).length > q.length) seen.set(n.g, q); dfs(n, q); }); })(s, []);
  return [...seen.entries()].map(([g, seq]) => ({ g, seq }));
}
const applySeq = (s, seq) => { seq.forEach(d => S.nudge(s, d)); };
/** Corridor coverage per block: how many corp routes (every entry, every unit type) run along its streets. */
function cover(s) {
  const c = []; for (let b = 0; b < S.NB; b++) c[b] = 0;
  S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t, S.CACHES[0]); for (let i = 0; i + 1 < p.length; i++) S.SEGBLOCKS[S.segBetween(p[i], p[i + 1])].forEach(b => c[b]++); }));
  return c;
}
const TYPES = ['A', 'D', 'S', 'H'];
function greedyPlace(s, rnd) {
  const c = cover(s), van = S.SEGBLOCKS[s.van.seg] || [], rank = c.map((v, b) => ({ b, v: v  + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  for (let i = 0; i < s.n; i++) S.place(s, rank[i], TYPES[i % 4]);
}
/** The static value of the current line: strength of every installation's wedge (never counting what a sim would say), offline and quiet wedges worth 0. */
function lineValue(s) { let v = 0; s.insts.forEach(i => { if (S.acts(s, i)) v += s.landed[i].str; }); return v; }
const BOTS = {
  random(s, rnd) {
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i), rnd); for (let i = 0; i < s.n; i++) S.place(s, blocks[i], TYPES[Math.floor(rnd() * 4)]); S.startRaid(s);
    while (s.phase !== 'done') { const k = Math.floor(rnd() * 4); for (let i = 0; i < k; i++) S.nudge(s, rnd() < 0.5 ? 1 : -1); if (rnd() < 0.5) S.convert(s, s.insts[Math.floor(rnd() * s.n)], TYPES[Math.floor(rnd() * 4)]); S.resume(s); }
  },
  greedy(s) {
    greedyPlace(s); S.startRaid(s);
    while (s.phase !== 'done') { let best = null; reachable(s).forEach(r => { const c = S.clone(s); applySeq(c, r.seq); const v = lineValue(c); if (!best || v > best.v) best = { v, seq: r.seq }; }); applySeq(s, best.seq); S.resume(s); }
  },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
function smart(s, rnd, o) {
  greedyPlace(s, rnd);
  // hill-climb the setup: each installation tries every type and a spread of rooftops, kept when the raid's outcome (default pauses) improves
  const free = () => { const used = new Set(s.insts.map(i => s.ops[i])); return Array.from({ length: S.NB }, (_, b) => b).filter(b => !used.has(b)); };
  const sweeps = o.sweeps === undefined ? 2 : o.sweeps, tryN = o.tryBlocks || 8;
  const evalLay = c => foresight(c);
  let base = evalLay(s);
  for (let sw = 0; sw < sweeps; sw++) {
    let changed = false;
    shuffle(s.insts.slice(), rnd || (() => 0.5)).forEach(id => {
      const b0 = s.ops[id], t0 = s.itype[id]; let best = base, pick = null;
      TYPES.forEach(t => { if (t === t0) return; const c = S.clone(s); c.itype[id] = t; const v = evalLay(c); if (v < best) { best = v; pick = { b: b0, t }; } });
      shuffle(free(), rnd || (() => 0.5)).slice(0, tryN).forEach(b => TYPES.forEach(t => { const c = S.clone(s); c.ops[id] = b; c.itype[id] = t; const v = evalLay(c); if (v < best) { best = v; pick = { b, t }; } }));
      if (pick) { s.ops[id] = pick.b; s.itype[id] = pick.t; base = best; changed = true; }
    });
    if (!changed) break;
  }
  S.startRaid(s);
  while (s.phase !== 'done') {
    let best = null; reachable(s).forEach(r => { const c = S.clone(s); applySeq(c, r.seq); const v = foresight(c); if (!best || v < best.v) best = { v, seq: r.seq }; });
    applySeq(s, best.seq);
    let cv = best.v, pick = null;
    s.insts.forEach(id => TYPES.forEach(t => { if (t === s.itype[id]) return; const c = S.clone(s); S.convert(c, id, t); const v = foresight(c); if (v < cv) { cv = v; pick = [id, t]; } }));
    if (pick) S.convert(s, pick[0], pick[1]);
    S.resume(s);
  }
}
function play(name, seed, variant, decks, opts) {
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1); BOTS[name](s, rnd, opts && opts.bot);
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, combos: Object.keys(s.comboFired).reduce((a, k) => a + s.comboFired[k], 0) };
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win), by = {}; ['hold', 'rout', 'uplink'].forEach(k => { by[k] = w.filter(r => r.kind === k).length; }); return { n, wins: w.length, rate: w.length / n, by, lost: rs.reduce((a, r) => a + r.lost, 0) / n, combos: rs.reduce((a, r) => a + r.combos, 0) / n }; }
/** Does the nudge choice matter? At each pause of the smart bot's raid: the best and the worst reachable line, played out with default later pauses; counts pauses where the two differ. */
function nudgeEffect(seed) {
  const s = S.newRaid(seed), rnd = rngOf(seed * 3 + 1); greedyPlace(s, rnd); S.startRaid(s); let pauses = 0, differ = 0, flip = 0;
  while (s.phase !== 'done') {
    const rs = reachable(s).map(r => { const c = S.clone(s); applySeq(c, r.seq); return { r, res: S.outcome(c), seq: r.seq }; }), b = rs.reduce((a, x) => costOf(x.res) < costOf(a.res) ? x : a), w = rs.reduce((a, x) => costOf(x.res) > costOf(a.res) ? x : a);
    pauses++; if (costOf(b.res) !== costOf(w.res) || b.res.kind !== w.res.kind) differ++; if (b.res.win !== w.res.win) flip++;
    applySeq(s, b.seq); S.resume(s);
  }
  return { pauses, differ, flip };
}
function metrics(N, o) {
  o = o || {}; const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  const m = { random: stats(seeds.map(sd => play('random', sd))), greedy: stats(seeds.map(sd => play('greedy', sd))), smart: stats(seeds.map(sd => play('smart', sd, 0, undefined, { bot: o }))) };
  let p = 0, d = 0, f = 0; seeds.forEach(sd => { const e = nudgeEffect(sd); p += e.pauses; d += e.differ; f += e.flip; }); m.nudge = { pauses: p, differ: d, flip: f, share: d / p };
  return m;
}
function targets(m) { const w = m.smart.wins || 1; return { random: m.random.rate < 0.15, smart: m.smart.rate >= 0.5 && m.smart.rate <= 0.8, paths: ['hold', 'rout', 'uplink'].every(k => m.smart.by[k] / w >= 0.15), nudge: m.nudge.share > 0.5 }; }
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', f = x => x.toFixed(2), m = metrics(N, o), t = targets(m), row = (n, x) => n.padEnd(7) + 'win ' + pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')  HOLD ' + x.by.hold + '  ROUT ' + x.by.rout + '  UPLINK ' + x.by.uplink + '  evidence lost ' + f(x.lost) + '  combos/raid ' + f(x.combos);
  console.log('Concentric Wheels over ' + N + ' deals.'); console.log(row('random', m.random)); console.log(row('greedy', m.greedy)); console.log(row('smart', m.smart));
  console.log('nudge: best vs worst line changes the outcome in ' + m.nudge.differ + '/' + m.nudge.pauses + ' pauses (' + pc(m.nudge.share) + '), flips win/loss in ' + m.nudge.flip);
  console.log('targets: random wins <15% ' + (t.random ? 'MET' : 'MISSED') + '; smart wins 50-80% ' + (t.smart ? 'MET' : 'MISSED') + '; each path >=15% of smart wins ' + (t.paths ? 'MET' : 'MISSED') + '; nudge matters in most pauses ' + (t.nudge ? 'MET' : 'MISSED'));
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ N, m, t }));
  return t.random && t.smart && t.paths && t.nudge;
}
module.exports = { BOTS, play, stats, metrics, report, reachable, nudgeEffect, costOf, targets };
if (require.main === module) { const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='); L[kv[0]] = JSON.parse(kv[1]); } }); const a = raw.filter((x, i) => !x.startsWith('--') && raw[i - 1] !== '--lev'); const ok = report(+a[0] || 12); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
