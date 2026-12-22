// Bots and feel checks for Mock S, version 9. Every run splits over at most 4 processes.
// node bal.js campaigns [--bots nothing,plain,careful] [--from 1] [--deals 60]   four raids in a row: who lives through Heat 100, health by raid, clean by kind of raid, stops, rounds
// node bal.js without   the careful bot without site abilities, without works, without upgrades and without all three
// node bal.js worth     what each kind of site and each lasting work is worth in the raids of Heat 75 and 100: the same raid with one more (or one less, where you hold the most), with endless evidence; a work goes where the careful bot would put it
// node bal.js starts    every netrun played on: how often taking the site they start from is the best
// node bal.js builds    a raid at Heat 100 with 12 random builds of four upgrades a seed
// node bal.js upgrades  a raid at Heat 100 with one upgrade alone at rank I and at rank III (--ranks 1,3)
// node bal.js combos    a raid at Heat 100 by the bot that aims for a combo, with and without its upgrade: how often it happens, what it is worth
// node bal.js pair      REVOLVING DOOR and PASS IT ON, alone and together, against other pairs
// node bal.js crew      one raid with every crew of three, and with every class holding the site
// All take --from and --deals (60). --set '{"HOLD": 6, "COMBO.CRUSH.more": [1, 1, 2]}' tries other numbers. All of them see only what the page shows.
// plain: places on the way they take, springs whatever catches 2 or more. careful: tries several plans (also some that hold one of each back), springs a trap when waiting would not make it buy more,
// places what it held when that buys most, burns a card when it pays, leaves works that lengthen their ways, stays behind when that saves the campaign or a big loss. Both lay about a third of their traps each round.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'), L = S.LEVERS, BIG = 999, ROUNDS = 3, MOST = 90; // MOST: more evidence than any raid has
const share3 = s => Math.min(s.stock.traps, Math.ceil(s.stock.traps / (ROUNDS - s.round))); // the traps are for the whole raid: about a third each round
const hands = s => s.stock.blocks;
const rand = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const street = (m, a, b) => m.adj[a].find(l => l.to === b).e;

// ---- planning ----
/** The part of a way where pieces may go and that lies in this round; where that is nearly nothing (the corp's ground), the first corners of the way where they may. */
function stretchOf(s, ns) { const m = S.mapOf(s), end = s.round < m.lines.length ? m.lines[s.round] : 0, ok = ns.filter(n => !S.noTrap(s, n) && !S.trapsAt(s, n).length), l = ok.filter(n => m.rest[n] >= end - 1); return l.length > 3 ? l : ok.slice(0, 6); }
const leader = s => S.front(s);
/** Roadblocks one after the other, each where the first unit loses most; as good, where most units still share the way. */
function planBlocks(s, n, together) {
  const m = S.mapOf(s), sum = () => { const a = S.arrivals(s); let v = S.eta(s) * 1000; S.live(s).forEach(u => { v += a[u.id]; }); return v + (together ? together * 1000 * shared(s) : 0); };
  for (let k = 0; k < n && hands(s) > 0; k++) {
    const u = leader(s); if (!u) return; const r = S.route(s, u), list = []; r.forEach((x, i) => { const e = i ? street(m, r[i - 1], x) : -1; if (i && !S.canBlock(s, e) && list.length < 9) list.push(e); }); let b = -1, v = sum() + 200;
    for (const e of list) { if (S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b < 0) return; S.block(s, b);
  }
}
/** How many corners of this round everyone on the map passes. */
function shared(s) { const w = S.live(s).filter(u => u.n >= 0).map(u => S.route(s, u)); return w.length ? stretchOf(s, w[0]).filter(n => w.every(x => x.includes(n))).length : 0; }
const kindsLeft = s => [].concat(...S.KINDS.map(k => Array(s.kit[k]).fill(k)));
/** Traps on the given corners, one kind after the other. */
function setTraps(s, at, kinds) { let i = 0; for (const n of at) { if (i >= kinds.length || s.stock.traps < 1) return; if (S.trapsAt(s, n).length) continue; if (!S.trap(s, n, kinds[i])) i++; } }
const evenly = (l, n) => Array.from({ length: Math.min(n, l.length) }, (_, i) => l[Math.floor((i + 0.5) * l.length / Math.min(n, l.length))]);
function shuffle(l, r) { const o = l.slice(); for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)), t = o[i]; o[i] = o[j]; o[j] = t; } return o; }
/** A random plan on and beside the way. */
function randomTraps(s, r, n) { const m = S.mapOf(s), u = leader(s); if (!u) return; const way = stretchOf(s, S.route(s, u)), near = new Set(way); way.forEach(x => m.adj[x].forEach(l => { if (r() < 0.25) near.add(l.to); })); setTraps(s, shuffle([...near], r).slice(0, n + 2), shuffle(kindsLeft(s), r).slice(0, n)); }
const wipe = s => { while (!S.undo(s)); };
/** The plain bot's plan: roadblocks spread over the way, traps spread over what is left. hold: keep one of each back. */
function lay(s) { const m = S.mapOf(s), n = hands(s); for (let i = 0; i < n; i++) { const w2 = S.route(s, leader(s)), es = w2.slice(1).map((x, j) => street(m, w2[j], x)).filter(e => !S.canBlock(s, e)); if (!es.length) break; const e = es[Math.floor((i + 0.5) * es.length / n)]; S.block(s, e); } setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), rand(s.seed + s.round))); }

// ---- springing ----
/** Steps bought by springing x. */
const gainOf = (s, x, e) => worth(tried(s, x)) - e;
const tried = (s, x) => { const c = S.copy(s); S.spring(c, x); return c; }, worth = s => S.eta(s);
/** The FREIGHT YARD's best drop now: on the next streets of the first unit, or on a truck, bike or commander; with a roadblock taken away where that is needed. */
function yardOptions(s) {
  if (s.yard < 1 || s.phase !== 'run') return []; const u = leader(s), m = S.mapOf(s), es = new Set(); if (!u || u.n < 0) return []; const r = S.route(s, u).slice(0, 7); r.slice(1).forEach((n, i) => es.add(street(m, r[i], n))); S.onMap(s).forEach(q => { if (!S.SPECIAL.includes(q.kind) || q.back) return; const w = S.route(s, q); if (w.length > 1) es.add(street(m, w[0], w[1])); });
  return [...es].filter(e => S.inYard(s, e)).map(e => { const l = S.openers(s, e); return l.length ? { yard: e, off: l[0] } : { yard: e }; }).filter(x => !S.why(s, x));
}
/** What can be sprung now: traps, and the street features just ahead of the first unit. */
function options(s) {
  const o = [...new Set(s.traps.map(t => t.n))].map(n => ({ trap: n })), u = leader(s), m = S.mapOf(s); if (u && m.features.length) { const r = S.route(s, u).slice(0, 4), es = r.slice(1).map((n, i) => street(m, r[i], n)); m.features.forEach(f => { if (es.includes(f.edges[0]) && !S.spent(s, f)) o.push({ feature: f.i }); }); } return o.filter(x => !S.why(s, x)).concat(yardOptions(s));
}
/**
 * Places what was held back: the roadblock where it buys most, once that is 3 steps or the last good street is about to be passed; the trap just ahead of the biggest group.
 * One of each a round; more with LAST MINUTE.
 */
function late(s, tally) { const n = s.power.includes('MINUTE') ? 4 : 1; for (let i = 0; i < n; i++) { const was = s.placed.blocks.length + s.placed.traps.length; late1(s, tally); if (s.phase !== 'run' || s.placed.blocks.length + s.placed.traps.length === was) return; } }
function late1(s, tally) {
  if (s.phase !== 'run') return; const m = S.mapOf(s), u = leader(s); if (!u || u.n < 0) return; const last = s.round === ROUNDS - 1;
  if (S.handBlock(s) && !u.back && !u.hold) { const r = S.route(s, u).slice(0, 9), e0 = S.eta(s); let b = null; for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (S.canBlock(s, e)) continue; let v; if (s.market > 0) { const c = S.copy(s); c.ghost = true; S.block(c, e); v = S.eta(c) - e0; } else { const was = s.blocks; s.blocks = was.concat(e).sort((x, y) => x - y); v = S.eta(s) - e0; s.blocks = was; } if (!b || v > b.v) b = { e, v, i }; } if (b && (b.v >= (s.stock.blocks > 1 ? 2 : 3) || s.market > 0 && b.v > 0 && s.due[s.round] - s.t <= 4 || b.v > 0 && last && b.i <= 3)) { S.block(s, b.e); if (tally) tally('LATE BLOCK', b.v); } }
  if (s.phase === 'run' && S.handTrap(s) && (last || !s.live.trap)) { const r = S.route(s, u), on = S.onMap(s).filter(q => !q.back), i = r.findIndex((n, j) => j > 1 && !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (i > 0 && i <= 4) { const n = r[i], near = on.filter(q => { const w = S.route(s, q).indexOf(n); return w >= 0 && w <= i + 2; }).length; if (near >= Math.min(3, on.length) || last && m.rest[u.n] <= 4) { const k = ['FOAM', 'ORDERS', 'JAM', 'FIRE', 'DARK'].find(q => s.kit[q] > 0); if (k && !S.trap(s, n, k) && tally) tally('LATE TRAP', 0); } } }
}
/** What a piece is to the table of combos: a kind of trap, BOX for a container, or BRIDGE. */
const pieceOf = (s, x) => x.trap !== undefined ? S.trapsAt(s, x.trap)[0].kind : x.feature !== undefined && S.mapOf(s).features[x.feature].type === 'BRIDGE' ? 'BRIDGE' : 'BOX';
/** Two pieces one after the other in the same step, for the combos you have: {x: what brings the state about, y: what sets the combo off, now}. */
function pairs(s, e) {
  const mine = S.COMBOS.filter(k => s.power.includes(k)); if (!mine.length) return []; const o = [], all = S.ready(s), can = options(s);
  for (const k of mine) for (const x of can) { const C = S.COMBO[k]; if (!S.STATE[C.state].traps.includes(pieceOf(s, x))) continue; const c = tried(s, x), ys = all.filter(q => pieceOf(s, q) === C.on && !(q.trap === x.trap && q.trap !== undefined)).concat(C.on === 'BOX' ? yardOptions(c) : []); for (const y of ys) { if (S.why(c, y)) continue; const d = S.copy(c); d.combo = []; S.spring(d, y); if (d.combo.some(q => q.kind === k)) o.push({ x, y, now: worth(d) - e + fan(s, { combo: k }), combo: k }); } } return o;
}
/** Whether a bot that aims for a combo keeps piece x for it: the piece that sets it off waits until that does something, unless they are nearly in, or the other one is not there any more. */
function saves(s, x) {
  const k = s.aims; if (!k || s.soft || s.round === ROUNDS - 1 && S.eta(s) <= 3) return false; const C = S.COMBO[k], Z = S.STATE[C.state]; if (pieceOf(s, x) !== C.on) return false;
  if (!(s.traps.some(t => Z.traps.includes(t.kind)) || Z.traps.some(q => s.kit[q] > 0) || Z.unit && S.onMap(s).some(u => Z.unit(s, u)) || Z.lies && Z.lies(s).length)) return false; const c = S.copy(s); c.combo = []; S.spring(c, x); return !c.combo.some(q => q.kind === k);
}
const fan = (s, x) => s.aims === x.combo ? s.soft ? 1 : 3 : 0;
/** Springs a trap only when waiting up to four more steps would not make that same trap buy more; two for a combo when that buys more than one by itself and more than waiting. */
function hold(s, tally) {
  for (let g = 0; g < 6 && s.phase === 'run'; g++) {
    const e = worth(s), list = options(s).filter(x => !saves(s, x)).map(x => ({ x, now: gainOf(s, x, e), later: 0 })).filter(q => q.now > 0), two = pairs(s, e).filter(q => q.now > 1).sort((p, q) => q.now - p.now)[0]; if (!list.length && !two) return; let two2 = 0;
    const c = S.copy(s); c.ev = BIG; c.ghost = true; for (let k = 0; k < 4; k++) { S.step(c); if (c.phase !== 'run') break; const e1 = worth(c); if (two && k % 2 === 0) two2 = Math.max(two2, ...pairs(c, e1).map(q => q.now)); const yard = list.some(q => q.x.yard !== undefined) ? Math.max(0, ...yardOptions(c).map(x => gainOf(c, x, e1))) : 0; list.forEach(q => { if (q.x.yard !== undefined) q.later = Math.max(q.later, yard); else if (!S.why(c, q.x)) q.later = Math.max(q.later, gainOf(c, q.x, e1)); }); }
    if (two && two.now >= two2) { const one = q => { if (tally) tally(q, 0); S.spring(s, q); }; one(two.x); if (!S.why(s, two.y)) one(two.y); S.settle(s); continue; }
    const b = list.filter(q => q.now >= q.later && !(two && (key(q.x) === key(two.x) || key(q.x) === key(two.y)))).sort((p, q) => q.now - p.now)[0]; if (!b) return; if (tally) tally(b.x, b.now); S.spring(s, b.x); S.settle(s);
  }
}
const key = x => JSON.stringify(x);
/** Springs at once whatever buys time, most first. */
function greedy(s) { for (let g = 0; g < 6 && s.phase === 'run'; g++) { const e = worth(s), b = options(s).map(x => ({ x, v: worth(tried(s, x)) - e })).sort((p, q) => q.v - p.v)[0]; if (!b || b.v <= 0) return; S.spring(s, b.x); } }
/** Springs whatever catches n or more, and shuts what the first unit is about to walk into. */
const catches = n => (s, tally, o) => { for (const x of S.contact(s)) { if (s.phase !== 'run' || S.why(s, x)) continue; const now = x.trap === undefined ? BIG : S.catchAt(s, x.trap).length, shuts = x.trap !== undefined && S.trapsAt(s, x.trap).some(t => S.gateLike(s, t.kind)); if (now < n && !(shuts && now)) continue; if (x.yard !== undefined && x.off === undefined && S.why(s, x)) continue; if (tally) tally(x, worth(tried(s, x)) - worth(s)); const e = S.eta(s), q = S.fire(s, x); if (o && s.phase === 'run' && S.eta(s) !== e + q.bought) o.wrong++; } };
/** Plays on with a policy to the next round line (or the end) and says how long the raid would last then: steps from now. */
function rollout(s, policy, span) { const c = S.copy(s); c.combo = []; c.ev = BIG; c.ghost = true; if (c.phase === 'plan') S.start(c); const t0 = c.steps, r0 = c.round; let past = 0; for (let g = 0; g < 90 && c.phase === 'run'; g++) { if (c.round > r0 && ++past > (span || 3)) break; late(c); if (S.drives(c) || c.gates.length) crew(c, { fires: {} }); policy(c); S.step(c); } return c.steps - t0 + (c.phase === 'run' ? S.eta(c) : 0) + (s.aims ? (s.soft ? 2 : 6) * Math.min(1, c.combo.filter(q => q.kind === s.aims).length) : 0); }

// ---- whole plans ----
const PLANS = {
  // roadblocks that keep one way for all, traps close together on it, sprung on the bunch
  recipe: (s, r) => { planBlocks(s, hands(s), 0.5); const u = leader(s), w = stretchOf(s, S.route(s, u)), i = Math.max(0, Math.floor(w.length * 0.55)); setTraps(s, w.slice(i).concat(w.slice(0, i).reverse()), shuffle(kindsLeft(s), r).slice(0, share3(s))); },
  spread: (s, r) => { planBlocks(s, hands(s), 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, share3(s)), shuffle(kindsLeft(s), r)); },
  // traps beside and beyond the way, for the units that get sent round
  flank: (s, r) => { planBlocks(s, 1, 0); randomTraps(s, r, share3(s)); planBlocks(s, hands(s), 0); },
  // one roadblock and one trap are held back and go up while they walk
  reserve: (s, r) => { planBlocks(s, hands(s) - 1, 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, Math.max(0, share3(s) - 1)), shuffle(kindsLeft(s), r)); },
  // the same, with the traps where the way is shared
  bait: (s, r) => { planBlocks(s, hands(s) - 1, 0.5); randomTraps(s, r, Math.max(0, share3(s) - 1)); },
  // the STEEL GATE opened for the first ones, to be shut behind them
  gate: (s, r) => { const g = s.gates.find(q => !q.open); if (g) S.gate(s, g.es[0]); planBlocks(s, hands(s), 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, share3(s)), shuffle(kindsLeft(s), r)); },
  // the pieces of a combo you have next to each other, where they come through; the rest spread
  combo: (s, r) => {
    planBlocks(s, hands(s), 0.5); const m = S.mapOf(s), way = S.route(s, leader(s)), w = stretchOf(s, way), has = k => s.kit[k] > 0, up = k => s.power.includes(k) || s.aims === k, free = n => n >= 0 && !S.noTrap(s, n) && !S.trapsAt(s, n).length, n0 = s.stock.traps - share3(s); if (!w.length) return;
    const at = Math.floor(r() * w.length), n = w[at], i = way.indexOf(n), next = way[i + 1], beside = m.adj[n].map(l => l.to).filter(x => !way.includes(x) && free(x))[0], put = (x, k) => x !== undefined && free(x) && has(k) && !S.trap(s, x, k);
    for (const k of shuffle(S.COMBOS.filter(up), r)) {
      const C = S.COMBO[k], Z = S.STATE[C.state], bring = Z.traps.find(has), slow = Z.ground ? w.find(x => Z.ground(s, x)) : undefined, other = Z.spot === 'next' && free(next) ? next : beside !== undefined ? beside : w[at + 1];
      const pool = Z.lies && has(C.on) ? w.find(x => Z.pools(s, [x]).length) : undefined; if (pool !== undefined) put(pool, C.on);
      else if (C.on === 'BOX') { const o = m.features.filter(f => f.type === 'OVERPASS' && !S.spent(s, f)).map(f => way.findIndex((x, j) => j + 1 < way.length && street(m, x, way[j + 1]) === f.edges[0])).filter(j => j >= 0 && free(way[j])); if (bring) put(o.length ? way[o[0]] : n, bring); }
      else if (slow !== undefined && has(C.on)) put(slow, C.on); else if (bring && has(C.on) && other !== undefined) { put(Z.pools ? other : n, C.on); put(Z.pools ? n : other, bring); }
      if (r() < 0.5) break;
    }
    if (s.stock.traps > n0) setTraps(s, evenly(w, s.stock.traps - n0), shuffle(kindsLeft(s), r).slice(0, s.stock.traps - n0));
  },
  // no detours now: every roadblock is kept, the traps do the work early
  early: (s, r) => { const w = stretchOf(s, S.route(s, leader(s))), n = share3(s); setTraps(s, w.slice(1, 1 + 2 * n).filter((_, i) => i % 2 === 0), shuffle(kindsLeft(s), r).slice(0, n)); }
};
const saved = s => ({ blocks: s.placed.blocks.slice(), traps: s.placed.traps.slice(), gates: s.gates.filter(q => q.open && !s.wasOpen.includes(q.es[0])).map(q => q.es[0]) }), again = (s, p) => { p.gates.forEach(e => S.gate(s, e)); p.blocks.forEach(e => S.block(s, e)); p.traps.forEach(t => S.trap(s, t.n, t.kind)); };
/** The best of some plans by playing this round out. Leaves it on the streets and returns {v, style}. */
function bestPlan(s, r, tries) {
  let best = null; const deal = Math.floor(r() * 1e9); /* every plan has its own dice, so that an upgrade adds plans and changes none */ s.wasOpen = s.gates.filter(q => q.open).map(q => q.es[0]); for (const style of Object.keys(PLANS)) { if (style === 'gate' && !s.gates.some(q => !q.open && !S.noGate(s, q.es[0])) || style === 'combo' && !s.aims && !S.COMBOS.some(k => s.power.includes(k))) continue; for (let i = 0; i < (style === 'combo' && s.aims ? 2 * tries : tries); i++) { PLANS[style](s, rand(deal + 7919 * i + 104729 * Object.keys(PLANS).indexOf(style))); const v = rollout(s, hold); if (!best || v > best.v) best = { v, style, plan: saved(s) }; wipe(s); } } again(s, best.plan);
  // DOUBLE UP goes on the trap where it helps most
  for (const done = []; s.twin > 0 && done.length < s.placed.traps.length;) { let b = null; for (const q of s.placed.traps.slice()) { if (done.includes(q.n)) continue; S.twin(s, q.n); const v = rollout(s, hold); if (!b || v > b.v) b = { n: q.n, v }; S.undo(s); } S.twin(s, b.n); done.push(b.n); }
  // TRIPWIRES on the trap that does most by itself, early in the raid if it does enough
  if (s.wires && s.traps.length) { const v0 = rollout(s, hold, 8); let b = null; for (const q of s.traps.slice()) { if (q.cool || S.wire(s, q.n)) continue; const v = rollout(s, hold, 8); if (!b || v > b.v) b = { n: q.n, v }; S.undo(s); } if (b && b.v - v0 >= [3, 2, 0][s.round]) S.wire(s, b.n); } return { v: best.v, style: best.style };
}
// ---- a raid ----
/** The plain bot does what RUN tells it: a piece at its last chance is used, and near the site a roadblock still in hand goes up on the next street that takes it. */
function heeds(s, tally) {
  for (const w of S.watch(s)) { if (s.phase !== 'run') return; if (!w.us || !w.less || S.why(s, w.x)) continue; const e = worth(s), b = worth(tried(s, w.x)) - e; tally(w.x, b); S.fire(s, w.x); }
  if (s.phase !== 'run' || !S.handBlock(s) || !S.nearSite(s).length) return; const m = S.mapOf(s), r = S.route(s, leader(s)); for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (!S.canBlock(s, e)) { S.block(s, e); return; } }
}
/** What a quick look says will be left: the raid played by the plain bot. */
function guess(s, who) { const c = S.copy(s); S.guard(c, who); play('plain', c, 1); return c.ev; }
/** The street or corner a thing to spring belongs to, as RUN names it. */
const idOf = x => x.trap !== undefined ? 't' + x.trap : 'f' + x.feature;
/**
 * Plays one raid for a bot and returns its numbers. bot 'nothing' places nothing and springs nothing. opts: stay: 'never', 'always' or (default) only when the HQ is nearly gone.
 * passed: a piece that would do something to somebody and that RUN never named while it could; blind: stops for something that cannot be clicked. used: {corner: times a trap was sprung there}.
 */
function play(bot, s, seed, opts) {
  if (bot === 'careful' && !s.aims) { s.aims = aimOf(s.power); s.soft = !!s.aims; } const r = rand(seed * 977 + 5), a = opts || {}; if (a.endless) { s.ev = BIG * 10; s.start = s.ev; } const o = { real: true, stops: 0, idle: 0, passed: 0, blind: 0, wrong: 0, fires: {}, bought: {}, caught: {}, used: {}, pieces: 0, twice: 0, outside: 0, played: [0, 0, 0] }, careful = bot === 'careful', kindOf = x => typeof x === 'string' ? x : x.yard !== undefined ? 'YARD' : x.trap !== undefined ? S.trapsAt(s, x.trap).map(t => t.kind).join('+') : S.mapOf(s).features[x.feature].type;
  const tally = (x, b) => { const k = kindOf(x); o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; if (x.trap !== undefined) { o.used[x.trap] = (o.used[x.trap] || 0) + 1; o.caught[k] = (o.caught[k] || 0) + S.catchAt(s, x.trap).length; } if (typeof x !== 'string') { o.pieces++; o.played[s.round]++; } };
  /** RUN's lines: each has something to click, and nothing that would work is missing. */
  const look = l => { l.forEach(w => { if (w.x && w.us && S.why(s, w.x) && !/^Choose/.test(S.why(s, w.x))) o.blind++; }); if (a.quick) return; S.ready(s).forEach(x => { if (S.why(s, x) || !S.affected(s, x).length) return; const t = s.seen[x.trap !== undefined ? 't' + x.trap : 'f' + x.feature]; if (!t || S.affected(s, x).length > t.n) o.passed++; }); };
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'crew') { let who = s.crew[seed % s.crew.length].sign; /* the plain bot never uses these two skills; what they are worth is known by now */ if (careful && s.crew.length > 1) who = s.crew.map(q => ({ k: q.sign, v: guess(s, q.sign) - ({ FIXER: 2, GUNNER: 0.5 }[q.kind] || 0) })).sort((x, y) => x.v - y.v)[0].k; S.guard(s, who); continue; }
    if (s.phase === 'stay') { const c = S.choice(s), pays = c.leave.cost - c.stay.cost; o.asked = true; o.before = s.ev; S.stay(s, a.stay === 'never' || bot === 'nothing' ? false : pays > 0 && s.hq > c.stay.cost && (s.hq <= c.leave.cost || pays >= 15 && s.crew.length > 2)); continue; }
    if (s.phase === 'plan') { if (careful) bestPlan(s, r, 3); else if (bot === 'plain') { lay(s); s.placed.traps.slice(0, s.twin).forEach(q => S.twin(s, q.n)); if (s.wires && s.placed.traps.length) S.wire(s, s.placed.traps[0].n); } S.start(s); if (s.phase !== 'run') continue; const n = S.news(s); S.tell(s, n); if (n.length) o.stops++; look(n); o.halted = n.length > 0; continue; }
    if (careful) {
      late(s, tally); hold(s, tally); if (s.phase !== 'run') continue; crew(s, o); if (s.phase !== 'run') continue;
      if (!s.sacrificed && s.cards.length && s.round === ROUNDS - 1 && S.eta(s) <= 2 && s.ev > S.eta(s)) { const e = S.eta(s), q = s.cards.map(k => { const c = S.copy(s); if (S.sacrifice(c, k).err) return { k, v: -1 }; return { k, v: k === 'OVERCLOCK' ? Math.min(L.CARD_FAST, S.eta(c)) : k === 'REWIRE' ? (useRewire(c), rollout(c, hold) - rollout(s, hold)) : S.eta(c) - e }; }).sort((x, y) => y.v - x.v)[0]; if (q.v > 0) { S.sacrifice(s, q.k); if (q.k === 'REWIRE') useRewire(s); o.card = q.k; } }
    } else if (bot === 'plain' && o.halted) { catches(2)(s, tally, o); heeds(s, tally); }
    if (s.phase !== 'run') continue; { const n = S.news(s); if (n.length) { S.tell(s, n); o.stops++; look(n); } } /* what you did changed what there is to see: RUN says so before the first step */
    if (s.aims && s.combo && s.combo.some(q => q.kind === s.aims)) s.aims = null; /* once a raid is what it aims for */
    const ev = S.step(s), lines = S.halt(s, ev); if (s.phase === 'run') look(lines); ev.forEach(e => { if (e.type === 'sprung') { o.wired = (o.wired || 0) + 1; o.used[e.n] = (o.used[e.n] || 0) + 1; o.pieces++; } }); o.halted = lines.length > 0; if (ev.some(e => e.type === 'line')) { o.stops++; o.lines = (o.lines || 0) + 1; } if (o.halted) { o.stops++; if (!a.quick) { const e = worth(s), c = lines.some(w => !w.us) || S.ready(s).some(x => !S.why(s, x) && worth(tried(s, x)) > e) || !!S.inHand(s); if (!c) o.idle++; } }
  }
  const burnt = Math.min(MOST, BIG * 10 - s.ev), /* endless: with nobody left it would burn for ever */ left = o.before === undefined ? s.ev : o.before, all = v => S.costOf(s.raid, S.bandOf(s, v)) >= L.HQ; o.burnt = burnt; o.twice = Object.values(o.used).filter(n => n > 1).length; o.corners = Object.keys(o.used).length + o.pieces - Object.values(o.used).reduce((x, y) => x + y, 0); o.fatal = all(left) && all(Math.max(0, left - S.stayBurns(s)));
  o.combos = {}; (s.combo || []).forEach(q => { o.combos[q.kind] = (o.combos[q.kind] || 0) + 1; });
  return Object.assign(o, { rounds: s.marks.slice(), steps: s.steps, outside: s.outside, who: s.who, skill: s.skill, hard: s.hard, start: s.start, inside: s.streets.way - s.streets.out, gates: s.streets.gates.length, way: s.streets.way, units: s.units.length, sites: s.sites }, s.result);
}
/** REWIRE: the ready traps nobody is about to walk into go to where the first unit is heading. */
function useRewire(s) { for (let k = 0; k < L.REWIRE && s.phase === 'run'; k++) { const u = leader(s); if (!u) return; const r = S.route(s, u), t = s.traps.filter(q => !q.cool && !r.includes(q.n))[0], to = r.slice(2).find(n => !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (!t || to === undefined || S.rewire(s, t.n, to)) return; } }
/** The FIXER's trap, moved roadblocks and STEEL GATES, used when they buy something. */
function crew(s, o) {
  if (S.canAgain(s)) { const e = S.eta(s), l = S.sprungAt(s).map(n => { const c = S.copy(s); c.ghost = true; if (S.rearm(c, n)) return { n, v: -1 }; if (S.trapsAt(c, n).some(t => t.wired)) return { n, v: S.eta(c) - e }; return { n, v: S.why(c, { trap: n }) ? -1 : S.eta(tried(c, { trap: n })) - e }; }).sort((x, y) => y.v - x.v)[0]; if (l && l.v >= (s.round === ROUNDS - 1 ? 2 : 4) && !S.rearm(s, l.n)) o.fires.REPAIR = (o.fires.REPAIR || 0) + 1; }
  for (const g of s.gates) { if (s.phase !== 'run' || S.noGate(s, g.es[0])) continue; const e = S.eta(s), c = S.copy(s); c.ghost = true; if (g.open) { if (S.gate(c, g.es[0]) || gainAll(s, c) < 2) continue; S.gate(s, g.es[0]); o.fires.GATE = (o.fires.GATE || 0) + 1; break; }
    // open it, and shut their way with a roadblock held back or moved, so that they turn round and come through it
    if (!S.handBlock(s) && s.moved >= S.drives(s)) continue; const u = leader(s); if (!u || u.n < 0) continue; const r = S.route(s, u).slice(0, 9), m = S.mapOf(s); S.gate(c, g.es[0]); let b = null; for (let i = 1; i < r.length; i++) { const to = street(m, r[i - 1], r[i]); [-1].concat(s.moved < S.drives(s) ? s.blocks.filter(x => !m.steel.has(x)) : []).forEach(x => { const d = S.copy(c); d.ghost = true; if (x < 0 ? S.handBlock(s) ? S.block(d, to) : true : S.drive(d, x, to)) return; const v = S.eta(d) - e; if (!b || v > b.v) b = { v, x, to }; }); }
    if (b && b.v >= 4) { S.gate(s, g.es[0]); if (s.phase === 'run') { if (b.x < 0) S.block(s, b.to); else S.drive(s, b.x, b.to); } o.fires.GATE = (o.fires.GATE || 0) + 1; break; } }
  // a roadblock swung like a door: the street behind them opens, the one ahead shuts; at once when that is 6 steps or more, else when waiting would not make it more
  for (let k = 0; k < 3 && s.phase === 'run' && s.moved < S.drives(s) && s.blocks.length; k++) {
    const b = bestDrive(s); if (!b || b.v < 2) break; if (b.v < 6 && o.real) { const c = S.copy(s); c.ghost = true; let more = 0; for (let i = 0; i < 3; i++) { S.step(c); if (c.phase !== 'run' || c.round !== s.round) break; const q = bestDrive(c); if (q) more = Math.max(more, q.v); } if (more > b.v) break; }
    if (S.drive(s, b.e, b.to)) break; o.fires.MOVE = (o.fires.MOVE || 0) + 1; if (o.bought) o.bought.MOVE = (o.bought.MOVE || 0) + b.v;
  }
}
/** What c buys against s: for the first unit, and a third of the mean over all of them. */
function gainAll(s, c) { const a = S.arrivals(s), b = S.arrivals(c), l = S.live(s); return S.eta(c) - S.eta(s) + l.reduce((v, u) => v + ((b[u.id] || 0) - (a[u.id] || 0)), 0) / Math.max(1, l.length) / 3; }
/** The move of a roadblock that buys most now: {e, to, v}, or null. */
function bestDrive(s) { const m = S.mapOf(s), u = leader(s); if (!u) return null; const r = S.route(s, u), e0 = S.eta(s); let b = null; for (let i = 1; i < Math.min(r.length, 14); i++) { const to = street(m, r[i - 1], r[i]); for (const e of s.blocks) { const c = S.copy(s); c.ghost = true; if (S.drive(c, e, to)) continue; const v = S.eta(c) - e0; if (!b || v > b.v) b = { e, to, v }; } } return b; }

// ---- four raids in a row ----
/** The combo the careful bot plays for: of those it holds the one worth most to it. */
const aimOf = power => S.COMBOS.filter(k => power.includes(k)).sort((a, b) => VALUE[b][0] - VALUE[a][0] || S.COMBOS.indexOf(a) - S.COMBOS.indexOf(b))[0];
/** What an upgrade is worth to the bot, in evidence: at rank I, and what each rank adds (node bal.js upgrades). */
const VALUE = {}; Object.entries({ CRUSH: [3, 0.8], WIRES: [2.6, 0.7], BONFIRE: [2.6, 0.6], NIGHT: [2.5, 0.5], STAMPEDE: [2.2, 0.6], LOOSE: [2.2, 0.5], DOUBLE: [2, 0.4], STICKY: [1.8, 0.7], DOOR: [1.5, 0.5], PASS: [1.4, 0.6], WILDFIRE: [1.2, 0.7], MINUTE: [1.2, 0.6], PINNED: [1, 0.4] }).forEach(([k, [v, more]]) => { VALUE[k] = [v, more, more]; }); S.POWERS.forEach(k => { VALUE[k] = VALUE[k] || [1.5, 0.5, 0.5]; }); /* a new upgrade: something in the middle until it is measured */
const wish = (c, k) => VALUE[k][Math.min(2, S.rankIn(c.power, k))], held = (c, k) => VALUE[k].slice(0, S.rankIn(c.power, k)).reduce((a, b) => a + b, 0);
/** With four in hand a new one replaces the one worth least, or is left. */
const swapFor = (c, k) => { if (!S.mustDrop(c, k)) return undefined; const worst = S.distinct(c.power).sort((a, b) => held(c, a) - held(c, b))[0]; return wish(c, k) > held(c, worst) ? worst : 'none'; };
/** What taking it adds to what you have. */
const adds = (c, k) => { const d = swapFor(c, k); return d === 'none' ? 0 : wish(c, k) - (d ? held(c, d) : 0); };
/** What each kind of site is worth in a raid (node bal.js worth), in evidence. */
const KIND = { FREIGHT: 4, HARBOR: 4, MARKET: 4, POWER: 4, GARAGE: 4, RADIO: 3 };
const kindWorth = (c, q) => c.held.filter(d => S.siteKind(c, d) === q.kind).length >= L.SITE_MOST ? 0 : KIND[q.kind];
/** What a player sees in a netrun: how long their way is and how much of it lies before the border, the blocks, the kind of site, the upgrade or the recruit, and the kind of raid it draws. */
const worthRun = (c, i, want) => { const q = c.runs[i], p = S.preview(c, i); if (want) return q.hard === (want === 'hard') ? 99 : 0; return p.streets.length - L.PER_CORP * q.base.out + 0.12 * q.size + 0.7 * kindWorth(c, q) + (q.recruit ? 3 : q.power ? 0.6 * adds(c, q.power) : 0) + (q.hard && c.raid < L.RAIDS - 1 ? -1.5 : 0); };
/** Steps on foot from corner n to corner to over the streets of base b with these works. */
const G = S.G, stepsWith = (b, lasting) => { const W = G.worksOf(lasting), shut = new Set(b.works.concat([...W.dead])), adj = G.CITY.adj.map(l => l.some(q => shut.has(q.e)) ? l.filter(q => !shut.has(q.e)) : l); return { d: G.stepsTo(adj, W, b.site, false), adj, W }; };
/**
 * The best work the careful bot can think of: what it adds to the ways of the raids that may follow, and half of what it adds to the ways to the other sites it holds, when it outlives the next raid.
 */
function bestWork(c) {
  const w = G.worldOf(c.seed), g = S.groundNow(c), bases = c.runs.length ? c.runs.map(q => q.base) : [c.base], far0 = c.held.filter(d => d !== c.next).map(d => { const l = G.startsOf(w, c.held, c.open, d, c.lasting).filter(q => q.d >= L.WAY[0] && q.d <= L.WAY[1]).slice(0, 2); return l.length ? { site: w.districts[d].site, works: [], from: l.map(q => q.n) } : null; }).filter(q => q), all = bases.map(b => ({ site: b.site, works: b.works, from: [b.from].concat(b.joins), next: true })).concat(far0), was = all.map(b => stepsWith(b, c.lasting)), stays = q => S.goesWith(Object.assign({}, c, { lasting: [q] })).length === 0;
  const on = new Map(); all.forEach((b, i) => b.from.forEach((n, j) => { const x = was[i]; let at = n; for (let k = 0; k < 60 && at !== b.site; k++) { const l = x.adj[at].find(q => !x.W.steel.has(q.e) && x.W.one.get(q.e) !== at && x.d[q.to] + 1 + (x.W.slow.has(q.e) ? L.RUBBLE : 0) === x.d[at]); if (!l) break; if (g.streets[l.e] === S.YOURS) { const o = on.get(l.e) || { v: 0, from: at }; o.v += (b.next ? 1 : 0.5) / (j + 1); on.set(l.e, o); } at = l.to; } }));
  const list = [...on.keys()].sort((x, y) => on.get(y).v - on.get(x).v || x - y).slice(0, 14), score = q => { const after = c.lasting.concat(S.whole(c, q, g)), lives = stays(q); let v = 0; all.forEach((b, i) => { const d = stepsWith(b, after).d, part = b.from.reduce((a, n, j) => a + Math.min(8, d[n] - was[i].d[n]) * (j ? 0.25 : 0.5), 0); v += b.next ? part / bases.length : lives ? 0.5 * part / Math.max(1, far0.length) : 0; }); return v; };
  let best = null; const add = (q, v) => { if ((!best || v > best.v) && !S.noWork(c, q, g)) best = { q, v }; };
  c.build.forEach(kind => {
    if (kind === 'GRID') { const q = S.whole(c, { kind }), on2 = new Set(q.all); let v = 1.2; all.forEach(b => { const w = stepsWith(b, c.lasting); b.from.forEach((n, j) => { const back = stepsWith({ site: n, works: b.works }, c.lasting).d, k = Math.min(...q.all.map(x => w.d[x] + back[x])) - w.d[n]; if (k <= 4) v += (4 - 0.5 * k) * (j ? 0.25 : 0.5) / all.length; }); }); add(q, on2.size ? v : 0); return; }
    const ends = new Map(); if (kind === 'RUBBLE') { list.forEach(e => [G.CITY.edges[e].a, G.CITY.edges[e].b].forEach(n => ends.set(n, 1))); [...ends.keys()].sort((x, y) => x - y).forEach(n => { const q = { kind, n }; if (S.noWork(c, q, g)) return; add(q, score(q)); }); } else if (S.WORK[kind].on === 'street') list.forEach(e => { const q = kind === 'ONEWAY' ? { kind, e, from: on.get(e).from } : { kind, e }; if (S.noWork(c, q, g)) return; add(q, score(q)); });
    else if (kind === 'ROOM') c.held.forEach(d => add({ kind, d }, d === c.next ? 1.2 : 2.6));
  }); return best && best.q;
}
/** Any work on the way they would take, for the plain bot. */
function anyWork(c, r) { const p = S.preview(c, 0); for (const kind of shuffle(c.build, r)) for (let k = 0; k < 8; k++) { const i = Math.floor(r() * p.streets.length), q = kind === 'ROOM' ? { kind, d: c.held[Math.floor(r() * c.held.length)] } : kind === 'RUBBLE' ? { kind, n: p.way[i] } : kind === 'GRID' ? S.whole(c, { kind }) : { kind, e: p.streets[i], from: p.way[i] }; if (kind !== 'ONEWAY') delete q.from; if (!S.noWork(c, q)) return q; } return null; }
/**
 * A campaign by one bot. The health is followed beside the campaign (hq, dead: the raid that took the last of it), and all four raids are played: the table is about what they cost.
 * opts: want: 'hard' or 'normal' takes that kind of raid when it can; no: what to do without: ['sites', 'works', 'power']; each(c, q): called after every raid; pick(c): called before every netrun.
 */
function campaign(bot, seed, opts) {
  const a = Object.assign({ no: [] }, opts), c = S.newCampaign(seed), r = rand(seed * 131 + 7), out = [], first = S.blocksHeld(c), careful = bot === 'careful', offers = []; let hq = L.HQ, dead = -1; const lost = q => { hq -= q.cost; if (hq <= 0 && dead < 0) dead = c.raid; if (hq > 0) hq = Math.min(L.HQ, hq + q.back); };
  while (c.phase !== 'end') {
    if (c.phase === 'gain') { offers.push([c.raid, c.offer.length]); const k = careful ? c.offer.slice().sort((x, y) => adds(c, y) - adds(c, x))[0] : c.offer[Math.floor(r() * c.offer.length)], d = swapFor(c, k); S.pick(c, d === 'none' ? null : k, d); continue; }
    if (c.phase === 'work') { const no = bot === 'nothing' || a.no.includes('works'), q = no ? null : careful ? bestWork(c) : anyWork(c, r); const e = S.leave(c, q); if (e) throw new Error(seed + ': ' + e); continue; }
    if (c.phase === 'map') { if (a.pick) a.pick(c); const i = careful || a.want ? c.runs.map((q, k) => ({ k, v: worthRun(c, k, a.want) })).sort((x, y) => y.v - x.v || x.k - y.k)[0].k : Math.floor(r() * c.runs.length); out[out.length - 1].won = c.runs[i].kind; S.run(c, i, c.runs[i].power ? swapFor(c, c.runs[i].power) : undefined); continue; }
    if (a.no.includes('sites') || a.no.includes('power')) c.s = S.raidOf(c, Object.assign({}, a.no.includes('sites') ? { sites: {} } : {}, a.no.includes('power') ? { power: [] } : {}));
    c.s.hq = Math.max(1, hq); const q = play(bot, c.s, seed * 10 + c.raid, { quick: a.quick }); q.raid = c.raid; q.power = c.s.power.slice(); q.bot = bot; q.seed = seed; q.crew = c.s.crew.map(x => x.kind); q.works = c.lasting.map(x => x.kind); q.before = Math.max(0, hq); out.push(q); if (a.each) a.each(c, q); lost(q); c.hq = 99; const over = c.raid; S.closeRaid(c); q.after = Math.max(0, hq); q.held = S.blocksHeld(c); q.standing = c.standing.blocks.length + c.standing.traps.length; if (over !== c.raid && c.phase !== 'end') c.hq = 99;
  } return { bot, seed, raids: out, hq, dead, first, ground: S.blocksHeld(c), sites: c.held.length, crew: c.crew.length, power: out.reduce((n, q) => n + (q.raid < L.RAIDS - 1 ? q.up - q.drop : 0), 0) + out.length - 1, ups: S.distinct(c.power).length, ranks: c.power.length, offers, lasting: c.lasting.map(q => q.kind) };
}

// ---- jobs ----
const solo = (seed, raid, o) => S.newRaid(S.raidSeed(seed, raid), Object.assign({ raid, world: seed }, o)), Q = { quick: true };
let a_only = '';
const JOBS = {
  campaigns: (seed, a) => a.bots.split(',').map(b => campaign(b, seed)),
  without: seed => [[], ['sites'], ['works'], ['power'], ['sites', 'works', 'power']].map(no => { const q = campaign('careful', seed, { no, quick: true }); return { seed, no: no.join('+') || 'nothing', dead: q.dead >= 0, hq: Math.max(0, q.hq), at4: q.raids[3] && q.raids[3].before }; }),
  choice: seed => ['hard', 'normal'].map(w => Object.assign(campaign('careful', seed, { want: w, quick: true }), { want: w })),
  combos: seed => S.COMBOS.filter(k => !a_only || a_only.includes(k)).map(k => { const f = power => play('careful', Object.assign(solo(seed, 3, { hard: true, who: 'MOTH', power }), power.length ? { aims: k } : {}), seed, { quick: true, endless: true }), y = f([k]), n = f([]); return { seed, k, with: y.burnt, without: n.burnt, times: y.combos[k] || 0 }; }),
  pair: seed => [['DOOR'], ['PASS'], ['DOOR', 'PASS'], ['BONFIRE', 'PASS'], ['DOOR', 'NIGHT'], ['BONFIRE', 'DOUBLE'], []].map(power => ({ seed, k: power.join('+') || 'none', v: play('careful', solo(seed, 3, { hard: true, who: 'MOTH', power }), seed, { quick: true, endless: true }).burnt })),
  worth: seed => { const rows = []; campaign('careful', seed, { quick: true, each: c => { if (c.raid < 2) return; const o = { quick: true, endless: true }, f = but => play('careful', S.raidOf(c, but), seed, o).burnt, base = S.raidOf(c), n = f(), row = (what, k, but, up) => rows.push({ seed, raid: c.raid, what, k, v: up * (f(but) - n) }); S.SITES.forEach(k => { const h = base.sites[k] || 0, up = h < L.SITE_MOST ? 1 : -1; row('site', k, { sites: Object.assign({}, base.sites, { [k]: h + up }) }, up); }); S.WORKS.forEach(k => { const z = Object.assign({}, c, { build: [k], runs: [] }); z.grid = k === 'GRID' ? S.gridSpot(z) : null; const q = k === 'GRID' && !z.grid ? null : bestWork(z); if (q) row('work', k, { lasting: c.lasting.concat(S.whole(z, q)) }, 1); else rows.push({ seed, raid: c.raid, what: 'away', k, v: 0 }); }); } }); return rows; },
  starts: seed => { const rows = []; campaign('careful', seed, { quick: true, pick: c => { if (!c.runs.some(q => q.d === c.start)) { rows.push({ seed, raid: c.raid, offered: false }); return; } const l = c.runs.map((q, i) => { const z = Object.assign({}, c); z.runs = c.runs; const d = q.power ? swapFor(c, q.power) : undefined; z.phase = 'map'; z.results = []; S.run(z, i, d); const p = play('careful', z.s, seed * 10 + c.raid, { quick: true, endless: true }); return { v: S.evidence(z.s) - p.burnt, start: q.d === c.start }; }), best = Math.min(...l.map(q => q.v)), t = l.filter(q => q.v <= best); rows.push({ seed, raid: c.raid, offered: true, best: t.filter(q => q.start).length / t.length }); } }); return rows; },
  builds: seed => { const r = rand(seed * 7 + 3); return Array.from({ length: 12 }, () => { const power = shuffle(S.POWERS, r).filter((k, i, l) => !l.slice(0, i).some(x => S.POWER[x].not === k || S.POWER[k].not === x)).slice(0, L.MAX_PICKS).sort(), s = solo(seed, 3, { hard: true, power, crew: S.crewOf(['SAPPER', 'GUNNER', 'HACKER', 'FIXER']) }); S.guard(s, s.crew[seed % 4].sign); const q = play('careful', s, seed, { quick: true, endless: true }); return { seed, power, left: -q.burnt }; }); },
  upgrades: (seed, a) => { const f = (k, n) => { const s = solo(seed, 3, { hard: true, who: 'MOTH', power: k ? Array(n).fill(k) : [] }); return -play('careful', s, seed, { quick: true, endless: true }).burnt; }, q = { seed, none: f() }; S.POWERS.filter(k => !a.only || a.only.split(',').includes(k)).forEach(k => a.ranks.split(',').forEach(n => { q[k + ' ' + S.ROMAN[+n]] = f(k, +n); })); return [q]; },
  crew: seed => { const raid = 1 + seed % 3, K = S.CLASSES, q = { seed, raid, left: {}, hold: {} }; for (let a = 0; a < 4; a++) for (let b = a; b < 4; b++) for (let c = b; c < 4; c++) { if (a === c) continue; const s = solo(seed, raid, { hard: seed % 2 === 1, crew: S.crewOf([K[a], K[b], K[c]]) }), x = play('careful', s, s.seed, Q); q.left[[a, b, c].join('')] = x.left; } K.forEach(k => { const s = solo(seed, raid, { hard: seed % 2 === 1 }); S.guard(s, s.crew.find(z => z.kind === k).sign); q.hold[k] = play('careful', s, s.seed, Q).left; }); return q; }
};
const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), f1 = x => x.toFixed(1), say = (yes, text) => console.log((yes ? 'MET    ' : 'MISSED ') + text), check = (n, v, lo, hi) => say(v >= lo && v <= hi, n + ': ' + f1(v));
const share = (l, get) => 100 * avg(l.map(q => get(q) ? 1 : 0)), sums = (all, k) => { const o = {}; all.forEach(q => Object.keys(q[k]).forEach(x => { o[x] = (o[x] || 0) + q[k][x]; })); return o; };
const REPORT = {
  campaigns: rows => {
    console.log('bot        lives through Heat 100  dead by raid 1/2/3/4       health before raid 2/3/4   clean%  stops  idle%  steps  rounds 2, 3 at  ground first/last  operatives  upgrades won  works'); const by = {}; rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
    Object.keys(by).forEach(b => { const l = by[b], all = [].concat(...l.map(q => q.raids)), sum = k => all.reduce((a, q) => a + q[k], 0); console.log(b.padEnd(10), (f1(share(l, q => q.dead < 0)) + '%').padEnd(24), [0, 1, 2, 3].map(i => f1(share(l, q => q.dead >= 0 && q.dead <= i)) + '%').join(' ').padEnd(27), [1, 2, 3].map(i => f1(avg(all.filter(q => q.raid === i).map(q => q.before)))).join(' / ').padEnd(24), f1(share(all, q => q.clean)).padStart(5), f1(sum('stops') / all.length).padStart(6), f1(100 * sum('idle') / Math.max(1, sum('stops'))).padStart(6), f1(avg(all.map(q => q.steps))).padStart(6), ' ', [0, 1].map(i => f1(avg(all.filter(q => q.rounds.length > i + 1).map(q => q.rounds[i])))).join(' / ').padEnd(14), (f1(avg(l.map(q => q.first))) + ' / ' + f1(avg(l.map(q => q.ground)))).padEnd(18), f1(avg(l.map(q => q.crew))).padStart(6), f1(avg(l.map(q => q.power))).padStart(12), f1(avg(all.filter(q => q.raid === 3).map(q => q.works.length))).padStart(8)); });
    const kind = l => [0, 1, 2, 3].forEach(i => [false, true].forEach(h => { const q = l.filter(x => x.hard === h && x.raid === i); if (q.length) console.log('  Heat ' + L.HEAT[i] + (h ? ' HARD  ' : ' NORMAL') + ' ' + q.length + ' raids: clean ' + f1(share(q, x => x.clean)) + '%, ' + f1(avg(q.map(x => x.cost))) + '% health, ' + f1(avg(q.map(x => x.left))) + ' of ' + f1(avg(q.map(x => x.start))) + ' left, way ' + f1(avg(q.map(x => x.way))) + ', ' + f1(avg(q.map(x => x.steps))) + ' steps; bands from the worst ' + [0, 1, 2, 3, 4, 5].map(t => f1(share(q, x => x.band === t)) + '%').join(' ')); }));
    if (by.nothing) check('placing nothing is dead by raid 3, % (95 or more)', share(by.nothing, q => q.dead >= 0 && q.dead <= 2), 95, 100); if (by.plain) { kind([].concat(...by.plain.map(q => q.raids))); check('plain bot lives through Heat 100, % (5-25)', share(by.plain, q => q.dead < 0), 5, 25); } if (!by.careful) return;
    const all = [].concat(...by.careful.map(q => q.raids)), N = all.filter(q => !q.hard), H = all.filter(q => q.hard), R4 = all.filter(q => q.raid === 3); kind(all); check('careful bot lives through Heat 100, % (45-65)', share(by.careful, q => q.dead < 0), 45, 65); check('careful bot comes to raid 4 with 60% health or more, % (70 or more)', share(R4, q => q.before >= 60), 70, 100); check('careful bot at full health still dies at Heat 100, % (25 or more)', share(R4, q => q.fatal), 25, 100);
    const cn = share(N, q => q.clean), ch = share(H, q => q.clean); check('NORMAL raids clean, % (50-75)', cn, 50, 75); say(ch / cn >= 0.4 && ch / cn <= 0.7, 'HARD against NORMAL: clean ' + (ch / cn).toFixed(2) + ' as often (0.4-0.7)'); check('HARD raids that take an operative, % (5-20)', share(H, q => q.gone && !q.stayed), 5, 20);
    const early = q => q.result, reach = all.filter(q => q.rounds.length > 2 || !(q.late || q.clean)); check('round 3 begins, % of raids not over early (90 or more)', share(reach, q => q.rounds.length > 2), 90, 100); const pl = [0, 1, 2].map(i => avg(all.map(q => q.played[i]))); check('things sprung in round 3, of those in round 1 (0.5 or more), x100', 100 * pl[2] / pl[0], 50, 999); check('too late in round 1, % (under 5)', share(all, q => q.late && q.rounds.length < 2), 0, 5);
    const both = [].concat(...rows.filter(q => q.bot !== 'nothing').map(q => q.raids)), tot = k => both.reduce((a, q) => a + q[k], 0), R34 = all.filter(q => q.raid > 1), noWire = both.filter(q => !q.power.includes('WIRES')), dist = all.map(q => q.stops).sort((a, b) => a - b), stops = all.reduce((a, q) => a + q.stops, 0);
    console.log('stops a raid (report): careful ' + f1(avg(all.map(q => q.stops))) + ', half of them ' + dist[Math.floor(dist.length / 4)] + '-' + dist[Math.floor(dist.length * 0.75)] + ', by Heat ' + [0, 1, 2, 3].map(i => f1(avg(all.filter(q => q.raid === i).map(q => q.stops)))).join(' / ') + '; steps between stops ' + f1(all.reduce((a, q) => a + q.steps, 0) / stops) + '; stops where nothing bought a step ' + f1(100 * all.reduce((a, q) => a + q.idle, 0) / stops) + '%');
    check('a ready piece would newly do something and RUN walked on (0)', tot('passed'), 0, 0); check('stops for something that cannot be used (0)', tot('blind'), 0, 0); check('reports that were not what happened', tot('wrong'), 0, 0);
    console.log('pieces set off a raid ' + f1(avg(all.map(q => q.pieces))) + ', on different corners or streets ' + f1(avg(all.map(q => q.corners))) + '; at Heat 75 and 100: ' + f1(avg(R34.map(q => q.pieces))) + ' and ' + f1(avg(R34.map(q => q.corners)))); check('corners used twice in one raid without TRIPWIRES, at most (1)', Math.max(0, ...noWire.map(q => q.twice)), 0, 1);
    const picks = S.POWERS.map(k => [k, share(R4, q => q.power.includes(k))]), fires = sums(all, 'fires'), bought = sums(all, 'bought'), caught = sums(all, 'caught'); const late = [].concat(...by.careful.map(q => q.offers.filter(x => x[0] > 0))); if (late.length) check('offers after a raid with three choices, % (95 or more)', share(late, x => x[1] >= 3), 95, 100); console.log('ranks carried to Heat 100: ' + f1(avg(R4.map(q => q.power.length))) + ' in ' + f1(avg(R4.map(q => S.distinct(q.power).length))) + ' upgrades; combos a raid at Heat 75 and 100: ' + S.COMBOS.map(k => { const l = R34.filter(q => q.power.includes(k)); return k + ' in ' + f1(share(l, q => q.combos[k])) + '% of ' + l.length; }).join(', '));
    for (const i of [1, 2]) { const n = N.filter(q => q.raid === i), h = H.filter(q => q.raid === i); if (n.length && h.length) { const v = share(h, q => q.clean) / Math.max(1, share(n, q => q.clean)); say(v >= 0.4 && v <= 0.7, 'Heat ' + L.HEAT[i] + ': HARD clean ' + v.toFixed(2) + ' as often as NORMAL (0.4-0.7)'); } } check('careful bot comes to raid 4 with health, % on average (70-85)', avg(R4.map(q => q.before)), 70, 85);
    console.log('upgrades at Heat 100: ' + picks.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', ') + '; works there: ' + S.WORKS.map(k => k + ' ' + f1(share(R4, q => q.works.includes(k))) + '%').join(', ')); console.log('used a raid, steps bought each, units caught: ' + Object.keys(fires).map(k => k + ' ' + f1(fires[k] / all.length) + ' x ' + f1((bought[k] || 0) / fires[k]) + (caught[k] ? ' (' + f1(caught[k] / fires[k]) + ')' : '')).join(', '));
    console.log('things sprung by round: ' + pl.map(f1).join(' / ') + '; raids that reach round 2 ' + f1(share(all, q => q.rounds.length > 1)) + '%, round 3 ' + f1(share(all, q => q.rounds.length > 2)) + '%; who held the site: ' + S.CLASSES.map(k => k + ' ' + f1(share(all, q => q.skill === k)) + '%').join(', ') + '; a card burned in ' + f1(share(all, q => q.card)) + '%; stayed behind in ' + f1(share(all, q => q.stayed)) + '%');
    console.log('way ' + f1(avg(all.map(q => q.way))) + ', of it on your ground ' + f1(avg(all.map(q => q.inside))) + ', gates ' + f1(avg(all.map(q => q.gates))) + '; units at most ' + Math.max(...all.map(q => q.units)) + '; upgrades by raid 4: ' + f1(avg(R4.map(q => q.power.length))));
  },
  without: rows => { const at = {}; ['nothing', 'sites', 'works', 'power', 'sites+works+power'].forEach(k => { const l = rows.filter(q => q.no === k); at[k] = share(l, q => !q.dead); console.log('without ' + k.padEnd(20) + ' lives through Heat 100 ' + f1(at[k]) + '%, health before it ' + f1(avg(l.map(q => q.at4)))); }); ['sites', 'works', 'power'].forEach(k => check('without ' + k + ', points less (12 or more)', at.nothing - at[k], 12, 100)); check('without all three, points less (35 or more)', at.nothing - at['sites+works+power'], 35, 100); },
  worth: rows => ['site', 'work'].forEach(w => { const l = (w === 'site' ? S.SITES : S.WORKS).map(k => { const q = rows.filter(x => x.what === w && x.k === k), out = rows.filter(x => x.what === 'away' && x.k === k).length; return { k, n: q.length, out, v: avg(q.map(x => x.v)) }; }), m = avg(l.filter(q => q.n).map(q => q.v)); l.forEach(q => say(q.v >= 2 && q.v <= 2 * m, w + ' ' + q.k.padEnd(8) + ' worth ' + f1(q.v) + ' evidence (2 or more, at most ' + f1(2 * m) + '), ' + q.n + ' raids' + (q.out ? ', no place for one in ' + q.out + ' more' : ''))); }),
  starts: rows => { const l = rows.filter(q => q.offered); console.log('offered on ' + f1(share(rows, q => q.offered)) + '% of ' + rows.length + ' maps'); check('taking the site they start from is the best netrun, % (20-60)', 100 * avg(l.map(q => q.best)), 20, 60); },
  choice: rows => { ['hard', 'normal'].forEach(w => { const l = rows.filter(q => q.want === w), all = [].concat(...l.map(q => q.raids)).filter(q => q.raid); console.log(w.padEnd(8) + ' lives through Heat 100 ' + f1(share(l, q => q.dead < 0)) + '%, upgrades won ' + f1(avg(l.map(q => q.power))) + ', blocks at the end ' + f1(avg(l.map(q => q.ground))) + ', operatives ' + f1(avg(l.map(q => q.crew))) + '; clean ' + f1(share(all, q => q.clean)) + '%'); }); },
  combos: rows => S.COMBOS.forEach(k => { const l = rows.filter(q => q.k === k); if (!l.length) return; const h = share(l, q => q.times), v = avg(l.map(q => q.with - q.without)); say(h >= 70 && v > 0, k.padEnd(9) + ' happens in ' + f1(h) + '% of raids (70 or more), ' + f1(avg(l.map(q => q.times))) + ' times; with it ' + f1(v) + ' evidence more (above 0), better in ' + f1(share(l, q => q.with > q.without)) + '%, worse in ' + f1(share(l, q => q.with < q.without)) + '%'); }),
  pair: rows => [...new Set(rows.map(q => q.k))].forEach(k => console.log(k.padEnd(16) + f1(avg(rows.filter(q => q.k === k).map(q => q.v)) - avg(rows.filter(q => q.k === 'none').map(q => q.v))))),
  builds: rows => {
    const free = rows, seeds = [...new Set(free.map(q => q.seed))], best = {}; S.POWERS.forEach(k => { best[k] = 0; }); seeds.forEach(i => { const l = free.filter(q => q.seed === i), v = Math.min(...l.map(q => q.left)), t = l.filter(q => q.left <= v); t.forEach(q => q.power.forEach(k => { best[k] += 100 / t.length / seeds.length; })); });
    console.log('in the best of 12 random builds of four, ties shared; evidence saved by having it: ' + S.POWERS.map(k => k + ' ' + f1(best[k]) + '% ' + f1(avg(free.filter(q => !q.power.includes(k)).map(q => q.left)) - avg(free.filter(q => q.power.includes(k)).map(q => q.left)))).join(', ')); check('most common upgrade in the best builds, % (60 or less)', Math.max(...Object.values(best)), 0, 60); check('rarest, % (10 or more)', Math.min(...Object.values(best)), 10, 100);
  },
  crew: rows => {
    const K = S.CLASSES, best = q => { const v = Math.min(...Object.values(q.left)); return Object.keys(q.left).filter(k => q.left[k] <= v); }, inn = i => avg(rows.map(q => { const b = best(q); return 100 * b.filter(k => k.includes(i)).length / b.length; })); console.log('left on average by crew: ' + Object.keys(rows[0].left).map(k => [...k].map(i => K[i][0]).join('') + ' ' + f1(avg(rows.map(q => q.left[k])))).join(', '));
    const top = k => avg(rows.map(q => { const v = Math.min(...Object.values(q.hold)), t = K.filter(x => q.hold[x] <= v); return t.includes(k) ? 100 / t.length : 0; })); K.forEach((k, i) => check(k + ' in the best crew of three, ties shared, % (15 or more)', inn(i), 15, 100)); K.forEach(k => console.log(k + ' holding the site: ' + f1(avg(rows.map(q => q.hold[k]))) + ' left, best in ' + f1(top(k)) + '%, ties shared')); check('FIXER best holder, % (50 or less)', top('FIXER'), 0, 50);
  },
  upgrades: rows => Object.keys(rows[0]).filter(k => k !== 'seed' && k !== 'none').map(k => ({ k, v: avg(rows.map(q => q.none - q[k])), w: share(rows, q => q[k] < q.none), l: share(rows, q => q[k] > q.none) })).sort((a, b) => b.v - a.v).forEach(q => { const t = q.k.padEnd(16) + f1(q.v).padStart(5) + ' evidence saved alone (1 or more); better in ' + f1(q.w) + '%, worse in ' + f1(q.l) + '% (25 or less)'; if (q.k.includes('+')) console.log('       ' + t); else say(q.v >= 1 && q.l <= 25, t); })
};

function main() {
  const job = process.argv[2], arg = {}; for (let i = 3; i < process.argv.length; i += 2) arg[process.argv[i].slice(2)] = process.argv[i + 1]; const a = Object.assign({ bots: 'nothing,plain,careful', from: 1, deals: 60, jobs: 4, set: '{}', ranks: '1,3', only: '' }, arg); if (!JOBS[job]) { console.log('node bal.js ' + Object.keys(JOBS).join('|')); return; }
  const jobs = Math.min(4, +a.jobs), rows = [], t0 = Date.now(), todo = Array.from({ length: +a.deals }, (_, i) => +a.from + i); let open = jobs;
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']), next = () => { if (todo.length) p.send({ job, a, seed: todo.shift() }); else p.disconnect(); }; p.on('message', m => { rows.push(...m); next(); }); p.on('exit', code => { if (code) console.log('a worker failed'); if (!--open) { rows.sort((x, y) => x.seed - y.seed); console.log(job + ', seeds ' + a.from + '-' + (+a.from + +a.deals - 1) + (a.set !== '{}' ? ', ' + a.set : '') + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); REPORT[job](rows); } }); next(); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.entries(JSON.parse(m.a.set)).forEach(([k, v]) => { const p = k.split('.'), last = p.pop(); p.reduce((o, q) => o[q], L)[last] = v; }); a_only = m.a.only || ''; process.send([].concat(JOBS[m.job](m.seed, m.a))); }); else main(); }
module.exports = { play, campaign, bestWork, anyWork, swapFor, worthRun, PLANS, lay, late, stretchOf, planBlocks, setTraps, evenly, rollout, hold, greedy, catches, bestPlan, bestDrive, rand };
