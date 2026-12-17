// Balance bots for Mock P round 7 (round 6: six axes, morale rout walk-back, false signs, corp counters, priced pieces). They play through the sim's public API (no DOM).
// Usage: node bal.js [deals=24] [--bots greedy,Labyrinth,...] [--cells RIVER/LOCKDOWN,...] [--smart N] [--no-counter] [--json] [--lev KEY=JSON ...]
//        node bal.js --price [seeds=8]   re-measures the hidden piece prices in ticks bought on 3 reference boards and prints measured vs lever (flags > 15% off).
// Every (layout x commander) cell is played with `deals` deals: 3 layouts x 4 commanders = 12 cells.
// random: random rooftops, picks, moves and signs.
// greedy: THE HUMAN PROXY. It uses only what the screen shows (drawn routes, entries, the commander's rule, the offers, its own build). DECOY ghosts look exactly like real units to it. No clone, no outcome. Rules (README "How to win"):
//   1. SAPPERs stand beside the street the most drawn routes share; GUNNERs cover busy streets and barricades; HACKERs stand at junctions where routes split and place false signs that lengthen the drawn routes most (through walls and guns); FIXERs near the site.
//   2. At each pause idle installations move onto the streets the drawn routes use; signs are placed again.
//   3. Picks: stack a family it already owns, a combo mate, else the strongest offer.
// archetypes (one per axis-led build): Labyrinth (MISDIRECT), Glacier (SLOW), Fortress (BLOCK), Stasis (STOP), Terror (BREAK), Pyre (BURN). Each plays the greedy rules with its archetype decks (its classes draw only its families: a campaign-built deck)
//   and picks its axis families first (stacking toward the capstone), then SUPPORT, then the strongest. "vs counter" = the same deals with that axis's counter kind as every squad's majority (WAVE.majority, a bench lever).
// smart: an ORACLE (a ceiling, not a human): greedy setup, then at each pause it tries every pick / reroll with the sim as its oracle (two alternative futures), and a few moves.
// Targets (designer 2026-12-16, round 6 balance pass, DECISIONS "Raid mock P round 6 balance targets"): smart's mean integrity lost per raid under 1.0 (unburned evidence at the first arrival; a win loses 0), with the share of raids losing more than 1 reported for every bot;
//   the six archetypes' overall win rates within 20 points of each other (max - min; each build a niche); each loses MORE than 20 points when its counter is the squad majority; random under 10%; no-picks greedy under 10%; the BURN-led bot (Pyre) is not the best archetype.
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const CLASSES = ['SAPPER', 'GUNNER', 'HACKER', 'FIXER'];

// ---- what the screen shows ----
const shown = s => S.squadRoutes(s);
function useSeg(s) { const u = {}; shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); u[sg] = (u[sg] || 0) + 1; } }); return u; }
function useBlock(s, use) { const c = []; for (let b = 0; b < S.NB; b++) c[b] = S.validBlock(b) ? S.BLOCKSEGS[b].reduce((a, sg) => a + (use[sg] || 0), 0) : -1e9; return c; }
function freeBlocks(s) { const used = new Set(s.insts.map(i => s.ops[i])); return Array.from({ length: S.NB }, (_, b) => b).filter(b => !used.has(b) && S.validBlock(b)); }
function routeNodes(s) { const n = {}; shown(s).forEach(r => r.nodes.forEach(x => { n[x] = (n[x] || 0) + 1; })); return n; }
function junctionScore(s) {
  const nx = {}; shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { (nx[r.nodes[k]] = nx[r.nodes[k]] || new Set()).add(r.nodes[k + 1]); } });
  const score = []; for (let b = 0; b < S.NB; b++) score[b] = S.validBlock(b) ? S.blockNodes(b).reduce((a, n) => a + (nx[n] ? nx[n].size : 0), 0) : 0; return score;
}
const siteNear = b => S.BLOCKSEGS[b].some(sg => S.SEGBY[sg].a === S.CACHES[0] || S.SEGBY[sg].b === S.CACHES[0]) ? 1 : 0;
function bestFree(s, score) { const f = freeBlocks(s).map(b => ({ b, v: score(b) + (s.bonus[b] ? 0.5 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b); return f.length ? f[0].b : null; }
const rowOf = b => Math.floor(b / S.NBC);
const wallNear = (s, b) => S.BLOCKSEGS[b].some(sg => s.blocks[sg]) ? 1 : 0;
const sapperNear = (s, b) => s.insts.some(i => s.cls[i] === 'SAPPER' && s.ops[i] !== null && S.blockNodes(s.ops[i]).some(n => S.blockNodes(b).indexOf(n) >= 0)) ? 1 : 0;
/** Placement styles per class: what the player looks at when choosing a rooftop. */
const STYLE = {
  busy: (s, b, c) => c.use[b] * 10 - Math.abs(rowOf(b) - S.NBC / 2) * 0.1,
  wall: (s, b, c) => c.use[b] * 10 + wallNear(s, b) * 15,
  junction: (s, b, c) => c.jn[b] * 6 + c.use[b] * 3,
  site: (s, b, c) => siteNear(b) * 20 + c.use[b],
  quiet: (s, b, c) => siteNear(b) * 8 - c.use[b] * 6,
  fixwall: (s, b, c) => sapperNear(s, b) * 25 + c.use[b] * 2,
  upstream: (s, b, c) => c.jn[b] * 6 + c.use[b] * 2 + rowOf(b) * -1.5
};
const GREEDY_STYLE = { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'junction', FIXER: 'site' };
const ARCH_STYLE = {
  Labyrinth: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'upstream', FIXER: 'site' }, Glacier: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'junction', FIXER: 'busy' },
  Fortress: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'junction', FIXER: 'fixwall' }, Stasis: { SAPPER: 'busy', GUNNER: 'site', HACKER: 'busy', FIXER: 'site' },
  Terror: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'busy', FIXER: 'busy' }, Pyre: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'junction', FIXER: 'quiet' }
};
function placeAll(s, style) {
  CLASSES.forEach(c => { for (let k = 0; k < s.levels[c]; k++) { const ctx = { use: useBlock(s, useSeg(s)), jn: junctionScore(s) }, b = bestFree(s, x => STYLE[style[c]](s, x, ctx)); if (b !== null) S.place(s, b, c); } });
}
/** The drawn routes' score: their length, plus every barricade and gunned street they cross (what the screen shows). */
function routeScore(s) {
  let sc = 0; const gun = new Set(); s.insts.forEach(i => { if (s.cls[i] === 'GUNNER' && S.acts(s, i)) S.mine(s, i).forEach(x => gun.add(x)); });
  shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); sc += S.SEGBY[sg].len + (s.blocks[sg] ? 14 : 0) + (gun.has(sg) ? 4 : 0); } });
  return sc;
}
/** Every HACKER places its signs where the redrawn routes score best (one at a time, up to its capacity); none where nothing gains. */
let NO_SIGNS = false; // the signs-off control (bench only): no HACKER places a sign
function placeSigns(s) {
  s.insts.forEach(h => { if (s.cls[h] !== 'HACKER' || s.ops[h] === null) return; S.signsOf(s, h).forEach(n => { delete s.signs[n]; }); });
  if (NO_SIGNS) return;
  s.insts.forEach(h => {
    if (s.cls[h] !== 'HACKER' || s.ops[h] === null) return;
    for (let k = 0; k < S.signCap(s, h); k++) {
      const on = routeNodes(s), base = routeScore(s); let best = null;
      S.signNodes(s, h).filter(n => on[n] && !s.signs[n]).forEach(n => S.ADJ[n].forEach(e => { s.signs[n] = { seg: e.seg, inst: h }; const v = routeScore(s) - base; if (v > 2 && (!best || v > best.v)) best = { v, n, seg: e.seg }; delete s.signs[n]; }));
      if (!best) break; s.signs[best.n] = { seg: best.seg, inst: h };
    }
  });
}
function humanSetup(s, style) { placeAll(s, style || GREEDY_STYLE); S.refresh(s); placeSigns(s); }
/** Moves are free: an installation that no drawn route reaches moves onto the best free street use. */
function humanMoves(s, style) {
  let n = 0; style = style || GREEDY_STYLE;
  for (let m = 0; m < s.n; m++) {
    const use = useBlock(s, useSeg(s)), cand = s.insts.filter(i => s.ops[i] !== null && !['site', 'quiet', 'fixwall'].includes(style[s.cls[i]])).map(i => ({ i, v: use[s.ops[i]] })).sort((x, y) => x.v - y.v || (x.i < y.i ? -1 : 1))[0];
    if (!cand) break; const to = bestFree(s, b => use[b] - b * 0.001); if (to !== null && use[to] > cand.v + 2) { S.move(s, cand.i, to); n++; } else break;
  }
  n += coverRoutes(s, style); placeSigns(s); return n;
}
/** Round 8 (short waves: watch, then adjust): a drawn route that crosses no street of a GUNNER or HACKER gets one: the stopper whose rooftop the fewest drawn routes use (and that is not the only cover of another route) moves to the free rooftop on that route the most routes use. At most COVER_MOVES per pause; what the screen shows only. */
const COVER_MOVES = 2;
function coverRoutes(s, style) {
  let n = 0;
  for (let m = 0; m < COVER_MOVES; m++) {
    const routes = shown(s).map(r => { const sg = new Set(); for (let k = 0; k + 1 < r.nodes.length; k++) sg.add(S.segBetween(r.nodes[k], r.nodes[k + 1])); return sg; });
    const stoppers = s.insts.filter(i => s.ops[i] !== null && (s.cls[i] === 'GUNNER' || s.cls[i] === 'HACKER') && !['site', 'quiet', 'fixwall'].includes(style[s.cls[i]]));
    const covers = i => routes.map((r, k) => S.mine(s, i).some(x => r.has(x)) ? k : -1).filter(k => k >= 0);
    const bare = routes.findIndex(r => !s.insts.some(i => s.ops[i] !== null && (s.cls[i] === 'GUNNER' || s.cls[i] === 'HACKER') && S.mine(s, i).some(x => r.has(x))));
    if (bare < 0) break;
    const only = {}; routes.forEach((r, k) => { const c = stoppers.filter(i => covers(i).indexOf(k) >= 0); if (c.length === 1) only[c[0]] = 1; });
    const use = useBlock(s, useSeg(s)), mover = stoppers.filter(i => !only[i]).sort((a, b) => use[s.ops[a]] - use[s.ops[b]] || (a < b ? -1 : 1))[0]; if (!mover) break;
    const to = bestFree(s, b => (S.BLOCKSEGS[b].some(x => routes[bare].has(x)) ? 1000 : -1e9) + use[b]); if (to === null || !S.BLOCKSEGS[to].some(x => routes[bare].has(x))) break;
    S.move(s, mover, to); n++;
  }
  return n;
}
function placedOf(s, type) { return s.insts.filter(i => s.itype[i] === type && s.ops[i] !== null).length; }
function greedyValue(s, o) {
  if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str; const n = S.famCount(s, o.type, o.fam); if (n > 0) v += 4; if (n === 2) v += 3;
  Object.keys(S.COMBO_SIG).forEach(k => { const g = S.COMBO_SIG[k], mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate))) v += 5; });
  if (s.cmd === 'LOCKDOWN' && s.lock && S.CLASS_TYPE[s.lock] === o.type) v -= 5;
  return v;
}
function archValue(name) { const A = S.ARCHETYPES[name]; return (s, o) => { if (S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); if (A.fams.indexOf(o.fam) >= 0) return 100 + n * 10 + o.str; if (S.FAMILIES[o.fam].axis === 'SUPPORT') return 20 + o.str + n * 3; return o.str + n * 2 - (S.FAMILIES[o.fam].axis === 'BURN' ? 3 : 0); }; }
function pickBy(s, value) { if (s.noPicks) { S.skip(s); return; } let best = null; s.offers.forEach((o, i) => { const v = value(s, o); if (v >= 0 && (!best || v > best.v)) best = { v, i }; }); if (best) S.pick(s, s.offers[best.i].id); else if (S.skip(s)) { const a = S.autoPick(s); if (a) S.pick(s, a.id); } }
function runHuman(s, style, value) { humanSetup(s, style); S.startRaid(s); while (s.phase !== 'done') { pickBy(s, value); humanMoves(s, style); S.resume(s); } }

// ---- the oracle ----
const costOf = r => r.win ? -10000 - (400 - r.tick) : r.lost * 1000 - r.tick;
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }
function actions(s) { const out = []; if (s.noPicks) return [{ kind: 'skip' }]; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); }); if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i }); if (!out.length) out.push({ kind: 'skip' }); return out; }
function applyAct(s, a) { if (a.kind === 'skip') { S.skip(s); return; } if (a.kind === 'reroll') S.reroll(s); const o = s.offers[a.i]; if (o && S.famCount(s, o.type, o.fam) < L.FAM_CAP) S.pick(s, o.id); else if (!s.decided) { const p = S.autoPick(s); if (p) S.pick(s, p.id); else S.skip(s); } }
function smart(s, rnd, o) {
  humanSetup(s); S.startRaid(s);
  while (s.phase !== 'done') {
    const cs = actions(s).map(a => { const d = S.clone(s); applyAct(d, a); humanMoves(d); return { a, v: foresight(d) }; });
    let best = null; cs.forEach(x => { if (!best || x.v < best.v) best = x; });
    const lapse = o.lapse === undefined ? 0.25 : o.lapse; if (rnd() < lapse) best = cs[Math.floor(rnd() * cs.length)];
    applyAct(s, best.a); humanMoves(s);
    // a few free moves, kept when the oracle likes them
    const tries = shuffle(s.insts.filter(i => s.ops[i] !== null), rnd).slice(0, 3);
    tries.forEach(id => { const base = foresight(s); let bestB = null, bv = base; shuffle(freeBlocks(s), rnd).slice(0, 3).forEach(b => { const c = S.clone(s); S.move(c, id, b); placeSigns(c); const v = foresight(c); if (v < bv) { bv = v; bestB = b; } }); if (bestB !== null) { S.move(s, id, bestB); placeSigns(s); } });
    S.resume(s);
  }
}

const BOTS = {
  random(s, rnd) {
    const blocks = shuffle(Array.from({ length: S.NB }, (_, i) => i).filter(b => S.validBlock(b)), rnd); let q = 0; CLASSES.forEach(c => { for (let k = 0; k < s.levels[c]; k++) S.place(s, blocks[q++], c); });
    const rs = () => s.insts.forEach(h => { if (s.cls[h] !== 'HACKER') return; const ns = S.signNodes(s, h); for (let k = 0; k < S.signCap(s, h) && ns.length; k++) { const n = ns[Math.floor(rnd() * ns.length)], e = S.ADJ[n][Math.floor(rnd() * S.ADJ[n].length)]; S.setSign(s, h, n, e.seg); } });
    rs(); S.startRaid(s);
    while (s.phase !== 'done') { const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); for (let k = 0; k < 2; k++) if (rnd() < 0.5) S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB)); rs(); S.resume(s); }
  },
  greedy(s) { runHuman(s, GREEDY_STYLE, greedyValue); },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
S.ARCH_ORDER.forEach(a => { BOTS[a] = s => runHuman(s, ARCH_STYLE[a], archValue(a)); });

/** One raid by one bot. opts: layout, commander, bonus, levels, noPicks, noCombos, majority (WAVE.majority for this raid), bot. */
function play(name, seed, opts) {
  opts = Object.assign({}, opts || {}); const keepMaj = L.WAVE.majority, keepT = [L.RARITY_TILT, L.DUP_TILT]; L.WAVE.majority = opts.majority || null; NO_SIGNS = !!opts.noSigns; if (opts.tilt) { L.RARITY_TILT = opts.tilt[0]; L.DUP_TILT = opts.tilt[1]; }
  const decks = S.ARCHETYPES[name] ? S.archetypeDecks(name) : opts.decks;
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + 1); BOTS[name](s, rnd, opts.bot); L.WAVE.majority = keepMaj; NO_SIGNS = false; L.RARITY_TILT = keepT[0]; L.DUP_TILT = keepT[1];
  const last = S.nWaves() - 1, A = S.ARCHETYPES[name];
  const cap = S.TYPE_LETTERS.some(t => s.stack[t].some(w => w.cap && (!A || A.fams.indexOf(w.fam) >= 0))), caps = S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].filter(w => w.cap).length, 0), nw = S.nWaves();
  const third = q => Math.min(2, Math.floor(3 * (q - 1) / nw)), aq = s.result.win ? 0 : (s.arriverSquad || 0);
  return { win: s.result.win, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, routs: s.routs, signs: s.signTakes, lastLoss: !s.result.win && s.arriverSquad === last + 1, arrSquad: s.result.win ? 0 : (s.arriverSquad === last + 1 ? 'F' : (s.arriverSquad || 0)), cap, caps, third: aq ? third(aq) : -1, timeThird: aq ? third(s.squadNext) : -1, outTaken: Object.keys(s.outposts || {}).length, outSpawns: s.outpostSpawns || 0, comboPauses: s.comboPauses, pauses: s.pausesRun, layout: s.layout, burn: S.burnProgress(s) };
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win).length, m = k => rs.reduce((a, r) => a + (r[k] || 0), 0) / Math.max(1, n); return { n, wins: w, rate: w / Math.max(1, n), routs: m('routs'), signs: m('signs'), lost: m('lost'), over1: rs.filter(r => r.lost > 1).length / Math.max(1, n), lastLoss: rs.filter(r => r.lastLoss).length, losses: n - w, bySquad: rs.reduce((o, r) => { if (!r.win && r.arrSquad) o[r.arrSquad] = (o[r.arrSquad] || 0) + 1; return o; }, {}), capReach: rs.filter(r => r.cap).length / Math.max(1, n), caps: m('caps'), outTaken: m('outTaken'), outSpawns: m('outSpawns'), thirds: [0, 1, 2].map(k => rs.filter(r => r.third === k).length / Math.max(1, n - w)), timeThirds: [0, 1, 2].map(k => rs.filter(r => r.timeThird === k).length / Math.max(1, n - w)), comboShare: rs.reduce((a, r) => a + r.comboPauses, 0) / Math.max(1, rs.reduce((a, r) => a + r.pauses, 0)) }; }
const CELLS = []; S.LAYOUT_NAMES.forEach(l => S.COMMANDERS.forEach(c => CELLS.push({ layout: l, cmd: c, key: l + '/' + c })));
function runBot(name, N, o, extra) { const all = [], by = {}; (o.cells ? CELLS.filter(c => o.cells.indexOf(c.key) >= 0) : CELLS).forEach(c => { for (let sd = 1; sd <= N; sd++) { const r = play(name, sd, Object.assign({ layout: c.layout, commander: c.cmd, bot: o }, extra || {})); all.push(r); (by[c.layout] = by[c.layout] || []).push(r); } }); const st = stats(all); st.byLayout = {}; Object.keys(by).forEach(k => { st.byLayout[k] = stats(by[k]).rate; }); return st; }
function thText(st) { return 'thirds E/M/L ' + st.thirds.map(x => Math.round(100 * x)).join('/') + ' (time ' + st.timeThirds.map(x => Math.round(100 * x)).join('/') + ')'; }
function sqText(st) { const ks = Object.keys(st.bySquad).sort((a, b) => (a === 'F') - (b === 'F') || a - b), tot = ks.reduce((a, k) => a + st.bySquad[k], 0); return ks.map(k => (k === 'F' ? 'FINAL ' : 'S' + k + ' ') + Math.round(100 * st.bySquad[k] / Math.max(1, tot)) + '%').join(' '); }
function report(N, o) {
  const pc = x => (100 * x).toFixed(0) + '%', t0 = Date.now(), res = {};
  const bots = o.bots || ['random', 'greedy'].concat(S.ARCH_ORDER).concat(o.smart ? ['smart'] : []);
  console.log('Mock P round 8 balance: ' + N + ' deals per cell, ' + (o.cells ? o.cells.length : CELLS.length) + ' cells (layout x commander). Win % overall, vs counter majority, by layout.');
  console.log('bot'.padEnd(11) + 'overall'.padStart(16) + 'vs counter'.padStart(18) + '  drop   RIVER  GRID  PLAZA   routs/raid signs/raid  integ.lost  >1 lost  capstone caps  losses by wave thirds (squad of the first unit in; time = wave running)  outposts taken/spawns');
  bots.forEach(b => {
    const n = b === 'smart' ? (o.smart || 4) : N, st = runBot(b, n, o); res[b] = st; let cs = null;
    if (S.ARCHETYPES[b] && !o.noCounter) { cs = runBot(b, n, o, { majority: S.COUNTER_OF[S.ARCHETYPES[b].axis] }); res[b].counter = cs; }
    console.log(b.padEnd(11) + (pc(st.rate) + ' (' + st.wins + '/' + st.n + ')').padStart(16) + (cs ? (pc(cs.rate) + ' (' + S.COUNTER_OF[S.ARCHETYPES[b].axis].slice(0, 5) + ')').padStart(18) + ((100 * (st.rate - cs.rate)).toFixed(0).padStart(6)) : ''.padStart(24)) + '  ' + ['RIVER', 'GRID', 'PLAZA'].map(l => (st.byLayout[l] !== undefined ? pc(st.byLayout[l]) : '-').padStart(6)).join('') + st.routs.toFixed(1).padStart(10) + st.signs.toFixed(1).padStart(11) + st.lost.toFixed(2).padStart(12) + (pc(st.over1)).padStart(9) + pc(st.capReach).padStart(10) + st.caps.toFixed(1).padStart(5) + '  ' + thText(st) + '  outp ' + st.outTaken.toFixed(1) + '/' + st.outSpawns.toFixed(1) + (o.squads ? '  ' + sqText(st) : ''));
  });
  if (!o.bots || o.bots.indexOf('greedy') >= 0) { const np = runBot('greedy', N, o, { noPicks: true }); res.nopicks = np; console.log('greedy, no picks'.padEnd(27) + pc(np.rate) + ' (' + np.wins + '/' + np.n + ')' + ''.padStart(36) + 'integrity lost ' + np.lost.toFixed(2) + ', >1 lost ' + pc(np.over1));
    if (!o.noSignsCtl) { const ns = runBot('greedy', N, o, { noSigns: true }); res.nosigns = ns; console.log('greedy, signs off (control)'.padEnd(27) + pc(ns.rate) + ' (' + ns.wins + '/' + ns.n + ')' + ''.padStart(36) + 'integrity lost ' + ns.lost.toFixed(2) + '; signs are worth ' + (100 * (res.greedy.rate - ns.rate)).toFixed(0) + ' points to greedy'); }
    if (!o.noCtl) { const off = runBot('greedy', N, o, { outposts: false }); res.outpostsOff = off; console.log('greedy, outposts off'.padEnd(27) + pc(off.rate) + ' (' + off.wins + '/' + off.n + ')' + ''.padStart(36) + 'integrity lost ' + off.lost.toFixed(2) + ', ' + thText(off) + '; outposts cost greedy ' + (100 * (off.rate - res.greedy.rate)).toFixed(0) + ' points');
      const tl = runBot('greedy', N, o, { tilt: TILT }); res.tilt = tl; console.log(('greedy, tilt ' + TILT.join('/')).padEnd(27) + pc(tl.rate) + ' (' + tl.wins + '/' + tl.n + ')' + ''.padStart(36) + 'integrity lost ' + tl.lost.toFixed(2) + ', capstone reach ' + pc(tl.capReach) + ', caps ' + tl.caps.toFixed(1) + ' (RARITY_TILT / DUP_TILT)'); } }
  const ar = S.ARCH_ORDER.filter(a => res[a]), mean = ar.reduce((a, k) => a + res[k].rate, 0) / Math.max(1, ar.length), t = {};
  if (ar.length) { if (ar.length > 1) t.archSpread = Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)) <= 0.20 + 1e-9; if (!o.noCounter) t.counterDrop = ar.every(a => res[a].counter && res[a].rate - res[a].counter.rate > 0.20); if (res.Pyre && ar.length > 1) t.pyreNotBest = ar.some(a => a !== 'Pyre' && res[a].rate >= res.Pyre.rate); }
  if (res.random) t.random = res.random.rate < 0.10; if (res.nopicks) t.noPicks = res.nopicks.rate < 0.10; if (res.smart) t.smart = res.smart.lost < 1.0;
  console.log('archetype mean ' + pc(mean) + ', spread ' + (ar.length ? (100 * (Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)))).toFixed(0) : '-') + ' points; ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s');
  const names = { archSpread: 'archetypes within 20 points of each other (max - min)', counterDrop: 'each archetype loses more than 20 points vs its counter majority', pyreNotBest: 'Pyre (BURN) is not the best archetype', random: 'random under 10%', noPicks: 'no-picks greedy under 10%', smart: 'smart mean integrity lost under 1.0' };
  console.log('targets: ' + Object.keys(t).map(k => names[k] + ' ' + (t[k] ? 'MET' : 'MISSED')).join('; '));
  if (o.json) console.log('JSON ' + JSON.stringify({ N, res, t }));
  return Object.keys(t).every(k => t[k]);
}

// ---- the price bench: ticks bought per unit of each piece ----
/** One probe per piece: the family that carries it, the delta added and (x) a probe strength other than PRICE_X where PRICE_X saturates the piece (STOP: a jam above STOP_MAX buys nothing more). */
const PROBES = {
  STOP: { fam: 'JAM', d: 2, x: 2 }, CHAIN: { fam: 'FOLLOW-UP', d: 1 }, MORALE: { fam: 'AIM', d: 2 }, OVER: { fam: 'HOT', d: 0.3 }, RAMP: { fam: 'HOT', d: 0.1 }, CRIT: { fam: 'AIM', d: 3 },
  REVERSE: { fam: 'HAYWIRE', d: 2 }, SLOW: { fam: 'CHILL', d: 1 }, LINGER: { fam: 'CHILL', d: 2 }, AREA: { fam: 'CHILL', d: 1 }, WALL: { fam: 'BLAST', d: 4 }, COUNT: { fam: 'BLAST', d: 1 },
  SIGN: { fam: 'SIGNAL', d: 1 }, VULN: { fam: 'MARK', d: 2 }, RATE: { fam: 'REWIRE', d: 3 }, BURN: { fam: 'THERMITE', d: 1 }
};
const PRICE_BOARDS = ['RIVER', 'GRID', 'PLAZA'], PRICE_X = 4;
/** The race margin of one measured raid: the mean arrival tick of the corp units minus the burn finish tick (the raid runs on until every unit has arrived). Bigger = more ticks bought. */
function measured(layout, seed, fam, boost, x) {
  const s = S.newRaid(seed, null, { layout, commander: 'NONE', bonus: [], noPicks: true, measure: true, grant: fam ? [{ fam, x: x || PRICE_X }] : [], boost: boost && fam ? { [fam]: boost } : null });
  humanSetup(s, GREEDY_STYLE); S.startRaid(s); let g = 0; while (s.phase !== 'done' && g++ < 50) { S.skip(s); placeSigns(s); S.resume(s); }
  return s;
}
/** The tick the burn finishes on a measured bench raid (a family granted at strength x, or none). */
function burnFinish(layout, seed, fam, x) { const s = measured(layout, seed, fam, null, x); return s.burnDone === null ? L.MAX_T : s.burnDone; }
function margin(layout, seed, fam, boost, x) {
  const s = measured(layout, seed, fam, boost, x);
  const bd = s.burnDone === null ? L.MAX_T : s.burnDone;
  // round 8: the default margin is per unit (each unit's walk from its own spawn to the site, averaged) minus the burn finish: wave timing (WAVE_MARKS) moves the spawns, not the walks
  return MARGIN_FIRST ? (s.firstArrival === null ? L.MAX_T : s.firstArrival) - bd : MARGIN_MEAN ? s.meanArrival - bd : s.meanTransit - bd;
}
let MARGIN_FIRST = false, MARGIN_MEAN = false; // --mean: the round 7 whole-raid margin (mean arrival tick) const TILT = [0.25, 0.5]; // the small odds tilt the bench reports (RARITY_TILT, DUP_TILT) // --first: the race margin on the FIRST arrival (what decides a raid) instead of the mean arrival
function priceBench(seeds) {
  console.log('PRICE BENCH: ticks bought per unit of each piece (race margin = ' + (MARGIN_FIRST ? 'FIRST unit arrival' : MARGIN_MEAN ? 'mean unit arrival' : 'mean unit walk from its own spawn') + ' - burn finish), ' + PRICE_BOARDS.length + ' reference boards x ' + seeds + ' seeds, probe family at strength ' + PRICE_X + ', commander none, no picks.');
  console.log('piece'.padEnd(9) + 'unit'.padEnd(26) + 'probe'.padEnd(11) + 'delta'.padStart(6) + 'measured'.padStart(10) + 'lever'.padStart(8) + '   off');
  const out = {}; let flags = 0;
  S.PIECES.forEach(p => {
    const pr = PROBES[p]; let tot = 0, n = 0;
    PRICE_BOARDS.forEach(l => { for (let sd = 1; sd <= seeds; sd++) { tot += margin(l, sd, pr.fam, { [p]: pr.d }, pr.x) - margin(l, sd, pr.fam, null, pr.x); n++; } });
    const meas = tot / n / pr.d, lev = L.PRICE[p], off = lev ? (meas - lev) / lev : 0, flag = Math.abs(off) > 0.15; if (flag) flags++;
    out[p] = { measured: +meas.toFixed(3), lever: lev, off: +off.toFixed(3), flag };
    console.log(p.padEnd(9) + S.PIECE_UNIT[p].padEnd(26) + pr.fam.padEnd(11) + String(pr.d).padStart(6) + meas.toFixed(2).padStart(10) + String(lev).padStart(8) + '   ' + (100 * off).toFixed(0).padStart(4) + '%' + (flag ? '  FLAG (more than 15% off)' : ''));
  });
  console.log(flags + ' of ' + S.PIECES.length + ' pieces more than 15% off the lever.');
  return out;
}

/** Ticks bought by one family pick (C, one pick: strength 1) and by a full R stack (3 R picks, the capstone): the race margin with the family minus the bare board, on the price boards. The capstone's own rule is not in the grant (it changes the base action), so the R x3 column is the pieces only. */
function famValue(seeds, fams) {
  const base = {}; PRICE_BOARDS.forEach(l => { for (let sd = 1; sd <= seeds; sd++) base[l + sd] = margin(l, sd, null); });
  console.log('FAMILY VALUE: ticks bought by one pick (C x1, strength 1) and by a 3-pick R stack (strength ' + S.effStr(9, 3) + '), ' + PRICE_BOARDS.length + ' boards x ' + seeds + ' seeds; price.js price beside it. One pause of burning = about ' + (PRICE_BOARDS.map(l => { const at = L.LAYOUTS[l].at; return (at[at.length - 1] - at[0]) / (at.length - 1); }).reduce((a, b) => a + b, 0) / PRICE_BOARDS.length).toFixed(1) + ' ticks.');
  const out = {};
  (fams || S.FAMILY_ORDER).forEach(f => { const v = [1, S.effStr(9, 3)].map(x => { let t = 0, n = 0; PRICE_BOARDS.forEach(l => { for (let sd = 1; sd <= seeds; sd++) { t += margin(l, sd, f, null, x) - base[l + sd]; n++; } }); return t / n; });
    out[f] = v; console.log(f.padEnd(10) + S.FAMILIES[f].axis.padEnd(10) + v[0].toFixed(2).padStart(8) + v[1].toFixed(2).padStart(9) + '   price C ' + S.priceOf(f, 1) + ', R x3 ' + S.priceOf(f, S.effStr(9, 3))); });
  return out;
}
function setStyle(a, st) { Object.assign(ARCH_STYLE[a], st); }
module.exports = { pickBy, greedyValue, archValue, burnFinish, famValue, setStyle, ARCH_STYLE, STYLE, BOTS, play, stats, runBot, report, actions, applyAct, costOf, CELLS, humanSetup, placeSigns, humanMoves, priceBench, margin, PROBES };
if (require.main === module) {
  const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='), path = kv[0].split('.'); let o = L; while (path.length > 1) o = o[path.shift()]; o[path[0]] = JSON.parse(kv[1]); } });
  const val = k => { const i = raw.indexOf(k); return i >= 0 ? raw[i + 1] : undefined; }, skipv = new Set(['--lev', '--bots', '--smart', '--cells', '--lapse', '--style', '--fams']);
  const a = raw.filter((x, i) => !x.startsWith('--') && !skipv.has(raw[i - 1])), o = {};
  raw.forEach((x, i) => { if (x === '--style') { const p = raw[i + 1].split(':'), st = {}; p[1].split(',').forEach(kv => { const q = kv.split('='); st[q[0]] = q[1]; }); setStyle(p[0], st); } }); // bench: --style Arch:CLASS=style,... overrides an archetype's placement styles
  if (raw.includes('--first')) MARGIN_FIRST = true; if (raw.includes('--mean')) MARGIN_MEAN = true;
  if (raw.includes('--price')) { priceBench(+a[0] || 8); process.exit(0); }
  if (raw.includes('--famvalue')) { famValue(+a[0] || 6, val('--fams') ? val('--fams').split(',') : null); process.exit(0); }
  if (val('--bots')) o.bots = val('--bots').split(','); if (val('--smart')) o.smart = +val('--smart'); if (val('--cells')) o.cells = val('--cells').split(','); if (val('--lapse')) o.lapse = +val('--lapse');
  if (raw.includes('--no-counter')) o.noCounter = true; if (raw.includes('--no-ctl')) o.noCtl = true; if (raw.includes('--squads')) o.squads = true; if (raw.includes('--json')) o.json = true;
  const ok = report(+a[0] || 24, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1);
}
