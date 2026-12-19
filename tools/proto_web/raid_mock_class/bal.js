// Balance bots and bench for Mock P. Every bot plays through the sim's public API and reads only what the screen shows (except smart, an oracle). Results by round: HISTORY.md.
// Every human bot decides LEAVE / HOLD by `judge` (the odds it feels from what the screen shows times what the raid would then pay, LEVERS.VALUE), spends relocations on moves, a SHIELD or a WRECK (humanMoves), keeps its best untaken offer and aims its traps at the busiest street.
// Raid options (play opts) that switch one of those off or force it: exit 'leave' | 'hold' | 'judge', riders 'ignore', alt 1 | 2 (every capstone), altFam {FAMILY: 1 | 2}, noShield, noWreck, noKeep; pairs: true replays LEAVE and HOLD from every open pause of an always-hold raid.
// Usage: node bal.js [deals=24] [--bots greedy,Labyrinth,...] [--cells RIVER/LOCKDOWN,...] [--smart N] [--no-counter] [--json] [--jobs N] [--from 25] [--lev KEY=JSON ...]   (--from: the first deal, default 1; --jobs: child processes, default 4, at most 4; 1 = this process; the table is the same either way)
//        node bal.js --price [seeds=8]   re-measures the hidden piece prices in ticks bought on 3 reference boards and prints measured vs lever (flags > 15% off).
// Every (layout x commander) cell is played with `deals` deals: 3 layouts x 4 commanders = 12 cells.
// random: random rooftops, picks, moves and signs.
// greedy: THE HUMAN PROXY. It uses only what the screen shows (drawn routes, entries, the commander's rule, the offers, its own build). DECOY ghosts look exactly like real units to it. No clone, no outcome. Rules (README "How to win"):
//   1. SAPPERs stand beside the street the most drawn routes share; GUNNERs cover busy streets and barricades; HACKERs stand at junctions where routes split and place false signs that lengthen the drawn routes most (through walls and guns); FIXERs near the site.
//   2. At each pause idle installations move onto the streets the drawn routes use; signs are placed again.
//   3. Picks: stack a family it already owns, a combo mate, else the strongest offer.
// archetypes (one per axis-led build): Labyrinth (MISDIRECT), Glacier (SLOW), Trapper (TRAP), Stasis (STOP), Terror (BREAK), Pyre (BURN). Each plays the greedy rules with its archetype decks (its classes draw only its families: a campaign-built deck)
//   and picks its axis families first (stacking toward the capstone), then SUPPORT, then the strongest. "vs counter" = the same deals with that axis's counter kind as every squad's majority (WAVE.majority, a bench lever).
// smart: an ORACLE (a ceiling, not a human): greedy setup, then at each pause it tries every pick / reroll with the sim as its oracle (two alternative futures), and a few moves.
// Targets (designer 2026-12-16, round 6 balance pass, DECISIONS "Raid mock P round 6 balance targets"): smart's mean integrity lost per raid under 1.0 (unburned evidence at the first arrival; a clean exit loses 0), with the share of raids losing more than 1 reported for every bot;
//   the six archetypes' overall clean-exit rates within 20 points of each other (max - min; each build a niche); each loses MORE than 20 points when its counter is the squad majority; random under 10%; no-picks greedy under 10%; the BURN-led bot (Pyre) is not the best archetype.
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
const wallNear = (s, b) => S.BLOCKSEGS[b].some(sg => s.traps[sg]) ? 1 : 0; // round 9: next to a trap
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
/** The drawn routes' score: their length, plus every barricade and gunned street they cross (what the screen shows). */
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
function humanSetup(s, style) { placeBarricade(s); placeAll(s, style || GREEDY_STYLE); S.refresh(s); coverGun(s); S.refresh(s); placeSigns(s); }
/** The streets the drawn routes use: the only ones where the barricade can change a route. */
function barSpots(s) { const on = {}; const add = () => shown(s).forEach(r => { for (let k = 0; k + 1 < r.nodes.length; k++) on[S.segBetween(r.nodes[k], r.nodes[k + 1])] = 1; }); add(); if (s.barricade) S.withStreet(s, 'barricade', null, add); return Object.keys(on).filter(x => x !== s.barricade).sort(); }
const BAR_GAIN = 4, KEEP_RANK = 2; // a pause moves the barricade only for this much more cover; a bot keeps only a rare offer
/** The cover score of the redrawn routes with the barricade moved to a street. */
function barScore(s, sg) { return S.withStreet(s, 'barricade', sg, () => { const { w, rs } = drawn(s); return coverScore(s, w, null, null, rs); }); }
let NO_BAR = false;
/** At setup, before the installations: the street whose barricade bunches the routes of the map's entries most, so the installations have fewer streets to cover. */
function placeBarricade(s) {
  if (NO_BAR) return; const site = S.CACHES[0], pool = S.entryPool(0), funnel = () => { const w = {}; pool.forEach(e => { const p = S.route(s, e, null, site); for (let k = 1; k < p.length; k++) { const g = S.segBetween(p[k - 1], p[k]); w[g] = (w[g] || 0) + 1; } }); return w; }, score = w => Object.keys(w).reduce((a, g) => a + w[g] * w[g], 0);
  const w0 = funnel(); let best = null, bv = score(w0); Object.keys(w0).sort().forEach(sg => { const v = S.withStreet(s, 'barricade', sg, () => score(funnel())); if (v > bv + 1e-9) { bv = v; best = sg; } }); if (best) S.setBarricade(s, best);
}
/** Round 12b: the human bots never move an installation back to the rooftop it left this pause (round 12's cover rules could spend both relocations of a pause on a move and its undo: a GUNNER 16 -> 4 -> 16 left a wave 2 route bare). */
function botMove(s, i, to) { const k = s.squadNext; if (!s.botLeft || s.botLeft.k !== k) s.botLeft = { k, m: {} }; if (s.phase === 'plan' && s.botLeft.m[i] === to) return 'back'; const from = s.ops[i], e = S.move(s, i, to); if (!e && s.phase === 'plan') s.botLeft.m[i] = from; return e; }
const FIX_ORDER = ['GUNNER', 'HACKER', 'SAPPER', 'FIXER'], COVER_W = 1.5, MOVE_GAIN = 1.08, BARE_W = 6;
/** Round 13: how well a board covers the drawn routes: every street a route uses counts for each class that acts on it (a second installation of a class on it adds less; the GUNNER weighs COVER_W). i at b: the same board with one installation moved. A drawn route that crosses no street of a working GUNNER costs BARE_W (nothing there routs it). Switched-off installations cover nothing. What the screen shows only. */
function coverScore(s, w, i, b, rs) { const cov = {}; let t = 0; s.insts.forEach(j => { if (s.off[j]) return; S.BLOCKSEGS[j === i ? b : s.ops[j]].forEach(x => { const c = cov[s.cls[j] + x] || 0; t += (w[x] || 0) / (1 + 2 * c) * (s.cls[j] === 'GUNNER' ? COVER_W : 1); cov[s.cls[j] + x] = c + 1; }); }); (rs || []).forEach(r => { if (!r.some(x => cov['GUNNER' + x])) t -= BARE_W; }); return t; }
/** The drawn routes as streets, and how many of them use each street (a HUNTER's counts half). */
function drawn(s) { const w = {}, rs = shown(s).map(r => { const l = []; for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); w[sg] = (w[sg] || 0) + (r.kind === 'HUNTER' ? 0.5 : 1); l.push(sg); } return l; }); return { w, rs }; }
/** The cover score of the board once a wreck is blocked or cleared: the routes redraw at once, so a player sees the same before Undo. Nothing is played ahead. */
function wreckScore(s, how, sg) { return S.withStreet(s, how, sg, () => { const { w, rs } = drawn(s); return coverScore(s, w, null, null, rs); }); }
let WVER = 1e12, NO_WRECK = false, NO_KEEP = false;
/** Every SAPPER's first trap goes on the busiest drawn street round its rooftop. */
function aimTraps(s) { const { w } = drawn(s); s.insts.forEach(i => { if (s.cls[i] !== 'SAPPER' || s.off[i]) return; const o = S.mine(s, i).filter(x => !s.traps[x] || s.traps[x].inst === i).sort((a, b) => (w[b] || 0) - (w[a] || 0) || (a < b ? -1 : 1)); if (o.length && s.trapTarget[i] !== o[0]) S.setTrap(s, i, o[0]); }); }
/** Round 13 relocations (critic c1's rule; it replaces the style / cover-gun rules of rounds 10-12b, which fell behind once burned streets shift the routes): each of the pause's moves is the one that raises the cover of the drawn routes most, if it gains 8% or more; then the signs. */
function humanMoves(s) {
  let left = S.movesCap(s); if (s.phase === 'plan') left = s.movesLeft; let n = 0;
  while (left > 0) {
    const { w, rs } = drawn(s);
    let best = null, bv = coverScore(s, w, null, null, rs); bv += Math.abs(bv) * (MOVE_GAIN - 1); s.insts.forEach(i => freeBlocks(s).forEach(b => { const v = coverScore(s, w, i, b, rs); if (v > bv + 1e-9) { bv = v; best = { i, b }; } }));
    if (!NO_SHIELD) S.shieldable(s).forEach(i => { delete s.off[i]; const v = coverScore(s, w, null, null, rs) + SHIELD_STEP * s.owned[s.itype[i]].length; s.off[i] = 1; if (v > bv + 1e-9) { bv = v; best = { i, shield: 1 }; } }); // round 14: a SHIELD is weighed against a relocation by the cover it gives back, a little more for a class with upgrades
    if (!NO_WRECK && s.phase === 'plan') { const wm = S.wreckMoves(s); ['block', 'clear'].forEach(how => wm[how].forEach(sg => { const v = wreckScore(s, how, sg); if (v > bv + 1e-9) { bv = v; best = { how, sg }; } })); }
    if (!NO_BAR && s.phase === 'plan') { barSpots(s).forEach(sg => { const v = barScore(s, sg); if (v - BAR_GAIN > bv + 1e-9) { bv = v - BAR_GAIN; best = { bar: sg }; } }); }
    if (!best || (best.bar ? S.setBarricade(s, best.bar) : best.how ? S.wreckMove(s, best.how, best.sg) : best.shield ? S.shieldInst(s, best.i) : botMove(s, best.i, best.b))) break; n++; left = s.phase === 'plan' ? s.movesLeft : left - 1;
  }
  aimTraps(s); placeSigns(s); return n;
}
const GUN_COVER_MOVES = 3;
/** Round 10 (a wave plays out: every unit must be routed, and only gunfire routs): a drawn route that crosses no GUNNER street gets one: the GUNNER that is no route's only gunfire moves to the free rooftop on that route whose streets the most drawn routes cross. At most GUN_COVER_MOVES per pause; what the screen shows only. */
function coverGun(s) {
  let n = 0;
  for (let m = 0; m < GUN_COVER_MOVES; m++) {
    const routes = shown(s).map(r => { const sg = new Set(); for (let k = 0; k + 1 < r.nodes.length; k++) sg.add(S.segBetween(r.nodes[k], r.nodes[k + 1])); return sg; });
    const guns = s.insts.filter(i => s.ops[i] !== null && s.cls[i] === 'GUNNER' && !(s.off && s.off[i])), /* round 12b: a GUNNER the screen shows switched off (LOCKDOWN's lock, a hunter) covers nothing this wave */ covers = i => routes.map((r, k) => S.mine(s, i).some(x => r.has(x)) ? k : -1).filter(k => k >= 0);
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
/** Round 13: what a rider costs a drafter that weighs it: RIDER_W, more when it is the counter of the axis it is building. The screen shows the rider on the offer. */
const RIDER_W = 2, RIDER_COUNTER_W = 8, SHIELD_STEP = 1.5;
let RIDERS = 'avoid', NO_SHIELD = false; // bench controls (opts.riders 'ignore': the drafter never weighs a rider; opts.noShield: LOCKDOWN's SHIELD is never used)
function riderCost(o, axes) { if (!o.rider || RIDERS === 'ignore') return 0; return o.rider.n * (axes.indexOf(S.KIND_AXIS[o.rider.kind]) >= 0 ? RIDER_COUNTER_W : RIDER_W); }
function topAxis(s) { const n = {}; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(w => { if (w.axis !== 'SUPPORT') n[w.axis] = (n[w.axis] || 0) + w.n; })); const b = Object.keys(n).sort((x, y) => n[y] - n[x] || (x < y ? -1 : 1))[0]; return b ? [b] : []; }
function greedyValue(s, o) {
  if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1;
  let v = o.str; const n = S.famCount(s, o.type, o.fam); if (n > 0) v += 4; if (n === 2) v += 3;
  S.FUSION_ORDER.forEach(k => { const g = S.FUSIONS[k].fams, mate = g[0] === o.fam ? g[1] : g[1] === o.fam ? g[0] : null; if (mate && S.TYPE_LETTERS.some(t => S.hasFam(s, t, mate))) v += 5; });
  if (s.cmd === 'LOCKDOWN' && s.lock && S.CLASS_TYPE[s.lock] === o.type) v -= 5;
  return Math.max(0, v + 20 - riderCost(o, topAxis(s)));
}
function archValue(name) { const A = S.ARCHETYPES[name]; return (s, o) => { if (S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); if (A.fams.indexOf(o.fam) >= 0) return 100 + n * 10 + o.str + (n < L.FUSION.step && !NO_FUSE && S.FUSION_ORDER.some(k => S.FUSIONS[k].fams.indexOf(o.fam) >= 0 && S.FUSIONS[k].fams.every(x => A.fams.indexOf(x) >= 0)) ? PAIR_W : 0) - riderCost(o, [A.axis]); if (S.FAMILIES[o.fam].axis === 'SUPPORT') return 20 + o.str + n * 10 - riderCost(o, [A.axis]); return Math.max(0, 12 + o.str + n * 10 - riderCost(o, [A.axis])); }; } /* round 13: outside its axis a build deepens what it already holds (n x 10, was 2-3): two capped families are worth more than a scatter, and the screen shows it */
// round 10e (designer 2026-12-17: "forcing a choice isn't a choice"): the round 10d forced burn pick (ARCH_BURN / GREEDY_BURN / BURN_WANT) is gone; the base cut lets a board with no burn picks leave clean.
/** Round 9 bench bots. rarity-only: the rarest offer (ties: strength, then offer order), nothing else. deepen: a family it holds, the deepest first, else the strongest. spread: a family it does not hold, a class with none first, else the shallowest. */
function rarityValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; return S.RANK[o.rar] * 10 + o.str; }
function deepenValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); return (n > 0 ? 100 + n * 10 : 0) + o.str; }
function spreadValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam), cls = s.stack[o.type].length; return (n === 0 ? 100 + (cls === 0 ? 50 : 0) : 50 - n * 10) + o.str; }
/** Which of a capstone's two effects a bot takes: CAP_ALT by family, ARCH_ALT where an archetype wants the other (opts.alt forces 1 or 2: the bench's comparison). */
const CAP_ALT = { 'FOLLOW-UP': 2, HOT: 1, AIM: 1, DELAY: 2, BLAST: 2, VIRUS: 1, SIGNAL: 2, JAM: 1, HAYWIRE: 1, CHILL: 1, MARK: 2, REWIRE: 2 }, ARCH_ALT = {};
let ALT_FAM = {}, ALT_FORCE = 0, BOT_NOW = '';
function capChoice(s, o) { if (!o || !o.capstone) return 0; return ALT_FORCE || ALT_FAM[o.fam] || (ARCH_ALT[BOT_NOW] || {})[o.fam] || CAP_ALT[o.fam]; }
/** What a bot gives a FUSION on offer: it takes one when it comes, unless its rider counters the axis it builds. */
let NO_FUSE = false; const PAIR_W = 16, FUSE_V = 500;
const fused = value => (s, o) => (o.fusion ? FUSE_V - riderCost(o, topAxis(s)) : value(s, o));
function pickBy(s, raw) { const value = fused(raw); if (s.noPicks) { S.skip(s); return; } let best = null; s.offers.forEach((o, i) => { const v = value(s, o); if (v >= 0 && (!best || v > best.v)) best = { v, i }; }); if (best) S.pick(s, s.offers[best.i].id, capChoice(s, s.offers[best.i])); else if (S.skip(s)) { const a = S.autoPick(s); if (a) S.pick(s, a.id, capChoice(s, a)); } keepBest(s, raw); }
/** KEEP the best of the untaken offers by the bot's own value. */
function keepBest(s, value) { if (NO_KEEP) return; let best = null; S.keepable(s).forEach(id => { const o = s.offers.find(o => o.id === id); if (S.RANK[o.rar] < KEEP_RANK) return; const v = value(s, o); if (v > 0 && (!best || v > best.v)) best = { v, id }; }); if (best) S.keep(s, best.id); }
// ---- round 14: THE EXIT LADDER's policies ----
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
const RISK = { base: -0.57, morale: 0.032, cover: -0.099, counter: 0.727, far: -0.08, hunter: 0.158, power: -0.955, late: 0.183, push: 0.263, hard: 0.636 };
/** The worth a bot gives each choice at an open pause: [LEAVE, hold the PLAIN wave, hold the HARD wave]. A held wave is worth the odds it feels times what it then leaves with, with the best choice again at every later pause (it assumes a held wave burns all its units). */
function choiceValues(s) {
  const nd = S.neededShare(s) * s.unitsTotal, size = [], risk = []; for (let i = s.squadNext; i < S.nWaves(); i++) { risk[i] = [0, waveRisk(s, i, 1), waveRisk(s, i, 2)]; size[i] = S.spawnPlan(s, i).filter(x => !x.rider).length; }
  const sh = nb => (s.barMet ? 0 : Math.max(0, nd - nb) / nd), at = (i, nb, bank) => { const lv = worth(sh(nb), bank); return i >= S.nWaves() ? [lv] : [lv].concat([1, 2].map(v => risk[i][v] * worth(S.arriveShare(sh(nb)), 0) + (1 - risk[i][v]) * Math.max(...at(i + 1, nb + size[i], bank + S.prizeOf(i, v).value)))); };
  return at(s.squadNext, s.burned, s.banked.reduce((a, p) => a + p.value, 0));
}
function holdValue(s) { const q = choiceValues(s); return Math.max(q[1], q[2]); }
function judge(s) { if (S.mustChoose(s)) { const q = choiceValues(s); if (q[0] >= q[1] && q[0] >= q[2]) S.leave(s); else S.hold(s, q[2] > q[1] ? 2 : 1); } return s.phase === 'done'; }
const EXITS = { leave: leaveHalf, hold: holdAll, plain: always(1), hard: always(2), judge };
let EXIT = null; // bench: opts.exit forces a policy on any human bot
let PAIRS = null, RISKLOG = null, PICKS = null; // bench: the paired LEAVE / PLAIN / HARD replays of this raid; the logged features of every held wave; the endings of every pick at an open pause
function drive(s, value, rr, how, exit) {
  let g = 0; while (s.phase !== 'done' && g++ < 60) { let x = null;
    if (s.phase === 'plan') {
      if (PAIRS && S.mustChoose(s)) { const out = PAIRS; PAIRS = null; const v = [worth(S.leaveShare(s), s.banked.reduce((t, p) => t + p.value, 0))].concat([1, 2].map(k => { const c = S.clone(s); S.hold(c, k); drive(c, value, rr, how, judge); return c.result.value; })); PAIRS = out; out.push({ go: S.nWaves() - s.squadNext, clean: s.barMet ? 1 : 0, v }); }
      if (PICKS && s.exitOpen) { const out = PICKS, b = S.clone(s); PICKS = null; if (!exit(b)) { const ends = b.offers.map(o => { const c = S.clone(b); if (S.pick(c, o.id, capChoice(c, o))) return null; humanMoves(c); S.resume(c); drive(c, value, rr, how, exit); return c.result.value; }).filter(x => x !== null); if (ends.length > 1) out.push(ends.some(x => Math.abs(x - ends[0]) > 1e-9) ? 1 : 0); } PICKS = out; }
      if (RISKLOG && S.mustChoose(s)) x = riskFeatures(s, s.squadNext);
      if (exit(s)) break; if (x) x = riskFeatures(s, s.squadNext); if (rr) rr(s); pickBy(s, value); (how.moves || humanMoves)(s);
    }
    S.resume(s); if (x) RISKLOG.push({ x, lost: s.phase === 'done' && !s.result.clean && s.arrival !== null ? 1 : 0 });
  }
}
function runHuman(s, style, value, rr, how) { how = how || {}; (how.setup || (x => humanSetup(x, style)))(s); S.startRaid(s); drive(s, value, rr, how, EXIT || how.exit || judge); }
// ---- round 13 controls ----
/** gate (critic c3's rule, no simulation): each pause the 2 relocations put the GUNNERs on the drawn entrances (the first streets of every drawn route, weighted 1 / 0.7 / 0.4 / 0.2); nothing else moves. Picks as greedy. */
function gateMoves(s) {
  const rs = shown(s).filter(r => r.kind !== 'HUNTER'), guns = s.insts.filter(i => s.cls[i] === 'GUNNER' && S.acts(s, i)), use = guns.length ? guns : s.insts.filter(i => s.cls[i] === 'HACKER' && S.acts(s, i)), w = [1, 0.7, 0.4, 0.2];
  const sc = bs => { let t = 0; rs.forEach(r => { let e = 0; for (let k = 0; k + 1 < r.nodes.length; k++) { const sg = S.segBetween(r.nodes[k], r.nodes[k + 1]); bs.forEach(b => { if (S.BLOCKSEGS[b].indexOf(sg) >= 0) e += (w[k] || 0.1) * S.SEGBY[sg].len; }); } t += Math.sqrt(Math.min(e, 30)); if (e < 3) t -= 3; }); return t; };
  for (let m = 0; m < L.MOVES_PER_PAUSE; m++) { const cur = sc(use.map(i => s.ops[i])); let best = null; use.forEach(i => freeBlocks(s).forEach(b => { const v = sc(use.map(j => j === i ? b : s.ops[j])); if (v > cur + 0.4 && (!best || v > best.v + 1e-9)) best = { v, i, b }; })); if (!best || S.move(s, best.i, best.b)) break; }
  placeSigns(s);
}
/** fixed / fixedmove (critic c1's rule): one good board worked out from the map alone (the streets the shortest roads from the whole entry pool and the outposts share; each class spreads its cover), never moved (fixed), or relocated each pause like every human bot (fixedmove). Picks: deepen (c1 took the deepest offer). */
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
  humanSetup(s); S.startRaid(s); S.resume(s);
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
    rs(); S.startRaid(s); S.resume(s);
    while (s.phase !== 'done') { if (S.mustChoose(s)) { if (rnd() < 0.5) S.hold(s, rnd() < 0.5 ? 1 : 2); else { S.leave(s); break; } } const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); for (let k = 0; k < 2; k++) if (rnd() < 0.5) S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB)); rs(); S.resume(s); }
  },
  greedy(s) { runHuman(s, GREEDY_STYLE, greedyValue); },
  gate(s) { runHuman(s, GREEDY_STYLE, greedyValue, null, { moves: gateMoves }); },
  fixed(s) { runHuman(s, GREEDY_STYLE, deepenValue, null, { setup: fixedSetup, moves: placeSigns }); },
  fixedmove(s) { runHuman(s, GREEDY_STYLE, deepenValue, null, { setup: fixedSetup }); },
  rarity(s) { runHuman(s, GREEDY_STYLE, rarityValue); },
  deepen(s) { runHuman(s, GREEDY_STYLE, deepenValue); },
  spread(s) { runHuman(s, GREEDY_STYLE, spreadValue); },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
/** Round 14 lead plans (first-FAM): the family first, up to its capstone (a reroll when a pause does not offer it), then the deepest offer, riders weighed like every drafter; every plan but AIM's own leaves AIM alone. noAim: deepen without AIM. Arch-noAim: the archetype without AIM. The best of them is what AIM-first is measured against. */
function noAim(v) { return (s, o) => (o.fam === 'AIM' ? 0 : v(s, o)); }
function leadValue(f) { return (s, o) => { const v = deepenValue(s, o); return v < 0 ? v : Math.max(0.1, (o.fam === f ? v + 200 : v) - riderCost(o, [S.FAMILIES[f].axis])); }; }
function leadReroll(f) { return s => { const t = S.CLASS_TYPE[S.FAMILIES[f].cls]; let g = 0; while (s.phase === 'plan' && !s.decided && S.famCount(s, t, f) < L.CAP_AT && S.rerollsLeft(s) > 0 && g++ < 5 && !s.offers.some(o => o.fam === f)) S.reroll(s); }; }
S.FAMILY_ORDER.forEach(f => { const v = f === 'AIM' ? leadValue(f) : noAim(leadValue(f)); BOTS['first-' + f] = s => runHuman(s, GREEDY_STYLE, v, leadReroll(f)); });
BOTS.noAim = s => runHuman(s, GREEDY_STYLE, noAim((x, o) => Math.max(0.1, deepenValue(x, o) - riderCost(o, topAxis(x)))));
S.ARCH_ORDER.forEach(a => { BOTS[a + '-noAim'] = s => runHuman(s, ARCH_STYLE[a], noAim(archValue(a)), archReroll(a)); });
const NO_AIM_PLANS = ['noAim'].concat(S.FAMILY_ORDER.filter(f => f !== 'AIM').map(f => 'first-' + f), S.ARCH_ORDER.map(a => a + '-noAim'));
S.ARCH_ORDER.forEach(a => { BOTS[a] = s => runHuman(s, ARCH_STYLE[a], archValue(a), archReroll(a)); });
/** Round 12 (the real pool): an archetype rerolls a pause whose offers hold none of its families (round 13: or only with a rider that counters it) (while rerolls last), as a player chasing a build would. */
function archReroll(name) { const A = S.ARCHETYPES[name]; return s => { let g = 0; while (s.phase === 'plan' && !s.decided && S.rerollsLeft(s) > 0 && g++ < 5 && !s.offers.some(o => A.fams.indexOf(o.fam) >= 0 && S.famCount(s, o.type, o.fam) < L.FAM_CAP && !(RIDERS !== 'ignore' && o.rider && S.KIND_AXIS[o.rider.kind] === A.axis))) S.reroll(s); }; }

/** One raid by one bot. opts: layout, commander, bonus, levels, noPicks, noFusions, majority (WAVE.majority for this raid), bot. */
function play(name, seed, opts) {
  opts = Object.assign({}, opts || {}); const keepMaj = L.WAVE.majority, keepT = [L.RARITY_TILT, L.OWN_TILT], keepH = L.HEAT, keepG = JSON.stringify(L.CAP_GUARANTEE); L.WAVE.majority = opts.majority || null; if (opts.guarantee) L.CAP_GUARANTEE = { half: true, last: true }; if (opts.heat) L.HEAT = opts.heat; NO_SIGNS = !!opts.noSigns; if (opts.tilt) { L.RARITY_TILT = opts.tilt[0]; L.OWN_TILT = opts.tilt[1]; }
  const decks = opts.archDecks && S.ARCHETYPES[name] ? S.archetypeDecks(name) : opts.decks; // round 12 (designer 3 A): the archetypes draft from the real pool (the default decks); opts.archDecks restores the round 11 archetype-only decks
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + 1); BOT_NOW = name; EXIT = opts.exit ? EXITS[opts.exit] : null; RIDERS = opts.riders || 'avoid'; ALT_FORCE = opts.alt || 0; ALT_FAM = opts.altFam || {}; NO_SHIELD = !!opts.noShield; NO_WRECK = !!opts.noWreck; NO_KEEP = !!opts.noKeep; NO_BAR = !!opts.noBar; NO_GUARD = !!opts.noGuard; NO_FUSE = !!opts.noFusions; PAIRS = opts.pairs ? [] : null; PICKS = opts.picksEnd ? [] : null; BOTS[name](s, rnd, opts.bot); const pairs = PAIRS, pickEnds = PICKS; PAIRS = null; PICKS = null; NO_BAR = NO_GUARD = NO_FUSE = false; ALT_FAM = {}; NO_WRECK = false; NO_KEEP = false; EXIT = null; RIDERS = 'avoid'; ALT_FORCE = 0; NO_SHIELD = false; L.WAVE.majority = keepMaj; NO_SIGNS = false; L.RARITY_TILT = keepT[0]; L.OWN_TILT = keepT[1]; L.HEAT = keepH; L.CAP_GUARANTEE = JSON.parse(keepG);
  const last = S.nWaves() - 1, A = S.ARCHETYPES[name];
  const cap = S.TYPE_LETTERS.some(t => s.stack[t].some(w => w.cap && (!A || A.fams.indexOf(w.fam) >= 0))), caps = S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].filter(w => w.cap).length, 0), nw = S.nWaves();
  const third = q => Math.min(2, Math.floor(3 * (q - 1) / nw)), aq = s.result.clean ? 0 : (s.result.wave || 0); // round 10c: a loss is the wave whose unit got in, or the last wave when it ends short
  const axisPicks = {}; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(w => { axisPicks[w.axis] = (axisPicks[w.axis] || 0) + w.n; }));
  const deepAxis = Object.keys(axisPicks).filter(a => a !== 'SUPPORT').sort((a, b) => axisPicks[b] - axisPicks[a] || (a < b ? -1 : 1))[0] || null, deepFam = S.TYPE_LETTERS.reduce((b, t) => s.stack[t].reduce((bb, w) => w.axis === 'SUPPORT' ? bb : !bb || w.n > bb.n || (w.n === bb.n && w.fam < bb.fam) ? w : bb, b), null);
  return { win: s.result.clean, clean: s.result.clean, tier: s.result.tier, unburned: s.result.unburned, fromOutpost: !s.result.clean && !!s.arriverOutpost, doctrine: s.doctrine, deepAxis: deepFam ? deepFam.axis : deepAxis, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, routs: s.routs, signs: s.signTakes, lastLoss: !s.result.clean && s.result.wave === last + 1, arrSquad: s.result.clean ? 0 : (s.result.wave === last + 1 ? 'F' : (s.result.wave || 0)), cap, caps, third: aq ? third(aq) : -1, timeThird: aq ? third(s.squadNext) : -1, outTaken: Object.keys(s.outposts || {}).length, outSpawns: s.outpostSpawns || 0, pauses: s.pausesRun, layout: s.layout, burn: s.result.burned, needed: s.result.needed, early: !!s.result.early, beforeLast: !!s.result.clean && s.result.cleanWave < S.nWaves(), short: !s.result.clean && s.result.kind === 'held', hunts: s.hunts, offHunt: s.offTally.hunt, offLock: s.offTally.lock, held: s.waveEnds.length, burnPicks: S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].reduce((b, w) => b + (w.n >= 2 ? 1 : 0) + (w.n >= L.CAP_AT ? 1 : 0), 0), 0), cmd: s.cmd, push: s.rejoined || 0, pushPlan: (s.rejoin || []).length, heldLoss: s.heldLoss || 0, routs2: s.burned, total: s.unitsTotal, lastStarted: s.squadNext >= S.nWaves(),
    gunRouts: s.rep.GUNNER.routs, cascade: s.cascadeRouts || 0, earlyRouts: (s.routsByWave || []).slice(0, (L.EARLY && L.EARLY.waves) || 3).reduce((a, x) => a + (x || 0), 0), stripped: s.signsStripped || 0, moves: s.movesMade || 0, synHit: s.synHits || 0, synMiss: s.synMiss || 0, escapes: s.huntEscapes || 0,
    riders: s.riders.length, ridersCome: s.units.filter(u => !u.ghost).length ? s.riders.filter(r => r.wave < s.squadNext).length : 0, burnedN: Object.keys(s.burnedSt).length, burnedSum: Object.keys(s.burnedSt).reduce((a, k) => a + s.burnedSt[k], 0), heldN: s.heldWaves.length + (s.result.heldLoss ? 1 : 0), heldLost: s.result.heldLoss ? 1 : 0, prizeValue: s.result.prizeValue || 0, forfeited: s.prizesLost.length, exitSeen: s.barMet ? 1 : 0, value: s.result.value, left: s.result.left ? 1 : 0, exits: s.exitLog, pairs, pickEnds, fusions: s.fusions.slice(), ownFuse: A && s.fusions.some(k => S.FUSIONS[k].fams.every(x => A.fams.indexOf(x) >= 0)) ? 1 : 0, fuseHits: Object.keys(s.fuseHits).reduce((a, k) => a + s.fuseHits[k], 0), fuseAt: s.fusePause ? (s.fusePause) / nw : 0, bar: s.barricade ? 1 : 0, barMoves: s.barMoves, raised: s.raisedOffers, lenLast: s.waveLen.length >= nw ? s.waveLen[nw - 1] : 0, lenPrev: s.waveLen.length >= nw ? s.waveLen[nw - 2] : 0, arrWave: s.result.clean || s.arrival === null ? 0 : s.arriverSquad, played: s.squadNext, nw, wrecks: Object.keys(s.wrecks).length, blocked: s.wreckUses.block, cleared: s.wreckUses.clear, keeps: s.keeps, keptTaken: s.keptTaken, openOut: Object.keys(s.outposts).filter(n => s.outposts[n].squad === 2 || s.outposts[n].squad === 3).length, stood: s.stoodDown, aimShots: s.aimShots, aimPaired: s.aimPaired, aimHeld: s.aimHeld, shields: s.shieldsUsed, locks: s.cmdLog ? s.cmdLog.filter(x => x.lock).length : 0, altPicks: S.TYPE_LETTERS.reduce((a, t) => { s.stack[t].forEach(w => { if (w.cap) a[w.fam] = w.alt; }); return a; }, {}), lastWaveClean: !!s.result.clean && s.result.cleanWave === S.nWaves(),
    earlyLeak: !s.result.clean && typeof s.result.wave === 'number' && s.result.wave >= 1 && s.result.wave <= ((L.EARLY && L.EARLY.waves) || 3) }; // round 12 reports; round 12b: a loss whose unit got in during waves 1-3 (earlyLeak; with tier OPERATIVE = an operative lost to an early leak)
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win).length, m = k => rs.reduce((a, r) => a + (r[k] || 0), 0) / Math.max(1, n); return { n, wins: w, rate: w / Math.max(1, n), routs: m('routs'), signs: m('signs'), lost: m('lost'), over1: rs.filter(r => r.lost > 1).length / Math.max(1, n), lastLoss: rs.filter(r => r.lastLoss).length, losses: n - w, bySquad: rs.reduce((o, r) => { if (!r.win && r.arrSquad) o[r.arrSquad] = (o[r.arrSquad] || 0) + 1; return o; }, {}), capReach: rs.filter(r => r.cap).length / Math.max(1, n), caps: m('caps'), outTaken: m('outTaken'), outSpawns: m('outSpawns'), thirds: [0, 1, 2].map(k => rs.filter(r => r.third === k).length / Math.max(1, n - w)), timeThirds: [0, 1, 2].map(k => rs.filter(r => r.timeThird === k).length / Math.max(1, n - w)), outLoss: rs.filter(r => r.fromOutpost).length / Math.max(1, n - w), tiers: ['CLEAN', 'INTEGRITY', 'ELITES', 'HEALTH', 'OPERATIVE'].map(k => rs.filter(r => r.tier === k).length / Math.max(1, n)), docs: rs.filter(r => r.doctrine).length / Math.max(1, n), hunts: m('hunts'), huntShare: rs.reduce((a, r) => a + r.offHunt, 0) / Math.max(1, rs.reduce((a, r) => a + r.offHunt + r.offLock, 0)), held: m('held'), early: rs.filter(r => r.early).length / Math.max(1, w), beforeLast: rs.filter(r => r.beforeLast).length / Math.max(1, w), burn: m('burn'), needed: m('needed'), shortEnd: rs.filter(r => r.short).length / Math.max(1, n - w), push: m('pushPlan'), heldLoss: m('heldLoss'), beforeLastStart: rs.filter(r => r.clean && !r.lastStarted).length / Math.max(1, w), byCmd: S.COMMANDERS.reduce((o, c) => { const q = rs.filter(r => r.cmd === c); o[c] = q.length ? q.filter(r => r.win).length / q.length : null; return o; }, {}), noBurnN: rs.filter(r => !r.burnPicks).length, noBurnClean: rs.filter(r => !r.burnPicks && r.clean).length / Math.max(1, rs.filter(r => !r.burnPicks).length), burnPicks: m('burnPicks'),
  gunShare: rs.reduce((a, r) => a + r.gunRouts, 0) / Math.max(1, rs.reduce((a, r) => a + r.routs, 0)), cascade: m('cascade'), earlyRouts: m('earlyRouts'), stripped: m('stripped'), moves: m('moves'), synShare: rs.reduce((a, r) => a + r.synHit, 0) / Math.max(1, rs.reduce((a, r) => a + r.synHit + r.synMiss, 0)), escapes: m('escapes'), earlyLeak: rs.filter(r => r.earlyLeak).length / Math.max(1, n), earlyOp: rs.filter(r => r.earlyLeak && r.tier === 'OPERATIVE').length / Math.max(1, n), riders: m('riders'), ridersCome: m('ridersCome'), burnedN: m('burnedN'), burnedSum: m('burnedSum'), heldN: m('heldN'), heldLossRate: rs.reduce((a, r) => a + r.heldLost, 0) / Math.max(1, rs.reduce((a, r) => a + r.heldN, 0)), prizeValue: m('prizeValue'), forfeited: m('forfeited'), exitSeen: m('exitSeen'), value: m('value'), left: m('left'), fuseAny: rs.filter(r => r.fusions.length).length / Math.max(1, n), ownFuse: m('ownFuse'), fuse2: rs.filter(r => r.fusions.length > 1).length / Math.max(1, n), barMoves: m('barMoves'), raised: m('raised'), wrecks: m('wrecks'), blocked: m('blocked'), cleared: m('cleared'), keeps: m('keeps'), keptTaken: m('keptTaken'), openAny: rs.filter(r => r.openOut > 0).length / Math.max(1, n), shields: m('shields'), locks: m('locks'), lastWaveClean: rs.filter(r => r.lastWaveClean).length / Math.max(1, w), capBoth: rs.filter(r => r.caps >= 2).length / Math.max(1, n) }; }
const CELLS = []; S.LAYOUT_NAMES.forEach(l => S.COMMANDERS.forEach(c => CELLS.push({ layout: l, cmd: c, key: l + '/' + c })));
/** The rows of one (layout x commander) cell: N deals by one bot. map (optional): {cell#deal: raid options, or {skip: true}} per deal (a plain table, so a child process can take it). Rows go through JSON so a child process and this one give the same values. */
function cellRows(name, N, o, extra, map, c) { const out = []; const from = o.from || 1; for (let sd = from; sd < from + N; sd++) { const ex = Object.assign({ layout: c.layout, commander: c.cmd, bot: o, heat: o.heat }, extra || {}, map ? (map[c.key + '#' + sd] || { skip: true }) : {}); if (ex.skip) continue; const r = play(name, sd, ex); r.key = c.key + '#' + sd; out.push(r); } return JSON.parse(JSON.stringify(out)); }
const cellsOf = o => (o.cells ? CELLS.filter(c => o.cells.indexOf(c.key) >= 0) : CELLS);
/** The stats of a bot's rows, cell by cell in CELLS order (so one process and many give the same table). */
function gather(cells, parts) { const all = [], by = {}; parts.forEach((rs, i) => rs.forEach(r => { all.push(r); (by[cells[i].layout] = by[cells[i].layout] || []).push(r); })); const st = stats(all); st.byLayout = {}; st.burnBy = {}; Object.keys(by).forEach(k => { const b = stats(by[k]); st.byLayout[k] = b.rate; st.burnBy[k] = b.burn; }); st.rows = all; return st; }
function runBot(name, N, o, extra, map) { const cs = cellsOf(o); return gather(cs, cs.map(c => cellRows(name, N, o, extra, map, c))); }
/** Round 13 --jobs: a pool of child processes (child_process.fork of this file with --worker); each task is one cell of one bot; the levers and styles of this process go with the pool. jobs 1 = this process. */
function makePool(jobs) {
  if (jobs <= 1) return { run: (name, N, o, extra, map) => Promise.resolve(runBot(name, N, o, extra, map)), close() {} };
  const fork = require('child_process').fork, queue = [], kids = [], wait = {}; let id = 0;
  const feed = k => { const q = queue.shift(); k.busy = !!q; if (q) k.p.send({ id: q.id, task: q.task }); };
  for (let i = 0; i < jobs; i++) { const k = { p: fork(__filename, ['--worker']), busy: false }; kids.push(k); k.p.send({ L, ARCH_STYLE }); k.p.on('message', m => { const w = wait[m.id]; delete wait[m.id]; w.res(m.rows); feed(k); }); k.p.on('exit', code => { if (code) { console.error('bench child process failed (exit ' + code + ')'); process.exit(2); } }); }
  const one = task => new Promise(res => { const q = { id: ++id, task }; wait[q.id] = { res }; queue.push(q); const k = kids.find(x => !x.busy); if (k) feed(k); });
  return { run: (name, N, o, extra, map) => { const cs = cellsOf(o); return Promise.all(cs.map(c => one({ name, N, o, extra: extra || null, map: map || null, c }))).then(parts => gather(cs, parts)); }, close() { kids.forEach(k => { if (k.p.connected) k.p.disconnect(); }); } };
}
function worker() { process.on('message', m => { if (m.L) { Object.keys(m.L).forEach(k => { L[k] = m.L[k]; }); Object.keys(m.ARCH_STYLE).forEach(k => { ARCH_STYLE[k] = m.ARCH_STYLE[k]; }); return; } const q = m.task; process.send({ id: m.id, rows: cellRows(q.name, q.N, q.o, q.extra, q.map, q.c) }); }); }
const pc = x => (100 * x).toFixed(0) + '%';
function thText(st) { return 'E/M/L ' + st.thirds.map(x => Math.round(100 * x)).join('/') + ' (time ' + st.timeThirds.map(x => Math.round(100 * x)).join('/') + ')'; }
function tierText(st) { return 'C/I/E/H/O ' + st.tiers.map(x => Math.round(100 * x)).join('/'); }
function sqText(st) { const ks = Object.keys(st.bySquad).sort((a, b) => (a === 'F') - (b === 'F') || a - b), tot = ks.reduce((a, k) => a + st.bySquad[k], 0); return ks.map(k => (k === 'F' ? 'FINAL ' : 'S' + k + ' ') + Math.round(100 * st.bySquad[k] / Math.max(1, tot)) + '%').join(' '); }
function line(name, st, cs, cname) {
  return name.padEnd(13) + (pc(st.rate) + ' (' + st.wins + '/' + st.n + ')').padStart(15) + (cs ? (pc(cs.rate) + ' (' + cname.slice(0, 5) + ')').padStart(13) + ((100 * (st.rate - cs.rate)).toFixed(0).padStart(5)) : ''.padStart(18)) + '  ' + ['RIVER', 'GRID', 'PLAZA'].map(l => (st.byLayout[l] !== undefined ? pc(st.byLayout[l]) : '-').padStart(5)).join('') + st.lost.toFixed(2).padStart(7) + '  ' + tierText(st).padEnd(24) + thText(st).padEnd(32) + ' outpost-loss ' + pc(st.outLoss).padStart(4) + '  cap-reach ' + pc(st.capReach) + ' caps ' + st.caps.toFixed(1) + ' doc ' + pc(st.docs) + '  outp ' + st.outTaken.toFixed(1) + '/' + st.outSpawns.toFixed(1) + '  held ' + st.held.toFixed(1) + '  early ' + pc(st.early) + ' of clean (' + pc(st.beforeLast) + ' before the last wave)  burn ' + ['RIVER', 'GRID', 'PLAZA'].map(l => st.burnBy && st.burnBy[l] !== undefined ? pc(st.burnBy[l]) : '-').join('/') + ' need ' + pc(st.needed) + ' short-end ' + pc(st.shortEnd) + '  hunts ' + st.hunts.toFixed(1) + ' (' + pc(st.huntShare) + ' of off)  depth cuts ' + st.burnPicks.toFixed(1) + ' no-cut clean ' + pc(st.noBurnClean) + ' (' + st.noBurnN + ' raids)  push +' + st.push.toFixed(2) + '  held morale ' + st.heldLoss.toFixed(1) + '  clean before the last wave starts ' + pc(st.beforeLastStart) + '  gunner routs ' + pc(st.gunShare) + ' cascade ' + st.cascade.toFixed(2) + ' sign-follows ' + st.signs.toFixed(1) + ' stripped ' + st.stripped.toFixed(1) + ' early routs ' + st.earlyRouts.toFixed(1) + ' moves ' + st.moves.toFixed(1) + ' syn-held ' + pc(st.synShare) + ' two caps ' + pc(st.capBoth) + ' early leaks ' + (100 * st.earlyLeak).toFixed(1) + '% op-lost ' + (100 * st.earlyOp).toFixed(1) + '%' + '  by commander ' + S.COMMANDERS.map(c => c.slice(0, 4) + ' ' + (st.byCmd[c] === null ? '-' : pc(st.byCmd[c]))).join(' ');
}
/** Round 14 reports: the exit ladder (LEAVE / HOLD by pause and by the share still to burn, the three fixed policies' mean values), SHIELD, riders weighed against ignored, AIM-first against the best plan without AIM, the two effects of every capstone. */
const wilson = (k, n) => (n ? k / n : 0);
/** Loss by arrival per wave for a set of rows: {toGo: [lost, played]} over the last `last` waves. */
function hazard(rows, last) { const h = {}; for (let k = 0; k < last; k++) h[k] = [0, 0]; rows.forEach(r => { for (let k = 0; k < last; k++) { const w = r.nw - k; if (r.played >= w) { h[k][1]++; if (r.arrWave === w) h[k][0]++; } } }); return h; }
async function ladderReport(N, res, t, RB) {
  const ar = S.ARCH_ORDER.filter(a => res[a]), bs = ['greedy'].concat(ar).filter(b => res[b]), mean = (xs, k) => xs.reduce((a, x) => a + x[k], 0) / Math.max(1, xs.length), f1 = x => x.toFixed(2).padStart(7), V = L.VALUE, flat = xs => xs.reduce((a, x) => a.concat(x.rows), []), ai = bs.map((b, i) => i).filter(i => bs[i] !== 'greedy');
  const tab = {}; flat(bs.map(b => res[b])).forEach(r => r.exits.forEach((x, k) => { const q = tab[x.waves - x.pause] = tab[x.waves - x.pause] || { l: 0, lc: 0, h: 0, lost: 0 }; if (x.choice === 'leave') { q.l++; if (x.share <= 0) q.lc++; } else { q.h++; q.lost += k === r.exits.length - 1 && r.heldLost ? 1 : 0; } }));
  console.log('exit ladder, judge (greedy and the archetypes), by pause:'); Object.keys(tab).sort((a, b) => b - a).forEach(k => { const q = tab[k]; console.log('  ' + (k + ' waves to go').padEnd(16) + 'LEAVE ' + pc(q.l / (q.l + q.h)).padStart(4) + ' (' + q.l + ', ' + q.lc + ' of them clean)   HOLD ' + pc(q.h / (q.l + q.h)).padStart(4) + ' (' + q.h + ', ' + pc(q.lost / Math.max(1, q.h)) + ' of them lost)'); });
  const all = x => Promise.all(bs.map(b => RB(b, N, x))), [lv, ho, pl, hd, ig, ns, nw, nk, nf] = await Promise.all([all({ exit: 'leave' }), all({ exit: 'hold', pairs: true }), all({ exit: 'plain' }), all({ exit: 'hard' }), all({ riders: 'ignore' }), all({ noShield: true }), all({ noWreck: true }), all({ noKeep: true }), all({ noFusions: true })]);
  // loss by arrival, wave by wave, on raids that hold to the end (no bot leaves early, so the waves compare)
  const hz = (n, rows) => { const h = hazard(rows, 5); console.log('  ' + n.padEnd(22) + [4, 3, 2, 1, 0].map(k => (pc(wilson(h[k][0], h[k][1])) + ' (' + h[k][0] + '/' + h[k][1] + ')').padStart(15)).join('')); return [3, 2, 1, 0].map(k => wilson(h[k][0], h[k][1])); };
  console.log('loss by arrival per wave (share of the raids that played it):'.padEnd(60) + '\n' + ''.padEnd(24) + ['5th last', '4th last', '3rd last', '2nd last', 'final push'].map(x => x.padStart(15)).join('')); const hr = hz('archetypes, hold all', flat(ai.map(i => ho[i]))); hz('archetypes, judge', flat(ai.map(i => res[bs[i]]))); hz('greedy, hold all', ho[0].rows); S.LAYOUT_NAMES.forEach(l => hz('  ' + l + ', hold all', flat(ai.map(i => ho[i])).filter(r => r.layout === l)));
  t.climax = hr[0] < hr[1] && hr[1] < hr[2] && hr[2] < hr[3]; res.climax = hr;
  hz('archetypes, all PLAIN', flat(ai.map(i => pl[i]))); hz('archetypes, all HARD', flat(ai.map(i => hd[i])));
  // paired replay: LEAVE, the PLAIN wave and the HARD wave from the same open pause (the judge plays on after it); ties share the point
  const ps = flat(ai.map(i => ho[i])).reduce((a, r) => a.concat(r.pairs || []), []), best = q => { const c = [0, 0, 0]; q.forEach(p => { const m = Math.max(...p.v), w = p.v.map((x, i) => i).filter(i => p.v[i] > m - 1e-9); w.forEach(i => { c[i] += 1 / w.length; }); }); return c.map(x => x / Math.max(1, q.length)); }, sh = q => best(q).map(pc).join(' / ') + ' of ' + q.length;
  res.bestChoice = best(ps); t.choiceUse = res.bestChoice.every(x => x >= 0.20); console.log('best choice, LEAVE / PLAIN / HARD (paired replay from the same open pause, archetypes): ' + sh(ps) + '; by waves to go ' + [3, 2, 1].map(k => k + ': ' + sh(ps.filter(p => p.go === k))).join(', ') + '; when LEAVE was clean ' + sh(ps.filter(p => p.clean)) + ', not clean ' + sh(ps.filter(p => !p.clean)));
  const used = [0, 0, 0]; flat(ai.map(i => res[bs[i]])).forEach(r => r.exits.forEach(x => { used[x.choice === 'leave' ? 0 : x.choice === 'plain' ? 1 : 2]++; })); console.log('the judge took LEAVE / PLAIN / HARD: ' + used.map(x => pc(x / Math.max(1, used[0] + used[1] + used[2]))).join(' / '));
  console.log('fixed exit policies, mean value a raid (-' + V.integrity + ' a point of integrity; tier ' + Object.keys(V.tier).map(k => k + ' -' + V.tier[k]).join(', ') + '; prizes PLAIN / HARD by waves to go ' + L.PRIZES.map(p => p.map(q => q.key + ' +' + q.value).join(' / ')).join(', ') + '):'); console.log('  build'.padEnd(13) + ['leave first', 'always PLAIN', 'always HARD', 'hold, better look', 'judge'].map(x => x.padStart(24)).join(''));
  const pol = (n, xs) => console.log('  ' + n.padEnd(11) + xs.map(x => (f1(x.value) + ' (' + pc(x.rate) + ', ' + pc(x.heldLossRate) + ' lost)').padStart(24)).join('')); bs.forEach((b, i) => pol(b, [lv[i], pl[i], hd[i], ho[i], res[b]]));
  const M = xs => ({ value: mean(xs, 'value'), rate: mean(xs, 'rate'), heldLossRate: xs.reduce((a, x) => a + x.heldLossRate * x.heldN, 0) / Math.max(1e-9, xs.reduce((a, x) => a + x.heldN, 0)) }), mj = M(ai.map(i => res[bs[i]])), mp = M(ai.map(i => pl[i])), mr = M(ai.map(i => hd[i])), mh = M(ai.map(i => ho[i])), ml = M(ai.map(i => lv[i])); pol('archetypes', [ml, mp, mr, mh, mj]);
  t.judgeBest = mj.value >= Math.max(mp.value, mr.value, mh.value) + 0.5 && mj.value > ml.value; res.exitPolicy = { leave: ml, plain: mp, hard: mr, hold: mh, judge: mj };
  const cmp = (txt, xs, f) => console.log(txt + bs.map((b, i) => b + ' ' + pc(res[b].rate) + (f ? ' (' + f(res[b]) + ')' : '') + ' -> ' + pc(xs[i].rate)).join(', ') + '; archetype mean worth ' + (100 * (mean(ai.map(i => res[bs[i]]), 'rate') - mean(ai.map(i => xs[i]), 'rate'))).toFixed(1) + ' points, value ' + (mean(ai.map(i => res[bs[i]]), 'value') - mean(ai.map(i => xs[i]), 'value')).toFixed(2) + (res.greedy ? '; greedy ' + (100 * (res.greedy.rate - xs[0].rate)).toFixed(1) + ' points, value ' + (res.greedy.value - xs[0].value).toFixed(2) : ''));
  cmp('riders weighed (taken) -> ignored: ', ig, x => x.riders.toFixed(1)); cmp('wrecks used (wrecks, blocked, cleared a raid) -> left alone: ', nw, x => x.wrecks.toFixed(1) + ', ' + x.blocked.toFixed(1) + ', ' + x.cleared.toFixed(1)); cmp('an offer kept (kept, then taken a raid) -> never: ', nk, x => x.keeps.toFixed(1) + ', ' + x.keptTaken.toFixed(1));
  cmp('fusions (raids with one, with their own pair\'s, with two) -> none offered: ', nf, x => pc(x.fuseAny) + ', ' + pc(x.ownFuse) + ', ' + pc(x.fuse2));
  { const ra = ai.map(i => res[bs[i]]); t.fuseReach = mean(ra, 'fuseAny') >= 0.5; t.fuseWorth = mean(ra, 'rate') - mean(ai.map(i => nf[i]), 'rate') >= 0.08 - 1e-9; const on = [], off = []; ai.forEach(i => { const by = {}; nf[i].rows.forEach(r => { by[r.key] = r; }); res[bs[i]].rows.forEach(r => { if (r.fusions.length) { on.push(r); off.push(by[r.key]); } }); }); const cl = q => q.filter(r => r.clean).length / Math.max(1, q.length); console.log('  fusion reach, archetypes ' + pc(mean(ra, 'fuseAny')) + '; on the same raids that took one: clean ' + pc(cl(on)) + ' with, ' + pc(cl(off)) + ' without (' + (100 * (cl(on) - cl(off))).toFixed(1) + ' points, ' + on.length + ' raids); taken after ' + pc(on.reduce((a, r) => a + r.fuseAt, 0) / Math.max(1, on.length)) + ' of the waves');
    const by = {}; flat(ra).forEach(r => r.fusions.forEach(k => { (by[k] = by[k] || []).push(r); })); console.log('  ' + S.FUSION_ORDER.map(k => S.FUSIONS[k].name + ' ' + (by[k] || []).length).join(', ') + ' raids'); res.fuse = { on: cl(on), off: cl(off), n: on.length }; }
  if (res.greedy) { const [nb, ng, pe] = await Promise.all([RB('greedy', N, { noBar: true }), RB('greedy', N, { noGuard: true }), Promise.all(bs.map(b => RB(b, Math.max(1, Math.round(N / 4)), { exit: 'hold', picksEnd: true })))]);
    console.log('barricade (moved ' + res.greedy.barMoves.toFixed(2) + ' times a raid): greedy ' + pc(res.greedy.rate) + ' -> without it ' + pc(nb.rate) + ' (' + (100 * (res.greedy.rate - nb.rate)).toFixed(1) + ' points); outposts defended: ' + pc(res.greedy.rate) + ' -> left to fall ' + pc(ng.rate) + ' (' + (100 * (res.greedy.rate - ng.rate)).toFixed(1) + ' points; taken ' + res.greedy.outTaken.toFixed(2) + ' -> ' + ng.outTaken.toFixed(2) + ', offers raised ' + res.greedy.raised.toFixed(1) + ' -> ' + ng.raised.toFixed(1) + ')');
    t.barWorth = res.greedy.rate - nb.rate >= 0.05 - 1e-9; t.guardWorth = res.greedy.rate - ng.rate >= 0.08 - 1e-9; const es = flat(pe).reduce((a, r) => a.concat(r.pickEnds || []), []), sv = es.reduce((a, x) => a + x, 0) / Math.max(1, es.length); t.pickEnds = sv >= 0.45; res.pickEnds = sv; console.log('the pick changes the ending at ' + pc(sv) + ' of ' + es.length + ' late pauses'); }
  { const fl = flat(ai.map(i => res[bs[i]])).concat(flat(ai.map(i => ho[i]))).filter(r => r.lenLast && r.clean), av = k => fl.reduce((a, r) => a + r[k], 0) / Math.max(1, fl.length), sw = fl.filter(r => r.lenLast < 20).length / Math.max(1, fl.length); t.sweep = sw < 0.25; t.pushLong = av('lenLast') >= av('lenPrev'); console.log('final push in clean raids that played it (' + fl.length + '): ' + av('lenLast').toFixed(1) + ' ticks, the wave before ' + av('lenPrev').toFixed(1) + '; swept in under 20 ticks ' + pc(sw) + '; morale a unit, the wave before -> the final push: ' + S.LAYOUT_NAMES.map(l => l + ' ' + [1, 2].map(v => { let a = 0, b = 0, n = 0, m = 0; for (let d = 1; d <= 12; d++) S.COMMANDERS.forEach(c => { const s = S.newRaid(d, null, { layout: l, commander: c }), w = S.nWaves(); [w - 2, w - 1].forEach((i, k) => S.withWave(s, i, v, () => S.kindsOf(s, i).forEach(x => { if (k) { b += S.unitMorale(s, x, i); m++; } else { a += S.unitMorale(s, x, i); n++; } }))); }); return (a / n).toFixed(1) + ' -> ' + (b / m).toFixed(1); }).join(' / ')).join(', ') + ' (PLAIN / HARD)'); }
  if (res.greedy) { t.wreckWorth = res.greedy.rate - nw[0].rate >= 0.05 - 1e-9; t.keepWorth = mean(bs.map(b => res[b]), 'value') > mean(nk, 'value'); }
  const lock = r => r.cmd === 'LOCKDOWN'; console.log('SHIELD under LOCKDOWN (used per raid; clean with it -> never used): ' + bs.map((b, i) => { const q = res[b].rows.filter(lock), z = ns[i].rows.filter(lock); return b + ' ' + (q.reduce((a, r) => a + r.shields, 0) / Math.max(1, q.length)).toFixed(2) + ' ' + pc(stats(q).rate) + ' -> ' + pc(stats(z).rate); }).join(', '));
  const af = await RB('first-AIM', N), no = await Promise.all(NO_AIM_PLANS.map(p => RB(p, N))), top = NO_AIM_PLANS.map((p, i) => ({ p, r: no[i].rate, v: no[i].value })).sort((a, b) => b.r - a.r || (a.p < b.p ? -1 : 1)); t.aimFirst = af.rate - top[0].r < 0.08;
  const hs = af.rows.filter(r => r.aimPaired), held = hs.reduce((a, r) => a + r.aimHeld, 0) / Math.max(1, hs.reduce((a, r) => a + r.aimPaired, 0)); t.heldShots = held >= 0.25; res.heldShots = held;
  console.log('AIM-first ' + pc(af.rate) + ' clean, value ' + af.value.toFixed(2) + ' (held bonus on ' + pc(held) + ' of its AIM shots with an upgraded holder); plans without AIM: ' + top.map(x => x.p + ' ' + pc(x.r) + ' (' + x.v.toFixed(2) + ')').join(', ') + '; AIM-first leads the best by ' + (100 * (af.rate - top[0].r)).toFixed(1));
  await swapReport(N, res, t, RB);
}
/** Every family's two capstone effects, the same raids with only that family's effect swapped: how often the ending's worth changes, and what each is worth. */
async function swapReport(N, res, t, RB) {
  const eff = await Promise.all(S.FAMILY_ORDER.map(f => Promise.all([1, 2].map(alt => RB('first-' + f, N, { altFam: { [f]: alt } }))))); res.swap = {}; console.log('capstone swap, the plan that leads with the family (paired raids that took its capstone): the ending\'s worth changes; mean value WIDE / TALL; clean WIDE / TALL; better WIDE / TALL:');
  S.FAMILY_ORDER.forEach((f, i) => { const a = eff[i][0].rows, b = eff[i][1].rows, q = a.map((x, k) => [x, b[k]]).filter(z => z[0].altPicks[f] && z[1].altPicks[f]), n = Math.max(1, q.length), ch = q.filter(z => Math.abs(z[0].value - z[1].value) > 1e-9).length / n, mv = k => q.reduce((x, z) => x + z[k].value, 0) / n, cl = k => q.filter(z => z[k].clean).length / n; res.swap[f] = { n: q.length, changed: ch, wide: mv(0), tall: mv(1), cw: cl(0), ct: cl(1) };
    console.log('  ' + f.padEnd(10) + pc(ch).padStart(5) + ' of ' + String(q.length).padEnd(4) + '   ' + mv(0).toFixed(2).padStart(6) + ' / ' + mv(1).toFixed(2).padStart(6) + '   ' + pc(cl(0)).padStart(4) + ' / ' + pc(cl(1)).padStart(4) + '   ' + pc(q.filter(z => z[0].value > z[1].value).length / n).padStart(4) + ' / ' + pc(q.filter(z => z[1].value > z[0].value).length / n).padStart(4)); });
  t.swap = S.FAMILY_ORDER.every(f => Math.abs(res.swap[f].cw - res.swap[f].ct) <= 0.08 + 1e-9);
}
async function report(N, o) {
  const t0x = {}, t0 = Date.now(), res = {}, pool = makePool(o.jobs || 1), RB = (name, n, extra, map, oo) => pool.run(name, n, oo || o, extra, map);
  const bots = o.bots || ['random', 'greedy', 'rarity', 'deepen', 'spread'].concat(S.ARCH_ORDER).concat(o.smart ? ['smart'] : []);
  console.log('Mock P balance (archetypes draft from the real pool, OWN_TILT ' + L.OWN_TILT + ', ' + L.MOVES_PER_PAUSE + ' relocations a pause; base cut ' + Math.round(100 * (L.BURN_BASE_CUT || 0)) + '%, depth cuts -' + Math.round(100 * L.DEPTH_CUT.step2) + '% at step 2 and -' + Math.round(100 * L.DEPTH_CUT.cap) + '% at the capstone; burn = routs only, HEAT ' + (o.heat || L.HEAT) + '): ' + N + ' deals per cell from deal ' + (o.from || 1) + ', ' + (o.cells ? o.cells.length : CELLS.length) + ' cells (layout x commander). Clean-exit % overall, vs counter majority, by layout; integrity lost per raid; tier shares (Clean / Integrity / Elites / Health / Operative); losses by wave thirds (squad of the first unit in; time = the wave running); share of losses caused by an outpost-spawned unit.');
  console.log('bot'.padEnd(13) + 'clean'.padStart(15) + 'vs counter'.padStart(13) + ' drop  RIVER GRID PLAZA  lost  tiers');
  const nOf = b => (b === 'smart' ? (o.smart || 4) : N), q1 = bots.map(b => [RB(b, nOf(b)), S.ARCHETYPES[b] && !o.noCounter ? RB(b, nOf(b), { majority: S.COUNTER_OF[S.ARCHETYPES[b].axis] }) : null]);
  for (let bi = 0; bi < bots.length; bi++) { const b = bots[bi], st = await q1[bi][0], cs = q1[bi][1] ? await q1[bi][1] : null; res[b] = st; if (cs) res[b].counter = cs;
    console.log(line(b, st, cs, cs ? S.COUNTER_OF[S.ARCHETYPES[b].axis] : '') + (o.squads ? '  ' + sqText(st) : ''));
  }
  // deepen vs spread under the deepen bot's counter majority: the counter of the axis the deepen bot ends deepest in on that deal (its picks never read the corp, so the bench may force that counter per deal)
  if (res.deepen && res.spread && !o.noCounter) {
    const axisOf = {}; res.deepen.rows.forEach(r => { axisOf[r.key] = r.deepAxis; });
    const map2 = {}; Object.keys(axisOf).forEach(k => { const a = axisOf[k]; map2[k] = a && S.COUNTER_OF[a] ? { majority: S.COUNTER_OF[a] } : { skip: true }; });
    const qd = [RB('deepen', N, null, map2), RB('spread', N, null, map2)], dc = await qd[0], sc = await qd[1]; res.deepenCounter = dc; res.spreadCounter = sc;
    console.log('under the deepen bot\'s counter majority (per deal): deepen ' + pc(dc.rate) + ' (' + dc.wins + '/' + dc.n + '), spread ' + pc(sc.rate) + ' (' + sc.wins + '/' + sc.n + '); neutral: deepen ' + pc(res.deepen.rate) + ', spread ' + pc(res.spread.rate));
  }
  if (!o.bots || o.bots.indexOf('greedy') >= 0) { const np = await RB('greedy', N, { noPicks: true }); res.nopicks = np; console.log(line('no picks', np)); t0x.openFall = np.openAny >= 0.40; console.log('waves 2-3 take an outpost: no picks ' + pc(np.openAny) + ' of raids, ' + Object.keys(res).filter(b => res[b].openAny !== undefined && b !== 'nopicks').map(b => b + ' ' + pc(res[b].openAny)).join(', '));
    if (!o.noSignsCtl) { const ns = await RB('greedy', N, { noSigns: true }); res.nosigns = ns; console.log(line('signs off', ns) + '  (signs are worth ' + (100 * (res.greedy.rate - ns.rate)).toFixed(0) + ' points to greedy)'); }
    if (!o.noCtl) { const off = await RB('greedy', N, { outposts: false }); res.outpostsOff = off; console.log(line('outposts off', off) + '  (outposts cost greedy ' + (100 * (off.rate - res.greedy.rate)).toFixed(0) + ' points, integrity ' + (res.greedy.lost - off.lost).toFixed(2) + ')');
      if (o.heatCtl) for (const h of [1, 4]) { const hs = await RB('greedy', N, null, null, Object.assign({}, o, { heat: h })); res['heat' + h] = hs; console.log(line('greedy HEAT ' + h, hs)); } } }
  // round 12: the frozen-board control (no relocation after setup) vs the 2 relocations a pause
  if (!o.noFrozen) { const fb = ['greedy'].concat(S.ARCH_ORDER).filter(b => res[b]); if (fb.length) console.log('frozen board (no relocations after setup) vs ' + L.MOVES_PER_PAUSE + ' a pause:');
    const qf = fb.map(b => RB(b, N, { moves: 0 })); for (let fi = 0; fi < fb.length; fi++) { const b = fb[fi], f = await qf[fi]; res[b].frozen = f.rate; console.log('  ' + b.padEnd(10) + ' ' + pc(res[b].rate).padStart(5) + ' -> frozen ' + pc(f.rate).padStart(5) + ' (' + (100 * (res[b].rate - f.rate)).toFixed(0) + ' points the moves are worth; ' + res[b].moves.toFixed(1) + ' relocations a raid)'); } }
  { const rb = Object.keys(res).filter(b => res[b] && res[b].gunShare !== undefined && b !== 'nosigns' && b !== 'outpostsOff'); console.log('round 12 reports (per raid): gunner share of routs / cascade routs / sign-follows / signs stripped / routs in waves 1-' + ((L.EARLY && L.EARLY.waves) || 3) + ' / escaped hunters / synergy shots on held units:');
    rb.forEach(b => console.log('  ' + b.padEnd(12) + pc(res[b].gunShare).padStart(5) + '  ' + res[b].cascade.toFixed(2).padStart(5) + '  ' + res[b].signs.toFixed(1).padStart(5) + '  ' + res[b].stripped.toFixed(1).padStart(4) + '  ' + res[b].earlyRouts.toFixed(1).padStart(5) + '  ' + res[b].escapes.toFixed(2).padStart(5) + '  ' + pc(res[b].synShare).padStart(5))); }
  if (o.guaranteeCtl) { const gb = (o.bots || ['greedy'].concat(S.ARCH_ORDER)).filter(b => b === 'greedy' || S.ARCHETYPES[b]), gn = Math.max(2, Math.round(N / 2)); console.log('capstone reach (a capstone of the build\'s own families; greedy: any), pool only -> with the guarantee at the halfway and last pause (' + gn + ' deals per cell):');
    const qg = gb.map(b => RB(b, gn, { guarantee: true })); for (let gi = 0; gi < gb.length; gi++) { const b = gb[gi], g = await qg[gi]; res[b].guar = { capReach: g.capReach, caps: g.caps, rate: g.rate }; console.log('  ' + b.padEnd(10) + pc(res[b].capReach).padStart(5) + ' (' + res[b].caps.toFixed(1) + ' caps) -> ' + pc(g.capReach).padStart(5) + ' (' + g.caps.toFixed(1) + ' caps), clean ' + pc(res[b].rate) + ' -> ' + pc(g.rate)); } }
  const ar = S.ARCH_ORDER.filter(a => res[a]), t = Object.assign({}, t0x), mean = ar.reduce((a, k) => a + res[k].rate, 0) / Math.max(1, ar.length);
  if (ar.length) { if (ar.length > 1) t.archSpread = Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)) <= 0.20 + 1e-9; if (!o.noCounter) t.counterDrop = ar.every(a => res[a].counter && res[a].rate - res[a].counter.rate > 0.20); if (res.spread) t.beatSpread = ar.every(a => res[a].rate >= res.spread.rate + 0.05 - 1e-9); t.integrity = ar.every(a => res[a].lost <= 1.05 + 1e-9); if (res.deepen) t.nearDeepen = ar.every(a => Math.abs(res[a].rate - res.deepen.rate) <= 0.12 + 1e-9); } // round 12b (designer 1 A): every archetype beats the spread bot by 5+ points (the rarity-only target is dropped); archetype integrity lost about 1.0 or less
  { const hb = ['greedy', 'rarity', 'deepen', 'spread'].concat(S.ARCH_ORDER).filter(b => res[b]); if (hb.length) { const lk = hb.reduce((a, b) => a + res[b].earlyLeak * res[b].n, 0) / hb.reduce((a, b) => a + res[b].n, 0), op = hb.reduce((a, b) => a + res[b].earlyOp * res[b].n, 0) / hb.reduce((a, b) => a + res[b].n, 0); console.log('round 12b early leaks (human bots, neutral corp): a unit got in during waves 1-' + ((L.EARLY && L.EARLY.waves) || 3) + ' in ' + (100 * lk).toFixed(1) + '% of raids, an operative lost to one in ' + (100 * op).toFixed(1) + '% (' + hb.map(b => b + ' ' + (100 * res[b].earlyOp).toFixed(1)).join(', ') + ')'); t.earlyOp = op < 0.01; } } // round 12b (designer 4 A): early leaks keep the full ladder; the early units are weaker so they are rare
  if (res.random) t.random = res.random.rate < 0.10; if (res.nopicks) t.noPicks = res.nopicks.rate < 0.10; if (res.smart) t.smart = res.smart.lost < 1.0;
  { const hb = ['greedy', 'rarity', 'deepen', 'spread'].concat(S.ARCH_ORDER).filter(b => res[b]), nb = hb.reduce((a, b) => a + res[b].noBurnN, 0), nc = hb.reduce((a, b) => a + res[b].noBurnClean * res[b].noBurnN, 0); if (nb) { console.log('no-depth-cut builds (human bots, neutral corp): ' + pc(nc / nb) + ' clean (' + Math.round(nc) + '/' + nb + ' raids with no family at step 2)'); } }
  // round 11: the build x commander table (neutral rows by commander: each commander's waves lean on its favored mix); a commander 'hurts' a build when that build's clean rate under it is below its mean over the other commanders
  { const rows = ['greedy'].concat(S.ARCH_ORDER).filter(b => res[b]); if (rows.length) { console.log('build x commander clean rate (favored mixes: ' + S.COMMANDERS.map(c => c + ' ' + L.CMD_MIX[c].join('+')).join(', ') + '):'); console.log('  build'.padEnd(13) + S.COMMANDERS.map(c => c.padStart(11)).join('') + '   counter');
    rows.forEach(b => console.log('  ' + b.padEnd(11) + S.COMMANDERS.map(c => (res[b].byCmd[c] === null ? '-' : pc(res[b].byCmd[c])).padStart(11)).join('') + '   ' + (S.ARCHETYPES[b] ? S.COUNTER_OF[S.ARCHETYPES[b].axis] : '')));
    // per commander: the archetypes its favored mix counters vs its other archetypes (the column), and the two-way residual (the build's own strength and the commander's overall difficulty taken out)
    const ar = S.ARCH_ORDER.filter(a => res[a]), x = (a, c) => res[a].byCmd[c], rowM = a => S.COMMANDERS.reduce((q, c) => q + x(a, c), 0) / S.COMMANDERS.length, colM = c => ar.reduce((q, a) => q + x(a, c), 0) / ar.length, grand = ar.reduce((q, a) => q + rowM(a), 0) / Math.max(1, ar.length), resid = (a, c) => x(a, c) - rowM(a) - colM(c) + grand;
    const hurt = S.COMMANDERS.map(c => { const hit = ar.filter(a => L.CMD_MIX[c].indexOf(S.COUNTER_OF[S.ARCHETYPES[a].axis]) >= 0), oth = ar.filter(a => hit.indexOf(a) < 0), mh = hit.reduce((q, a) => q + x(a, c), 0) / Math.max(1, hit.length), mo = oth.reduce((q, a) => q + x(a, c), 0) / Math.max(1, oth.length), rs = hit.reduce((q, a) => q + resid(a, c), 0) / Math.max(1, hit.length); return { c, hit, d: mo - mh, rs }; });
    hurt.forEach(h => console.log('  ' + h.c.padEnd(10) + ' favors ' + L.CMD_MIX[h.c].join('+').padEnd(21) + ' hits ' + (h.hit.join(', ') || 'none').padEnd(18) + ': ' + (100 * h.d).toFixed(0).padStart(3) + ' points below its other builds; residual ' + (100 * h.rs).toFixed(0) + ' (build strength and commander difficulty taken out)'));
    if (hurt.length && !o.cells && ar.length > 2) t.cmdHurts = hurt.every(h => h.hit.length && h.d > 0.05 && h.rs < 0); } }
  if (res.greedy) console.log('outpost push (greedy): +' + res.greedy.push.toFixed(2) + ' units rejoin the final push per raid; clean before the last wave starts: ' + ['greedy'].concat(S.ARCH_ORDER).filter(b => res[b]).map(b => b + ' ' + pc(res[b].beforeLastStart)).join(', '));
  // ---- round 13 reports ----
  if (o.r13) {
    const q = { gate: RB('gate', N), fixed: RB('fixed', N), fixedmove: RB('fixedmove', N) }; for (const k of Object.keys(q)) { res[k] = await q[k]; console.log(line(k, res[k])); }
    if (res.greedy) { t.gateBot = res.greedy.rate - res.gate.rate >= 0.10 - 1e-9; console.log('GUNNERs on the entrances (gate) ' + pc(res.gate.rate) + ' vs greedy ' + pc(res.greedy.rate) + ' (' + (100 * (res.greedy.rate - res.gate.rate)).toFixed(0) + ' points)'); }
    t.fixedBoard = res.fixedmove.rate - res.fixed.rate >= 0.10 - 1e-9; console.log('one good board: never moved ' + pc(res.fixed.rate) + ', with relocations ' + pc(res.fixedmove.rate) + ' (' + (100 * (res.fixedmove.rate - res.fixed.rate)).toFixed(0) + ' points)');
  }
  { const rb = Object.keys(res).filter(b => res[b] && res[b].riders !== undefined && ['nosigns', 'outpostsOff'].indexOf(b) < 0); console.log('round 13 reports (per raid): riders taken / riders that came on / burned streets at the end / their added length / exits opened / clean exits in the final push:'); rb.forEach(b => console.log('  ' + b.padEnd(12) + res[b].riders.toFixed(2).padStart(5) + '  ' + res[b].ridersCome.toFixed(2).padStart(5) + '  ' + res[b].burnedN.toFixed(1).padStart(5) + '  ' + res[b].burnedSum.toFixed(0).padStart(5) + '  ' + pc(res[b].exitSeen).padStart(5) + '  ' + pc(res[b].lastWaveClean).padStart(5))); }
  if (!o.bots || o.r14) await ladderReport(N, res, t, RB);
  if (res.deepen && ar.length === S.ARCH_ORDER.length) { const rows = S.COMMANDERS.map(c => { const best = ar.slice().sort((a, b) => res[b].byCmd[c] - res[a].byCmd[c] || (a < b ? -1 : 1))[0]; return { c, best, b: res[best].byCmd[c], d: res.deepen.byCmd[c] }; }); console.log('deepen vs the best named build: ' + rows.map(r => r.c + ' ' + pc(r.d) + ' vs ' + r.best + ' ' + pc(r.b)).join(', ')); if (!o.cells) t.deepenNotBest = rows.every(r => r.d <= r.b + 1e-9); }
  const info = {}; if (res.deepen && res.spread) info.deepen = res.deepen.rate - res.spread.rate >= 0.10 - 1e-9; if (res.deepenCounter) info.deepenCountered = res.deepenCounter.rate < res.spreadCounter.rate;
  if (res.greedy) t.lastThird = res.greedy.thirds[2] >= 0.5; if (res.greedy && res.outpostsOff) { info.outpostLoss = res.greedy.outLoss >= 1 / 3 - 1e-9; info.outpostDiff = res.outpostsOff.rate - res.greedy.rate >= 0.10 - 1e-9; }
  if (ar.length > 1) { t.archBand = ar.every(a => res[a].rate >= 0.475 && res[a].rate <= 0.775); if (!o.cells) t.lockdown = ar.every(a => res[a].byCmd.LOCKDOWN >= 0.445); }
  ['integrity', 'earlyOp', 'smart', 'deepenNotBest', 'fixedBoard', 'gateBot', 'lastThird', 'cmdHurts', 'wreckWorth', 'heldShots'].forEach(k => { if (t[k] !== undefined) { info[k] = t[k]; delete t[k]; } }); // round 14: targets of earlier rounds are reported, not aimed at
  console.log('archetype mean ' + pc(mean) + ', spread ' + (ar.length ? (100 * (Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)))).toFixed(0) : '-') + ' points; ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s');
  const names = { openFall: 'waves 2-3 take an outpost from a no-picks board in 40%+ of raids', climax: 'loss by arrival rises over the last four waves', choiceUse: 'LEAVE, the PLAIN wave and the HARD wave are each the best choice at 20%+ of open pauses', nearDeepen: 'every archetype within 12 points of deepen', fuseReach: 'a fusion in 50%+ of archetype raids', fuseWorth: 'fusions are worth 8+ points to the archetypes', barWorth: 'the barricade is worth 5+ points to greedy', guardWorth: 'defending the outposts is worth 8+ points to greedy', pickEnds: 'the pick changes the ending at 45%+ of late pauses', sweep: 'under a quarter of clean raids sweep the final push in under 20 ticks', pushLong: 'the final push lasts at least as long as the wave before it', wreckWorth: 'wreck moves are worth 5+ points to greedy', keepWorth: 'keeping an offer is worth something', heldShots: 'the held bonus on 25%+ of AIM shots with an upgraded holder', swap: 'WIDE and TALL within 8 points of each other for every family', archSpread: 'archetypes within 20 points', counterDrop: 'each archetype drops more than 20 vs its counter', beatSpread: 'every archetype beats spread by 5+', integrity: 'archetype integrity lost about 1.0 or less (<= 1.05)', earlyOp: 'operative lost to a wave 1-3 leak under 1% of raids', random: 'random under 10%', noPicks: 'no-picks greedy under 10%', smart: 'smart integrity lost under 1.0', deepenNotBest: 'deepen never beats the best named build of a commander', fixedBoard: 'the fixed board loses 10+ points to the same board with relocations', gateBot: 'GUNNERs on the entrances 10+ points below greedy', archBand: 'every archetype about 50-75% clean', lockdown: 'every archetype at least 45% under LOCKDOWN', aimFirst: 'AIM-first beats the best plan without AIM by under 8 points', riderWeigh: 'avoiding riders that counter the build beats ignoring them by 5+ (archetype mean)', holdRisk: 'held waves lost 15-40% (archetypes that hold every wave)', judgeBest: 'the judge beats every always-hold policy clearly (0.5+ mean value) and leaving at the first chance', deepen: 'deepen beats spread by 10+ (neutral)', deepenCountered: 'deepen loses to spread under its counter', lastThird: 'half of greedy losses in the last third', cmdHurts: 'under each commander the builds its mix counters do 5+ points worse than its other builds (and worse than their own norm)', outpostLoss: 'a third of greedy losses from outpost spawns', outpostDiff: 'outposts on vs off: 10+ points' };
  console.log('reported (targets of earlier rounds): ' + Object.keys(info).map(k => names[k] + ' ' + (info[k] ? 'yes' : 'no')).join('; '));
  console.log('targets: ' + Object.keys(t).map(k => names[k] + ' ' + (t[k] ? 'MET' : 'MISSED')).join('; '));
  if (o.json) { Object.keys(res).forEach(k => { delete res[k].rows; if (res[k].counter) delete res[k].counter.rows; }); console.log('JSON ' + JSON.stringify({ N, res, t })); }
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
  // round 8: the default margin is per unit (each unit's walk from its own spawn to the site, averaged) minus the burn finish: wave timing (WAVE_MARKS) moves the spawns, not the walks
  return MARGIN_FIRST ? (s.firstArrival === null ? L.MAX_T : s.firstArrival) - bd : MARGIN_MEAN ? s.meanArrival - bd : s.meanTransit - bd;
}
const TILT = [0.25, 0.5]; // the small odds tilt the bench reports (RARITY_TILT, OWN_TILT)
let MARGIN_FIRST = false, MARGIN_MEAN = false; // --mean: the round 7 whole-raid margin (mean arrival tick); --first: the race margin on the FIRST arrival (what decides a raid) instead of the mean arrival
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
module.exports = { hazard, swapReport, wreckScore, aimTraps, keepBest, drive, riskLog: x => { RISKLOG = x; }, riderCost, leaveHalf, holdAll, judge, holdValue, choiceValues, barSpots, placeBarricade, waveRisk, riskFeatures, RISK, EXITS, capChoice, CAP_ALT, ARCH_ALT, gateMoves, fixedSetup, coverScore, cellRows, makePool, botMove, pickBy, greedyValue, archValue, rarityValue, deepenValue, spreadValue, burnFinish, famValue, setStyle, ARCH_STYLE, STYLE, BOTS, play, stats, runBot, report, actions, applyAct, costOf, CELLS, humanSetup, placeSigns, humanMoves, priceBench, margin, PROBES };
if (require.main === module) {
  const raw = process.argv.slice(2); if (raw.includes('--worker')) { worker(); return; } raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='), path = kv[0].split('.'); let o = L; while (path.length > 1) o = o[path.shift()]; o[path[0]] = JSON.parse(kv[1]); } });
  const val = k => { const i = raw.indexOf(k); return i >= 0 ? raw[i + 1] : undefined; }, skipv = new Set(['--from', '--jobs', '--lev', '--bots', '--smart', '--cells', '--lapse', '--style', '--fams', '--heat']);
  const a = raw.filter((x, i) => !x.startsWith('--') && !skipv.has(raw[i - 1])), o = {};
  raw.forEach((x, i) => { if (x === '--style') { const p = raw[i + 1].split(':'), st = {}; p[1].split(',').forEach(kv => { const q = kv.split('='); st[q[0]] = q[1]; }); setStyle(p[0], st); } }); // bench: --style Arch:CLASS=style,... overrides an archetype's placement styles
  if (raw.includes('--first')) MARGIN_FIRST = true; if (raw.includes('--mean')) MARGIN_MEAN = true;
  if (raw.includes('--price')) { priceBench(+a[0] || 8); process.exit(0); }
  if (raw.includes('--famvalue')) { famValue(+a[0] || 6, val('--fams') ? val('--fams').split(',') : null); process.exit(0); }
  if (val('--bots')) o.bots = val('--bots').split(','); if (val('--smart')) o.smart = +val('--smart'); if (val('--cells')) o.cells = val('--cells').split(','); if (val('--lapse')) o.lapse = +val('--lapse');
  if (raw.includes('--r13')) o.r13 = true; if (raw.includes('--r14') || raw.includes('--r15') || raw.includes('--full')) o.r14 = true; if (val('--from')) o.from = +val('--from'); if (val('--heat')) o.heat = +val('--heat'); if (raw.includes('--heat-ctl')) o.heatCtl = true; if (raw.includes('--guarantee-ctl')) o.guaranteeCtl = true; if (raw.includes('--no-counter')) o.noCounter = true; if (raw.includes('--no-frozen')) o.noFrozen = true; if (raw.includes('--no-signs-ctl')) o.noSignsCtl = true; if (raw.includes('--no-ctl')) o.noCtl = true; if (raw.includes('--squads')) o.squads = true; if (raw.includes('--json')) o.json = true;
  o.jobs = Math.max(1, Math.min(4, val('--jobs') ? +val('--jobs') : 4)); // round 13: at most 4 child processes
  report(+a[0] || 24, o).then(ok => { console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }, e => { console.error(e); process.exit(2); });
}
