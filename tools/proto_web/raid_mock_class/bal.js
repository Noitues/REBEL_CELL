// Balance bots for Mock P (Class Installations). They play through the sim's public API (no DOM). Usage: node bal.js [deals=12] [--json] [--lev KEY=VALUE ...] [--only random|greedy|counter|smart] [--lapse P] [--sweeps N]
// random: random rooftops, a random action each pause (an offer, a skip, the reroll) and random moves.
// greedy: THE HUMAN PROXY. It uses only what the screen shows (the drawn routes, the entries, the announced corp buff, the offers, its own build). No clone, no outcome, no lookahead. Its rules (also the README's "how to win" tips):
//   1. Barricade the choke: each SAPPER stands beside the street the most drawn routes share and walls it (the sim aims at the busiest free street of its zone; routes redraw after each placement).
//   2. Gunners cover the streets those routes share (and the barricades), so a held unit is pinned.
//   3. Hackers stand at junctions where drawn routes split or meet, so the spoof has a branch to send a unit down.
//   4. Fixers stand near the site, so they scrub while the street is quiet and mend the last barricades.
//   5. At each pause move up to 2 installations that no drawn route passes onto the streets the next squad's drawn route uses.
//   6. Take the offer that completes a combo (its mate family is already owned on a class that has an installation), else the strongest offer; do not take an upgrade for a class the announced corp HACK will switch off.
// counter: the same greedy bot with a counter-built crew: it reads the briefing (the corp type most units are) and puts 4 levels on the class that beats that type x2, 1 on the class that type resists, 2 and 1 on the others (still 8 installations); no other change, no lookahead.
// smart: an ORACLE (a ceiling, not a human): hill-climbs the layout with the sim as its oracle, then at each pause searches every pick, skip, reroll and a sample of moves.
// Prints win rate overall and by path, moves used, pick-not-highest-rarity, the tick the first unit passes the backline, spread.
// Targets (coordinator 2026-12-14): random under 15%, greedy 40-70%, smart oracle 70-95% (a ceiling only); each path >=15% of smart's wins; smart uses moves in most pauses; smart's pick differs from the highest-rarity offer in most pauses.
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const costOf = r => r.win ? -10000 : r.lost * 1000 - r.tick;
const cost = s => costOf(S.outcome(s));
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }

function actions(s) {
  const out = []; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); });
  out.push({ kind: 'skip' }); if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i });
  return out;
}
function applyAct(s, a) { if (a.kind === 'skip') { S.skip(s); return; } if (a.kind === 'reroll') S.reroll(s); const o = s.offers[a.i]; if (o) S.pick(s, o.id); }
const CLASSES = ['SAPPER', 'GUNNER', 'HACKER', 'FIXER'];

// ---- what the screen shows: street use by the drawn routes, per block ----
function useSeg(s) { const u = {}; S.squadRoutes(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); u[sg] = (u[sg] || 0) + 1; } }); return u; }
function useBlock(s, use) { const c = []; for (let b = 0; b < S.NB; b++) c[b] = S.BLOCKSEGS[b].reduce((a, sg) => a + (use[sg] || 0), 0); return c; }
function freeBlocks(s) { const used = new Set(s.insts.map(i => s.ops[i])); return Array.from({ length: S.NB }, (_, b) => b).filter(b => !used.has(b)); }
/** Nodes where two drawn routes split or meet (a junction a hacker can spoof at): count of distinct next / previous nodes. */
function junctionBlocks(s) {
  const nx = {}; S.squadRoutes(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { (nx[r.nodes[k]] = nx[r.nodes[k]] || new Set()).add(r.nodes[k + 1]); (nx[r.nodes[k + 1]] = nx[r.nodes[k + 1]] || new Set()).add(-1 - r.nodes[k]); } });
  const score = []; for (let b = 0; b < S.NB; b++) score[b] = 0;
  Object.keys(nx).forEach(n => { if (nx[n].size >= 3) S.BLOCKSEGS.forEach((ss, b) => { if (ss.some(sg => S.SEGBY[sg].a === +n || S.SEGBY[sg].b === +n)) score[b]++; }); });
  return score;
}
function siteBlocks(s) { const c = []; for (let b = 0; b < S.NB; b++) c[b] = S.BLOCKSEGS[b].some(sg => S.SEGBY[sg].a === S.CACHES[0] || S.SEGBY[sg].b === S.CACHES[0]) ? 1 : 0; return c; }
function bestFree(s, score) { return freeBlocks(s).map(b => ({ b, v: score(b) })).sort((x, y) => y.v - x.v || x.b - y.b)[0].b; }
/** The human's setup, following the rules above. Walls are aimed by the sim to the busiest free street of the sapper's zone after each placement (the routes redraw in between). */
function humanSetup(s) {
  for (let k = 0; k < s.levels.SAPPER; k++) { const use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => use[b] * 10 - Math.abs(Math.floor(b / S.NBC) - 3)), 'SAPPER'); }
  for (let k = 0; k < s.levels.GUNNER; k++) { const use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => use[b] * 10 + (S.BLOCKSEGS[b].some(sg => s.blocks[sg]) ? 15 : 0) - b * 0.01), 'GUNNER'); }
  for (let k = 0; k < s.levels.HACKER; k++) { const jn = junctionBlocks(s), use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => jn[b] * 10 + use[b] - b * 0.01), 'HACKER'); }
  for (let k = 0; k < s.levels.FIXER; k++) { const st = siteBlocks(s), use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => st[b] * 20 + use[b] - b * 0.01), 'FIXER'); }
}
/** Move up to 2 installations (not fixers) that no drawn route reaches onto the best free street use. */
function humanMoves(s) {
  for (let m = 0; m < 2 && S.movesLeft(s) > 0; m++) {
    const use = useBlock(s, useSeg(s)), cand = s.insts.filter(i => s.cls[i] !== 'FIXER').map(i => ({ i, v: use[s.ops[i]] })).sort((x, y) => x.v - y.v || (x.i < y.i ? -1 : 1))[0];
    if (!cand) return; const to = bestFree(s, b => use[b] - b * 0.001); if (use[to] > cand.v + 2) S.move(s, cand.i, to); else return;
  }
}
function offerValue(s, o) {
  const n = s.insts.filter(i => s.itype[i] === o.type && s.ops[i] !== null).length; if (!n || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str; Object.keys(S.COMBO_PAIRS).forEach(k => { const g = S.COMBO_SIG[k], mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate) && s.insts.some(i => s.itype[i] === t && s.ops[i] !== null))) v += 10; });
  const ct = S.coreType(s.core); if (ct && s.core.indexOf('HACK') === 0 && ct === o.type) v -= 5;
  return v;
}
const rec = { pauses: 0, notHighest: 0, picks: 0, skips: 0, rerolls: 0, movePauses: 0, moves: 0 };
function note(s, a) {
  rec.pauses++; const top = Math.max.apply(null, s.offers.map(o => S.RANK[o.rar])), o = a.kind === 'pick' ? s.offers[a.i] : null;
  if (a.kind === 'skip') rec.skips++; if (a.kind === 'reroll') rec.rerolls++; if (a.kind === 'pick') rec.picks++; if (!o || S.RANK[o.rar] < top) rec.notHighest++;
}
const mrec = { greedy: { pauses: 0, movePauses: 0, moves: 0 }, random: { pauses: 0, movePauses: 0, moves: 0 } };
const BOTS = {
  random(s, rnd) {
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i), rnd); let q = 0; CLASSES.forEach(c => { for (let k = 0; k < s.levels[c]; k++) S.place(s, blocks[q++], c); }); S.startRaid(s);
    while (s.phase !== 'done') { const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); const before = s.moved; for (let k = 0; k < 2; k++) if (rnd() < 0.5) S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB)); mrec.random.pauses++; if (s.moved > before) mrec.random.movePauses++; mrec.random.moves += s.moved - before; S.resume(s); }
  },
  greedy(s) {
    humanSetup(s); S.startRaid(s);
    while (s.phase !== 'done') {
      let best = null; s.offers.forEach((o, i) => { const v = offerValue(s, o); if (!best || v > best.v) best = { v, i }; });
      if (best && best.v > 0) applyAct(s, { kind: 'pick', i: best.i }); else applyAct(s, { kind: 'skip' });
      const before = s.moved; humanMoves(s); mrec.greedy.pauses++; if (s.moved > before) mrec.greedy.movePauses++; mrec.greedy.moves += s.moved - before; S.resume(s);
    }
  },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
BOTS.counter = BOTS.greedy;
/** The counter-built crew's levels for a deal: beater 4, resisted 1, the other two 2 and 1 (by class order). */
function counterLevels(seed) { const d = S.dominant(seed), lv = {}, beat = S.beaterClass(d), res = S.resistClass(d), others = S.OPR.filter(c => c !== beat && c !== res); lv[beat] = 4; lv[res] = 1; lv[others[0]] = 2; lv[others[1]] = 1; return lv; }
function smart(s, rnd, o) {
  humanSetup(s);
  const sweeps = o.sweeps === undefined ? 1 : o.sweeps, tryN = o.tryBlocks === undefined ? 5 : o.tryBlocks; let base = foresight(s);
  for (let sw = 0; sw < sweeps; sw++) {
    let changed = false;
    shuffle(s.insts.slice(), rnd || (() => 0.5)).forEach(id => {
      const b0 = s.ops[id]; let best = base, pick = null;
      shuffle(freeBlocks(s), rnd || (() => 0.5)).slice(0, tryN).forEach(b => { const c = S.clone(s); c.ops[id] = b; c.wallTarget[id] = null; S.plantWalls(c); S.refresh(c); const v = foresight(c); if (v < best) { best = v; pick = b; } });
      if (pick !== null) { s.ops[id] = pick; s.wallTarget[id] = null; S.plantWalls(s); S.refresh(s); base = best; changed = true; }
    });
    if (!changed) break;
  }
  S.startRaid(s);
  while (s.phase !== 'done') {
    const cs = actions(s).map(a => { const d = S.clone(s); applyAct(d, a); return { a, v: foresight(d) }; });
    let best = null; cs.forEach(x => { if (!best || x.v < best.v) best = x; });
    const lapse = o.lapse === undefined ? 0.4 : o.lapse; if (rnd && rnd() < lapse) best = cs[Math.floor(rnd() * cs.length)];
    note(s, best.a); applyAct(s, best.a);
    let cv = foresight(s), mv = 0;
    for (let m = 0; m < 2 && S.movesLeft(s) > 0; m++) {
      let pick = null; const frees = shuffle(freeBlocks(s), rnd || (() => 0.5)).slice(0, 6);
      s.insts.forEach(id => frees.forEach(b => { const c = S.clone(s); S.move(c, id, b); const v = foresight(c); if (v < cv) { cv = v; pick = [id, b]; } }));
      if (!pick) break; S.move(s, pick[0], pick[1]); mv++;
    }
    if (!mv) { const c = S.clone(s); humanMoves(c); if (c.moved > 0 && foresight(c) <= cv) { humanMoves(s); mv = s.moved; } }
    rec.moves += mv; if (mv) rec.movePauses++;
    S.resume(s);
  }
}
function spread(s) {
  const ps = s.insts.map(i => [Math.floor(s.ops[i] / S.NBC), s.ops[i] % S.NBC]); let d = 0, n = 0; for (let i = 0; i < ps.length; i++) for (let j = i + 1; j < ps.length; j++) { d += Math.abs(ps[i][0] - ps[j][0]) + Math.abs(ps[i][1] - ps[j][1]); n++; }
  return { dist: d / n, dense: S.densest2x2(s).length };
}
function play(name, seed, variant, decks, opts) {
  if (name === 'counter') opts = Object.assign({}, opts, { levels: counterLevels(seed) });
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1); BOTS[name](s, rnd, opts && opts.bot); const sp = spread(s);
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, arrival: s.arrival, combos: Object.keys(s.jackFired).reduce((a, k) => a + s.jackFired[k], 0), spoofs: s.spoofs || 0, broke: s.brokeN || 0, units: s.units.length, dist: sp.dist, dense: sp.dense };
}
function stats(rs) {
  const n = rs.length, w = rs.filter(r => r.win), by = {}; ['hold', 'rout', 'uplink'].forEach(k => { by[k] = w.filter(r => r.kind === k).length; }); const m = k => rs.reduce((a, r) => a + r[k], 0) / n;
  const arr = rs.filter(r => r.arrival !== null && r.arrival !== undefined).map(r => r.arrival);
  return { n, wins: w.length, rate: w.length / n, by, lost: m('lost'), combos: m('combos'), spoofs: m('spoofs'), broke: m('broke'), units: m('units'), dist: m('dist'), dense: m('dense'), firstArr: arr.length ? Math.min.apply(null, arr) : null, arrN: arr.length, arrMean: arr.length ? arr.reduce((a, x) => a + x, 0) / arr.length : null };
}
function metrics(N, o) {
  o = o || {}; const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i); const only = o.only, m = {};
  ['random', 'greedy', 'counter', 'smart'].forEach(b => { if (only && only !== b) return; if (b === 'smart') Object.keys(rec).forEach(k => { rec[k] = 0; }); m[b] = stats(seeds.map(sd => play(b, sd, 0, undefined, { bot: o }))); });
  if (m.smart) m.rec = Object.assign({}, rec); m.mrec = JSON.parse(JSON.stringify(mrec));
  return m;
}
function targets(m) {
  const w = (m.smart && m.smart.wins) || 1, t = {};
  if (m.random) t.random = m.random.rate < 0.15; if (m.greedy) t.greedy = m.greedy.rate >= 0.4 && m.greedy.rate <= 0.7; if (m.greedy && m.counter) t.counter = m.counter.rate > m.greedy.rate;
  if (m.smart) { t.smart = m.smart.rate >= 0.7 && m.smart.rate <= 0.95; t.paths = ['hold', 'rout', 'uplink'].every(k => m.smart.by[k] / w >= 0.15); t.notHighest = m.rec.notHighest / m.rec.pauses > 0.5; t.moves = m.rec.movePauses / m.rec.pauses > 0.5; }
  return t;
}
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', f = x => x.toFixed(2), m = metrics(N, o), t = targets(m);
  const row = (n, x) => n.padEnd(8) + 'win ' + pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')  HOLD ' + x.by.hold + '  ROUT ' + x.by.rout + '  UPLINK ' + x.by.uplink + '  evidence lost ' + f(x.lost) + '  combos/raid ' + f(x.combos) + '  spoofs/raid ' + f(x.spoofs) + '  units broken/raid ' + f(x.broke) + ' of ' + f(x.units) + '  first unit passes the backline: ' + (x.firstArr === null ? 'never' : 'earliest tick ' + x.firstArr + ', mean ' + f(x.arrMean) + ' over ' + x.arrN + ' raids') + '  spread ' + f(x.dist) + ' blocks, ' + f(x.dense) + ' in densest 2x2';
  console.log('Class Installations over ' + N + ' deals (' + L.SQUAD_AT.length + ' pauses).'); ['random', 'greedy', 'counter', 'smart'].forEach(b => { if (m[b]) console.log(row(b, m[b])); });
  ['greedy', 'random'].forEach(b => { const r = m.mrec[b]; if (m[b] && r.pauses) console.log(b + ' moves: ' + r.moves + ' in ' + r.movePauses + ' of ' + r.pauses + ' pauses'); });
  if (m.rec) { const r = m.rec; console.log('smart pauses: ' + r.pauses + ' decisions: ' + r.picks + ' picks, ' + r.skips + ' skips, ' + r.rerolls + ' rerolls; the pick is not the highest-rarity offer in ' + pc(r.notHighest / r.pauses) + ' of pauses; moves used in ' + pc(r.movePauses / r.pauses) + ' of pauses (' + r.moves + ' moves)'); }
  console.log('targets: ' + [['random wins <15%', t.random], ['greedy (human proxy) wins 40-70%', t.greedy], ['counter-built greedy wins more than greedy', t.counter], ['smart oracle wins 70-95%', t.smart], ['each path >=15% of smart wins', t.paths], ['smart pick differs from the highest-rarity offer in most pauses', t.notHighest], ['smart uses moves in most pauses', t.moves]].filter(x => x[1] !== undefined).map(x => x[0] + ' ' + (x[1] ? 'MET' : 'MISSED')).join('; '));
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ N, m, t }));
  return Object.keys(t).every(k => t[k]);
}
module.exports = { BOTS, play, stats, metrics, report, actions, applyAct, costOf, targets, spread };
if (require.main === module) { const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='); L[kv[0]] = JSON.parse(kv[1]); } }); const oi = raw.indexOf('--only'), si = raw.indexOf('--sweeps'), li = raw.indexOf('--lapse'); const a = raw.filter((x, i) => !x.startsWith('--') && raw[i - 1] !== '--lev' && raw[i - 1] !== '--only' && raw[i - 1] !== '--sweeps' && raw[i - 1] !== '--lapse'); const o = {}; if (oi >= 0) o.only = raw[oi + 1]; if (si >= 0) o.sweeps = +raw[si + 1]; if (li >= 0) o.lapse = +raw[li + 1]; const ok = report(+a[0] || 12, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
