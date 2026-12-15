// Balance bots for Mock O (Raid Roguelike). They play through the sim's public API (no DOM). Usage: node bal.js [deals=12] [--json] [--lev KEY=VALUE ...] [--only random|greedy|smart] [--lapse P] [--sweeps N]
// random: random rooftops and types, a random action each pause (one of the offers, a skip, the reroll). greedy: busy corridor rooftops, balanced types, takes the offer with the most strength where installations stand, a bonus for the second piece of a combo (no lookahead).
// smart: hill-climbs the layout and types with the sim as its oracle, then at each pause searches every pick (and skip, and the reroll followed by every pick) and every type change.
// Prints win rate overall and by path (HOLD / ROUT / BURN THE UPLINK), how often the pick is not the highest-rarity offer, combos live, how spread the smart bot's installations are.
// Targets (MOCKS.md Mock O): random wins under 15%; smart wins 50-90%; each path is >= 15% of smart's wins; smart's pick differs from the highest-rarity offer in most pauses.
'use strict';
const S = require('./rogue_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
/** Lower is better: a win beats everything (a quicker win is the same), else less evidence lost, then a later arrival. */
const costOf = r => r.win ? -10000 : r.lost * 1000 - r.tick;
const cost = s => costOf(S.outcome(s));
/** What a player can judge at a pause: the layout and the offers in front of them are known, the later offers are not. Mean cost over imagined later pauses (other seeds); later picks follow the default policy. */
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }

/** Every action at this pause: take one of the offers (not at the stack cap), skip, or use the reroll and then take one of the new offers. */
function actions(s) {
  const out = []; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); });
  out.push({ kind: 'skip' }); if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i });
  return out;
}
function applyAct(s, a) {
  if (a.kind === 'skip') { S.skip(s); return; }
  if (a.kind === 'reroll') S.reroll(s);
  const o = s.offers[a.i]; if (o) S.pick(s, o.id);
}
/** Corridor coverage per block: how many corp routes (every entry of the pool, every unit type) run along its streets. */
function cover(s) {
  const c = []; for (let b = 0; b < S.NB; b++) c[b] = 0;
  S.FRONTS[0].forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t, S.CACHES[0]); for (let i = 0; i + 1 < p.length; i++) S.SEGBLOCKS[S.segBetween(p[i], p[i + 1])].forEach(b => c[b]++); }));
  return c;
}
const TYPES = ['A', 'D', 'S', 'H'];
function greedyPlace(s, rnd) {
  const c = cover(s), rank = c.map((v, b) => ({ b, v: v + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  for (let i = 0; i < s.n; i++) S.place(s, rank[i], TYPES[i % 4]);
}
/** The static value of taking an offer: its strength on a type that has installations (more installations, more value), a bonus when it is the second piece of a combo, nothing when the corp buff takes the type offline. Never looks at what the sim would say. */
function offerValue(s, o) {
  const n = s.insts.filter(i => s.itype[i] === o.type && s.ops[i] !== null).length; if (!n || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str * (1 + 0.2 * Math.min(n, 3)); if (s.hackType === o.type) v -= 2;
  Object.keys(S.COMBO_PAIRS).forEach(k => { const g = S.COMBO_SIG[k], mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate))) v += 3; });
  return v;
}
const rec = { pauses: 0, notHighest: 0, picks: 0, skips: 0, rerolls: 0, convs: 0 };
/** Count what the bot did at a pause (smart only): was the action's pick the highest-rarity offer on the table? */
function note(s, a) {
  rec.pauses++; const top = Math.max.apply(null, s.offers.map(o => S.RANK[o.rar])), o = a.kind === 'skip' ? null : (a.kind === 'reroll' ? null : s.offers[a.i]);
  if (a.kind === 'skip') rec.skips++; if (a.kind === 'reroll') rec.rerolls++; if (a.kind === 'pick') rec.picks++;
  if (!o || S.RANK[o.rar] < top) rec.notHighest++;
}
const BOTS = {
  random(s, rnd) {
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i), rnd); for (let i = 0; i < s.n; i++) S.place(s, blocks[i], TYPES[Math.floor(rnd() * 4)]); S.startRaid(s);
    while (s.phase !== 'done') { const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); if (rnd() < 0.5) S.convert(s, s.insts[Math.floor(rnd() * s.n)], TYPES[Math.floor(rnd() * 4)]); S.resume(s); }
  },
  greedy(s) {
    greedyPlace(s); S.startRaid(s);
    while (s.phase !== 'done') { let best = null; s.offers.forEach((o, i) => { const v = offerValue(s, o); if (!best || v > best.v) best = { v, i }; }); if (best && best.v > 0) applyAct(s, { kind: 'pick', i: best.i }); else applyAct(s, { kind: 'skip' }); S.resume(s); }
  },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
function smart(s, rnd, o) {
  greedyPlace(s, rnd);
  // hill-climb the setup: each installation tries every type and a spread of rooftops, kept when the raid's outcome (default picks) improves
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
    const cs = actions(s).map(a => { const d = S.clone(s); applyAct(d, a); return { a, v: foresight(d) }; });
    let best = null; cs.forEach(x => { if (!best || x.v < best.v) best = x; });
    const lapse = o.lapse === undefined ? 0.4 : o.lapse; if (rnd && rnd() < lapse) best = cs[Math.floor(rnd() * cs.length)]; // a human lapse: sometimes the action is chosen without searching
    note(s, best.a); applyAct(s, best.a);
    let cv = best.v, pick = null;
    if (S.typeChangesLeft(s) > 0) s.insts.forEach(id => TYPES.forEach(t => { if (t === s.itype[id]) return; const c = S.clone(s); S.convert(c, id, t); const v = foresight(c); if (v < cv) { cv = v; pick = [id, t]; } }));
    if (pick) { S.convert(s, pick[0], pick[1]); rec.convs++; }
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
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, combos: Object.keys(s.jackFired).reduce((a, k) => a + s.jackFired[k], 0), dist: sp.dist, dense: sp.dense };
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win), by = {}; ['hold', 'rout', 'uplink'].forEach(k => { by[k] = w.filter(r => r.kind === k).length; }); const m = k => rs.reduce((a, r) => a + r[k], 0) / n; return { n, wins: w.length, rate: w.length / n, by, lost: m('lost'), combos: m('combos'), dist: m('dist'), dense: m('dense') }; }
function metrics(N, o) {
  o = o || {}; const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i); const only = o.only;
  const m = {}; ['random', 'greedy', 'smart'].forEach(b => { if (only && only !== b) return; Object.keys(rec).forEach(k => { if (b === 'smart') rec[k] = 0; }); m[b] = stats(seeds.map(sd => play(b, sd, 0, undefined, { bot: o }))); });
  if (m.smart) m.rec = Object.assign({}, rec);
  return m;
}
function targets(m) {
  const w = (m.smart && m.smart.wins) || 1, t = {};
  if (m.random) t.random = m.random.rate < 0.15; if (m.smart) { t.smart = m.smart.rate >= 0.5 && m.smart.rate <= 0.9; t.paths = ['hold', 'rout', 'uplink'].every(k => m.smart.by[k] / w >= 0.15); t.notHighest = m.rec.notHighest / m.rec.pauses > 0.5; } return t;
}
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', f = x => x.toFixed(2), m = metrics(N, o), t = targets(m), row = (n, x) => n.padEnd(7) + 'win ' + pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')  HOLD ' + x.by.hold + '  ROUT ' + x.by.rout + '  UPLINK ' + x.by.uplink + '  evidence lost ' + f(x.lost) + '  combos live/raid ' + f(x.combos) + '  spread ' + f(x.dist) + ' blocks, ' + f(x.dense) + ' in densest 2x2';
  console.log('Raid Roguelike over ' + N + ' deals (' + L.SQUAD_AT.length + ' pauses).'); ['random', 'greedy', 'smart'].forEach(b => { if (m[b]) console.log(row(b, m[b])); });
  if (m.rec) { const r = m.rec; console.log('smart pauses: ' + r.pauses + ' decisions: ' + r.picks + ' picks, ' + r.skips + ' skips, ' + r.rerolls + ' rerolls; the pick is not the highest-rarity offer in ' + pc(r.notHighest / r.pauses) + ' of pauses; ' + r.convs + ' type changes'); }
  console.log('targets: ' + [['random wins <15%', t.random], ['smart wins 50-90%', t.smart], ['each path >=15% of smart wins', t.paths], ['smart pick differs from the highest-rarity offer in most pauses', t.notHighest]].filter(x => x[1] !== undefined).map(x => x[0] + ' ' + (x[1] ? 'MET' : 'MISSED')).join('; '));
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ N, m, t }));
  return Object.keys(t).every(k => t[k]);
}
module.exports = { BOTS, play, stats, metrics, report, actions, applyAct, costOf, targets, spread };
if (require.main === module) { const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='); L[kv[0]] = JSON.parse(kv[1]); } }); const oi = raw.indexOf('--only'), si = raw.indexOf('--sweeps'), li = raw.indexOf('--lapse'); const a = raw.filter((x, i) => !x.startsWith('--') && raw[i - 1] !== '--lev' && raw[i - 1] !== '--only' && raw[i - 1] !== '--sweeps' && raw[i - 1] !== '--lapse'); const o = {}; if (oi >= 0) o.only = raw[oi + 1]; if (si >= 0) o.sweeps = +raw[si + 1]; if (li >= 0) o.lapse = +raw[li + 1]; const ok = report(+a[0] || 12, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
