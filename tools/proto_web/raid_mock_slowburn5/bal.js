// Bots and feel checks for Mock S, version 5. Every run splits over at most 4 processes.
// node bal.js campaigns [--bots plain,careful] [--from 1] [--deals 60]   four raids in a row: HQ lost, clean by kind of raid, stops, kinds and upgrades in cheap raids, ground held
// node bal.js choice    [--deals 60]   the careful bot when it always takes the HARD raid, always a NORMAL one, or as it likes
// node bal.js pairs     [--deals 60]   the same raid 2, 3 and 4 as a NORMAL and as a HARD one
// node bal.js loss      [--deals 60]   the campaign with and without one operative lost after raid 1
// node bal.js ground    [--deals 60]   raid 3 with two, three and five sites held, and the same raid after a netrun on their way or off it
// node bal.js styles    [--deals 60]   every round of a careful campaign: which plan is best, and does holding a roadblock and a trap back beat placing them
// node bal.js stack     [--deals 60]   the careful bot against the same bot that lays nothing before round 3
// node bal.js blocks    [--deals 60]   what three roadblocks buy in a round, and raid 1 with no roadblock at all
// node bal.js builds    [--deals 60]   raid 4 with each ready-made build: HQ lost
// node bal.js crew      [--deals 60]   one raid with every crew of three: which classes are in the best one, and who holds the site best
// node bal.js upgrades  [--deals 60]   raid 4 with one upgrade alone: evidence it saves
// --set '{"HOLD": 6}' tries other numbers. No bot packs luck: all of them see only what the page shows.
// plain: places on the way they take, springs whatever catches 2 or more. careful: tries several plans (also some that hold one of each back), springs a trap when waiting would not make it buy more,
// places what it held when that buys most, burns a card when it pays. Both lay about a third of their traps each round.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'), L = S.LEVERS, BIG = 999;
/** Builds round one piece of gear, five upgrades each, and a crew of four that goes with them; the first holds the site. */
const BUILD = {
  none: [['SAPPER', 'GUNNER', 'HACKER', 'FIXER']], crowd: [['FIXER', 'SAPPER', 'SAPPER', 'GUNNER'], 'CROWD', 'FURNACE', 'JAM2', 'FOAM2', 'CHAIN'], loner: [['HACKER', 'HACKER', 'GUNNER', 'SAPPER'], 'LONER', 'ORDERS2', 'FOAM2', 'JAM2', 'CHAIN'],
  chain: [['FIXER', 'SAPPER', 'HACKER', 'GUNNER'], 'CHAIN', 'ORDERS2', 'DARK2', 'FOAM2', 'JAM2'], deadend: [['GUNNER', 'HACKER', 'SAPPER', 'HACKER'], 'NOWAY', 'ORDERS2', 'FIRE2', 'JAM2', 'CHAIN'], streets: [['SAPPER', 'SAPPER', 'HACKER', 'GUNNER'], 'NOWAY', 'FIRE2', 'ORDERS2', 'CROWD', 'DARK2']
};
const WISH = S.WORTH, share3 = s => Math.min(s.stock.traps, Math.ceil(s.stock.traps / (L.ROUNDS - s.round))); // the traps are for the whole raid: about a third each round
const rand = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const street = (m, a, b) => m.adj[a].find(l => l.to === b).e;

// ---- planning ----
/** The part of a way where pieces may go and that lies in this round; where that is nearly nothing (the corp's ground), the first corners of the way where they may. */
function stretchOf(s, ns) { const m = S.mapOf(s), end = s.round < m.lines.length ? m.lines[s.round] : 0, ok = ns.filter(n => !S.noTrap(s, n) && !s.traps.some(t => t.n === n)), l = ok.filter(n => m.rest[n] >= end - 1); return l.length > 3 ? l : ok.slice(0, 6); }
const leader = s => S.front(s);
/** Roadblocks one after the other, each where the first unit loses most; as good, where most units still share the way. */
function planBlocks(s, n, together) {
  const m = S.mapOf(s), sum = () => { const a = S.arrivals(s); let v = S.eta(s) * 1000; S.live(s).forEach(u => { v += a[u.id]; }); return v + (together ? together * 1000 * shared(s) : 0); };
  for (let k = 0; k < n && s.stock.blocks > 0; k++) {
    const u = leader(s); if (!u) return; const r = S.route(s, u), list = []; r.forEach((x, i) => { const e = i ? street(m, r[i - 1], x) : -1; if (i && !S.noNewBlock(s, e) && list.length < 9) list.push(e); }); let b = -1, v = sum() + 200;
    for (const e of list) { if (S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b < 0) return; S.block(s, b);
  }
}
/** The best set of up to n roadblocks a patient player finds: three tries kept at every step, each new one on the way they would take then. Returns the steps bought. */
const found = new WeakMap(); // the same streets are not searched twice
function bestBlocks(s, n) { const k = n + '/' + s.steps + '/' + s.blocks.join() + '/' + s.outside, m = found.get(s) || new Map(); found.set(s, m); if (!m.has(k)) m.set(k, search(s, n)); return m.get(k); }
function search(s, n) {
  const m = S.mapOf(s), e0 = S.eta(s), was = s.blocks; let beam = [{ b: was, v: 0, t: 0 }], top = beam[0];
  for (let k = 0; k < n; k++) { const nx = [], seen = new Set(); beam.forEach(q => { s.blocks = q.b; const r = S.route(s, leader(s)); r.slice(1, 13).forEach((x, i) => { const e = street(m, r[i], x); if (S.noNewBlock(s, e)) return; const b = q.b.concat(e).sort((x, y) => x - y), id = b.join(); if (seen.has(id)) return; seen.add(id); s.blocks = b; const a = S.arrivals(s); let sum = 0; for (const j in a) sum += a[j]; nx.push({ b, v: S.eta(s) - e0, t: sum }); s.blocks = q.b; }); }); if (!nx.length) break; beam = nx.sort((x, y) => y.v - x.v || y.t - x.t).slice(0, 3); if (beam[0].v > top.v) top = beam[0]; }
  s.blocks = was; return { v: top.v, n: top.b.length - was.length, set: top.b.filter(e => !was.includes(e)) };
}
/** How many corners of this round everyone on the map passes. */
function shared(s) { const w = S.live(s).filter(u => u.n >= 0).map(u => S.route(s, u)); return w.length ? stretchOf(s, w[0]).filter(n => w.every(x => x.includes(n))).length : 0; }
const kindsLeft = s => [].concat(...S.KINDS.map(k => Array(s.kit[k]).fill(k)));
/** Traps on the given corners, one kind after the other. */
function setTraps(s, at, kinds) { let i = 0; for (const n of at) { if (i >= kinds.length || s.stock.traps < 1) return; if (!S.trap(s, n, kinds[i])) i++; } }
const evenly = (l, n) => Array.from({ length: Math.min(n, l.length) }, (_, i) => l[Math.floor((i + 0.5) * l.length / Math.min(n, l.length))]);
function shuffle(l, r) { const o = l.slice(); for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)), t = o[i]; o[i] = o[j]; o[j] = t; } return o; }
/** A random plan on and beside the way. */
function randomTraps(s, r, n) { const m = S.mapOf(s), u = leader(s); if (!u) return; const way = stretchOf(s, S.route(s, u)), near = new Set(way); way.forEach(x => m.adj[x].forEach(l => { if (r() < 0.25) near.add(l.to); })); setTraps(s, shuffle([...near], r).slice(0, n + 2), shuffle(kindsLeft(s), r).slice(0, n)); }
const wipe = s => { while (!S.undo(s)); };
/** The plain bot's plan: roadblocks spread over the way, traps spread over what is left. hold: keep one of each back. */
function lay(s, hold) { const m = S.mapOf(s), n = s.stock.blocks - (hold ? 1 : 0); for (let i = 0; i < n; i++) { const w2 = S.route(s, leader(s)), es = w2.slice(1).map((x, j) => street(m, w2[j], x)).filter(e => !S.noNewBlock(s, e)); if (!es.length) break; const e = es[Math.floor((i + 0.5) * es.length / n)]; S.block(s, e); } setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), rand(s.seed + s.round))); }

// ---- springing ----
const tried = (s, x) => { const c = S.copy(s); S.spring(c, x); return c; }, worth = s => S.eta(s) + s.extra;
/** What can be sprung now: traps, and the street features just ahead of the first unit. */
function options(s) {
  const o = s.traps.map(t => ({ trap: t.n })), u = leader(s), m = S.mapOf(s); if (u && m.features.length) { const r = S.route(s, u).slice(0, 4), es = r.slice(1).map((n, i) => street(m, r[i], n)); m.features.forEach(f => { if (es.includes(f.edges[0]) && !S.spent(s, f)) o.push({ feature: f.i }); }); } return o.filter(x => !S.why(s, x));
}
/**
 * Places what was held back: the roadblock where it buys most, once that is 3 steps or the last good street is about to be passed; the trap just ahead of the biggest group.
 * Only one of each a round.
 */
function late(s, tally) {
  if (s.phase !== 'run') return; const m = S.mapOf(s), u = leader(s); if (!u || u.n < 0) return; const last = s.round === L.ROUNDS - 1;
  if (s.stock.blocks > 0 && !s.live.block && !u.back && !u.hold) { const r = S.route(s, u).slice(0, 9), e0 = S.eta(s); let b = null; for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (S.noNewBlock(s, e)) continue; const was = s.blocks; s.blocks = was.concat(e).sort((x, y) => x - y); const v = S.eta(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v, i }; } if (b && (b.v >= 3 || b.v > 0 && last && b.i <= 3)) { S.block(s, b.e); if (tally) tally('LATE BLOCK', b.v); } }
  if (s.stock.traps > 0 && !s.live.trap) { const r = S.route(s, u), on = S.onMap(s).filter(q => !q.back), i = r.findIndex((n, j) => j > 1 && !S.noTrap(s, n) && !s.traps.some(t => t.n === n)); if (i > 0 && i <= 4) { const n = r[i], near = on.filter(q => { const w = S.route(s, q).indexOf(n); return w >= 0 && w <= i + 2; }).length; if (near >= Math.min(3, on.length) || last && m.rest[u.n] <= 4) { const k = ['FOAM', 'ORDERS', 'JAM', 'FIRE', 'DARK'].find(q => s.kit[q] > 0); if (k && !S.trap(s, n, k) && tally) tally('LATE TRAP', 0); } } }
}
/** Springs a trap only when waiting up to four more steps would not make that same trap buy more. */
function hold(s, tally) {
  for (let g = 0; g < 6 && s.phase === 'run'; g++) {
    const e = worth(s), list = options(s).map(x => ({ x, now: worth(tried(s, x)) - e, later: 0 })).filter(q => q.now > 0); if (!list.length) return;
    const c = S.copy(s); c.ev = BIG; c.ghost = true; for (let k = 0; k < 4; k++) { S.step(c); if (c.phase !== 'run') break; const e1 = worth(c); list.forEach(q => { if (!S.why(c, q.x)) q.later = Math.max(q.later, worth(tried(c, q.x)) - e1); }); }
    const b = list.filter(q => q.now >= q.later).sort((p, q) => q.now - p.now)[0]; if (!b) return; if (tally) tally(b.x, b.now); S.spring(s, b.x);
  }
}
/** Springs at once whatever buys time, most first. */
function greedy(s) { for (let g = 0; g < 6 && s.phase === 'run'; g++) { const e = worth(s), b = options(s).map(x => ({ x, v: worth(tried(s, x)) - e })).sort((p, q) => q.v - p.v)[0]; if (!b || b.v <= 0) return; S.spring(s, b.x); } }
/** Springs whatever catches n or more, and shuts what the first unit is about to walk into. */
const catches = n => (s, tally) => { for (const x of S.contact(s)) { if (s.phase !== 'run' || S.why(s, x)) continue; const t = x.trap !== undefined && s.traps.find(q => q.n === x.trap); if (t && S.caught(s, t).length < n && !((t.kind === 'FIRE') && !S.caught(s, t).length)) continue; if (tally) tally(x, worth(tried(s, x)) - worth(s)); S.spring(s, x); } };
/** Plays on with a policy to the next round line (or the end) and says how long the raid would last then: steps from now, gear burns counted. */
function rollout(s, policy, span) { const c = S.copy(s); c.ev = BIG; c.ghost = true; if (c.phase === 'plan') S.start(c); const t0 = c.steps, r0 = c.round, x0 = c.extra; let past = 0; for (let g = 0; g < 90 && c.phase === 'run'; g++) { if (c.round > r0 && ++past > (span || 3)) break; late(c); policy(c); S.step(c); } return c.steps - t0 + c.extra - x0 + (c.phase === 'run' ? S.eta(c) : 0); }

// ---- whole plans, for the comparison of styles ----
const PLANS = {
  // version 2's recipe: roadblocks that keep one way for all, traps close together on it, sprung on the bunch
  recipe: (s, r) => { planBlocks(s, s.stock.blocks, 0.5); const u = leader(s), w = stretchOf(s, S.route(s, u)), i = Math.max(0, Math.floor(w.length * 0.55)); setTraps(s, w.slice(i).concat(w.slice(0, i).reverse()), shuffle(kindsLeft(s), r).slice(0, share3(s))); },
  // the longest maze a patient player finds, traps spread over it
  maze: (s, r) => { bestBlocks(s, s.stock.blocks).set.forEach(e => S.block(s, e)); setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), r)); },
  spread: (s, r) => { planBlocks(s, s.stock.blocks, 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, share3(s)), shuffle(kindsLeft(s), r)); },
  // traps beside and beyond the way, for the units that get sent round
  flank: (s, r) => { planBlocks(s, 1, 0); randomTraps(s, r, share3(s)); planBlocks(s, s.stock.blocks, 0); },
  // one roadblock and one trap are held back and go up while they walk
  reserve: (s, r) => { planBlocks(s, s.stock.blocks - 1, 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, Math.max(0, share3(s) - 1)), shuffle(kindsLeft(s), r)); },
  // the same, with the traps where the way is shared
  bait: (s, r) => { planBlocks(s, s.stock.blocks - 1, 0.5); randomTraps(s, r, Math.max(0, share3(s) - 1)); },
  // no detours now: every roadblock is kept, the traps do the work early
  early: (s, r) => { const w = stretchOf(s, S.route(s, leader(s))), n = share3(s); setTraps(s, w.slice(1, 1 + 2 * n).filter((_, i) => i % 2 === 0), shuffle(kindsLeft(s), r).slice(0, n)); }
};
const saved = s => ({ blocks: s.placed.blocks.slice(), traps: s.traps.filter(t => s.placed.traps.includes(t.n)) }), again = (s, p) => { p.blocks.forEach(e => S.block(s, e)); p.traps.forEach(t => S.trap(s, t.n, t.kind)); };

/** What a careful player tries; only the expert also searches for the longest maze. */
const EASY = Object.keys(PLANS).filter(k => k !== 'maze');
/** The best of some plans by playing this round out. Leaves it on the streets and returns {v, style, by}. */
function bestPlan(s, r, tries, only) {
  let best = null; const by = {}; for (const style of only || EASY) for (let i = 0; i < tries; i++) { PLANS[style](s, r); const v = rollout(s, hold); if (!(by[style] >= v)) by[style] = v; if (!best || v > best.v) best = { v, style, plan: saved(s) }; wipe(s); } again(s, best.plan); return { v: best.v, style: best.style, by };
}

// ---- a raid ----
/** What a quick look says will be left: the raid played by the plain bot. */
function guess(s, who) { const c = S.copy(s); S.guard(c, who); play('plain', c, 1); return c.ev; }
/** Plays one raid for a bot and returns its numbers. opts: look(s): called on every plan (for the comparison). bot 'bare': plain without roadblocks; 'stack': careful, but lays nothing before round 3. */
function play(bot, s, seed, opts) {
  const r = rand(seed * 977 + 5), o = { stops: 0, idle: 0, unnamed: 0, fires: {}, bought: {}, styles: [], outside: 0 }, careful = ['careful', 'stack', 'expert'].includes(bot), look = (opts || {}).look, kindOf = x => typeof x === 'string' ? x : x.trap !== undefined ? s.traps.find(t => t.n === x.trap).kind : S.mapOf(s).features[x.feature].type, tally = (x, b) => { const k = kindOf(x); o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; };
  let lines = []; for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'crew') { let who = s.crew[seed % s.crew.length].sign; /* the plain bot never uses these two skills; what they are worth is known by now */ if (careful && s.crew.length > 1) who = s.crew.map(q => ({ k: q.sign, v: guess(s, q.sign) - ({ FIXER: 2, GUNNER: 0.5 }[q.kind] || 0) })).sort((a, b) => a.v - b.v)[0].k; S.guard(s, who); continue; }
    if (s.phase === 'plan') {
      if (look) look(s, r); if (bot === 'stack' && s.round < L.ROUNDS - 1) { /* waits */ } else if (careful) o.styles.push(bestPlan(s, r, 3, bot === 'expert' ? Object.keys(PLANS) : EASY).style); else if (bot === 'bare') setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), rand(s.seed + s.round))); else lay(s);
      S.start(s); const n = S.news(s); lines = n; S.tell(s, n); continue;
    }
    if (s.safe) { S.step(s); continue; }
    if (careful) {
      if (bot !== 'stack' || s.round === L.ROUNDS - 1) late(s, tally); hold(s, tally); if (s.phase !== 'run') break; crew(s, o);
      if (!s.sacrificed && s.cards.length && s.round === L.ROUNDS - 1 && S.eta(s) <= 2 && s.ev > S.eta(s)) { const e = S.eta(s), q = s.cards.map(k => { const c = S.copy(s); if (S.sacrifice(c, k).err) return { k, v: -1 }; return { k, v: k === 'OVERCLOCK' ? Math.min(L.CARD_FAST, S.eta(c)) : k === 'REWIRE' ? rollout(c, greedy) - e : S.eta(c) - e }; }).sort((a, b) => b.v - a.v)[0]; if (q.v > 0) { S.sacrifice(s, q.k); o.card = q.k; } }
    } else if (o.halted) catches(2)(s, tally);
    if (s.phase !== 'run') break; { const n = S.news(s); if (n.length) { S.tell(s, n); lines = lines.concat(n); o.stops++; } } /* what you did changed what there is to see: RUN says so before the first step */ const group = s.traps.filter(t => !S.why(s, { trap: t.n })).map(t => ({ n: t.n, us: S.caught(s, t).map(u => u.id) })).filter(q => q.us.length > 1);
    const ev = S.step(s); if (s.phase !== 'done') group.forEach(q => { const t = s.traps.find(x => x.n === q.n); if (!t) return; const on = S.caught(s, t).map(u => u.id), gone = q.us.filter(i => !on.includes(i)); if (gone.length > 1 && !lines.some(w => w.x && w.x.trap === q.n && /Last chance/.test(w.say))) o.unnamed++; });
    lines = S.halt(s, ev); o.halted = lines.length > 0; if (ev.some(e => e.type === 'line') && !s.safe) { o.stops++; o.lines = (o.lines || 0) + 1; } if (o.halted) { o.stops++; const e = worth(s), c = S.ready(s).some(x => !S.why(s, x) && worth(tried(s, x)) > e) || !!S.inHand(s); if (!c) o.idle++; }
  }
  return Object.assign(o, { rounds: s.marks.slice(), steps: s.steps, outside: s.outside, who: s.who, skill: s.skill, hard: s.hard, start: s.start, inside: s.streets.way - s.streets.out, gates: s.streets.gates.length, way: s.streets.way }, s.result);
}
/** FIXER and GUNNER, used when they buy something. */
function crew(s, o) {
  if (S.has(s, 'FIXER') && !s.rearmed && s.fired.length) { const on = new Set([].concat(...S.onMap(s).map(u => S.route(s, u).slice(0, 8)))), t = s.fired.slice().reverse().find(q => on.has(q.n) && !s.traps.some(z => z.n === q.n)); if (t && !S.rearm(s, t.n)) o.fires.REPAIR = (o.fires.REPAIR || 0) + 1; }
  if (S.has(s, 'GUNNER') && s.moved < L.DRIVES && s.blocks.length ) { const b = bestDrive(s); if (b && b.v >= 2 && !S.drive(s, b.e, b.to)) o.fires.MOVE = (o.fires.MOVE || 0) + 1; }
}
/** The move of a roadblock that buys most now: {e, to, v}, or null. */
function bestDrive(s) { const m = S.mapOf(s), u = leader(s); if (!u) return null; const r = S.route(s, u), e0 = S.eta(s); let b = null; for (let i = 1; i < Math.min(r.length, 14); i++) { const to = street(m, r[i - 1], r[i]); for (const e of s.blocks) { const c = S.copy(s); if (S.drive(c, e, to)) continue; const v = S.eta(c) - e0; if (!b || v > b.v) b = { e, to, v }; } } return b; }

// ---- four raids in a row ----
/** An upgrade by the wish list; at five it replaces the least wanted, or is left. */
const swapFor = (c, k) => { if (c.power.length < L.MAX_PICKS) return undefined; const worst = c.power.slice().sort((a, b) => WISH.indexOf(b) - WISH.indexOf(a))[0]; return WISH.indexOf(k) < WISH.indexOf(worst) ? worst : 'none'; };
/** What a player sees in a netrun: their way through your ground, the blocks, the upgrade or the recruit, and the kind of raid it draws. */
const worthRun = (c, i, want) => { const q = c.runs[i], own = S.preview(c, i).own; return 0.5 * own + 0.12 * q.size + (q.recruit ? 2.5 : q.power ? 0.2 * (WISH.length - WISH.indexOf(q.power)) : 0) + (want ? (q.hard === (want === 'hard') ? 99 : 0) : q.hard ? -1.5 : 0); };
/** opts: look, want: 'hard' or 'normal' raids whenever there is a choice, lose: one operative is gone after raid 1, clean: every raid is burned clean (for the ground alone). */
function campaign(bot, seed, opts) {
  const c = S.newCampaign(seed, false), a = opts || {}, r = rand(seed * 131 + 7), out = [], careful = ['careful', 'stack', 'expert'].includes(bot), first = S.blocksHeld(c); let total = 0, net = 0;
  while (c.phase !== 'end') {
    if (c.phase === 'gain') { const k = careful ? c.offer.slice().sort((x, y) => WISH.indexOf(x) - WISH.indexOf(y))[0] : c.offer[Math.floor(r() * c.offer.length)], d = swapFor(c, k); S.pick(c, d === 'none' ? null : k, d); continue; }
    if (c.phase === 'map') { const i = careful || a.want ? c.runs.map((q, k) => ({ k, v: worthRun(c, k, a.want) })).sort((x, y) => y.v - x.v)[0].k : Math.floor(r() * c.runs.length); S.run(c, i, c.runs[i].power ? swapFor(c, c.runs[i].power) : undefined); net += c.net; continue; }
    // the HQ is kept above 0 here, so that all four raids are played: the table is about what they cost
    const q = play(bot, c.s, seed * 10 + c.raid, { look: a.look }); q.raid = c.raid; q.power = c.s.power.slice(); q.bot = bot; q.seed = seed; q.crew = c.s.crew.map(x => x.kind); out.push(q); total += q.cost - q.back; c.hq = 99; S.closeRaid(c); if (a.lose && c.raid === 1) { c.crew = c.crew.filter((_, i) => i !== seed % 3); if (c.phase === 'map') S.offerRuns(c); else if (c.phase === 'gain') S.offerPicks(c); } q.held = S.blocksHeld(c); q.standing = c.standing.blocks.length + c.standing.traps.length;
  } return { bot, seed, raids: out, lost: total, net, first, ground: S.blocksHeld(c), sites: c.held.length, crew: c.crew.length, power: out.reduce((n, q) => n + q.up - q.drop, 0) + out.length - 1, ups: c.power.length };
}

// ---- jobs ----
const solo = (seed, raid, o) => S.newRaid(S.raidSeed(seed, raid), Object.assign({ raid, world: seed }, o)), trio = seed => S.newCampaign(seed).crew;
/** A crew of n of the seed's own, with a fourth when asked. */
const JOBS = {
  campaigns: (seed, a) => a.bots.split(',').map(b => campaign(b, seed)),
  choice: seed => ['hard', 'normal', ''].map(w => Object.assign(campaign('careful', seed, { want: w }), { want: w || 'as it likes' })),
  pairs: seed => { const crew = trio(seed), o = []; [1, 2, 3].forEach(raid => [false, true].forEach(hard => { const s = solo(seed, raid, { crew, hard, power: ['CHAIN', 'FURNACE'].slice(0, raid) }), q = play('careful', s, s.seed), z = solo(seed, raid, { crew, hard, power: ['CHAIN', 'FURNACE'].slice(0, raid) }); o.push({ seed, raid, hard, cost: q.cost - q.back, left: q.left, clean: q.clean, gone: q.gone, plain: play('plain', z, z.seed).cost }); })); return o; },
  loss: seed => [false, true].map(lose => { const q = campaign('careful', seed, { lose }); return { seed, lose, cost: q.raids.slice(1).reduce((n, x) => n + x.cost - x.back, 0), clean: q.raids.slice(1).filter(x => x.clean).length }; }),
  builds: seed => Object.keys(BUILD).map(b => { const s = solo(seed, 3, { hard: true, power: BUILD[b].slice(1), crew: S.crewOf(BUILD[b][0]) }); S.guard(s, s.crew[0].sign); const q = play('careful', s, s.seed); return { build: b, seed, cost: q.cost, left: q.left, clean: q.clean, steps: q.steps }; }),
  styles: seed => { const rows = []; campaign('careful', seed, { look: (s, r) => { const all = Object.keys(PLANS).filter(k => k !== 'reserve' && k !== 'bait' && k !== 'maze'), a = bestPlan(s, r, 3, all); wipe(s); const b = bestPlan(s, r, Math.round(3 * all.length / 2), ['reserve', 'bait']); wipe(s); rows.push({ seed, raid: s.raid, round: s.round, by: Object.assign({}, a.by, b.by), place: a.v, keep: b.v }); } }); return rows; },
  stack: seed => ['careful', 'stack'].map(b => { const q = campaign(b, seed); return { bot: b, seed, lost: q.lost, raids: q.raids.map(x => x.cost) }; }),
  blocks: seed => {
    const rows = []; for (let raid = 0; raid < 3; raid++) { const s = solo(seed, raid, { who: 'ASH' }); s.ev = BIG; for (let g = 0; g < 200 && s.phase !== 'done'; g++) { if (s.phase === 'plan') { rows.push(Object.assign({ seed, raid, round: s.round }, bestBlocks(S.copy(s), 3))); S.start(s); s.safe = false; } else S.step(s); } }
    const b = S.newCampaign(seed).s, q = play('bare', b, b.seed), w = S.newCampaign(seed).s; while (w.phase !== 'done') if (w.phase === 'plan') S.start(w); else S.step(w); rows.push({ bare: q.cost, idle: S.hqCost(w.ev) }); return rows;
  },
  crew: seed => { const raid = 1 + seed % 3, K = S.CLASSES, q = { seed, raid, left: {}, hold: {} }; for (let a = 0; a < 4; a++) for (let b = a; b < 4; b++) for (let c = b; c < 4; c++) { if (a === c) continue; const s = solo(seed, raid, { hard: seed % 2 === 1, crew: S.crewOf([K[a], K[b], K[c]]), power: ['CHAIN', 'FURNACE'].slice(0, raid) }), x = play('careful', s, s.seed); q.left[[a, b, c].join('')] = x.left; } S.CLASSES.forEach(k => { const s = solo(seed, raid, { hard: seed % 2 === 1, power: ['CHAIN', 'FURNACE'].slice(0, raid) }); S.guard(s, s.crew.find(z => z.kind === k).sign); q.hold[k] = play('careful', s, s.seed).left; }); return q; },
  upgrades: seed => { const f = k => { const s = solo(seed, 3, { hard: true, who: 'MOTH', power: k ? [k] : [] }); return play('careful', s, seed).left; }, q = { seed, none: f() }; S.POWERS.forEach(k => { q[k] = f(k); }); return [q]; },
  ground: seed => {
    const w = S.G.worldOf(seed), more = w.start.slice(); while (more.length < 5) { const mine = [w.home].concat(more), d = w.districts.filter(x => !mine.includes(x.i) && x.next.some(i => mine.includes(i)) && x.size >= 8).sort((a, b) => b.next.filter(i => mine.includes(i)).length - a.next.filter(i => mine.includes(i)).length || a.i - b.i)[0]; if (!d) break; more.push(d.i); }
    const rows = [2, 3, 5].map(n => { const held = more.slice(0, n), o = { held, hard: seed % 2 === 1, crew: trio(seed) }, s = solo(seed, 2, o), q = play('careful', s, s.seed), z = solo(seed, 2, o), y = play('plain', z, z.seed); return { n, plain: y.cost, left: q.left, blocks: S.G.groundOf(w, held).count, inside: q.inside, gates: q.gates, cost: q.cost }; });
    // the same next raid after the netrun that lies most on their way, and after the one that lies least on it
    const c = S.newCampaign(seed); c.s.phase = 'done'; c.s.result = { clean: false, left: 9, cost: 5, up: 0, back: 0, fee: 0, more: 0, drop: 0, gone: false }; S.closeRaid(c); const own = c.runs.map((_, i) => S.preview(c, i).own), hi = own.indexOf(Math.max(...own)), lo = own.indexOf(Math.min(...own)); if (own[hi] - own[lo] >= 4) { const f = i => { const z = Object.assign({}, c); z.runs = c.runs.map(q => Object.assign({}, q, { hard: true, power: null, recruit: null })); S.run(z, i); const q = play('careful', z.s, z.s.seed); return { left: q.left, cost: q.cost }; }, a = f(hi), b = f(lo); rows.push({ gain: own[hi] - own[lo], save: b.left - a.left, hq: b.cost - a.cost, left: b.left }); } return rows;
  }
};
const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), f1 = x => x.toFixed(1), check = (n, v, lo, hi) => console.log((v >= lo && v <= hi ? 'MET    ' : 'MISSED ') + n + ': ' + f1(v));
const share = (l, get) => 100 * avg(l.map(q => get(q) ? 1 : 0));
const REPORT = {
  campaigns: rows => {
    console.log('bot        HQ lost in four raids (least-most)   by raid               clean%  stops  idle%  steps  round ends    ground first/last  sites  operatives  upgrades won  unnamed'); const by = {}; rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
    Object.keys(by).forEach(b => { const l = by[b], all = [].concat(...l.map(q => q.raids)), lost = l.map(q => q.lost), sum = k => all.reduce((a, q) => a + q[k], 0); console.log(b.padEnd(10), (f1(avg(lost)) + ' (' + Math.min(...lost) + '-' + Math.max(...lost) + ')').padEnd(36), [0, 1, 2, 3].map(i => f1(avg(all.filter(q => q.raid === i).map(q => q.cost - q.back)))).join(' / ').padEnd(22), f1(share(all, q => q.clean)).padStart(5), f1(sum('stops') / all.length).padStart(6), f1(100 * sum('idle') / Math.max(1, sum('stops'))).padStart(6), f1(avg(all.map(q => q.steps))).padStart(6), ' ', [0, 1].map(i => f1(avg(all.filter(q => q.rounds.length > i).map(q => q.rounds[i])))).join(' / ').padEnd(12), (f1(avg(l.map(q => q.first))) + ' / ' + f1(avg(l.map(q => q.ground)))).padEnd(18), f1(avg(l.map(q => q.sites))).padStart(4), f1(avg(l.map(q => q.crew))).padStart(10), f1(avg(l.map(q => q.power))).padStart(12), (sum('unnamed') / all.length).toFixed(2).padStart(10)); });
    const kind = l => [false, true].forEach(h => { const q = l.filter(x => x.hard === h); console.log('  ' + (h ? 'HARD  ' : 'NORMAL') + ' ' + q.length + ' raids: clean ' + f1(share(q, x => x.clean)) + '%, ' + f1(avg(q.map(x => x.cost))) + ' HQ, ' + f1(avg(q.map(x => x.left))) + ' left; ' + [0, 1, 2, 3].map(t => 'tier ' + t + ' ' + f1(share(q, x => x.tier === t)) + '%').join(', ')); });
    if (by.plain) { kind([].concat(...by.plain.map(q => q.raids))); check('plain bot, HQ lost over four raids (12-20)', avg(by.plain.map(q => q.lost)), 12, 20); } if (!by.careful) return; const all = [].concat(...by.careful.map(q => q.raids)), cheap = all.filter(q => q.cost <= 2), tot = avg(by.careful.map(q => q.lost)), N = all.filter(q => !q.hard), H = all.filter(q => q.hard); kind(all);
    check('careful bot, HQ lost over four raids (4-10)', tot, 4, 10); const cn = share(N, q => q.clean), ch = share(H, q => q.clean); check('NORMAL raids clean, % (50-75)', cn, 50, 75); const r = ch / cn, x = avg(H.map(q => q.cost)) / avg(N.map(q => q.cost)); console.log((r >= 0.4 && r <= 0.6 || x >= 1.7 && x <= 2.4 ? 'MET    ' : 'MISSED ') + 'HARD against NORMAL: clean ' + r.toFixed(2) + ' as often (0.4-0.6), or ' + x.toFixed(2) + ' times the HQ (1.7-2.4)');
    check('stops a raid, careful (8-16)', avg(all.map(q => q.stops)), 8, 16); check('stops with nothing worth doing, % (25 or less)', 100 * all.reduce((a, q) => a + q.idle, 0) / all.reduce((a, q) => a + q.stops, 0), 0, 25); Object.keys(by).forEach(b => { const l = [].concat(...by[b].map(q => q.raids)), u = l.reduce((a, q) => a + q.unnamed, 0) / l.length; console.log((u < 0.1 ? 'MET    ' : 'MISSED ') + 'a group leaves a ready trap unnamed, cases a raid, ' + b + ' (under 0.1): ' + u.toFixed(2)); });
    const kinds = S.KINDS.map(k => [k, share(cheap, q => q.fires[k])]), later = cheap.filter(q => q.raid > 0), picks = S.POWERS.map(k => [k, share(later, q => q.power.includes(k))]); console.log('cheap raids (2 HQ or less): ' + cheap.length + ' of ' + all.length + '; traps sprung in them: ' + kinds.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', ')); console.log('upgrades brought to them: ' + picks.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', '));
    const acts = {}; all.forEach(q => Object.keys(q.fires).forEach(k => { const a = acts[k] = acts[k] || [0, 0]; a[0] += q.fires[k]; a[1] += q.bought[k] || 0; })); console.log('used a raid, steps bought each: ' + Object.keys(acts).map(k => k + ' ' + f1(acts[k][0] / all.length) + ' x ' + f1(acts[k][1] / acts[k][0])).join(', ')); console.log('who held the site: ' + S.CLASSES.map(k => k + ' ' + f1(share(all, q => q.skill === k)) + '% (there in ' + f1(share(all, q => q.crew.includes(k))) + '%)').join(', ') + '; a card burned in ' + f1(share(all, q => q.card)) + '%');
    check('most used trap kind, % of cheap raids (80 or less)', Math.max(...kinds.map(q => q[1])), 0, 80); check('most brought upgrade, % of cheap raids (80 or less)', Math.max(...picks.map(q => q[1])), 0, 80);
    console.log('way ' + f1(avg(all.map(q => q.way))) + ', of it on your ground ' + f1(avg(all.map(q => q.inside))) + ', gates ' + f1(avg(all.map(q => q.gates))) + ', evidence ' + f1(avg(all.map(q => q.start))) + '; upgrades by raid 4: ' + f1(avg(all.filter(q => q.raid === 3).map(q => q.power.length))) + '; crew by raid 4: ' + f1(avg(all.filter(q => q.raid === 3).map(q => q.crew.length))) + '; pieces that stand on for the next raid ' + f1(avg(all.map(q => q.standing))));
  },
  choice: rows => { const by = {}; rows.forEach(q => { (by[q.want] = by[q.want] || []).push(q); }); const m = {}; Object.keys(by).forEach(w => { const l = by[w], all = [].concat(...l.map(q => q.raids)).filter(q => q.raid); m[w] = { lost: avg(l.map(q => q.lost)), up: avg(l.map(q => q.power)), ground: avg(l.map(q => q.ground)), crew: avg(l.map(q => q.crew)) }; console.log(w.padEnd(12) + ' HQ lost ' + f1(m[w].lost) + ', upgrades won ' + f1(m[w].up) + ', blocks at the end ' + f1(m[w].ground) + ' of ' + f1(avg(l.map(q => q.first))) + ', operatives ' + f1(m[w].crew) + '; raids 2-4: HARD ' + f1(share(all, q => q.hard)) + '%, clean ' + f1(share(all, q => q.clean)) + '%'); }); const h = m.hard, n = m.normal; check('always HARD against always NORMAL, HQ apart (3 or less)', Math.abs(h.lost - n.lost), 0, 3); check('HARD ahead in upgrades', h.up - n.up, 0.01, 99); check('HARD ahead in blocks', h.ground - n.ground, 0.01, 99); const c = rows.filter(q => q.raids.every(x => x.clean)); console.log('campaigns with four clean raids: ' + c.length + ', blocks ' + f1(avg(c.map(q => q.first))) + ' to ' + f1(avg(c.map(q => q.ground)))); if (c.length) check('of them with more ground than at the start, %', share(c, q => q.ground > q.first), 90, 100); },
  pairs: rows => { [1, 2, 3].forEach(r => [false, true].forEach(h => { const l = rows.filter(q => q.raid === r && q.hard === h); console.log('raid ' + (r + 1) + (h ? ' HARD  ' : ' NORMAL') + ' clean ' + f1(share(l, q => q.clean)) + '%, ' + f1(avg(l.map(q => q.cost))) + ' HQ, ' + f1(avg(l.map(q => q.left))) + ' left, holder lost ' + f1(share(l, q => q.gone)) + '%; plain ' + f1(avg(l.map(q => q.plain))) + ' HQ'); })); const a = rows.filter(q => q.hard), b = rows.filter(q => !q.hard); console.log('HARD is clean ' + (share(a, q => q.clean) / share(b, q => q.clean)).toFixed(2) + ' as often, and costs ' + (avg(a.map(q => q.cost)) / avg(b.map(q => q.cost))).toFixed(2) + ' times the HQ'); },
  loss: rows => { const f = l => avg(rows.filter(q => q.lose === l).map(q => q.cost)); console.log('raids 2 to 4: ' + f1(f(false)) + ' HQ with the whole crew, ' + f1(f(true)) + ' with one lost after raid 1'); check('what losing an operative costs over the raids that follow, HQ (2 or more)', f(true) - f(false), 2, 99); },
  builds: rows => { const l = Object.keys(BUILD).map(b => { const q = rows.filter(r => r.build === b); return { b, cost: avg(q.map(r => r.cost)), left: avg(q.map(r => r.left)), clean: share(q, r => r.clean), steps: avg(q.map(r => r.steps)) }; }); console.log('build      HQ lost in a HARD raid 4   left  clean%  steps'); l.forEach(q => console.log(q.b.padEnd(10), f1(q.cost).padStart(9), f1(q.left).padStart(21), f1(q.clean).padStart(7), f1(q.steps).padStart(6))); const c = l.filter(q => q.b !== 'none').map(q => q.cost).sort((a, b) => a - b); check('third best build behind the best, HQ (3 or less)', c[2] - c[0], 0, 3); check('worst build behind the best, HQ', c[c.length - 1] - c[0], 0, 3); },
  styles: rows => {
    const styles = EASY, top = q => { const v = Math.max(...styles.map(k => q.by[k])); return styles.filter(k => q.by[k] >= v); }, alone = {}, part = {}; styles.forEach(k => { alone[k] = part[k] = 0; }); rows.forEach(q => { const t = top(q); t.forEach(k => { part[k] += 1 / t.length; }); if (t.length === 1) alone[t[0]]++; }); console.log(rows.length + ' rounds. Best plan, ties shared: ' + styles.map(k => k + ' ' + f1(100 * part[k] / rows.length) + '%').join(', ')); console.log('alone at the top: ' + styles.map(k => k + ' ' + f1(100 * alone[k] / rows.length) + '%').join(', ') + '; steps it lasts on average: ' + styles.map(k => k + ' ' + f1(avg(rows.map(q => q.by[k])))).join(', '));
    check('one corridor, bunch and spring best or level with the best, % of rounds (55 or less)', share(rows, q => top(q).includes('recipe')), 0, 55); const win = share(rows, q => q.keep > q.place), tie = share(rows, q => q.keep === q.place); console.log('holding one of each back: better in ' + f1(win) + '%, level in ' + f1(tie) + '%, by ' + f1(avg(rows.map(q => q.keep - q.place))) + ' steps on average'); console.log('holding back, level ones half: ' + f1(win + tie / 2) + '%'); [0, 1, 2].forEach(i => { const l = rows.filter(q => q.round === i); console.log('  round ' + (i + 1) + ': corridor ' + f1(share(l, q => top(q).includes('recipe'))) + '%, holding back ' + f1(share(l, q => q.keep > q.place) + share(l, q => q.keep === q.place) / 2) + '%'); });
  },
  stack: rows => { const a = b => rows.filter(q => q.bot === b), l = b => avg(a(b).map(q => q.lost)); console.log('HQ lost over four raids: spending as you go ' + f1(l('careful')) + ', everything in round 3 ' + f1(l('stack'))); check('what stacking for round 3 gains over a campaign, HQ (1 or less)', l('careful') - l('stack'), -99, 1); console.log('raids in which stacking was better by more than 1 HQ: ' + f1(100 * avg([].concat(...a('careful').map(q => { const o = a('stack').find(x => x.seed === q.seed); return q.raids.map((v, i) => v - o.raids[i] > 1 ? 1 : 0); })))) + '%'); },
  blocks: rows => { const b = rows.filter(q => q.v !== undefined), z = rows.filter(q => q.bare !== undefined); [0, 1, 2].forEach(i => console.log('  round ' + (i + 1) + ': ' + f1(avg(b.filter(q => q.round === i).map(q => q.v))) + ' steps from ' + f1(avg(b.filter(q => q.round === i).map(q => q.n))) + ' roadblocks')); check('steps three roadblocks buy in a round (3 or more)', avg(b.map(q => q.v)), 3, 99); check('raid 1 with traps but no roadblock, HQ (2-4)', avg(z.map(q => q.bare)), 2, 4); console.log('raid 1 with nothing placed at all: ' + f1(avg(z.map(q => q.idle))) + ' HQ'); },
  crew: rows => {
    const K = S.CLASSES, best = q => { const v = Math.min(...Object.values(q.left)); return Object.keys(q.left).filter(k => q.left[k] <= v); }, inn = i => avg(rows.map(q => { const b = best(q); return 100 * b.filter(k => k.includes(i)).length / b.length; })); console.log('left on average by crew: ' + Object.keys(rows[0].left).map(k => [...k].map(i => K[i][0]).join('') + ' ' + f1(avg(rows.map(q => q.left[k])))).join(', '));
    K.forEach((k, i) => check(k + ' in the best crew of three, ties shared, % (15 or more)', inn(i), 15, 100)); K.forEach(k => console.log(k + ' holding the site: ' + f1(avg(rows.map(q => q.hold[k]))) + ' left, best or level in ' + f1(share(rows, q => q.hold[k] <= Math.min(...Object.values(q.hold)))) + '%'));
  },
  upgrades: rows => S.POWERS.map(k => ({ k, v: avg(rows.map(q => q.none - q[k])) })).sort((a, b) => b.v - a.v).forEach(q => console.log(q.k.padEnd(10), f1(q.v) + ' evidence saved')),
  ground: rows => { const m = {}; [2, 3, 5].forEach(n => { const l = rows.filter(q => q.n === n); m[n] = avg(l.map(q => q.cost)); console.log(n + ' sites held: ' + f1(avg(l.map(q => q.blocks))) + ' blocks, ' + f1(avg(l.map(q => q.inside))) + ' blocks of the way on your ground, ' + f1(avg(l.map(q => q.gates))) + ' gates in reach, raid 3 costs the careful bot ' + f1(m[n]) + ' HQ (' + f1(avg(l.map(q => q.left))) + ' left), the plain bot ' + f1(avg(l.map(q => q.plain)))); }); check('five sites against two save the careful bot, HQ in one raid (1.5 or more)', m[2] - m[5], 1.5, 99); const g = rows.filter(q => q.gain); console.log(g.length + ' next raids with a netrun that adds 4 or more own blocks on their way over another, ' + f1(avg(g.map(q => q.gain))) + ' on average; ' + f1(avg(g.map(q => q.left))) + ' left without them'); check('those blocks cut what is left by (3 or more)', avg(g.map(q => q.save)), 3, 99); console.log('and save ' + f1(avg(g.map(q => q.hq))) + ' HQ'); }
};

function main() {
  const job = process.argv[2], arg = {}; for (let i = 3; i < process.argv.length; i += 2) arg[process.argv[i].slice(2)] = process.argv[i + 1]; const a = Object.assign({ bots: 'plain,careful', from: 1, deals: 60, jobs: 4, set: '{}' }, arg); if (!JOBS[job]) { console.log('node bal.js ' + Object.keys(JOBS).join('|')); return; }
  const jobs = Math.min(4, +a.jobs), rows = [], t0 = Date.now(), todo = Array.from({ length: +a.deals }, (_, i) => +a.from + i); let open = jobs;
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']), next = () => { if (todo.length) p.send({ job, a, seed: todo.shift() }); else p.disconnect(); }; p.on('message', m => { rows.push(...m); next(); }); p.on('exit', code => { if (code) console.log('a worker failed'); if (!--open) { rows.sort((x, y) => x.seed - y.seed); console.log(job + ', seeds ' + a.from + '-' + (+a.from + +a.deals - 1) + (a.set !== '{}' ? ', ' + a.set : '') + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); REPORT[job](rows); } }); next(); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.assign(L, JSON.parse(m.a.set)); process.send([].concat(JOBS[m.job](m.seed, m.a))); }); else main(); }
module.exports = { play, campaign, BUILD, PLANS, lay, late, stretchOf, planBlocks, setTraps, evenly, rollout, hold, greedy, catches, bestPlan, bestDrive, rand };
