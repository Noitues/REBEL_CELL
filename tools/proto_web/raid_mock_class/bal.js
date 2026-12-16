// Balance bots for Mock P round 4 (Class Installations: one win, burn the evidence; burn upgrade families; power table). They play through the sim's public API (no DOM).
// Usage: node bal.js [deals=24] [--cells RIVER/LOCKDOWN,GRID/SIEGE,...] [--only random|greedy|counter|smart] [--smart N] [--power] [--power-only] [--variants picks,nopicks,...] [--smart-power N] [--json] [--lev KEY=VALUE ...] [--lapse P] [--sweeps N]
// --power prints the power table after the main table (variants: picks nopicks nocombos nobonus lv1 lv2 lv3 starter full); --power-only skips the main table.
// Every (layout x commander) cell is played with `deals` deals: 3 layouts x 4 commanders = 12 cells.
// random: random rooftops, a random pick / reroll each pause, random moves.
// greedy: THE HUMAN PROXY. It uses only what the screen shows (the drawn routes, the entries, the commander's stated rule, the offers, its own build). It may not see which DECOY route is false (the sim shows it unmarked). No clone, no outcome, no lookahead. Its rules (also the README's "how to win" tips):
//   1. Barricade the choke: each SAPPER stands beside the street the most drawn routes share and walls it (the sim aims at the busiest free street of its zone; routes redraw after each placement).
//   2. Gunners cover the streets those routes share (and the barricades), so a held unit is pinned.
//   3. Hackers stand at junctions where drawn routes split or meet, so the spoof has a branch to send a unit down.
//   4. Fixers stand near the site, so they scrub while the street is quiet and mend the last barricades.
//   5. At each pause move every installation that no drawn route reaches onto the streets the next squad's drawn route uses (moves are free).
//   6. Take the offer that completes a combo (its mate family is already owned on a class that has an installation), else a BURN family of a class it has installations of (the win is the burn finishing: SMOKE, THERMITE, WIPE, SCORCH, DRAIN), else the strongest offer.
//   7. Commander tips: LOCKDOWN: take no upgrade for the class named offline; OVERWATCH: no tip needed (it never sees the square when it places); SIEGE: wall twice; DECOY: none (it cannot tell).
//   Bonus rooftops: put a gunner or hacker on the free AMP / OVERCLOCK rooftop nearest its first choice.
// counter: the same greedy bot with a counter-built crew: it reads the briefing (the corp type most units are) and puts 4 levels on the class that beats that type x2 (informational).
// smart: an ORACLE (a ceiling, not a human): hill-climbs the layout with the sim as its oracle, then at each pause searches every pick / reroll and a sample of moves (free, unlimited).
// Targets (designer 2026-12-15, round 4): random under 10%; greedy 35-65% overall; smart 75-95% overall; with no picks greedy at most 25%; level 3 clearly above level 2.
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const costOf = r => r.win ? -10000 : r.lost * 1000 - r.tick;
const cost = s => costOf(S.outcome(s));
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }

/** The picks / rerolls a player can take now. When nothing can be taken the pick is passed. */
function actions(s) {
  const out = []; if (s.noPicks) return [{ kind: 'skip' }]; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); });
  if (s.noPicks) return [{ kind: 'skip' }];
  if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i });
  if (!out.length) out.push({ kind: 'skip' }); return out;
}
function applyAct(s, a) { if (a.kind === 'skip') { S.skip(s); return; } if (a.kind === 'reroll') S.reroll(s); const o = s.offers[a.i]; if (o && S.famCount(s, o.type, o.fam) < L.FAM_CAP) S.pick(s, o.id); else if (!s.decided) { const p = S.autoPick(s); if (p) S.pick(s, p.id); else S.skip(s); } }
const BURN_TIP = 3; // a human sees that the burn is the win: a burn family of a class with installations beats a plain upgrade of the same rarity
const CLASSES = ['SAPPER', 'GUNNER', 'HACKER', 'FIXER'];

// ---- what the screen shows: street use by the drawn routes (a false DECOY route is drawn exactly like the real ones; a crossed-out one is ignored), per block ----
const shown = s => S.squadRoutes(s).filter(r => !r.fake);
function useSeg(s) { const u = {}; shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); u[sg] = (u[sg] || 0) + 1; } }); return u; }
function useBlock(s, use) { const c = []; for (let b = 0; b < S.NB; b++) c[b] = S.validBlock(b) ? S.BLOCKSEGS[b].reduce((a, sg) => a + (use[sg] || 0), 0) : -1e9; return c; }
function freeBlocks(s) { const used = new Set(s.insts.map(i => s.ops[i])); return Array.from({ length: S.NB }, (_, b) => b).filter(b => !used.has(b) && S.validBlock(b)); }
/** Nodes where two drawn routes split or meet (a junction a hacker can spoof at): count of distinct next / previous nodes. */
function junctionBlocks(s) {
  const nx = {}; shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { (nx[r.nodes[k]] = nx[r.nodes[k]] || new Set()).add(r.nodes[k + 1]); (nx[r.nodes[k + 1]] = nx[r.nodes[k + 1]] || new Set()).add(-1 - r.nodes[k]); } });
  const score = []; for (let b = 0; b < S.NB; b++) score[b] = 0;
  Object.keys(nx).forEach(n => { if (nx[n].size >= 3) S.BLOCKSEGS.forEach((ss, b) => { if (ss.some(sg => S.SEGBY[sg].a === +n || S.SEGBY[sg].b === +n)) score[b]++; }); });
  return score;
}
function siteBlocks(s) { const c = []; for (let b = 0; b < S.NB; b++) c[b] = S.BLOCKSEGS[b].some(sg => S.SEGBY[sg].a === S.CACHES[0] || S.SEGBY[sg].b === S.CACHES[0]) ? 1 : 0; return c; }
function bestFree(s, score) { return freeBlocks(s).map(b => ({ b, v: score(b) + (s.bonus[b] ? 0.5 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b)[0].b; }
const rowOf = b => Math.floor(b / S.NBC);
/** The human's setup, following the rules above. Walls are aimed by the sim to the busiest free street of the sapper's zone after each placement (the routes redraw in between). */
function humanSetup(s) {
  const mid = Math.floor(S.NBC / 2);
  for (let k = 0; k < s.levels.SAPPER; k++) { const use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => use[b] * 10 - Math.abs(rowOf(b) - mid)), 'SAPPER'); }
  for (let k = 0; k < s.levels.GUNNER; k++) { const use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => use[b] * 10 + (S.BLOCKSEGS[b].some(sg => s.blocks[sg]) ? 15 : 0) - b * 0.01), 'GUNNER'); }
  for (let k = 0; k < s.levels.HACKER; k++) { const jn = junctionBlocks(s), use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => jn[b] * 10 + use[b] - b * 0.01), 'HACKER'); }
  for (let k = 0; k < s.levels.FIXER; k++) { const st = siteBlocks(s), use = useBlock(s, useSeg(s)); S.place(s, bestFree(s, b => st[b] * 20 + use[b] - b * 0.01), 'FIXER'); }
}
/** Moves are free: every installation (not a FIXER) that no drawn route reaches moves onto the best free street use, up to n times. */
function humanMoves(s) {
  let n = 0;
  for (let m = 0; m < s.n; m++) {
    const use = useBlock(s, useSeg(s)), cand = s.insts.filter(i => s.cls[i] !== 'FIXER').map(i => ({ i, v: use[s.ops[i]] })).sort((x, y) => x.v - y.v || (x.i < y.i ? -1 : 1))[0];
    if (!cand) return n; const to = bestFree(s, b => use[b] - b * 0.001); if (use[to] > cand.v + 2) { S.move(s, cand.i, to); n++; } else return n;
  }
  return n;
}
function offerValue(s, o) {
  const n = s.insts.filter(i => s.itype[i] === o.type && s.ops[i] !== null).length; if (!n || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str; Object.keys(S.COMBO_PAIRS).forEach(k => { const g = S.COMBO_SIG[k], mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate) && s.insts.some(i => s.itype[i] === t && s.ops[i] !== null))) v += 10; });
  if (S.BURN_FAMS.indexOf(o.fam) >= 0) v += BURN_TIP;
  if (s.cmd === 'LOCKDOWN' && s.lock && S.CLASS_TYPE[s.lock] === o.type) v -= 5;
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
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i).filter(b => S.validBlock(b)), rnd); let q = 0; CLASSES.forEach(c => { for (let k = 0; k < s.levels[c]; k++) S.place(s, blocks[q++], c); }); S.startRaid(s);
    while (s.phase !== 'done') { const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); let mv = 0; for (let k = 0; k < 2; k++) if (rnd() < 0.5 && !S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB))) mv++; mrec.random.pauses++; if (mv) mrec.random.movePauses++; mrec.random.moves += mv; S.resume(s); }
  },
  greedy(s) {
    humanSetup(s); S.startRaid(s);
    while (s.phase !== 'done') {
      if (s.noPicks) S.skip(s); else {
      let best = null; s.offers.forEach((o, i) => { const v = offerValue(s, o); if (!best || v > best.v) best = { v, i }; });
      if (best && best.v > 0) applyAct(s, { kind: 'pick', i: best.i }); else applyAct(s, { kind: 'skip' }); }
      const mv = humanMoves(s); mrec.greedy.pauses++; if (mv) mrec.greedy.movePauses++; mrec.greedy.moves += mv; S.resume(s);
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
  const climb = (st, tries) => {
    let changed = false, cv = st.base;
    shuffle(s.insts.slice(), rnd || (() => 0.5)).forEach(id => {
      let best = cv, pick = null;
      shuffle(freeBlocks(s), rnd || (() => 0.5)).slice(0, tries).forEach(b => { const c = S.clone(s); c.ops[id] = b; c.wallTarget[id] = null; S.plantWalls(c); S.refresh(c); const v = foresight(c); if (v < best) { best = v; pick = b; } });
      if (pick !== null) { s.ops[id] = pick; s.wallTarget[id] = null; S.plantWalls(s); S.refresh(s); cv = best; changed = true; st.n++; }
    });
    st.base = cv; return changed;
  };
  const st0 = { base, n: 0 }; for (let sw = 0; sw < sweeps; sw++) if (!climb(st0, tryN)) break;
  S.startRaid(s);
  while (s.phase !== 'done') {
    const cs = actions(s).map(a => { const d = S.clone(s); applyAct(d, a); return { a, v: foresight(d) }; });
    let best = null; cs.forEach(x => { if (!best || x.v < best.v) best = x; });
    const lapse = o.lapse === undefined ? 0.4 : o.lapse; if (rnd && rnd() < lapse) best = cs[Math.floor(rnd() * cs.length)];
    note(s, best.a); applyAct(s, best.a);
    const st = { base: foresight(s), n: 0 }; climb(st, 4);
    if (!st.n) { const c = S.clone(s); const k = humanMoves(c); if (k > 0 && foresight(c) <= st.base) { st.n = humanMoves(s); } }
    rec.moves += st.n; if (st.n) rec.movePauses++;
    S.resume(s);
  }
}
function spread(s) {
  const ps = s.insts.map(i => [Math.floor(s.ops[i] / S.NBC), s.ops[i] % S.NBC]); let d = 0, n = 0; for (let i = 0; i < ps.length; i++) for (let j = i + 1; j < ps.length; j++) { d += Math.abs(ps[i][0] - ps[j][0]) + Math.abs(ps[i][1] - ps[j][1]); n++; }
  return { dist: d / n, dense: S.densest2x2(s).length };
}
/** One raid by one bot. opts: layout, commander, bonus ([] = none), levels, noPicks, noCombos, bot (bot options); decks = the operatives' decks. */
function play(name, seed, variant, decks, opts) {
  opts = Object.assign({}, opts || {}); if (name === 'counter') opts.levels = counterLevels(seed);
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1); BOTS[name](s, rnd, opts.bot); const sp = spread(s);
  // the burn finish: the real tick when the burn won; when the corp arrived first, the tick the burn would have finished at the rate it had (clock plus the average bonus so far)
  const burnTick = s.result.win ? s.result.tick : Math.ceil(S.evPer() / (1 / S.scrubN() + s.scrubBonus / Math.max(1, s.result.tick)) - 1e-9);
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, burnTick, lastWave: S.waveAt(S.nWaves() - 1), arrival: s.arrival, combos: Object.keys(s.jackFired).reduce((a, k) => a + s.jackFired[k], 0), spoofs: s.spoofs || 0, broke: s.brokeN || 0, units: s.units.length, dist: sp.dist, dense: sp.dense, layout: s.layout, cmd: s.cmd };
}
const median = a => { if (!a.length) return null; const b = a.slice().sort((x, y) => x - y), m = b.length >> 1; return b.length % 2 ? b[m] : (b[m - 1] + b[m]) / 2; };
function stats(rs) {
  const n = rs.length, w = rs.filter(r => r.win); const m = k => rs.reduce((a, r) => a + r[k], 0) / n;
  const arr = rs.filter(r => r.arrival !== null && r.arrival !== undefined).map(r => r.arrival);
  return { n, wins: w.length, rate: w.length / n, lost: m('lost'), combos: m('combos'), spoofs: m('spoofs'), broke: m('broke'), units: m('units'), dist: m('dist'), dense: m('dense'), firstArr: arr.length ? Math.min.apply(null, arr) : null, arrN: arr.length, arrMean: arr.length ? arr.reduce((a, x) => a + x, 0) / arr.length : null, burnMed: median(rs.map(r => r.burnTick)), lastWave: rs.length ? rs[0].lastWave : null, byLayout: ['RIVER', 'GRID', 'PLAZA'].reduce((o, l) => { const x = rs.filter(r => r.layout === l); if (x.length) o[l] = { med: median(x.map(r => r.burnTick)), last: x[0].lastWave }; return o; }, {}) };
}
const CELLS = []; S.LAYOUT_NAMES.forEach(l => S.COMMANDERS.forEach(c => CELLS.push({ layout: l, cmd: c, key: l + '/' + c })));
function metrics(N, o) {
  o = o || {}; const only = o.only, m = { cells: {} }, bots = o.bots || ['random', 'greedy', 'smart'], cells = o.cells ? CELLS.filter(c => o.cells.indexOf(c.key) >= 0) : CELLS;
  bots.forEach(b => {
    if (only && only !== b) return; if (b === 'smart') Object.keys(rec).forEach(k => { rec[k] = 0; });
    const all = [], n = b === 'smart' && o.smart ? o.smart : N;
    cells.forEach(c => { const rs = []; for (let sd = 1; sd <= n; sd++) rs.push(play(b, sd, 0, o.decks, Object.assign({ layout: c.layout, commander: c.cmd, bot: o }, o.sim || {}))); (m.cells[c.key] = m.cells[c.key] || {})[b] = stats(rs); all.push.apply(all, rs); });
    m[b] = stats(all);
  });
  if (m.smart) m.rec = Object.assign({}, rec); m.mrec = JSON.parse(JSON.stringify(mrec)); m.cellKeys = cells.map(c => c.key);
  return m;
}
function targets(m) {
  const t = {}, ok = (x, lo, hi) => x >= lo && x <= hi;
  if (m.random) t.random = m.random.rate < 0.10;
  if (m.greedy) { t.greedy = ok(m.greedy.rate, 0.35, 0.65); t.greedyCells = m.cellKeys.every(k => ok(m.cells[k].greedy.rate, 0.25, 0.75)); }
  if (m.smart) t.smart = ok(m.smart.rate, 0.75, 0.95);
  if (m.rec && m.rec.pauses) { t.notHighest = m.rec.notHighest / m.rec.pauses > 0.5; t.moves = m.rec.movePauses / m.rec.pauses > 0.5; }
  return t;
}
/** The power table: win% of greedy and smart per variant (24 deals per layout x commander cell), plus the median burn finish tick against the last wave's tick. */
const VARIANTS = [
  { key: 'picks', name: 'picks (the base game: levels 2, combos, bonus rooftops, starter decks)', sim: {} },
  { key: 'nopicks', name: 'starting installations only (no picks)', sim: { noPicks: true } },
  { key: 'nocombos', name: 'picks without combos', sim: { noCombos: true } },
  { key: 'nobonus', name: 'bonus rooftops off', sim: { bonus: [] } },
  { key: 'lv1', name: 'operative levels all 1 (4 installations)', sim: { levels: { GUNNER: 1, SAPPER: 1, HACKER: 1, FIXER: 1 } } },
  { key: 'lv2', name: 'operative levels all 2 (8 installations)', sim: { levels: { GUNNER: 2, SAPPER: 2, HACKER: 2, FIXER: 2 } } },
  { key: 'lv3', name: 'operative levels all 3 (12 installations)', sim: { levels: { GUNNER: 3, SAPPER: 3, HACKER: 3, FIXER: 3 } } },
  { key: 'starter', name: 'starter decks (8 cards per operative)', sim: {} },
  { key: 'full', name: 'full decks (12 cards per operative)', sim: {}, decks: S.fullDecks() }
];
function power(N, o) {
  o = o || {}; const vs = o.variants ? VARIANTS.filter(v => o.variants.indexOf(v.key) >= 0) : VARIANTS, out = [];
  vs.forEach(v => {
    const row = { key: v.key, name: v.name };
    ['greedy', 'smart'].forEach(b => { if (o.only && o.only !== b) return; const mm = metrics(N, Object.assign({}, o, { bots: [b], only: b, sim: v.sim, decks: v.decks, smart: o.smartPower || o.smart })); row[b] = mm[b]; row[b + 'Cells'] = mm.cells; row.cellKeys = mm.cellKeys; });
    out.push(row);
  });
  return out;
}
function printPower(rows) {
  const pc = x => (100 * x).toFixed(0) + '%';
  console.log('\nPOWER TABLE (win rate, 24 deals per layout x commander cell unless noted; every number is a lever away)');
  console.log('variant'.padEnd(78) + 'greedy'.padStart(8) + 'smart'.padStart(8) + '   burn median tick (greedy / smart) vs last wave (RIVER 40, GRID 33, PLAZA 24)');
  rows.forEach(r => {
    const by = b => r[b] ? ['RIVER', 'GRID', 'PLAZA'].map(l => r[b].byLayout[l] ? l[0] + ' ' + r[b].byLayout[l].med : '').join(' ') : '';
    console.log(r.name.padEnd(78) + (r.greedy ? pc(r.greedy.rate) : '-').padStart(8) + (r.smart ? pc(r.smart.rate) : '-').padStart(8) + '   ' + by('greedy') + (r.smart ? ' / ' + by('smart') : ''));
  });
  const g = k => (rows.filter(r => r.key === k)[0] || {}).greedy, s = k => (rows.filter(r => r.key === k)[0] || {}).smart;
  const L2 = g('lv2'), L3 = g('lv3'), NP = g('nopicks'), PK = g('picks');
  const t = { noPicksLow: NP ? NP.rate <= 0.25 : undefined, picksAboveNoPicks: NP && PK ? PK.rate > NP.rate + 0.15 : undefined, lv3AboveLv2: L2 && L3 ? L3.rate > L2.rate + 0.05 : undefined };
  console.log('power targets: ' + Object.keys(t).filter(k => t[k] !== undefined).map(k => k + ' ' + (t[k] ? 'MET' : 'MISSED')).join('; '));
  return t;
}
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', f = x => x.toFixed(2), m = metrics(N, o), t = targets(m);
  const row = (n, x) => n.padEnd(8) + 'win ' + pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')  evidence lost ' + f(x.lost) + '  combos/raid ' + f(x.combos) + '  spoofs/raid ' + f(x.spoofs) + '  units broken/raid ' + f(x.broke) + ' of ' + f(x.units) + '  first unit passes the backline: ' + (x.firstArr === null ? 'never' : 'earliest tick ' + x.firstArr + ', mean ' + f(x.arrMean) + ' over ' + x.arrN + ' raids');
  console.log('Class Installations round 4 (one win: burn the evidence) over ' + N + ' deals per cell, ' + m.cellKeys.length + ' cells (layout x commander).');
  ['random', 'greedy', 'counter', 'smart'].forEach(b => { if (m[b]) console.log(row(b, m[b])); });
  const bots = ['random', 'greedy', 'counter', 'smart'].filter(b => m[b]);
  console.log('\ncell                    ' + bots.map(b => b.padEnd(16)).join(''));
  m.cellKeys.forEach(k => console.log(k.padEnd(24) + bots.map(b => { const x = m.cells[k][b]; return (pc(x.rate).padStart(4) + ' (' + x.wins + '/' + x.n + ')').padEnd(16); }).join('')));
  ['greedy', 'random'].forEach(b => { const r = m.mrec[b]; if (m[b] && r.pauses) console.log(b + ' moves: ' + r.moves + ' in ' + r.movePauses + ' of ' + r.pauses + ' pauses'); });
  if (m.rec && m.rec.pauses) { const r = m.rec; console.log('smart pauses: ' + r.pauses + ' decisions: ' + r.picks + ' picks, ' + r.skips + ' passes, ' + r.rerolls + ' rerolls; the pick is not the highest-rarity offer in ' + pc(r.notHighest / r.pauses) + ' of pauses; moves used in ' + pc(r.movePauses / r.pauses) + ' of pauses (' + r.moves + ' moves)'); }
  console.log('targets: ' + [['random wins <10%', t.random], ['greedy 35-65% overall', t.greedy], ['greedy 25-75% in every cell', t.greedyCells], ['smart oracle wins 75-95%', t.smart], ['smart pick differs from the highest-rarity offer in most pauses', t.notHighest], ['smart moves in most pauses', t.moves]].filter(x => x[1] !== undefined).map(x => x[0] + ' ' + (x[1] ? 'MET' : 'MISSED')).join('; '));
  let okp = true; if (o.power) { const rows = power(N, o), tp = printPower(rows); okp = Object.keys(tp).every(k => tp[k] !== false); if (process.argv.includes('--json')) console.log('JSONPOWER ' + JSON.stringify(rows.map(r => ({ key: r.key, greedy: r.greedy && r.greedy.rate, smart: r.smart && r.smart.rate })))); }
  if (process.argv.includes('--json')) console.log('JSON ' + JSON.stringify({ N, m, t }));
  return Object.keys(t).every(k => t[k]) && okp;
}
module.exports = { BOTS, play, stats, metrics, report, actions, applyAct, costOf, targets, spread, CELLS, power, VARIANTS };
if (require.main === module) {
  const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='); L[kv[0]] = JSON.parse(kv[1]); } });
  const val = k => { const i = raw.indexOf(k); return i >= 0 ? raw[i + 1] : undefined; }, skipv = new Set(['--lev', '--only', '--sweeps', '--lapse', '--smart', '--cells', '--variants', '--smart-power']);
  const a = raw.filter((x, i) => !x.startsWith('--') && !skipv.has(raw[i - 1])), o = {};
  if (val('--only')) o.only = val('--only'); if (val('--sweeps')) o.sweeps = +val('--sweeps'); if (val('--lapse')) o.lapse = +val('--lapse'); if (val('--smart')) o.smart = +val('--smart'); if (val('--cells')) o.cells = val('--cells').split(',');
  if (val('--variants')) o.variants = val('--variants').split(','); if (val('--smart-power')) o.smartPower = +val('--smart-power'); if (raw.includes('--power')) o.power = true; if (raw.includes('--power-only')) { o.power = true; o.powerOnly = true; }
  if (o.only === 'counter') o.bots = ['counter'];
  if (o.powerOnly) { const rows = power(+a[0] || 24, o); const tp = printPower(rows); process.exit(Object.keys(tp).every(k => tp[k] !== false) ? 0 : 1); }
  const ok = report(+a[0] || 24, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1);
}
