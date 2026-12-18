// Balance bots for Mock P round 12b (targets: every archetype beats spread by 5+, archetype integrity lost about 1.0 or less, an operative lost to a wave 1-3 leak under 1% of raids; the rarity-only target is dropped; botMove: the human bots never move an installation back to the rooftop it left this pause, and their gunfire / stopper cover ignores installations the screen shows switched off). Round 11 (burn on depth: the four burn families and Pyre are gone, every family's step 2 and capstone cut the burn needed; 'depth cuts' = family steps that cut it, 'no-cut clean' = the clean rate of raids that ended with none; the build x commander table reads the neutral rows by commander (each commander's favored mix); 'push' = units that rejoined the final push from the outposts; step1burn retired). Round 10e (a base cut on every board; no bot is forced to a burn pick: archetypes and greedy value burn only as their own weights say; step1burn takes every first burn pick it is offered; 'no-burn clean' = the clean rate of raids that ended with no burn pick). Round 10d (no FIXER base cut). Round 10c (EVIDENCE BURN by routs: clean = the routed share reached the share needed; "early" = a clean exit before the last wave wrapped up; "burn" = mean routed share by layout; "short-end" = losses where the last wave ended short). Round 10 (each wave plays out fully; offer pool; tower hunters; "losses by wave third" = the wave whose unit got in). Round 9 (outcome tiers: "clean" = CLEAN EXIT, the burn finished first; traps not walls; HEAT; deepen / spread / rarity-only bots). Round 7 (round 6: six axes, morale rout walk-back, false signs, corp counters, priced pieces). They play through the sim's public API (no DOM).
// Usage: node bal.js [deals=24] [--bots greedy,Labyrinth,...] [--cells RIVER/LOCKDOWN,...] [--smart N] [--no-counter] [--json] [--lev KEY=JSON ...]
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
function humanSetup(s, style) { placeAll(s, style || GREEDY_STYLE); S.refresh(s); coverGun(s); S.refresh(s); placeSigns(s); }
/** Round 10 (watch a wave, then adjust; moves are free): at each pause every installation, class by class, moves to the rooftop its placement style scores best for the coming wave's drawn routes (its own rooftop counts as free; it moves only when the new one scores clearly better). */
function replanAll(s, style) {
  let n = 0;
  CLASSES.forEach(c => s.insts.filter(i => s.cls[i] === c && s.ops[i] !== null).forEach(i => {
    const ctx = { use: useBlock(s, useSeg(s)), jn: junctionScore(s) }, sc = b => STYLE[style[c]](s, b, ctx) + (s.bonus[b] ? 0.5 : 0), cur = s.ops[i], to = bestFree(s, b => STYLE[style[c]](s, b, ctx));
    if (to !== null && to !== cur && sc(to) > sc(cur) + 3) { botMove(s, i, to); n++; } }));
  return n;
}
/** Round 12b: the human bots never move an installation back to the rooftop it left this pause (round 12's cover rules could spend both relocations of a pause on a move and its undo: a GUNNER 16 -> 4 -> 16 left a wave 2 route bare). */
function botMove(s, i, to) { const k = s.squadNext; if (!s.botLeft || s.botLeft.k !== k) s.botLeft = { k, m: {} }; if (s.phase === 'plan' && s.botLeft.m[i] === to) return 'back'; const from = s.ops[i], e = S.move(s, i, to); if (!e && s.phase === 'plan') s.botLeft.m[i] = from; return e; }
function humanMoves(s, style) {
  let n = 0; style = style || GREEDY_STYLE; n += coverGun(s); n += replanAll(s, style); // round 12 (2 relocations a pause): gunfire on every drawn route first, then the placement style
  for (let m = 0; m < s.n; m++) {
    const use = useBlock(s, useSeg(s)), cand = s.insts.filter(i => s.ops[i] !== null && !['site', 'quiet', 'fixwall'].includes(style[s.cls[i]])).map(i => ({ i, v: use[s.ops[i]] })).sort((x, y) => x.v - y.v || (x.i < y.i ? -1 : 1))[0];
    if (!cand) break; const to = bestFree(s, b => use[b] - b * 0.001); if (to !== null && use[to] > cand.v + 2) { botMove(s, cand.i, to); n++; } else break;
  }
  n += coverRoutes(s, style); placeSigns(s); return n; // S.move refuses past the pause's relocations (MOVES_PER_PAUSE)
}
/** Round 8 (short waves: watch, then adjust): a drawn route that crosses no street of a GUNNER or HACKER gets one: the stopper whose rooftop the fewest drawn routes use (and that is not the only cover of another route) moves to the free rooftop on that route the most routes use. At most COVER_MOVES per pause; what the screen shows only. */
const COVER_MOVES = 2, GUN_COVER_MOVES = 3;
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
function coverRoutes(s, style) {
  let n = coverGun(s);
  for (let m = 0; m < COVER_MOVES; m++) {
    const routes = shown(s).map(r => { const sg = new Set(); for (let k = 0; k + 1 < r.nodes.length; k++) sg.add(S.segBetween(r.nodes[k], r.nodes[k + 1])); return sg; });
    const stoppers = s.insts.filter(i => s.ops[i] !== null && !(s.off && s.off[i]) && (s.cls[i] === 'GUNNER' || s.cls[i] === 'HACKER') && !['site', 'quiet', 'fixwall'].includes(style[s.cls[i]]));
    const covers = i => routes.map((r, k) => S.mine(s, i).some(x => r.has(x)) ? k : -1).filter(k => k >= 0);
    const bare = routes.findIndex(r => !s.insts.some(i => s.ops[i] !== null && !(s.off && s.off[i]) && (s.cls[i] === 'GUNNER' || s.cls[i] === 'HACKER') && S.mine(s, i).some(x => r.has(x))));
    if (bare < 0) break;
    const only = {}; routes.forEach((r, k) => { const c = stoppers.filter(i => covers(i).indexOf(k) >= 0); if (c.length === 1) only[c[0]] = 1; });
    const use = useBlock(s, useSeg(s)), mover = stoppers.filter(i => !only[i]).sort((a, b) => use[s.ops[a]] - use[s.ops[b]] || (a < b ? -1 : 1))[0]; if (!mover) break;
    const to = bestFree(s, b => (S.BLOCKSEGS[b].some(x => routes[bare].has(x)) ? 1000 : -1e9) + use[b]); if (to === null || !S.BLOCKSEGS[to].some(x => routes[bare].has(x))) break;
    botMove(s, mover, to); n++;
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
function archValue(name) { const A = S.ARCHETYPES[name]; return (s, o) => { if (S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); if (A.fams.indexOf(o.fam) >= 0) return 100 + n * 10 + o.str; if (S.FAMILIES[o.fam].axis === 'SUPPORT') return 20 + o.str + n * 3; return o.str + n * 2; }; }
// round 10e (designer 2026-12-17: "forcing a choice isn't a choice"): the round 10d forced burn pick (ARCH_BURN / GREEDY_BURN / BURN_WANT) is gone; the base cut lets a board with no burn picks leave clean.
/** Round 9 bench bots. rarity-only: the rarest offer (ties: strength, then offer order), nothing else. deepen: a family it holds, the deepest first, else the strongest. spread: a family it does not hold, a class with none first, else the shallowest. */
function rarityValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; return S.RANK[o.rar] * 10 + o.str; }
function deepenValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam); return (n > 0 ? 100 + n * 10 : 0) + o.str; }
function spreadValue(s, o) { if (!placedOf(s, o.type) || S.famCount(s, o.type, o.fam) >= L.FAM_CAP) return -1; const n = S.famCount(s, o.type, o.fam), cls = s.stack[o.type].length; return (n === 0 ? 100 + (cls === 0 ? 50 : 0) : 50 - n * 10) + o.str; }
function pickBy(s, value) { if (s.noPicks) { S.skip(s); return; } let best = null; s.offers.forEach((o, i) => { const v = value(s, o); if (v >= 0 && (!best || v > best.v)) best = { v, i }; }); if (best) S.pick(s, s.offers[best.i].id); else if (S.skip(s)) { const a = S.autoPick(s); if (a) S.pick(s, a.id); } }
function runHuman(s, style, value, rr) { humanSetup(s, style); S.startRaid(s); let g = 0; while (s.phase !== 'done' && g++ < 60) { if (s.phase === 'plan') { if (rr) rr(s); pickBy(s, value); humanMoves(s, style); } S.resume(s); } }

// ---- the oracle ----
const costOf = r => r.clean ? -10000 - (400 - r.tick) : r.lost * 1000 - r.tick;
const ALT = [101, 202];
function foresight(c) { let t = 0; ALT.forEach(a => { const d = S.clone(c); d.spinSeed = c.seed + a; d.entryAlt = a; d.entryKnown = c.phase === 'setup' ? 1 : c.squadNext; t += costOf(S.outcome(d)); }); return t / ALT.length; }
function actions(s) { const out = []; if (s.noPicks) return [{ kind: 'skip' }]; s.offers.forEach((o, i) => { if (S.famCount(s, o.type, o.fam) < L.FAM_CAP) out.push({ kind: 'pick', i }); }); if (S.rerollsLeft(s) > 0) for (let i = 0; i < L.OFFERS; i++) out.push({ kind: 'reroll', i }); if (!out.length) out.push({ kind: 'skip' }); return out; }
function applyAct(s, a) { if (a.kind === 'skip') { S.skip(s); return; } if (a.kind === 'reroll') S.reroll(s); const o = s.offers[a.i]; if (o && S.famCount(s, o.type, o.fam) < L.FAM_CAP) S.pick(s, o.id); else if (!s.decided) { const p = S.autoPick(s); if (p) S.pick(s, p.id); else S.skip(s); } }
function smart(s, rnd, o) {
  humanSetup(s); S.startRaid(s); S.resume(s);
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
    rs(); S.startRaid(s); S.resume(s);
    while (s.phase !== 'done') { const as = actions(s); applyAct(s, as[Math.floor(rnd() * as.length)]); for (let k = 0; k < 2; k++) if (rnd() < 0.5) S.move(s, s.insts[Math.floor(rnd() * s.n)], Math.floor(rnd() * S.NB)); rs(); S.resume(s); }
  },
  greedy(s) { runHuman(s, GREEDY_STYLE, greedyValue); },
  rarity(s) { runHuman(s, GREEDY_STYLE, rarityValue); },
  deepen(s) { runHuman(s, GREEDY_STYLE, deepenValue); },
  spread(s) { runHuman(s, GREEDY_STYLE, spreadValue); },
  smart(s, rnd, o) { smart(s, rnd, o || {}); }
};
S.ARCH_ORDER.forEach(a => { BOTS[a] = s => runHuman(s, ARCH_STYLE[a], archValue(a), archReroll(a)); });
/** Round 12 (the real pool): an archetype rerolls a pause whose offers hold none of its families (while rerolls last), as a player chasing a build would. */
function archReroll(name) { const A = S.ARCHETYPES[name]; return s => { let g = 0; while (s.phase === 'plan' && !s.decided && S.rerollsLeft(s) > 0 && g++ < 5 && !s.offers.some(o => A.fams.indexOf(o.fam) >= 0 && S.famCount(s, o.type, o.fam) < L.FAM_CAP)) S.reroll(s); }; }

/** One raid by one bot. opts: layout, commander, bonus, levels, noPicks, noCombos, majority (WAVE.majority for this raid), bot. */
function play(name, seed, opts) {
  opts = Object.assign({}, opts || {}); const keepMaj = L.WAVE.majority, keepT = [L.RARITY_TILT, L.OWN_TILT], keepH = L.HEAT, keepG = JSON.stringify(L.CAP_GUARANTEE); L.WAVE.majority = opts.majority || null; if (opts.guarantee) L.CAP_GUARANTEE = { half: true, last: true }; if (opts.heat) L.HEAT = opts.heat; NO_SIGNS = !!opts.noSigns; if (opts.tilt) { L.RARITY_TILT = opts.tilt[0]; L.OWN_TILT = opts.tilt[1]; }
  const decks = opts.archDecks && S.ARCHETYPES[name] ? S.archetypeDecks(name) : opts.decks; // round 12 (designer 3 A): the archetypes draft from the real pool (the default decks); opts.archDecks restores the round 11 archetype-only decks
  const s = S.newRaid(seed, decks, opts), rnd = rngOf(seed * 7 + 1); BOTS[name](s, rnd, opts.bot); L.WAVE.majority = keepMaj; NO_SIGNS = false; L.RARITY_TILT = keepT[0]; L.OWN_TILT = keepT[1]; L.HEAT = keepH; L.CAP_GUARANTEE = JSON.parse(keepG);
  const last = S.nWaves() - 1, A = S.ARCHETYPES[name];
  const cap = S.TYPE_LETTERS.some(t => s.stack[t].some(w => w.cap && (!A || A.fams.indexOf(w.fam) >= 0))), caps = S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].filter(w => w.cap).length, 0), nw = S.nWaves();
  const third = q => Math.min(2, Math.floor(3 * (q - 1) / nw)), aq = s.result.clean ? 0 : (s.result.wave || 0); // round 10c: a loss is the wave whose unit got in, or the last wave when it ends short
  const axisPicks = {}; S.TYPE_LETTERS.forEach(t => s.stack[t].forEach(w => { axisPicks[w.axis] = (axisPicks[w.axis] || 0) + w.n; }));
  const deepAxis = Object.keys(axisPicks).filter(a => a !== 'SUPPORT').sort((a, b) => axisPicks[b] - axisPicks[a] || (a < b ? -1 : 1))[0] || null, deepFam = S.TYPE_LETTERS.reduce((b, t) => s.stack[t].reduce((bb, w) => w.axis === 'SUPPORT' ? bb : !bb || w.n > bb.n || (w.n === bb.n && w.fam < bb.fam) ? w : bb, b), null);
  return { win: s.result.clean, clean: s.result.clean, tier: s.result.tier, unburned: s.result.unburned, fromOutpost: !s.result.clean && !!s.arriverOutpost, doctrine: s.doctrine, deepAxis: deepFam ? deepFam.axis : deepAxis, kind: s.result.kind, lost: s.result.lost, tick: s.result.tick, routs: s.routs, signs: s.signTakes, lastLoss: !s.result.clean && s.result.wave === last + 1, arrSquad: s.result.clean ? 0 : (s.result.wave === last + 1 ? 'F' : (s.result.wave || 0)), cap, caps, third: aq ? third(aq) : -1, timeThird: aq ? third(s.squadNext) : -1, outTaken: Object.keys(s.outposts || {}).length, outSpawns: s.outpostSpawns || 0, comboPauses: s.comboPauses, pauses: s.pausesRun, layout: s.layout, burn: s.result.burned, needed: s.result.needed, early: !!s.result.early, beforeLast: !!s.result.clean && s.result.cleanWave < S.nWaves(), short: !s.result.clean && s.result.kind === 'held', hunts: s.hunts, offHunt: s.offTally.hunt, offLock: s.offTally.lock, held: s.waveEnds.length, burnPicks: S.TYPE_LETTERS.reduce((a, t) => a + s.stack[t].reduce((b, w) => b + (w.n >= 2 ? 1 : 0) + (w.n >= L.CAP_AT ? 1 : 0), 0), 0), cmd: s.cmd, push: s.rejoined || 0, pushPlan: (s.rejoin || []).length, heldLoss: s.heldLoss || 0, routs2: s.burned, total: s.unitsTotal, lastStarted: s.squadNext >= S.nWaves(),
    gunRouts: s.rep.GUNNER.routs, cascade: s.cascadeRouts || 0, earlyRouts: (s.routsByWave || []).slice(0, (L.EARLY && L.EARLY.waves) || 3).reduce((a, x) => a + (x || 0), 0), stripped: s.signsStripped || 0, moves: s.movesMade || 0, synHit: s.synHits || 0, synMiss: s.synMiss || 0, escapes: s.huntEscapes || 0,
    earlyLeak: !s.result.clean && typeof s.result.wave === 'number' && s.result.wave >= 1 && s.result.wave <= ((L.EARLY && L.EARLY.waves) || 3) }; // round 12 reports; round 12b: a loss whose unit got in during waves 1-3 (earlyLeak; with tier OPERATIVE = an operative lost to an early leak)
}
function stats(rs) { const n = rs.length, w = rs.filter(r => r.win).length, m = k => rs.reduce((a, r) => a + (r[k] || 0), 0) / Math.max(1, n); return { n, wins: w, rate: w / Math.max(1, n), routs: m('routs'), signs: m('signs'), lost: m('lost'), over1: rs.filter(r => r.lost > 1).length / Math.max(1, n), lastLoss: rs.filter(r => r.lastLoss).length, losses: n - w, bySquad: rs.reduce((o, r) => { if (!r.win && r.arrSquad) o[r.arrSquad] = (o[r.arrSquad] || 0) + 1; return o; }, {}), capReach: rs.filter(r => r.cap).length / Math.max(1, n), caps: m('caps'), outTaken: m('outTaken'), outSpawns: m('outSpawns'), thirds: [0, 1, 2].map(k => rs.filter(r => r.third === k).length / Math.max(1, n - w)), timeThirds: [0, 1, 2].map(k => rs.filter(r => r.timeThird === k).length / Math.max(1, n - w)), comboShare: rs.reduce((a, r) => a + r.comboPauses, 0) / Math.max(1, rs.reduce((a, r) => a + r.pauses, 0)), outLoss: rs.filter(r => r.fromOutpost).length / Math.max(1, n - w), tiers: ['CLEAN', 'INTEGRITY', 'ELITES', 'HEALTH', 'OPERATIVE'].map(k => rs.filter(r => r.tier === k).length / Math.max(1, n)), docs: rs.filter(r => r.doctrine).length / Math.max(1, n), hunts: m('hunts'), huntShare: rs.reduce((a, r) => a + r.offHunt, 0) / Math.max(1, rs.reduce((a, r) => a + r.offHunt + r.offLock, 0)), held: m('held'), early: rs.filter(r => r.early).length / Math.max(1, w), beforeLast: rs.filter(r => r.beforeLast).length / Math.max(1, w), burn: m('burn'), needed: m('needed'), shortEnd: rs.filter(r => r.short).length / Math.max(1, n - w), push: m('pushPlan'), heldLoss: m('heldLoss'), beforeLastStart: rs.filter(r => r.clean && !r.lastStarted).length / Math.max(1, w), byCmd: S.COMMANDERS.reduce((o, c) => { const q = rs.filter(r => r.cmd === c); o[c] = q.length ? q.filter(r => r.win).length / q.length : null; return o; }, {}), noBurnN: rs.filter(r => !r.burnPicks).length, noBurnClean: rs.filter(r => !r.burnPicks && r.clean).length / Math.max(1, rs.filter(r => !r.burnPicks).length), burnPicks: m('burnPicks'),
  gunShare: rs.reduce((a, r) => a + r.gunRouts, 0) / Math.max(1, rs.reduce((a, r) => a + r.routs, 0)), cascade: m('cascade'), earlyRouts: m('earlyRouts'), stripped: m('stripped'), moves: m('moves'), synShare: rs.reduce((a, r) => a + r.synHit, 0) / Math.max(1, rs.reduce((a, r) => a + r.synHit + r.synMiss, 0)), escapes: m('escapes'), earlyLeak: rs.filter(r => r.earlyLeak).length / Math.max(1, n), earlyOp: rs.filter(r => r.earlyLeak && r.tier === 'OPERATIVE').length / Math.max(1, n), capBoth: rs.filter(r => r.caps >= 2).length / Math.max(1, n) }; }
const CELLS = []; S.LAYOUT_NAMES.forEach(l => S.COMMANDERS.forEach(c => CELLS.push({ layout: l, cmd: c, key: l + '/' + c })));
function runBot(name, N, o, extra, perCell) { const all = [], by = {}; (o.cells ? CELLS.filter(c => o.cells.indexOf(c.key) >= 0) : CELLS).forEach(c => { for (let sd = 1; sd <= N; sd++) { const ex = Object.assign({ layout: c.layout, commander: c.cmd, bot: o, heat: o.heat }, extra || {}, perCell ? perCell(c, sd) : {}); if (ex.skip) continue; const r = play(name, sd, ex); r.key = c.key + '#' + sd; all.push(r); (by[c.layout] = by[c.layout] || []).push(r); } }); const st = stats(all); st.byLayout = {}; st.burnBy = {}; Object.keys(by).forEach(k => { const b = stats(by[k]); st.byLayout[k] = b.rate; st.burnBy[k] = b.burn; }); st.rows = all; return st; }
const pc = x => (100 * x).toFixed(0) + '%';
function thText(st) { return 'E/M/L ' + st.thirds.map(x => Math.round(100 * x)).join('/') + ' (time ' + st.timeThirds.map(x => Math.round(100 * x)).join('/') + ')'; }
function tierText(st) { return 'C/I/E/H/O ' + st.tiers.map(x => Math.round(100 * x)).join('/'); }
function sqText(st) { const ks = Object.keys(st.bySquad).sort((a, b) => (a === 'F') - (b === 'F') || a - b), tot = ks.reduce((a, k) => a + st.bySquad[k], 0); return ks.map(k => (k === 'F' ? 'FINAL ' : 'S' + k + ' ') + Math.round(100 * st.bySquad[k] / Math.max(1, tot)) + '%').join(' '); }
function line(name, st, cs, cname) {
  return name.padEnd(13) + (pc(st.rate) + ' (' + st.wins + '/' + st.n + ')').padStart(15) + (cs ? (pc(cs.rate) + ' (' + cname.slice(0, 5) + ')').padStart(13) + ((100 * (st.rate - cs.rate)).toFixed(0).padStart(5)) : ''.padStart(18)) + '  ' + ['RIVER', 'GRID', 'PLAZA'].map(l => (st.byLayout[l] !== undefined ? pc(st.byLayout[l]) : '-').padStart(5)).join('') + st.lost.toFixed(2).padStart(7) + '  ' + tierText(st).padEnd(24) + thText(st).padEnd(32) + ' outpost-loss ' + pc(st.outLoss).padStart(4) + '  cap-reach ' + pc(st.capReach) + ' caps ' + st.caps.toFixed(1) + ' doc ' + pc(st.docs) + '  outp ' + st.outTaken.toFixed(1) + '/' + st.outSpawns.toFixed(1) + '  held ' + st.held.toFixed(1) + '  early ' + pc(st.early) + ' of clean (' + pc(st.beforeLast) + ' before the last wave)  burn ' + ['RIVER', 'GRID', 'PLAZA'].map(l => st.burnBy && st.burnBy[l] !== undefined ? pc(st.burnBy[l]) : '-').join('/') + ' need ' + pc(st.needed) + ' short-end ' + pc(st.shortEnd) + '  hunts ' + st.hunts.toFixed(1) + ' (' + pc(st.huntShare) + ' of off)  depth cuts ' + st.burnPicks.toFixed(1) + ' no-cut clean ' + pc(st.noBurnClean) + ' (' + st.noBurnN + ' raids)  push +' + st.push.toFixed(2) + '  held morale ' + st.heldLoss.toFixed(1) + '  clean before the last wave starts ' + pc(st.beforeLastStart) + '  gunner routs ' + pc(st.gunShare) + ' cascade ' + st.cascade.toFixed(2) + ' sign-follows ' + st.signs.toFixed(1) + ' stripped ' + st.stripped.toFixed(1) + ' early routs ' + st.earlyRouts.toFixed(1) + ' moves ' + st.moves.toFixed(1) + ' syn-held ' + pc(st.synShare) + ' two caps ' + pc(st.capBoth) + ' early leaks ' + (100 * st.earlyLeak).toFixed(1) + '% op-lost ' + (100 * st.earlyOp).toFixed(1) + '%' + '  by commander ' + S.COMMANDERS.map(c => c.slice(0, 4) + ' ' + (st.byCmd[c] === null ? '-' : pc(st.byCmd[c]))).join(' ');
}
function report(N, o) {
  const t0 = Date.now(), res = {};
  const bots = o.bots || ['random', 'greedy', 'rarity', 'deepen', 'spread'].concat(S.ARCH_ORDER).concat(o.smart ? ['smart'] : []);
  console.log('Mock P round 12 balance (archetypes draft from the real pool, OWN_TILT ' + L.OWN_TILT + ', ' + L.MOVES_PER_PAUSE + ' relocations a pause; base cut ' + Math.round(100 * (L.BURN_BASE_CUT || 0)) + '%, depth cuts -' + Math.round(100 * L.DEPTH_CUT.step2) + '% at step 2 and -' + Math.round(100 * L.DEPTH_CUT.cap) + '% at the capstone; burn = routs only, HEAT ' + (o.heat || L.HEAT) + '): ' + N + ' deals per cell, ' + (o.cells ? o.cells.length : CELLS.length) + ' cells (layout x commander). Clean-exit % overall, vs counter majority, by layout; integrity lost per raid; tier shares (Clean / Integrity / Elites / Health / Operative); losses by wave thirds (squad of the first unit in; time = the wave running); share of losses caused by an outpost-spawned unit.');
  console.log('bot'.padEnd(13) + 'clean'.padStart(15) + 'vs counter'.padStart(13) + ' drop  RIVER GRID PLAZA  lost  tiers');
  bots.forEach(b => {
    const n = b === 'smart' ? (o.smart || 4) : N, st = runBot(b, n, o); res[b] = st; let cs = null;
    if (S.ARCHETYPES[b] && !o.noCounter) { cs = runBot(b, n, o, { majority: S.COUNTER_OF[S.ARCHETYPES[b].axis] }); res[b].counter = cs; }
    console.log(line(b, st, cs, cs ? S.COUNTER_OF[S.ARCHETYPES[b].axis] : '') + (o.squads ? '  ' + sqText(st) : ''));
  });
  // deepen vs spread under the deepen bot's counter majority: the counter of the axis the deepen bot ends deepest in on that deal (its picks never read the corp, so the bench may force that counter per deal)
  if (res.deepen && res.spread && !o.noCounter) {
    const axisOf = {}; res.deepen.rows.forEach(r => { axisOf[r.key] = r.deepAxis; });
    const pc2 = (c, sd) => { const a = axisOf[c.key + '#' + sd]; return a && S.COUNTER_OF[a] ? { majority: S.COUNTER_OF[a] } : { skip: true }; };
    const dc = runBot('deepen', N, o, null, pc2), sc = runBot('spread', N, o, null, pc2); res.deepenCounter = dc; res.spreadCounter = sc;
    console.log('under the deepen bot\'s counter majority (per deal): deepen ' + pc(dc.rate) + ' (' + dc.wins + '/' + dc.n + '), spread ' + pc(sc.rate) + ' (' + sc.wins + '/' + sc.n + '); neutral: deepen ' + pc(res.deepen.rate) + ', spread ' + pc(res.spread.rate));
  }
  if (!o.bots || o.bots.indexOf('greedy') >= 0) { const np = runBot('greedy', N, o, { noPicks: true }); res.nopicks = np; console.log(line('no picks', np));
    if (!o.noSignsCtl) { const ns = runBot('greedy', N, o, { noSigns: true }); res.nosigns = ns; console.log(line('signs off', ns) + '  (signs are worth ' + (100 * (res.greedy.rate - ns.rate)).toFixed(0) + ' points to greedy)'); }
    if (!o.noCtl) { const off = runBot('greedy', N, o, { outposts: false }); res.outpostsOff = off; console.log(line('outposts off', off) + '  (outposts cost greedy ' + (100 * (off.rate - res.greedy.rate)).toFixed(0) + ' points, integrity ' + (res.greedy.lost - off.lost).toFixed(2) + ')');
      if (o.heatCtl) [1, 4].forEach(h => { const hs = runBot('greedy', N, Object.assign({}, o, { heat: h })); res['heat' + h] = hs; console.log(line('greedy HEAT ' + h, hs)); }); } }
  // round 12: the frozen-board control (no relocation after setup) vs the 2 relocations a pause
  if (!o.noFrozen) { const fb = ['greedy'].concat(S.ARCH_ORDER).filter(b => res[b]); if (fb.length) console.log('frozen board (no relocations after setup) vs ' + L.MOVES_PER_PAUSE + ' a pause:');
    fb.forEach(b => { const f = runBot(b, N, o, { moves: 0 }); res[b].frozen = f.rate; console.log('  ' + b.padEnd(10) + ' ' + pc(res[b].rate).padStart(5) + ' -> frozen ' + pc(f.rate).padStart(5) + ' (' + (100 * (res[b].rate - f.rate)).toFixed(0) + ' points the moves are worth; ' + res[b].moves.toFixed(1) + ' relocations a raid)'); }); }
  { const rb = Object.keys(res).filter(b => res[b] && res[b].gunShare !== undefined && b !== 'nosigns' && b !== 'outpostsOff'); console.log('round 12 reports (per raid): gunner share of routs / cascade routs / sign-follows / signs stripped / routs in waves 1-' + ((L.EARLY && L.EARLY.waves) || 3) + ' / escaped hunters / synergy shots on held units:');
    rb.forEach(b => console.log('  ' + b.padEnd(12) + pc(res[b].gunShare).padStart(5) + '  ' + res[b].cascade.toFixed(2).padStart(5) + '  ' + res[b].signs.toFixed(1).padStart(5) + '  ' + res[b].stripped.toFixed(1).padStart(4) + '  ' + res[b].earlyRouts.toFixed(1).padStart(5) + '  ' + res[b].escapes.toFixed(2).padStart(5) + '  ' + pc(res[b].synShare).padStart(5))); }
  if (!o.noGuarantee) { const gb = (o.bots || ['greedy'].concat(S.ARCH_ORDER)).filter(b => b === 'greedy' || S.ARCHETYPES[b]), gn = Math.max(2, Math.round(N / 2)); console.log('capstone reach (a capstone of the build\'s own families; greedy: any), pool only -> with the guarantee at the halfway and last pause (' + gn + ' deals per cell):');
    gb.forEach(b => { const g = runBot(b, gn, o, { guarantee: true }); res[b].guar = { capReach: g.capReach, caps: g.caps, rate: g.rate }; console.log('  ' + b.padEnd(10) + pc(res[b].capReach).padStart(5) + ' (' + res[b].caps.toFixed(1) + ' caps) -> ' + pc(g.capReach).padStart(5) + ' (' + g.caps.toFixed(1) + ' caps), clean ' + pc(res[b].rate) + ' -> ' + pc(g.rate)); }); }
  const ar = S.ARCH_ORDER.filter(a => res[a]), mean = ar.reduce((a, k) => a + res[k].rate, 0) / Math.max(1, ar.length), t = {};
  if (ar.length) { if (ar.length > 1) t.archSpread = Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)) <= 0.20 + 1e-9; if (!o.noCounter) t.counterDrop = ar.every(a => res[a].counter && res[a].rate - res[a].counter.rate > 0.20); if (res.spread) t.beatSpread = ar.every(a => res[a].rate >= res.spread.rate + 0.05 - 1e-9); t.integrity = ar.every(a => res[a].lost <= 1.05 + 1e-9); } // round 12b (designer 1 A): every archetype beats the spread bot by 5+ points (the rarity-only target is dropped); archetype integrity lost about 1.0 or less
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
  const info = {}; if (res.deepen && res.spread) info.deepen = res.deepen.rate - res.spread.rate >= 0.10 - 1e-9; if (res.deepenCounter) info.deepenCountered = res.deepenCounter.rate < res.spreadCounter.rate;
  if (res.greedy) t.lastThird = res.greedy.thirds[2] >= 0.5; if (res.greedy && res.outpostsOff) { info.outpostLoss = res.greedy.outLoss >= 1 / 3 - 1e-9; info.outpostDiff = res.outpostsOff.rate - res.greedy.rate >= 0.10 - 1e-9; }
  console.log('archetype mean ' + pc(mean) + ', spread ' + (ar.length ? (100 * (Math.max.apply(null, ar.map(a => res[a].rate)) - Math.min.apply(null, ar.map(a => res[a].rate)))).toFixed(0) : '-') + ' points; ' + ((Date.now() - t0) / 1000).toFixed(0) + ' s');
  const names = { archSpread: 'archetypes within 20 points', counterDrop: 'each archetype drops more than 20 vs its counter', beatSpread: 'every archetype beats spread by 5+', integrity: 'archetype integrity lost about 1.0 or less (<= 1.05)', earlyOp: 'operative lost to a wave 1-3 leak under 1% of raids', random: 'random under 10%', noPicks: 'no-picks greedy under 10%', smart: 'smart integrity lost under 1.0', deepen: 'deepen beats spread by 10+ (neutral)', deepenCountered: 'deepen loses to spread under its counter', lastThird: 'half of greedy losses in the last third', cmdHurts: 'under each commander the builds its mix counters do 5+ points worse than its other builds (and worse than their own norm)', outpostLoss: 'a third of greedy losses from outpost spawns', outpostDiff: 'outposts on vs off: 10+ points' };
  console.log('reported (round 9 targets, not round 10): ' + Object.keys(info).map(k => names[k] + ' ' + (info[k] ? 'yes' : 'no')).join('; '));
  console.log('targets: ' + Object.keys(t).map(k => names[k] + ' ' + (t[k] ? 'MET' : 'MISSED')).join('; '));
  if (o.json) { Object.keys(res).forEach(k => { delete res[k].rows; if (res[k].counter) delete res[k].counter.rows; }); console.log('JSON ' + JSON.stringify({ N, res, t })); }
  return Object.keys(t).every(k => t[k]);
}

// ---- the price bench: ticks bought per unit of each piece ----
/** One probe per piece: the family that carries it, the delta added and (x) a probe strength other than PRICE_X where PRICE_X saturates the piece (STOP: a jam above STOP_MAX buys nothing more). */
const PROBES = {
  STOP: { fam: 'JAM', d: 2, x: 2 }, CHAIN: { fam: 'FOLLOW-UP', d: 1 }, MORALE: { fam: 'AIM', d: 2 }, OVER: { fam: 'HOT', d: 0.3 }, CRIT: { fam: 'AIM', d: 3 },
  REVERSE: { fam: 'HAYWIRE', d: 2 }, SLOW: { fam: 'CHILL', d: 1 }, LINGER: { fam: 'CHILL', d: 2 }, AREA: { fam: 'CHILL', d: 1 }, FREEZE: { fam: 'BLAST', d: 2 }, COUNT: { fam: 'BLAST', d: 1 },
  SIGN: { fam: 'SIGNAL', d: 1 }, VULN: { fam: 'MARK', d: 2 }, RATE: { fam: 'REWIRE', d: 3 }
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
module.exports = { botMove, pickBy, greedyValue, archValue, rarityValue, deepenValue, spreadValue, burnFinish, famValue, setStyle, ARCH_STYLE, STYLE, BOTS, play, stats, runBot, report, actions, applyAct, costOf, CELLS, humanSetup, placeSigns, humanMoves, priceBench, margin, PROBES };
if (require.main === module) {
  const raw = process.argv.slice(2); raw.forEach((x, i) => { if (x === '--lev') { const kv = raw[i + 1].split('='), path = kv[0].split('.'); let o = L; while (path.length > 1) o = o[path.shift()]; o[path[0]] = JSON.parse(kv[1]); } });
  const val = k => { const i = raw.indexOf(k); return i >= 0 ? raw[i + 1] : undefined; }, skipv = new Set(['--lev', '--bots', '--smart', '--cells', '--lapse', '--style', '--fams', '--heat']);
  const a = raw.filter((x, i) => !x.startsWith('--') && !skipv.has(raw[i - 1])), o = {};
  raw.forEach((x, i) => { if (x === '--style') { const p = raw[i + 1].split(':'), st = {}; p[1].split(',').forEach(kv => { const q = kv.split('='); st[q[0]] = q[1]; }); setStyle(p[0], st); } }); // bench: --style Arch:CLASS=style,... overrides an archetype's placement styles
  if (raw.includes('--first')) MARGIN_FIRST = true; if (raw.includes('--mean')) MARGIN_MEAN = true;
  if (raw.includes('--price')) { priceBench(+a[0] || 8); process.exit(0); }
  if (raw.includes('--famvalue')) { famValue(+a[0] || 6, val('--fams') ? val('--fams').split(',') : null); process.exit(0); }
  if (val('--bots')) o.bots = val('--bots').split(','); if (val('--smart')) o.smart = +val('--smart'); if (val('--cells')) o.cells = val('--cells').split(','); if (val('--lapse')) o.lapse = +val('--lapse');
  if (val('--heat')) o.heat = +val('--heat'); if (raw.includes('--heat-ctl')) o.heatCtl = true; if (raw.includes('--no-guarantee')) o.noGuarantee = true; if (raw.includes('--no-counter')) o.noCounter = true; if (raw.includes('--no-frozen')) o.noFrozen = true; if (raw.includes('--no-signs-ctl')) o.noSignsCtl = true; if (raw.includes('--no-ctl')) o.noCtl = true; if (raw.includes('--squads')) o.squads = true; if (raw.includes('--json')) o.json = true;
  const ok = report(+a[0] || 24, o); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1);
}
