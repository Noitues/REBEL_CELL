// Balance bots and bench for Mock P. Every bot plays through the sim's public API and reads only what the screen shows (except smart, an oracle). Results by round: HISTORY.md.
// Every human bot decides LEAVE / HOLD by `judge` (the odds it feels from what the screen shows times what the raid would then pay, LEVERS.VALUE), does one STREET WORK a pause (bestWork), spends relocations on moves and a SHIELD (humanMoves) and aims its traps at the busiest street.
// Raid options (play opts) that switch one of those off or force it: exit 'leave' | 'hold' | 'plain' | 'hard' | 'judge', riders 'refuse' | 'all' | 'ignore', guns 'one' | 'two' (where the GUNNERs stand), moves 0 (a static board), alt 1 | 2 (every capstone), altFam {FAMILY: 1 | 2}, noShield, noWork (no street work), drop CLASS (that class brings no installation), late 'random' (a random offer at every pause after the first capstone), noFusions; pairs: true replays LEAVE, PLAIN and HARD from every open pause of an always-hold raid.
// Usage: node bal.js [deals=24] [--quick] [--from 25] [--bots greedy,Labyrinth,...] [--cells RIVER/LOCKDOWN,...] [--caps] [--json] [--jobs N] [--lev KEY=JSON ...]   (--quick: no controls; --jobs: child processes, default 4, at most 4; the table is the same either way)
//        node bal.js --price [seeds=8]   re-measures the hidden piece prices in ticks bought on 3 reference boards and prints measured vs lever (flags > 15% off).
// Every (map x commander) cell is played with `deals` deals: 3 maps x 4 commanders = 12 cells.
// random: random rooftops, picks, moves and signs.
// greedy: a player who takes the best offer on the table: the strongest one, better when it stacks a family or pairs with one it owns. It uses only what the screen shows (drawn routes, the commander's rule, the offers, its own build). DECOY ghosts look like real units to it.
// rarity: the rarest offer. deepen: the deepest family it holds. spread: a family it does not hold.
// archetypes (one per axis): Labyrinth (MISDIRECT), Glacier (SLOW), Trapper (TRAP), Stasis (STOP), Terror (BREAK). They place and move by the same rules and pick their own families first. Their counter run gives every squad a majority of that axis's counter (WAVE.majority, a bench lever).
// smart: an ORACLE (a ceiling, not a human): at each pause it tries every pick with the sim on two alternative futures.
// The targets are in TARGETS.
'use strict';
const S = require('./class_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
const CLASSES = ['SAPPER', 'GUNNER', 'HACKER', 'FIXER'];

// ---- what the screen shows ----
let NO_GUARD = false; // control: the bot reads every wave as if it marched on the site (it leaves the outposts to fall)
function shown(s) { if (!NO_GUARD || !s.outpostsOn || s.phase === 'run') return S.squadRoutes(s); const v = s.ver; s.outpostsOn = false; s.ver = ++WVER; const out = S.squadRoutes(s); s.outpostsOn = true; s.ver = v; return out; }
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
const wallNear = (s, b) => S.BLOCKSEGS[b].some(sg => s.traps[sg]) ? 1 : 0; // next to a trap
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
const GREEDY_STYLE = { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'busy', FIXER: 'site' };
const ARCH_STYLE = {
  Labyrinth: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'wall', FIXER: 'busy' }, Glacier: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'busy', FIXER: 'busy' },
  Trapper: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'busy', FIXER: 'fixwall' }, Stasis: { SAPPER: 'busy', GUNNER: 'site', HACKER: 'busy', FIXER: 'site' },
  Terror: { SAPPER: 'busy', GUNNER: 'wall', HACKER: 'busy', FIXER: 'busy' }
};
function placeAll(s, style) {
  CLASSES.forEach(c => { for (let k = 0; k < s.levels[c]; k++) { const ctx = { use: useBlock(s, useSeg(s)), jn: junctionScore(s) }, b = bestFree(s, x => STYLE[style[c]](s, x, ctx)); if (b !== null) S.place(s, b, c); } });
}
/** The drawn routes' score: their length, plus every trapped and gunned street they cross (what the screen shows). */
function routeScore(s) {
  let sc = 0; const gun = new Set(); s.insts.forEach(i => { if (s.cls[i] === 'GUNNER' && S.acts(s, i)) S.mine(s, i).forEach(x => gun.add(x)); });
  shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); sc += S.SEGBY[sg].len + (s.traps[sg] ? 6 : 0) + (gun.has(sg) ? 4 : 0); } });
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
function humanSetup(s, style) { placeAll(s, style || GREEDY_STYLE); S.refresh(s); coverGun(s); S.refresh(s); bestWork(s); placeSigns(s); }
/** the human bots never move an installation back to the rooftop it left this pause. */
function botMove(s, i, to) { const k = s.squadNext; if (!s.botLeft || s.botLeft.k !== k) s.botLeft = { k, m: {} }; if (s.phase === 'plan' && s.botLeft.m[i] === to) return 'back'; const from = s.ops[i], e = S.move(s, i, to); if (!e && s.phase === 'plan') s.botLeft.m[i] = from; return e; }
const FIX_ORDER = ['GUNNER', 'HACKER', 'SAPPER', 'FIXER'], COVER_W = 1.5, MOVE_GAIN = 1.08, BARE_W = 6;
/** how well a board covers the drawn routes: every street a route uses counts for each class that acts on it (a second installation of a class on it adds less; the GUNNER weighs COVER_W). i at b: the same board with one installation moved. A drawn route that crosses no street of a working GUNNER costs BARE_W (nothing there routs it). Switched-off installations cover nothing. What the screen shows only. */
function coverScore(s, w, i, b, rs) { const cov = {}; let t = 0; s.insts.forEach(j => { if (s.off[j]) return; S.BLOCKSEGS[j === i ? b : s.ops[j]].forEach(x => { const c = cov[s.cls[j] + x] || 0; t += (w[x] || 0) / (1 + 2 * c) * (s.cls[j] === 'GUNNER' ? COVER_W : 1); cov[s.cls[j] + x] = c + 1; }); }); (rs || []).forEach(r => { if (!r.some(x => cov['GUNNER' + x])) t -= BARE_W; }); return t; }
/** The drawn routes as streets, and how many of them use each street (a HUNTER's counts half). */
function drawn(s) { const w = {}, rs = shown(s).map(r => { const l = []; for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); w[sg] = (w[sg] || 0) + (r.kind === 'HUNTER' ? 0.5 : 1); l.push(sg); } return l; }); return { w, rs }; }
/** The cover score of the board after one street work: the routes redraw at once, so a player sees the same before Undo. Nothing is played ahead. */
function workScore(s, how, sg) { return S.withStreet(s, how, sg, () => { const { w, rs } = drawn(s); return coverScore(s, w, null, null, rs); }); }
/** STREET WORK: the BLOCK of a drawn street or the BAIT of a street beside an installation whose redrawn routes are covered best, if it gains WORK_GAIN or more. */
const WORK_GAIN = 1.02;
function bestWork(s) {
  if (NO_WORK || s.workLeft <= 0) return; const { w, rs } = drawn(s), base = coverScore(s, w, null, null, rs), wm = S.workMoves(s), zone = new Set(); s.insts.forEach(i => { if (s.ops[i] !== null && !s.off[i]) S.mine(s, i).forEach(x => zone.add(x)); }); let bv = base + Math.abs(base) * (WORK_GAIN - 1), best = null;
  [['block', wm.block.filter(x => w[x])], ['bait', wm.bait.filter(x => zone.has(x))]].forEach(([how, l]) => l.forEach(sg => { const v = workScore(s, how, sg); if (v > bv + 1e-9) { bv = v; best = { how, sg }; } }));
  if (best) S.streetWork(s, best.how, best.sg);
}
let WVER = 1e12, NO_WORK = false;
/** Every SAPPER's first trap goes on the busiest drawn street round its rooftop. */
function aimTraps(s) { const { w } = drawn(s); s.insts.forEach(i => { if (s.cls[i] !== 'SAPPER' || s.off[i]) return; const o = S.mine(s, i).filter(x => !s.traps[x] || s.traps[x].inst === i).sort((a, b) => (w[b] || 0) - (w[a] || 0) || (a < b ? -1 : 1)); if (o.length && s.trapTarget[i] !== o[0]) S.setTrap(s, i, o[0]); }); }
/** One street work, then the relocations: each of the pause's moves is the one that raises the cover of the drawn routes most, if it gains 8% or more; then the signs. */
function humanMoves(s) {
  bestWork(s);
  let left = S.movesCap(s); if (s.phase === 'plan') left = s.movesLeft; let n = 0;
  while (left > 0) {
    const { w, rs } = drawn(s);
    let best = null, bv = coverScore(s, w, null, null, rs); bv += Math.abs(bv) * (MOVE_GAIN - 1); s.insts.forEach(i => (GUN_PIN && s.cls[i] === 'GUNNER' ? [] : freeBlocks(s)).forEach(b => { const v = coverScore(s, w, i, b, rs); if (v > bv + 1e-9) { bv = v; best = { i, b }; } }));
    if (!NO_SHIELD) S.shieldable(s).forEach(i => { delete s.off[i]; const v = coverScore(s, w, null, null, rs) + SHIELD_STEP * s.owned[s.itype[i]].length; s.off[i] = 1; if (v > bv + 1e-9) { bv = v; best = { i, shield: 1 }; } }); // a SHIELD is weighed against a relocation by the cover it gives back, a little more for a class with upgrades
    
    if (!best || (best.shield ? S.shieldInst(s, best.i) : botMove(s, best.i, best.b))) break; n++; left = s.phase === 'plan' ? s.movesLeft : left - 1;
  }
  aimTraps(s); placeSigns(s); return n;
}
const GUN_COVER_MOVES = 3;
/** a drawn route that crosses no GUNNER street gets one: the GUNNER that is no route's only gunfire moves to the free rooftop on that route whose streets the most drawn routes cross. At most GUN_COVER_MOVES per pause; what the screen shows only. */
function coverGun(s) {
  let n = 0;
  for (let m = 0; m < GUN_COVER_MOVES; m++) {
    const routes = shown(s).map(r => { const sg = new Set(); for (let k = 0; k + 1 < r.nodes.length; k++) sg.add(S.segBetween(r.nodes[k], r.nodes[k + 1])); return sg; });
    const guns = s.insts.filter(i => s.ops[i] !== null && s.cls[i] === 'GUNNER' && !(s.off && s.off[i])), /* a GUNNER the screen shows switched off (LOCKDOWN's lock, a hunter) covers nothing this wave */ covers = i => routes.map((r, k) => S.mine(s, i).some(x => r.has(x)) ? k : -1).filter(k => k >= 0);
    const bare = routes.findIndex(r => r.size && !guns.some(i => S.mine(s, i).some(x => r.has(x)))); if (bare < 0) break;
    const only = {}; routes.forEach((r, k) => { const c = guns.filter(i => covers(i).indexOf(k) >= 0); if (c.length === 1) only[c[0]] = 1; });
    const mover = guns.filter(i => !only[i]).sort((a, b) => covers(a).length - covers(b).length || (a < b ? -1 : 1))[0]; if (!mover) break;
    const hit = b => routes.filter(r => S.BLOCKSEGS[b].some(x => r.has(x))).length;
    const to = bestFree(s, b => (S.BLOCKSEGS[b].some(x => routes[bare].has(x)) ? 1000 : -1e9) + hit(b) * 10 + siteNear(b)); if (to === null || !S.BLOCKSEGS[to].some(x => routes[bare].has(x))) break;
    botMove(s, mover, to); n++;
  }
  return n;
}
function placedOf(s, type) { return s.insts.filter(i => s.itype[i] === type && s.ops[i] !== null).length; }
/** What a rider costs a drafter that weighs it: its morale in its wave (the screen shows both) against the strength of the build, more when it counters the axis it is building, minus what its bonus burn is worth. */
const RIDER_W = 10, RIDER_COUNTER_W = 20, RIDER_GAIN = 20, SHIELD_STEP = 1.5;
let RIDERS = 'avoid', NO_SHIELD = false; // bench controls (opts.riders 'ignore': the drafter never weighs a rider; 'refuse': it takes one only when nothing else is left; 'all': it takes every one it is shown; opts.noShield: LOCKDOWN's SHIELD is never used)
function riderCost(s, o, axes) { if (!o.rider || RIDERS === 'ignore') return 0; if (RIDERS === 'refuse') return 1000; if (RIDERS === 'all') return -1000; const r = o.rider, m = S.riderMorale(S.unitMorale(s, r.kind, r.wave)), power = S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].reduce((q, w) => q + w.str, 0), 0) + (o.str || 0); return r.n * ((axes.indexOf(S.KIND_AXIS[r.kind]) >= 0 ? RIDER_COUNTER_W : RIDER_W) * Math.min(4, m / (2 + power)) - RIDER_GAIN); }
function topAxis(s) { const n = {}; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(w => { if (w.axis !== 'SUPPORT') n[w.axis] = (n[w.axis] || 0) + w.n; })); const b = Object.keys(n).sort((x, y) => n[y] - n[x] || (x < y ? -1 : 1))[0]; return b ? [b] : []; }
function greedyValue(s, o) {
  if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str; const n = S.famCount(s, o.type, o.fam); if (n > 0) v += 4; if (n === 2) v += 3; if (o.two) v += 4;
  S.FUSION_ORDER.forEach(k => { const g = S.FUSIONS[k].fams, mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate))) v += 5; });
  if (s.cmd === 'LOCKDOWN' && s.lock && S.CLASS_TYPE[s.lock] === o.type) v -= 5;
  return Math.max(0, v + 20 - riderCost(s, o, topAxis(s)));
}
function archValue(name) { const A = S.ARCHETYPES[name]; return (s, o) => { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); if (A.fams.indexOf(o.fam) >= 0) return 100 + n * 10 + o.str + (n < L.FUSION.step && !NO_FUSE && S.FUSION_ORDER.some(k => S.FUSIONS[k].fams.indexOf(o.fam) >= 0 && S.FUSIONS[k].fams.every(x => A.fams.indexOf(x) >= 0)) ? PAIR_W : 0) - riderCost(s, o, [A.axis]); if (S.FAMILIES[o.fam].axis === 'SUPPORT') return 20 + o.str + n * 10 - riderCost(s, o, [A.axis]); return Math.max(0, 12 + o.str + (o.two ? 1 : n) * 10 - riderCost(s, o, [A.axis])); }; } /* outside its axis a build deepens what it already holds (n x 10, was 2-3): two capped families are worth more than a scatter, and the screen shows it */
// a forced burn pick (ARCH_BURN / GREEDY_BURN / BURN_WANT) is gone; the base cut lets a board with no burn picks leave clean.
/** The simple drafters. rarity-only: the rarest offer (ties: strength, then offer order), nothing else. deepen: a family it holds, the deepest first, else the strongest. spread: a family it does not hold, a class with none first, else the shallowest. */
function rarityValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; return S.RANK[o.rar] * 10 + o.str; }
function deepenValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); return (n > 0 ? 100 + n * 10 : 0) + o.str; }
function spreadValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam), cls = s.stack[o.type].length; return (n === 0 ? 100 + (cls === 0 ? 50 : 0) : 50 - n * 10) + o.str; }
/** Which of a capstone's two effects a bot takes: CAP_ALT by family, ARCH_ALT where an archetype wants the other (opts.alt forces 1 or 2: the bench's comparison). */
const CAP_ALT = { 'FOLLOW-UP': 2, HOT: 1, AIM: 1, DELAY: 2, BLAST: 2, VIRUS: 1, SIGNAL: 2, JAM: 1, HAYWIRE: 1, CHILL: 1, MARK: 2, REWIRE: 2 }, ARCH_ALT = {};
let ALT_FAM = {}, ALT_FORCE = 0, BOT_NOW = '';
function capChoice(s, o) { if (!o || !o.capstone) return 0; return ALT_FORCE || ALT_FAM[o.stepFam || o.fam] || (ARCH_ALT[BOT_NOW] || {})[o.stepFam || o.fam] || CAP_ALT[o.stepFam || o.fam]; }
/** What a bot gives a FUSION on offer: it takes one when it comes, unless its rider counters the axis it builds. */
let NO_FUSE = false; const PAIR_W = 16, FUSE_V = 500;
const fused = value => (s, o) => (o.fusion ? FUSE_V - riderCost(s, o, topAxis(s)) : value(s, o));
/** SETUP: the family shown that the bot values most (as if it were an offer). */
function chooseSetup(s, value) { let best = null; s.setupFams.forEach(f => { const c = S.setupCard(f), v = value(s, { fam: f, cls: S.FAMILIES[f].cls, type: S.CLASS_TYPE[S.FAMILIES[f].cls], rar: 'C', str: c.str || 1, step: 1, rider: null }); if (!best || v > best.v) best = { f, v }; }); if (best) S.chooseFamily(s, best.f); }
let LATE = null;
function pickBy(s, raw) { const value = fused(raw); if (s.noPicks) { S.skip(s); return; } if (LATE === 'random' && S.actTwo(s)) { const l = s.offers.filter(o => o.fusion || S.famCount(s, o.type, o.fam) < L.FAM_CAP), o = l[Math.floor(rngOf(s.seed * 31 + s.squadNext * 7 + 3)() * l.length)]; if (o) { S.pick(s, o.id, capChoice(s, o)); return; } } let best = null; s.offers.forEach((o, i) => { const v = value(s, o); if (v >= 0 && (!best || v > best.v)) best = { v, i }; }); if (best) S.pick(s, s.offers[best.i].id, capChoice(s, s.offers[best.i])); else if (S.skip(s)) { const a = S.autoPick(s); if (a) S.pick(s, a.id, capChoice(s, a)); } }
// ---- THE EXIT LADDER's policies ----
/** leave: LEAVE at the first chance. plain / hard: always hold that wave. hold: never leave, take the wave that looks better. judge: LEAVE, the PLAIN wave or the HARD wave, whichever looks best from what the screen shows. Each returns true when the raid is over. */
function leaveHalf(s) { if (S.mustChoose(s)) S.leave(s); return s.phase === 'done'; }
const always = v => s => { if (S.mustChoose(s)) S.hold(s, v); return s.phase === 'done'; };
function holdAll(s) { if (S.mustChoose(s)) { const q = choiceValues(s); S.hold(s, q[2] > q[1] ? 2 : 1); } return s.phase === 'done'; }
const worth = (share, prizes) => prizes - L.VALUE.integrity * S.lostOf(share) - L.VALUE.tier[S.tierOf(share).key];
/** How risky wave i looks (0-based), from the screen only: the morale that comes (a DISCIPLINED counts DISC_X-fold), the weakest-covered drawn route (gunned streets weigh COVER_W), how many of its units counter the axes the build holds, how near the last wave came, a hunter in it, how strong the build's stacks are, how late it is. A fixed rule of thumb (weights fitted once on held waves of the greedy and archetype bots, risk log in HISTORY); it runs nothing ahead. */
function waveRisk(s, i, v) { const x = S.withWave(s, i, v, () => riskFeatures(s, i)); let z = RISK.base; Object.keys(x).forEach(k => { z += RISK[k] * x[k]; }); return 1 / (1 + Math.exp(-z)); }
function riskFeatures(s, i) {
  const c = s.closest[s.squadNext - 1], pl = S.spawnPlan(s, i), ax = {}; let tot = 0, power = 0; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(q => { ax[q.axis] = (ax[q.axis] || 0) + q.n; tot += q.n; power += q.str; }));
  const cover = shown(s).filter(r => r.kind !== 'HUNTER').map(r => { let v = 0; for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); s.insts.forEach(j => { if (!s.off[j] && S.BLOCKSEGS[s.ops[j]].indexOf(sg) >= 0) v += S.SEGBY[sg].len * (s.cls[j] === 'GUNNER' ? COVER_W : 1); }); } return v; });
  return { morale: pl.reduce((a, x) => a + S.unitMorale(s, x.kind, i) * (x.outpost ? L.OUTPOST_MORALE : 1) * (x.kind === 'DISCIPLINED' ? 3 : 1), 0) / 10, cover: cover.length ? Math.min.apply(null, cover) / 10 : 0, counter: pl.reduce((a, x) => a + (ax[S.KIND_AXIS[x.kind]] || 0) / Math.max(1, tot), 0), far: c === undefined || c === null ? 9 : c, hunter: pl.filter(x => x.kind === 'HUNTER').length, power: power / 10, late: i / S.nWaves(), push: S.isFinalPush(i) ? 1 : 0, hard: S.varOf(s, i) === 2 ? 1 : 0 };
}
const RISK = { base: -1.22, morale: -0.016, cover: -0.149, counter: 1.19, far: -0.222, hunter: 0.147, power: -0.499, late: 1.6, push: 0.425, hard: 1.523 };
/** The worth a bot gives each choice at an open pause: [LEAVE, hold the PLAIN wave, hold the HARD wave]. A held wave is worth the odds it feels times what it then leaves with, with the best choice again at every later pause (it assumes a held wave burns all its units, half of them before an arrival, and raises its prize by the surplus). */
function choiceValues(s) {
  const nd = S.neededShare(s) * s.unitsTotal, size = [], risk = []; for (let i = s.squadNext; i < S.nWaves(); i++) { risk[i] = [0, waveRisk(s, i, 1), waveRisk(s, i, 2)]; size[i] = [1, 2].map(v => S.spawnPlan(s, i).reduce((a, x) => a + (x.rider ? L.RIDER.burn : L.CHOICE[v === 2 ? 'hard' : 'plain'].burn), 0)); }
  const sh = nb => (s.barMet ? 0 : Math.max(0, nd - nb) / nd), val = (i, v, nb, used) => { const l = S.prizeRanks(), k = l.findIndex(p => p.key === S.prizeOf(i, v).key), j = Math.min(l.length - 1, k + Math.max(0, Math.floor((nb - nd) / L.SURPLUS.per + 1e-9) - used)); return { v: l[j].value, used: used + j - k }; }, at = (i, nb, bank, used) => { return i >= S.nWaves() ? [worth(sh(nb), bank)] : [worth(S.leaveOf(sh(nb)), bank)].concat([1, 2].map(v => risk[i][v] * worth(S.arriveEnd(sh(nb), sh(nb + size[i][v - 1] / 2)), 0) + (1 - risk[i][v]) * (pz => Math.max(...at(i + 1, nb + size[i][v - 1], bank + pz.v, pz.used)))(val(i, v, nb + size[i][v - 1], used)))); };
  return at(s.squadNext, s.burned, s.banked.reduce((a, p) => a + p.value, 0), s.ranksUsed);
}
function holdValue(s) { const q = choiceValues(s); return Math.max(q[1], q[2]); }
function judge(s) { if (S.mustChoose(s)) { const q = choiceValues(s); if (q[0] >= q[1] && q[0] >= q[2]) S.leave(s); else S.hold(s, q[2] > q[1] ? 2 : 1); } return s.phase === 'done'; }
const EXITS = { leave: leaveHalf, hold: holdAll, plain: always(1), hard: always(2), judge };
let EXIT = null; // bench: opts.exit forces a policy on any human bot
let PAIRS = null, RISKLOG = null, PICKS = null; // bench: the paired LEAVE / PLAIN / HARD replays of this raid; the logged features of every held wave; the endings of every pick at an open pause
/** How many of the streets drawn at this Run were drawn at the last one: s.botRep = {all: [shared, drawn], site: the same for waves that march on the site after one that did}. */
function noteStreets(s) { const now = Object.keys(drawn(s).w), p = s.botRep || (s.botRep = { all: [0, 0], site: [0, 0] }), k = s.squadNext, on = S.marchOn(s, k) === null; if (p.last) { const sh = now.filter(x => p.last.indexOf(x) >= 0).length; [['all', true], ['site', on && p.on]].forEach(([q, y]) => { if (y) { p[q][0] += sh; p[q][1] += now.length; } }); } p.last = now; p.on = on && k > 0; }
function drive(s, value, rr, how, exit) {
  let g = 0; while (s.phase !== 'done' && g++ < 60) { let x = null;
    if (s.phase === 'plan') {
      if (PAIRS && S.mustChoose(s)) { const out = PAIRS; PAIRS = null; const v = [worth(S.leaveShare(s), s.banked.reduce((t, p) => t + p.value, 0))].concat([1, 2].map(k => { const c = S.clone(s); S.hold(c, k); drive(c, value, rr, how, judge); return c.result.value; })); PAIRS = out; out.push({ go: S.nWaves() - s.squadNext, clean: s.barMet ? 1 : 0, v }); }
      if (PICKS && s.exitOpen) { const out = PICKS, b = S.clone(s); PICKS = null; if (!exit(b)) { const ends = b.offers.map(o => { const c = S.clone(b); if (S.pick(c, o.id, capChoice(c, o))) return null; humanMoves(c); S.resume(c); drive(c, value, rr, how, exit); return c.result.value; }).filter(x => x !== null); if (ends.length > 1) out.push(ends.some(x => Math.abs(x - ends[0]) > 1e-9) ? 1 : 0); } PICKS = out; }
      if (RISKLOG && S.mustChoose(s)) x = riskFeatures(s, s.squadNext);
      if (exit(s)) break; if (x) x = riskFeatures(s, s.squadNext); if (rr) rr(s); pickBy(s, value); (how.moves || humanMoves)(s);
    }
    noteStreets(s); S.resume(s); if (x) RISKLOG.push({ x, lost: s.phase === 'done' && !s.result.clean && s.arrival !== null ? 1 : 0 });
  }
}
function runHuman(s, style, value, rr, how) { how = how || {}; (how.setup || (x => humanSetup(x, style)))(s); chooseSetup(s, value); const mv = how.moves || humanMoves; if (GUNS) { how = Object.assign({}, how, { moves: x => gunMoves(x, mv) }); gunMoves(s, mv); } S.startRaid(s); drive(s, value, rr, how, EXIT || how.exit || judge); }
/** Bench control (opts.guns): the GUNNERs stand together on the two sides of the drawn street most routes use ('one'), or on rooftops that share no street, so that the most drawn routes cross one and then the other ('two'). They move first; what is left of the relocations goes to the other classes by the usual rule. */
let GUNS = null, GUN_PIN = false;
function gunMoves(s, rest) {
  const g = s.insts.filter(i => s.cls[i] === 'GUNNER' && s.ops[i] !== null), { w, rs } = drawn(s), own = new Set(s.insts.filter(i => s.cls[i] !== 'GUNNER').map(i => s.ops[i])), at = b => S.BLOCKSEGS[b].reduce((a, x) => a + (w[x] || 0), 0), free = Array.from({ length: S.NB }, (_, b) => b).filter(b => !own.has(b) && S.validBlock(b)); let best = null;
  free.forEach(a => free.forEach(b => { if (b <= a) return; const share = S.BLOCKSEGS[a].filter(x => S.BLOCKSEGS[b].indexOf(x) >= 0); if ((GUNS === 'one') !== (share.length > 0)) return; const stay = g.filter(i => s.ops[i] === a || s.ops[i] === b).length, v = rs.reduce((t, r) => { const on = x => r.some(y => S.BLOCKSEGS[x].indexOf(y) >= 0); return t + (GUNS === 'one' ? (r.some(y => share.indexOf(y) >= 0) ? 30 : on(a) || on(b) ? 10 : 0) : (on(a) && on(b) ? 30 : on(a) || on(b) ? 10 : 0)); }, 0) + at(a) + at(b) + stay * 0.4; if (!best || v > best.v + 1e-9) best = { v, a, b }; }));
  if (best) { let to = [best.a, best.b].filter(b => !g.some(i => s.ops[i] === b)); g.filter(i => s.ops[i] !== best.a && s.ops[i] !== best.b).forEach(i => { if (to.length && (s.phase !== 'plan' || s.movesLeft > 0)) S.move(s, i, to.shift()); }); }
  if (s.phase === 'plan') { GUN_PIN = true; rest(s); GUN_PIN = false; } else { aimTraps(s); placeSigns(s); }
}
/** fixed: one good board worked out from the map alone (the streets the shortest roads from the whole entry pool and the outposts share; each class spreads its cover), never moved. Picks: deepen. */
function mapWeights(s) { const w = {}; S.FRONTS[0].concat(S.outpostNodes(s)).forEach(n => { const p = S.route(S.NOS, n, null, S.CACHES[0]); for (let k = 0; p && k + 1 < p.length; k++) { const sg = S.segBetween(p[k], p[k + 1]); w[sg] = (w[sg] || 0) + 1; } }); return w; }
function fixedSetup(s) {
  const w = mapWeights(s), cov = {}; for (let k = 0; k < 2; k++) FIX_ORDER.forEach(c => { if (s.levels[c] <= k) return; let bb = null, bs = -1; freeBlocks(s).forEach(b => { const v = S.BLOCKSEGS[b].reduce((a, x) => a + (w[x] || 0) / (1 + 2 * (cov[c + x] || 0)), 0) + (s.bonus[b] ? 0.3 : 0); if (v > bs + 1e-9) { bs = v; bb = b; } }); S.place(s, bb, c); S.BLOCKSEGS[bb].forEach(x => { cov[c + x] = (cov[c + x] || 0) + 1; }); });
  placeSigns(s);
}

// ---- the oracle ----
const costOf = r => r.clean ? -10000 - (400 - r.tick) : r.lost * 1000 - r.tick;
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }
function actions(s) { const out = []; if (s.noPicks) return [{ kind: 'skip' }]; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); }); if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i }); if (!out.length) out.push({ kind: 'skip' }); return out; }
function applyAct(s, a) { if (a.kind === 'skip') { S.skip(s); return; } if (a.kind === 'reroll') S.reroll(s); const o = s.offers[a.i]; if (o && S.famCount(s, o.type, o.fam) < L.FAM_CAP) S.pick(s, o.id, capChoice(s, o)); else if (!s.decided) { const p = S.autoPick(s); if (p) S.pick(s, p.id); else S.skip(s); } }
function smart(s, rnd, o) {
  humanSetup(s); chooseSetup(s, greedyValue); S.startRaid(s); S.resume(s);
  while (s.phase !== 'done') {
    if ((EXIT || judge)(s)) break;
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
    rs(); if (s.setupFams.length) S.chooseFamily(s, s.setupFams[Math.floor(rnd() * s.setupFams.length)]); S.startRaid(s); S.resume(s);
    while (s.phase !== 'done') { if (S.mustChoose(s)) { if (rnd() < 0.5) S.hold(s, rnd() < 0.5 ? 1 : 2); else { S.leave(s); break; } } const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); for (let k = 0; k < 2; k++) if (rnd() < 0.5) S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB)); rs(); S.resume(s); }
  },
  greedy(s) { runHuman(s, GREEDY_STYLE, greedyValue); },
  fixed(s) { runHuman(s, GREEDY_STYLE, deepenValue, null, { setup: fixedSetup, moves: placeSigns }); },
  rarity(s) { runHuman(s, GREEDY_STYLE, rarityValue); },
  deepen(s) { runHuman(s, GREEDY_STYLE, deepenValue); },
  spread(s) { runHuman(s, GREEDY_STYLE, spreadValue); },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
/** Lead plans (first-FAM): the family first, up to its capstone (a reroll when a pause does not offer it), then the deepest offer, riders weighed like every drafter. */
function leadValue(f) { return (s, o) => { const v = deepenValue(s, o); return v < 0 ? v : Math.max(0.1, (o.fam === f ? v + 200 : v) - riderCost(s, o, [S.FAMILIES[f].axis])); }; }
function leadReroll(f) { return s => { const t = S.CLASS_TYPE[S.FAMILIES[f].cls]; let g = 0; while (s.phase === 'plan' && !s.decided && S.famCount(s, t, f) < L.CAP_AT && S.rerollsLeft(s) > 0 && g++ < 5 && !s.offers.some(o => o.fam === f)) S.reroll(s); }; }
S.FAMILY_ORDER.forEach(f => { const v = leadValue(f); BOTS['first-' + f] = s => runHuman(s, GREEDY_STYLE, v, leadReroll(f)); });
S.ARCH_ORDER.forEach(a => { BOTS[a] = s => runHuman(s, ARCH_STYLE[a], archValue(a), archReroll(a)); });
/** an archetype rerolls a pause whose offers hold none of its families (while rerolls last), as a player chasing a build would. */
function archReroll(name) { const A = S.ARCHETYPES[name]; return s => { let g = 0; while (s.phase === 'plan' && !s.decided && S.rerollsLeft(s) > 0 && g++ < 5 && !s.offers.some(o => A.fams.indexOf(o.fam) >= 0 && S.famCount(s, o.type, o.fam) < L.FAM_CAP && !(RIDERS === 'refuse' && o.rider))) S.reroll(s); }; }

/** One raid by one bot. opts: layout, commander, bonus, levels, noPicks, noFusions, majority (WAVE.majority for this raid), bot. */
function play(name, seed, opts) {
  opts = Object.assign({}, opts || {}); if (opts.drop) opts.levels = Object.assign({}, opts.levels, { [opts.drop]: 0 }); const keepMaj = L.WAVE.majority, keepH = L.HEAT; L.WAVE.majority = opts.majority || null; if (opts.heat) L.HEAT = opts.heat; NO_SIGNS = !!opts.noSigns;
  const decks = opts.archDecks && S.ARCHETYPES[name] ? S.archetypeDecks(name) : opts.decks; // the archetypes draft from the real pool (the default decks); opts.archDecks restores the round 11 archetype-only decks
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + 1); BOT_NOW = name; EXIT = opts.exit ? EXITS[opts.exit] : null; RIDERS = opts.riders || 'avoid'; GUNS = opts.guns || null; ALT_FORCE = opts.alt || 0; ALT_FAM = opts.altFam || {}; NO_SHIELD = !!opts.noShield; NO_WORK = !!opts.noWork; LATE = opts.late || null; NO_GUARD = !!opts.noGuard; NO_FUSE = !!opts.noFusions; PAIRS = opts.pairs ? [] : null; PICKS = opts.picksEnd ? [] : null; BOTS[name](s, rnd, opts.bot); const pairs = PAIRS, pickEnds = PICKS; PAIRS = null; PICKS = null; NO_GUARD = NO_FUSE = false; ALT_FAM = {}; NO_WORK = false; LATE = null; EXIT = null; RIDERS = 'avoid'; GUNS = null; ALT_FORCE = 0; NO_SHIELD = false; L.WAVE.majority = keepMaj; NO_SIGNS = false; L.HEAT = keepH;
  const last = S.nWaves() - 1, A = S.ARCHETYPES[name];
  const cap = S.TYPE_LETTERS.some(t => s.stack[t].some(w => w.cap && (!A || A.fams.indexOf(w.fam) >= 0))), caps = S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].filter(w => w.cap).length, 0), nw = S.nWaves();
  const third = q => Math.min(2, Math.floor(3 * (q - 1) / nw)), aq = s.result.clean ? 0 : (s.result.wave || 0); // a loss is the wave whose unit got in, or the last wave when it ends short
  const axisPicks = {}; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(w => { axisPicks[w.axis] = (axisPicks[w.axis] || 0) + w.n; }));
  const deepAxis = Object.keys(axisPicks).filter(a => a !== 'SUPPORT').sort((a, b) => axisPicks[b] - axisPicks[a] || (a < b ? -1 : 1))[0] || null, deepFam = S.TYPE_LETTERS.reduce((b, t) => s.stack[t].reduce((bb, w) => w.axis === 'SUPPORT' ? bb : !bb || w.n > bb.n || (w.n === bb.n && w.fam < bb.fam) ? w : bb, b), null);
  return { win: s.result.clean, clean: s.result.clean, tier: s.result.tier, unburned: s.result.unburned, fromOutpost: !s.result.clean && !!s.arriverOutpost, doctrine: s.doctrine, deepAxis: deepFam ? deepFam.axis : deepAxis, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, routs: s.routs, signs: s.signTakes, lastLoss: !s.result.clean && s.result.wave === last + 1, arrSquad: s.result.clean ? 0 : (s.result.wave === last + 1 ? 'F' : (s.result.wave || 0)), cap, caps, third: aq ? third(aq) : -1, timeThird: aq ? third(s.squadNext) : -1, outTaken: Object.keys(s.outposts || {}).length, outSpawns: s.outpostSpawns || 0, pauses: s.pausesRun, layout: s.layout, burn: s.result.burned, needed: s.result.needed, early: !!s.result.early, beforeLast: !!s.result.clean && s.result.cleanWave < S.nWaves(), short: !s.result.clean && s.result.kind === 'held', hunts: s.hunts, offHunt: s.offTally.hunt, offLock: s.offTally.lock, held: s.waveEnds.length, burnPicks: S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].reduce((b, w) => b + (w.n >= 2 ? 1 : 0) + (w.n >= L.CAP_AT ? 1 : 0), 0), 0), cmd: s.cmd, push: s.rejoined || 0, pushPlan: (s.rejoin || []).length, heldLoss: s.heldLoss || 0, routs2: s.burned, total: s.unitsTotal, lastStarted: s.squadNext >= S.nWaves(),
    gunRouts: s.rep.GUNNER.routs, cascade: s.cascadeRouts || 0, earlyRouts: (s.routsByWave || []).slice(0, (L.EARLY && L.EARLY.waves) || 3).reduce((a, x) => a + (x || 0), 0), stripped: s.signsStripped || 0, moves: s.movesMade || 0, synHit: s.synHits || 0, synMiss: s.synMiss || 0, escapes: s.huntEscapes || 0,
    riders: s.riders.length, ridersCome: s.units.filter(u => !u.ghost).length ? s.riders.filter(r => r.wave < s.squadNext).length : 0, burnedN: Object.keys(s.burnedSt).length, burnedSum: Object.keys(s.burnedSt).reduce((a, k) => a + s.burnedSt[k], 0), heldN: s.heldWaves.length + (s.result.heldLoss ? 1 : 0), heldLost: s.result.heldLoss ? 1 : 0, prizeValue: s.result.prizeValue || 0, forfeited: s.prizesLost.length, exitSeen: s.barMet ? 1 : 0, value: s.result.value, left: s.result.left ? 1 : 0, exits: s.exitLog, pairs, pickEnds, fusions: s.fusions.slice(), ownFuse: A && s.fusions.some(k => S.FUSIONS[k].fams.every(x => A.fams.indexOf(x) >= 0)) ? 1 : 0, fuseHits: s.fuseHits, dugMean: s.insts.reduce((a, i) => a + (s.dug[i] || 0), 0) / Math.max(1, s.n), ranks: s.ranksUsed, fuseAt: s.fusePause ? (s.fusePause) / nw : 0, raised: s.raisedOffers, lenLast: s.waveLen.length >= nw ? s.waveLen[nw - 1] : 0, lenPrev: s.waveLen.length >= nw ? s.waveLen[nw - 2] : 0, arrWave: s.result.clean || s.arrival === null ? 0 : s.arriverSquad, played: s.squadNext, nw, blocked: s.workUses.block, baited: s.workUses.bait, rep: s.botRep ? s.botRep.all : [0, 0], repSite: s.botRep ? s.botRep.site : [0, 0], openOut: Object.keys(s.outposts).filter(n => s.outposts[n].squad === 2 || s.outposts[n].squad === 3).length, stood: s.stoodDown, aimShots: s.aimShots, aimPaired: s.aimPaired, aimHeld: s.aimHeld, shields: s.shieldsUsed, locks: s.cmdLog ? s.cmdLog.filter(x => x.lock).length : 0, altPicks: S.TYPE_LETTERS.reduce((a, t) => { s.stack[t].forEach(w => { if (w.cap) a[w.fam] = w.alt; }); return a; }, {}), lastWaveClean: !!s.result.clean && s.result.cleanWave === S.nWaves(),
    w4: Math.max(0, s.waveLen.length - 3), wAll: s.waveLen.length, lens: s.waveLen, len4: s.waveLen.slice(3).reduce((a, x) => a + x, 0), shortAll: s.waveLen.filter(x => x <= 12).length, short4: s.waveLen.slice(3).filter(x => x <= 12).length, arr4: s.arrival !== null && s.arriverSquad >= 4 ? 1 : 0, inner4: s.waveLen.filter((x, i) => i >= 3 && s.closest[i] !== undefined && s.closest[i] !== null && s.closest[i] > 0 && s.closest[i] <= s.entryHops[i] / 2).length, twoStreets: s.twoStreets, routs2n: s.routs, capAt: s.capPause / nw, riderRouts: s.riderRouts, shakes: s.shakes, regroups: s.regroups,
    earlyLeak: !s.result.clean && typeof s.result.wave === 'number' && s.result.wave >= 1 && s.result.wave <= ((L.EARLY && L.EARLY.waves) || 3) }; // a loss whose unit got in during waves 1-3 (earlyLeak; with tier OPERATIVE = an operative lost to an early leak)
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win).length, m = k => rs.reduce((a, r) => a + (r[k] || 0), 0) / Math.max(1, n); return { n, wins: w, rate: w / Math.max(1, n), routs: m('routs'), signs: m('signs'), lost: m('lost'), over1: rs.filter(r => r.lost > 1).length / Math.max(1, n), lastLoss: rs.filter(r => r.lastLoss).length, losses: n - w, bySquad: rs.reduce((o, r) => { if (!r.win && r.arrSquad) o[r.arrSquad] = (o[r.arrSquad] || 0) + 1; return o; }, {}), capReach: rs.filter(r => r.cap).length / Math.max(1, n), caps: m('caps'), outTaken: m('outTaken'), outSpawns: m('outSpawns'), thirds: [0, 1, 2].map(k => rs.filter(r => r.third === k).length / Math.max(1, n - w)), timeThirds: [0, 1, 2].map(k => rs.filter(r => r.timeThird === k).length / Math.max(1, n - w)), outLoss: rs.filter(r => r.fromOutpost).length / Math.max(1, n - w), tiers: ['CLEAN', 'INTEGRITY', 'ELITES', 'HEALTH', 'OPERATIVE'].map(k => rs.filter(r => r.tier === k).length / Math.max(1, n)), docs: rs.filter(r => r.doctrine).length / Math.max(1, n), hunts: m('hunts'), huntShare: rs.reduce((a, r) => a + r.offHunt, 0) / Math.max(1, rs.reduce((a, r) => a + r.offHunt + r.offLock, 0)), held: m('held'), early: rs.filter(r => r.early).length / Math.max(1, w), beforeLast: rs.filter(r => r.beforeLast).length / Math.max(1, w), burn: m('burn'), needed: m('needed'), shortEnd: rs.filter(r => r.short).length / Math.max(1, n - w), push: m('pushPlan'), heldLoss: m('heldLoss'), beforeLastStart: rs.filter(r => r.clean && !r.lastStarted).length / Math.max(1, w), byCmd: S.COMMANDERS.reduce((o, c) => { const q = rs.filter(r => r.cmd === c); o[c] = q.length ? q.filter(r => r.win).length / q.length : null; return o; }, {}), noBurnN: rs.filter(r => !r.burnPicks).length, noBurnClean: rs.filter(r => !r.burnPicks && r.clean).length / Math.max(1, rs.filter(r => !r.burnPicks).length), burnPicks: m('burnPicks'),
  gunShare: rs.reduce((a, r) => a + r.gunRouts, 0) / Math.max(1, rs.reduce((a, r) => a + r.routs, 0)), cascade: m('cascade'), earlyRouts: m('earlyRouts'), stripped: m('stripped'), moves: m('moves'), synShare: rs.reduce((a, r) => a + r.synHit, 0) / Math.max(1, rs.reduce((a, r) => a + r.synHit + r.synMiss, 0)), escapes: m('escapes'), earlyLeak: rs.filter(r => r.earlyLeak).length / Math.max(1, n), earlyOp: rs.filter(r => r.earlyLeak && r.tier === 'OPERATIVE').length / Math.max(1, n), riders: m('riders'), ridersCome: m('ridersCome'), burnedN: m('burnedN'), burnedSum: m('burnedSum'), heldN: m('heldN'), heldLossRate: rs.reduce((a, r) => a + r.heldLost, 0) / Math.max(1, rs.reduce((a, r) => a + r.heldN, 0)), prizeValue: m('prizeValue'), forfeited: m('forfeited'), exitSeen: m('exitSeen'), value: m('value'), left: m('left'), fuseAny: rs.filter(r => r.fusions.length).length / Math.max(1, n), ownFuse: m('ownFuse'), fuse2: rs.filter(r => r.fusions.length > 1).length / Math.max(1, n), raised: m('raised'), blocked: m('blocked'), baited: m('baited'), openAny: rs.filter(r => r.openOut > 0).length / Math.max(1, n), shields: m('shields'), locks: m('locks'), lastWaveClean: rs.filter(r => r.lastWaveClean).length / Math.max(1, w), capBoth: rs.filter(r => r.caps >= 2).length / Math.max(1, n) }; }
const CELLS = []; S.LAYOUT_NAMES.forEach(l => S.COMMANDERS.forEach(c => CELLS.push({ layout: l, cmd: c, key: l + '/' + c })));
/** The rows of one (layout x commander) cell: N deals by one bot. map (optional): {cell#deal: raid options, or {skip: true}} per deal (a plain table, so a child process can take it). Rows go through JSON so a child process and this one give the same values. */
function cellRows(name, N, o, extra, map, c) { const out = []; const from = o.from || 1; for (let sd = from; sd < from + N; sd++) { const ex = Object.assign({ layout: c.layout, commander: c.cmd, bot: o, heat: o.heat }, extra || {}, map ? (map[c.key + '#' + sd] || { skip: true }) : {}); if (ex.skip) continue; const r = play(name, sd, ex); r.key = c.key + '#' + sd; out.push(r); } return JSON.parse(JSON.stringify(out)); }
const cellsOf = o => (o.cells ? CELLS.filter(c => o.cells.indexOf(c.key) >= 0) : CELLS);
/** The stats of a bot's rows, cell by cell in CELLS order (so one process and many give the same table). */
function gather(cells, parts) { const all = [], by = {}; parts.forEach((rs, i) => rs.forEach(r => { all.push(r); (by[cells[i].layout] = by[cells[i].layout] || []).push(r); })); const st = stats(all); st.byLayout = {}; st.burnBy = {}; Object.keys(by).forEach(k => { const b = stats(by[k]); st.byLayout[k] = b.rate; st.burnBy[k] = b.burn; }); st.rows = all; return st; }
function runBot(name, N, o, extra, map) { const cs = cellsOf(o); return gather(cs, cs.map(c => cellRows(name, N, o, extra, map, c))); }
/** --jobs: a pool of child processes (child_process.fork of this file with --worker); each task is one cell of one bot; the levers and styles of this process go with the pool. jobs 1 = this process. */
function makePool(jobs) {
  if (jobs <= 1) return { run: (name, N, o, extra, map) => Promise.resolve(runBot(name, N, o, extra, map)), close() {} };
  const fork = require('child_process').fork, queue = [], kids = [], wait = {}; let id = 0;
  const feed = k => { const q = queue.shift(); k.busy = !!q; if (q) k.p.send({ id: q.id, task: q.task }); };
  for (let i = 0; i < jobs; i++) { const k = { p: fork(__filename, ['--worker']), busy: false }; kids.push(k); k.p.send({ L, ARCH_STYLE }); k.p.on('message', m => { const w = wait[m.id]; delete wait[m.id]; w.res(m.rows); feed(k); }); k.p.on('exit', code => { if (code) { console.error('bench child process failed (exit ' + code + ')'); process.exit(2); } }); }
  const one = task => new Promise(res => { const q = { id: ++id, task }; wait[q.id] = { res }; queue.push(q); const k = kids.find(x => !x.busy); if (k) feed(k); });
  return { run: (name, N, o, extra, map) => { const cs = cellsOf(o); return Promise.all(cs.map(c => one({ name, N, o, extra: extra || null, map: map || null, c }))).then(parts => gather(cs, parts)); }, close() { kids.forEach(k => { if (k.p.connected) k.p.disconnect(); }); } };
}
function worker() { process.on('message', m => { if (m.L) { Object.keys(m.L).forEach(k => { L[k] = m.L[k]; }); Object.keys(m.ARCH_STYLE).forEach(k => { ARCH_STYLE[k] = m.ARCH_STYLE[k]; }); return; } const q = m.task; process.send({ id: m.id, rows: cellRows(q.name, q.N, q.o, q.extra, q.map, q.c) }); }); }
const pc = x => (100 * x).toFixed(0) + '%', HUMANS = ['greedy', 'rarity', 'deepen', 'spread'].concat(S.ARCH_ORDER);
const sum = (xs, f) => xs.reduce((a, x) => a + f(x), 0), avg = (xs, f) => sum(xs, f) / Math.max(1, xs.length), rows = xs => xs.reduce((a, x) => a.concat(x.rows), []);
/** How the waves end, over a set of raids: from wave 4 on, the share that reached the inner half of the map without an arrival and the share with one; the share of all waves (and of waves from 4 on) that were over in 12 ticks or less; the mean length. */
function waveEnds(rs) { const n = Math.max(1, sum(rs, r => r.w4)); return { inner: sum(rs, r => r.inner4) / n, arr: sum(rs, r => r.arr4) / n, short: sum(rs, r => r.shortAll) / Math.max(1, sum(rs, r => r.wAll)), short4: sum(rs, r => r.short4) / n, len: sum(rs, r => r.len4) / n, two: sum(rs, r => r.twoStreets) / Math.max(1, sum(rs, r => r.routs2n)) }; }
const weText = w => 'inner half ' + pc(w.inner) + ', arrivals ' + pc(w.arr) + ', 12 ticks or less ' + pc(w.short) + ' (from wave 4 on ' + pc(w.short4) + '), mean ' + w.len.toFixed(1) + ' ticks, routed on a second street ' + pc(w.two);
function line(name, st) { return name.padEnd(12) + pc(st.rate).padStart(5) + '  ' + ['RIVER', 'GRID', 'PLAZA'].map(l => (st.byLayout[l] !== undefined ? pc(st.byLayout[l]) : '-').padStart(5)).join('') + '  ' + S.COMMANDERS.map(c => (st.byCmd[c] === null ? '-' : pc(st.byCmd[c])).padStart(9)).join('') + '  ' + st.tiers.map(x => String(Math.round(100 * x)).padStart(3)).join('/') + '  value ' + st.value.toFixed(2).padStart(6) + '  caps ' + st.caps.toFixed(1) + ' fused ' + pc(st.fuseAny) + '  riders ' + st.riders.toFixed(1) + '  moves ' + st.moves.toFixed(1) + '  leaks ' + pc(st.earlyLeak); }
/** Every family's two capstone effects (--caps): the same raids with only that family's effect swapped. */
async function swapReport(N, RB) {
  const eff = await Promise.all(S.FAMILY_ORDER.map(f => Promise.all([1, 2].map(alt => RB('first-' + f, N, { altFam: { [f]: alt } }))))); console.log('capstone swap, the plan that leads with the family (raids that took its capstone both ways): clean WIDE / TALL, mean value WIDE / TALL:');
  S.FAMILY_ORDER.forEach((f, i) => { const q = eff[i][0].rows.map((x, k) => [x, eff[i][1].rows[k]]).filter(z => z[0].altPicks[f] && z[1].altPicks[f]); console.log('  ' + f.padEnd(10) + String(q.length).padStart(4) + '   ' + [0, 1].map(k => pc(avg(q, z => (z[k].clean ? 1 : 0)))).join(' / ') + '   ' + [0, 1].map(k => avg(q, z => z[k].value).toFixed(2)).join(' / ')); });
}
/** Loss by arrival per wave for a set of rows: {waves to go: [lost, played]} over the last `last` waves. */
function hazard(rs, last) { const h = {}; for (let k = 0; k < last; k++) h[k] = [0, 0]; rs.forEach(r => { for (let k = 0; k < last; k++) { const w = r.nw - k; if (r.played >= w) { h[k][1]++; if (r.arrWave === w) h[k][0]++; } } }); return h; }
const TARGETS = { repeat: '55%+ of drawn streets repeat from pause to pause', workWorth: 'street work worth 10+ points', workUse: 'BLOCK and BAIT each used in a third of raids', static: 'no relocations but street work: under 50% clean', dropCost: 'losing any class costs every plan 10+ points', archSpread: 'archetypes within 20 points', archBand: 'archetypes about 50-75%', nearDeepen: 'archetypes level with or above deepen (within 5)', mapSpread: 'no archetype differs by more than 25 points between maps', late: 'a late pick worth 8+ points over a random one', counterDrop: 'each archetype drops over 20 under its counter', random: 'random under 10%', noPicks: 'no picks under 10%', lockdown: 'LOCKDOWN at least 45% for every archetype', riders: 'weighing riders beats refusing all and taking all', choiceUse: 'LEAVE, PLAIN and HARD each best at 20%+ of exit pauses' };
/** The table. Without --quick it adds the controls: no street work, static boards with and without it, each class taken away, random late picks, counter majorities, riders and the paired exit replays. */
async function report(N, o) {
  const t0 = Date.now(), res = {}, t = {}, pool = makePool(o.jobs || 1), RB = (name, n, extra, map) => pool.run(name, n, o, extra, map), bots = o.bots || ['random'].concat(HUMANS);
  console.log('Mock P bench: ' + N + ' deals a cell from deal ' + (o.from || 1) + ', ' + cellsOf(o).length + ' cells (map x commander).\n' + 'bot'.padEnd(12) + 'clean  RIVER GRID PLAZA  ' + S.COMMANDERS.map(c => c.padStart(9)).join('') + '  clean/integrity/elites/health/operative');
  const q1 = bots.map(b => RB(b, N)), np = bots.indexOf('greedy') >= 0 ? RB('greedy', N, { noPicks: true }) : null; for (let i = 0; i < bots.length; i++) { res[bots[i]] = await q1[i]; console.log(line(bots[i], res[bots[i]])); } if (np) { res.nopicks = await np; console.log(line('no picks', res.nopicks)); }
  const ar = S.ARCH_ORDER.filter(a => res[a]), hb = HUMANS.filter(b => res[b]), rate = a => res[a].rate;
  if (hb.length) { const w = waveEnds(rows(hb.map(b => res[b]))); res.waves = w; console.log('how waves end (human bots): ' + weText(w)); S.LAYOUT_NAMES.forEach(l => { const rs = rows(hb.map(b => res[b])).filter(r => r.layout === l); if (rs.length) console.log('  ' + l.padEnd(6) + ' ' + weText(waveEnds(rs)) + '; loss by arrival, last 5 waves ' + [4, 3, 2, 1, 0].map(k => { const h = hazard(rs, 5)[k]; return pc(h[0] / Math.max(1, h[1])); }).join(' ') + '; ticks by wave ' + Array.from({ length: Math.max(...rs.map(r => r.nw)) }, (_, k) => { const q = rs.filter(r => r.lens[k]); return avg(q, r => r.lens[k]).toFixed(0); }).join(' ')); }); }
  if (ar.length) {
    const A = rows(ar.map(a => res[a])), fz = A.filter(r => r.fuseAt), cz = A.filter(r => r.capAt), half = A.filter(r => r.fuseAt && r.fuseAt <= 0.5).length / A.length, tiers = [0, 1, 2, 3, 4].map(k => avg(ar, a => res[a].tiers[k]));
    console.log('archetypes: mean ' + pc(avg(ar, rate)) + '; first capstone in ' + pc(cz.length / A.length) + ' of raids, at ' + pc(avg(cz, r => r.capAt)) + ' of the waves; first fusion in ' + pc(fz.length / A.length) + ', at ' + pc(avg(fz, r => r.fuseAt)) + '; a fusion by half way ' + pc(half) + '; endings ' + tiers.map(pc).join(' / ') + '; riders that came ' + avg(A, r => r.ridersCome).toFixed(2) + ' a raid, routed ' + avg(A, r => r.riderRouts).toFixed(2));
    if (ar.length > 1) t.archSpread = Math.max(...ar.map(rate)) - Math.min(...ar.map(rate)) <= 0.20 + 1e-9; t.archBand = ar.every(a => rate(a) >= 0.475 && rate(a) <= 0.775); if (res.deepen) t.nearDeepen = ar.every(a => rate(a) >= res.deepen.rate - 0.05 - 1e-9); if (!o.cells) t.mapSpread = ar.every(a => { const l = Object.values(res[a].byLayout); return Math.max(...l) - Math.min(...l) <= 0.25 + 1e-9; }); if (!o.cells) t.lockdown = ar.every(a => res[a].byCmd.LOCKDOWN >= 0.445);
    const rp = k => sum(A, r => r[k][0]) / Math.max(1, sum(A, r => r[k][1])), use = k => A.filter(r => r[k] > 0).length / A.length, fh = {}; A.forEach(r => Object.keys(r.fuseHits).forEach(k => { const f = fh[k] = fh[k] || [0, 0]; f[0] += r.fuseHits[k]; f[1]++; }));
    console.log('drawn streets that repeat from pause to pause ' + pc(rp('rep')) + ' (between waves that march on the site ' + pc(rp('repSite')) + '); BLOCK used in ' + pc(use('blocked')) + ' of raids, BAIT in ' + pc(use('baited')) + '; works a raid ' + avg(A, r => r.blocked + r.baited).toFixed(1) + '; relocations ' + avg(A, r => r.moves).toFixed(1) + '; dug in at the end ' + avg(A, r => r.dugMean).toFixed(1) + ' of ' + L.DUG.max + '; prize ranks from surplus ' + avg(A, r => r.ranks).toFixed(2) + ' a raid; fusion triggers a raid that took it ' + Object.keys(fh).sort().map(k => k + ' ' + (fh[k][0] / fh[k][1]).toFixed(0)).join(', '));
    t.repeat = rp('rep') >= 0.55; t.workUse = use('blocked') >= 1 / 3 && use('baited') >= 1 / 3;
  }
  if (res.random) t.random = res.random.rate < 0.10; if (res.nopicks) t.noPicks = res.nopicks.rate < 0.10;
  if (!o.quick && ar.length) {
    const each = x => Promise.all(ar.map(a => RB(a, N, typeof x === 'function' ? x(a) : x))), gun = ['greedy', 'deepen'].concat(ar).filter(b => res[b]);
    const [ct, ig, rf, ho, nw, sw, sn, lt, dr] = await Promise.all([each(a => ({ majority: S.COUNTER_OF[S.ARCHETYPES[a].axis] })), each({ riders: 'all' }), each({ riders: 'refuse' }), each({ exit: 'hold', pairs: true }), Promise.all(gun.map(b => RB(b, N, { noWork: true }))), Promise.all(gun.map(b => RB(b, N, { moves: 0 }))), Promise.all(gun.map(b => RB(b, N, { moves: 0, noWork: true }))), Promise.all(gun.map(b => RB(b, N, { late: 'random' }))), Promise.all(CLASSES.map(c => each({ drop: c })))]);
    console.log('under its counter: ' + ar.map((a, i) => a + ' ' + pc(rate(a)) + ' -> ' + pc(ct[i].rate)).join(', ')); t.counterDrop = ar.every((a, i) => rate(a) - ct[i].rate > 0.20);
    const M = xs => avg(xs, x => x.rate), base = gun.map(b => res[b]), vs = xs => gun.map((b, i) => b + ' ' + pc(xs[i].rate) + ' (' + S.LAYOUT_NAMES.map(l => (xs[i].byLayout[l] === undefined ? '-' : pc(xs[i].byLayout[l]))).join('/') + ')').join(', ') + '; mean ' + pc(M(xs));
    console.log('no street work: ' + vs(nw) + ' against ' + pc(M(base)) + ' with it'); t.workWorth = M(base) - M(nw) >= 0.10 - 1e-9;
    console.log('no relocations, street work: ' + vs(sw)); console.log('no relocations, no street work: ' + vs(sn)); t.static = sw.every(x => x.rate < 0.50);
    console.log('a random pick at every pause after the first capstone: ' + vs(lt) + ' against ' + pc(M(base))); t.late = M(base) - M(lt) >= 0.08 - 1e-9;
    console.log('without both installations of a class (points lost, ' + ar.join(' / ') + '): ' + CLASSES.map((c, k) => c + ' ' + ar.map((a, i) => Math.round(100 * (rate(a) - dr[k][i].rate))).join(' / ')).join(', ')); t.dropCost = CLASSES.every((c, k) => ar.every((a, i) => rate(a) - dr[k][i].rate >= 0.10 - 1e-9));
    const V = xs => avg(xs, x => x.value), R = xs => avg(xs, x => x.rate), jd = ar.map(a => res[a]); console.log('riders refused / weighed / all taken (archetypes): clean ' + [rf, jd, ig].map(x => pc(R(x))).join(' / ') + ', value ' + [rf, jd, ig].map(x => V(x).toFixed(2)).join(' / ') + ', riders ' + [rf, jd, ig].map(x => avg(x, y => y.riders).toFixed(1)).join(' / ')); t.riders = V(jd) > V(rf) && V(jd) > V(ig) && R(jd) > R(rf) && R(jd) > R(ig);
    const ps = rows(ho).reduce((a, r) => a.concat(r.pairs || []), []), best = q => { const c = [0, 0, 0]; q.forEach(p => { const m = Math.max(...p.v), w = [0, 1, 2].filter(i => p.v[i] > m - 1e-9); w.forEach(i => { c[i] += 1 / w.length; }); }); return c.map(x => x / Math.max(1, q.length)); }, bt = q => best(q).map(pc).join(' / ') + ' of ' + q.length, all = best(ps), sh = ps.filter(p => !p.clean), ls = best(sh)[0] * sh.length / Math.max(1, ps.length);
    console.log('best of LEAVE / PLAIN / HARD at an exit pause (each replayed from the same pause): ' + bt(ps) + '; by waves to go ' + [3, 2, 1].map(k => k + ': ' + bt(ps.filter(p => p.go === k))).join(', ') + '; clean ' + bt(ps.filter(p => p.clean)) + '; short ' + bt(sh) + '; LEAVE while short is best at ' + pc(ls) + ' of all exit pauses'); t.choiceUse = all.every(x => x >= 0.20); res.best = all;
    const used = {}; rows(jd).forEach(r => r.exits.forEach(x => { const k = x.choice + (x.choice === 'leave' ? (x.share > 0 ? ' short' : ' clean') : ''); used[k] = (used[k] || 0) + 1; })); const un = sum(Object.keys(used), k => used[k]); console.log('the bots chose: ' + Object.keys(used).sort().map(k => k + ' ' + pc(used[k] / un)).join(', ') + '; held waves lost ' + pc(sum(rows(jd), r => r.heldLost) / Math.max(1, sum(rows(jd), r => r.heldN))));
  }
  if (o.caps) await swapReport(N, RB);
  console.log('targets: ' + Object.keys(t).map(k => TARGETS[k] + ' ' + (t[k] ? 'MET' : 'MISSED')).join('; ') + '; ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s');
  if (o.json) { Object.keys(res).forEach(k => { delete res[k].rows; }); console.log('JSON ' + JSON.stringify({ N, res, t })); }
  pool.close(); return Object.keys(t).every(k => t[k]);
}

// ---- the price bench: ticks bought per unit of each piece ----
/** One probe per piece: the family that carries it, the delta added and (x) a probe strength other than PRICE_X where PRICE_X saturates the piece (STOP: a jam above STOP_MAX buys nothing more). */
const PROBES = {
  STOP: { fam: 'JAM', d: 2, x: 2 }, CHAIN: { fam: 'FOLLOW-UP', d: 1 }, MORALE: { fam: 'AIM', d: 2 }, OVER: { fam: 'HOT', d: 0.3 }, CRIT: { fam: 'AIM', d: 3 },
  REVERSE: { fam: 'HAYWIRE', d: 2 }, SLOW: { fam: 'CHILL', d: 1 }, LINGER: { fam: 'CHILL', d: 2 }, AREA: { fam: 'CHILL', d: 1 }, FREEZE: { fam: 'BLAST', d: 2 }, COUNT: { fam: 'BLAST', d: 1 },
  HELD: { fam: 'AIM', d: 2 }, SIGN: { fam: 'SIGNAL', d: 1 }, VULN: { fam: 'MARK', d: 2 }, RATE: { fam: 'REWIRE', d: 3 }
};
const PRICE_BOARDS = ['RIVER', 'GRID', 'PLAZA'], PRICE_X = 4;
/** The race margin of one measured raid: the mean arrival tick of the corp units minus the burn finish tick (the raid runs on until every unit has arrived). Bigger = more ticks bought. */
function measured(layout, seed, fam, boost, x) {
  const s = S.newRaid(seed, null, { layout, commander: 'NONE', bonus: [], noPicks: true, measure: true, grant: fam ? [{ fam, x: x || PRICE_X }] : [], boost: boost && fam ? { [fam]: boost } : null });
  humanSetup(s, GREEDY_STYLE); S.startRaid(s); let g = 0; while (s.phase !== 'done' && g++ < 50) { if (s.phase === 'plan') { S.skip(s); placeSigns(s); } S.resume(s); }
  return s;
}
/** The tick the burn finishes on a measured bench raid (a family granted at strength x, or none). */
function burnFinish(layout, seed, fam, x) { const s = measured(layout, seed, fam, null, x); return s.burnDone === null ? L.MAX_T : s.burnDone; }
function margin(layout, seed, fam, boost, x) {
  const s = measured(layout, seed, fam, boost, x);
  const bd = s.burnDone === null ? L.MAX_T : s.burnDone;
  // the default margin is per unit (each unit's walk from its own spawn to the site, averaged) minus the burn finish: wave timing (WAVE_MARKS) moves the spawns, not the walks
  return MARGIN_FIRST ? (s.firstArrival === null ? L.MAX_T : s.firstArrival) - bd : MARGIN_MEAN ? s.meanArrival - bd : s.meanTransit - bd;
}
let MARGIN_FIRST = false, MARGIN_MEAN = false; // --mean: the whole-raid margin (mean arrival tick); --first: the race margin on the FIRST arrival (what decides a raid) instead of the mean arrival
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
module.exports = { hazard, chooseSetup, gunMoves, waveEnds, workScore, bestWork, aimTraps, drive, riskLog: x => { RISKLOG = x; }, riderCost, leaveHalf, holdAll, judge, holdValue, choiceValues, waveRisk, riskFeatures, RISK, EXITS, capChoice, CAP_ALT, ARCH_ALT, fixedSetup, coverScore, cellRows, makePool, botMove, pickBy, greedyValue, archValue, rarityValue, deepenValue, spreadValue, burnFinish, famValue, setStyle, ARCH_STYLE, STYLE, BOTS, play, stats, runBot, report, actions, applyAct, costOf, CELLS, humanSetup, placeSigns, humanMoves, priceBench, margin, PROBES };
if (require.main === module) {
  const raw = process.argv.slice(2); if (raw.includes('--worker')) { worker(); return; } raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='), path = kv[0].split('.'); let o = L; while (path.length > 1) o = o[path.shift()]; o[path[0]] = JSON.parse(kv[1]); } });
  const val = k => { const i = raw.indexOf(k); return i >= 0 ? raw[i + 1] : undefined; }, skipv = new Set(['--from', '--jobs', '--lev', '--bots', '--smart', '--cells', '--lapse', '--style', '--fams', '--heat']);
  const a = raw.filter((x, i) => !x.startsWith('--') && !skipv.has(raw[i - 1])), o = {};
  raw.forEach((x, i) => { if (x === '--style') { const p = raw[i + 1].split(':'), st = {}; p[1].split(',').forEach(kv => { const q = kv.split('='); st[q[0]] = q[1]; }); setStyle(p[0], st); } }); // bench: --style Arch:CLASS=style,... overrides an archetype's placement styles
  if (raw.includes('--first')) MARGIN_FIRST = true; if (raw.includes('--mean')) MARGIN_MEAN = true;
  if (raw.includes('--price')) { priceBench(+a[0] || 8); process.exit(0); }
  if (raw.includes('--famvalue')) { famValue(+a[0] || 6, val('--fams') ? val('--fams').split(',') : null); process.exit(0); }
  if (val('--bots')) o.bots = val('--bots').split(','); if (val('--smart')) o.smart = +val('--smart'); if (val('--cells')) o.cells = val('--cells').split(','); if (val('--lapse')) o.lapse = +val('--lapse');
  if (raw.includes('--caps')) o.caps = true; if (raw.includes('--quick')) o.quick = true; if (val('--from')) o.from = +val('--from'); if (val('--heat')) o.heat = +val('--heat'); if (raw.includes('--json')) o.json = true;
  o.jobs = Math.max(1, Math.min(4, val('--jobs') ? +val('--jobs') : 4)); // at most 4 child processes
  report(+a[0] || 24, o).then(ok => { console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }, e => { console.error(e); process.exit(2); });
}
