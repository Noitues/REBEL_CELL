// Bots and feel checks for Mock S, version 6. Every run splits over at most 4 processes.
// node bal.js campaigns [--bots nothing,plain,careful] [--from 1] [--deals 60]   four raids in a row: HQ and campaigns lost, clean by kind of raid, stops, good moments let go unnamed
// node bal.js choice    the careful bot when it always takes the HARD raid or always a NORMAL one
// node bal.js stay      STAY BEHIND: the same campaign with yes and with no, the HQ at 5 and at 24
// node bal.js sites     what each kind of site saves: every raid of a campaign again without it
// node bal.js kinds     netruns chosen by the kind of site against by blocks alone
// node bal.js builds    a HARD raid 4 with 12 random builds of four upgrades a seed, and with ready-made ones
// node bal.js upgrades  a HARD raid 4 with one upgrade alone
// node bal.js crew      one raid with every crew of three, and with every class holding the site
// node bal.js auto      by hand against by themselves
// All take --from and --deals (60). --set '{"HOLD": 6}' tries other numbers. All of them see only what the page shows.
// plain: places on the way they take, springs whatever catches 2 or more. careful: tries several plans (also some that hold one of each back), springs a trap when waiting would not make it buy more,
// places what it held when that buys most, burns a card when it pays, stays behind only when the HQ is nearly gone. Both lay about a third of their traps each round.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'), L = S.LEVERS, BIG = 999, ROUNDS = 3;
const WISH = S.WORTH, share3 = s => Math.min(s.stock.traps, Math.ceil(s.stock.traps / (s.auto ? 2 - Math.min(1, s.round) : ROUNDS - s.round))); // the traps are for the whole raid: about a third each round; those that spring by themselves early, they do it again
const hands = s => s.stock.blocks + s.market.left;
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
function setTraps(s, at, kinds) { let i = 0; for (const n of at) { if (i >= kinds.length || s.stock.traps < 1) return; if (S.trapsAt(s, n).length && !S.pairs(s, n, kinds[i])) continue; if (!S.trap(s, n, kinds[i])) i++; } }
const evenly = (l, n) => Array.from({ length: Math.min(n, l.length) }, (_, i) => l[Math.floor((i + 0.5) * l.length / Math.min(n, l.length))]);
function shuffle(l, r) { const o = l.slice(); for (let i = o.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)), t = o[i]; o[i] = o[j]; o[j] = t; } return o; }
/** A random plan on and beside the way. */
function randomTraps(s, r, n) { const m = S.mapOf(s), u = leader(s); if (!u) return; const way = stretchOf(s, S.route(s, u)), near = new Set(way); way.forEach(x => m.adj[x].forEach(l => { if (r() < 0.25) near.add(l.to); })); setTraps(s, shuffle([...near], r).slice(0, n + 2), shuffle(kindsLeft(s), r).slice(0, n)); }
const wipe = s => { while (!S.undo(s)); };
/** The plain bot's plan: roadblocks spread over the way, traps spread over what is left. hold: keep one of each back. */
function lay(s) { const m = S.mapOf(s), n = hands(s); for (let i = 0; i < n; i++) { const w2 = S.route(s, leader(s)), es = w2.slice(1).map((x, j) => street(m, w2[j], x)).filter(e => !S.canBlock(s, e)); if (!es.length) break; const e = es[Math.floor((i + 0.5) * es.length / n)]; S.block(s, e); } setTraps(s, evenly(stretchOf(s, S.route(s, leader(s))), share3(s)), shuffle(kindsLeft(s), rand(s.seed + s.round))); }

// ---- springing ----
const tried = (s, x) => { const c = S.copy(s); S.spring(c, x); return c; }, worth = s => S.eta(s);
/** What can be sprung now: traps, and the street features just ahead of the first unit. */
function options(s) {
  const o = [...new Set(s.traps.map(t => t.n))].map(n => ({ trap: n })), u = leader(s), m = S.mapOf(s); if (u && m.features.length) { const r = S.route(s, u).slice(0, 4), es = r.slice(1).map((n, i) => street(m, r[i], n)); m.features.forEach(f => { if (es.includes(f.edges[0]) && !S.spent(s, f)) o.push({ feature: f.i }); }); } return o.filter(x => !S.why(s, x));
}
/**
 * Places what was held back: the roadblock where it buys most, once that is 3 steps or the last good street is about to be passed; the trap just ahead of the biggest group.
 * One of each a round; more with LAST MINUTE.
 */
function late(s, tally) { const n = s.power.includes('MINUTE') ? 4 : 1; for (let i = 0; i < n; i++) { const was = s.placed.blocks.length + s.placed.traps.length; late1(s, tally); if (s.phase !== 'run' || s.placed.blocks.length + s.placed.traps.length === was) return; } }
function late1(s, tally) {
  if (s.phase !== 'run') return; const m = S.mapOf(s), u = leader(s); if (!u || u.n < 0) return; const last = s.round === ROUNDS - 1;
  if (S.handBlock(s) && !u.back && !u.hold) { const r = S.route(s, u).slice(0, 9), e0 = S.eta(s); let b = null; for (let i = 1; i < r.length; i++) { const e = street(m, r[i - 1], r[i]); if (S.canBlock(s, e)) continue; const was = s.blocks; s.blocks = was.concat(e).sort((x, y) => x - y); const v = S.eta(s) - e0; s.blocks = was; if (!b || v > b.v) b = { e, v, i }; } if (b && (b.v >= 3 || b.v > 0 && last && b.i <= 3)) { S.block(s, b.e); if (tally) tally('LATE BLOCK', b.v); } }
  if (s.phase === 'run' && S.handTrap(s)) { const r = S.route(s, u), on = S.onMap(s).filter(q => !q.back), i = r.findIndex((n, j) => j > 1 && !S.noTrap(s, n) && !S.trapsAt(s, n).length); if (i > 0 && i <= 4) { const n = r[i], near = on.filter(q => { const w = S.route(s, q).indexOf(n); return w >= 0 && w <= i + 2; }).length; if (near >= Math.min(3, on.length) || last && m.rest[u.n] <= 4) { const k = ['FOAM', 'ORDERS', 'JAM', 'FIRE', 'DARK'].find(q => s.kit[q] > 0); if (k && !S.trap(s, n, k) && tally) tally('LATE TRAP', 0); } } }
}
/** Springs a trap only when waiting up to four more steps would not make that same trap buy more. */
function hold(s, tally) {
  for (let g = 0; g < 6 && s.phase === 'run'; g++) {
    const e = worth(s), list = options(s).map(x => ({ x, now: worth(tried(s, x)) - e, later: 0 })).filter(q => q.now > 0); if (!list.length) return;
    const c = S.copy(s); c.ev = BIG; c.ghost = true; for (let k = 0; k < 4; k++) { S.step(c); if (c.phase !== 'run') break; const e1 = worth(c); list.forEach(q => { if (!S.why(c, q.x)) q.later = Math.max(q.later, worth(tried(c, q.x)) - e1); }); }
    const b = list.filter(q => q.now >= q.later).sort((p, q) => q.now - p.now)[0]; if (!b) return; if (tally) tally(b.x, b.now); S.spring(s, b.x); S.settle(s);
  }
}
/** Springs at once whatever buys time, most first. */
function greedy(s) { for (let g = 0; g < 6 && s.phase === 'run'; g++) { const e = worth(s), b = options(s).map(x => ({ x, v: worth(tried(s, x)) - e })).sort((p, q) => q.v - p.v)[0]; if (!b || b.v <= 0) return; S.spring(s, b.x); } }
/** Springs whatever catches n or more, and shuts what the first unit is about to walk into. */
const catches = n => (s, tally, o) => { for (const x of S.contact(s)) { if (s.phase !== 'run' || S.why(s, x)) continue; const now = x.trap === undefined ? BIG : S.catchAt(s, x.trap).length, shuts = x.trap !== undefined && S.trapsAt(s, x.trap).some(t => S.gateLike(s, t.kind)); if (now < n && !(shuts && !now)) continue; if (tally) tally(x, worth(tried(s, x)) - worth(s)); const e = S.eta(s), q = S.fire(s, x); if (o && s.phase === 'run' && S.eta(s) !== e + q.bought) o.wrong++; } };
/** Plays on with a policy to the next round line (or the end) and says how long the raid would last then: steps from now. */
function rollout(s, policy, span) { const c = S.copy(s); c.ev = BIG; c.ghost = true; if (c.phase === 'plan') S.start(c); const t0 = c.steps, r0 = c.round; let past = 0; for (let g = 0; g < 90 && c.phase === 'run'; g++) { if (c.round > r0 && ++past > (span || 3)) break; late(c); if (S.drives(c)) crew(c, { fires: {} }); policy(c); S.step(c); } return c.steps - t0 + (c.phase === 'run' ? S.eta(c) : 0); }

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
  // two traps to a corner (DOUBLE UP)
  pair: (s, r) => { planBlocks(s, hands(s), 0); const w = evenly(stretchOf(s, S.route(s, leader(s))), Math.ceil(share3(s) / 2) + 1), k = shuffle(kindsLeft(s), r); setTraps(s, [].concat(...w.map(n => [n, n, n])), k); },
  // no detours now: every roadblock is kept, the traps do the work early
  early: (s, r) => { const w = stretchOf(s, S.route(s, leader(s))), n = share3(s); setTraps(s, w.slice(1, 1 + 2 * n).filter((_, i) => i % 2 === 0), shuffle(kindsLeft(s), r).slice(0, n)); }
};
const saved = s => ({ blocks: s.placed.blocks.slice(), traps: s.placed.traps.slice() }), again = (s, p) => { p.blocks.forEach(e => S.block(s, e)); p.traps.forEach(t => S.trap(s, t.n, t.kind)); };
/** The best of some plans by playing this round out. Leaves it on the streets and returns {v, style}. */
function bestPlan(s, r, tries) {
  let best = null; for (const style of Object.keys(PLANS)) { if (style === 'pair' && !s.power.includes('DOUBLE')) continue; for (let i = 0; i < tries; i++) { PLANS[style](s, r); const v = rollout(s, hold); if (!best || v > best.v) best = { v, style, plan: saved(s) }; wipe(s); } } again(s, best.plan); return { v: best.v, style: best.style };
}
// ---- a raid ----
/** What a quick look says will be left: the raid played by the plain bot. */
function guess(s, who) { const c = S.copy(s); S.guard(c, who); play('plain', c, 1); return c.ev; }
/** The street or corner a thing to spring belongs to, as RUN names it. */
const idOf = x => x.trap !== undefined ? 't' + x.trap : 'f' + x.feature;
/**
 * Plays one raid for a bot and returns its numbers. bot 'nothing' places nothing and springs nothing. opts: stay: 'never', 'always' or (default) only when the HQ is nearly gone.
 * unnamed: a truck, bike or commander that walked under a ready container without RUN saying so, of special such cases. moments: {kind: [times springing it would have bought 3 steps or more and it was let go, of them RUN had said nothing]}.
 */
function play(bot, s, seed, opts) {
  const r = rand(seed * 977 + 5), a = opts || {}, o = { stops: 0, idle: 0, unnamed: 0, special: 0, wrong: 0, fires: {}, bought: {}, caught: {}, spots: [], moments: {}, outside: 0, played: [0, 0, 0] }, careful = bot === 'careful', kindOf = x => typeof x === 'string' ? x : x.trap !== undefined ? S.trapsAt(s, x.trap).map(t => t.kind).join('+') : S.mapOf(s).features[x.feature].type;
  const tally = (x, b) => { const k = kindOf(x); o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; if (x.trap !== undefined) { o.spots.push(S.mapOf(s).rest[x.trap]); o.caught[k] = (o.caught[k] || 0) + S.catchAt(s, x.trap).length; } if (typeof x !== 'string') { open.delete(idOf(x)); o.played[s.round]++; } };
  const open = new Map(), told = new Set(); let lines = [];
  /** Which things would buy 3 steps or more now, and which of those of the step before were let go. */
  const windows = () => {
    if (s.auto || a.quick) return; const e = S.eta(s), m = S.mapOf(s), next = new Set(S.onMap(s).map(u => (S.route(s, u).slice(0, 2)))  .filter(w => w.length > 1).map(w => street(m, w[0], w[1]))), now = new Map();
    S.ready(s).forEach(x => { if (x.feature !== undefined && !next.has(m.features[x.feature].edges[0]) || S.why(s, x)) return; const v = S.eta(tried(s, x)) - e; if (v >= 3) now.set(idOf(x), kindOf(x)); });
    open.forEach((k, id) => { if (now.has(id)) return; open.delete(id); const q = o.moments[k] = o.moments[k] || [0, 0]; q[0]++; if (!told.has(id)) q[1]++; told.delete(id); }); now.forEach((k, id) => { if (!open.has(id)) { open.set(id, k); if (!lines.some(w => w.x && idOf(w.x) === id)) told.delete(id); } });
  };
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'crew') { let who = s.crew[seed % s.crew.length].sign; /* the plain bot never uses these two skills; what they are worth is known by now */ if (careful && s.crew.length > 1) who = s.crew.map(q => ({ k: q.sign, v: guess(s, q.sign) - ({ FIXER: 2, GUNNER: 0.5 }[q.kind] || 0) })).sort((x, y) => x.v - y.v)[0].k; S.guard(s, who); continue; }
    if (s.phase === 'stay') { const c = S.choice(s), pays = c.leave.cost - c.stay.cost; o.asked = true; S.stay(s, a.stay === 'always' ? pays > 0 : a.stay === 'never' || bot === 'nothing' ? false : s.hq - c.leave.cost <= 3 && pays > 0); continue; }
    if (s.phase === 'plan') { if (careful) bestPlan(s, r, 3); else if (bot === 'plain') lay(s); S.start(s); if (s.phase !== 'run') continue; const n = S.news(s); lines = n; S.tell(s, n); n.forEach(w => w.x && told.add(idOf(w.x))); continue; }
    if (careful) {
      late(s, tally); hold(s, tally); if (s.phase !== 'run') continue; crew(s, o); if (s.phase !== 'run') continue;
      if (!s.sacrificed && s.cards.length && s.round === ROUNDS - 1 && S.eta(s) <= 2 && s.ev > S.eta(s)) { const e = S.eta(s), q = s.cards.map(k => { const c = S.copy(s); if (S.sacrifice(c, k).err) return { k, v: -1 }; return { k, v: k === 'OVERCLOCK' ? Math.min(L.CARD_FAST, S.eta(c)) : k === 'REWIRE' ? rollout(c, greedy) - e : S.eta(c) - e }; }).sort((x, y) => y.v - x.v)[0]; if (q.v > 0) { S.sacrifice(s, q.k); o.card = q.k; } }
    } else if (bot === 'plain' && o.halted) catches(2)(s, tally, o);
    if (s.phase !== 'run') continue; { const n = S.news(s); if (n.length) { S.tell(s, n); lines = lines.concat(n); o.stops++; } } /* what you did changed what there is to see: RUN says so before the first step */ lines.forEach(w => w.x && told.add(idOf(w.x))); windows();
    if (!a.quick) S.mapOf(s).features.forEach(f => { if (f.type !== 'OVERPASS' || S.spent(s, f) || s.blocks.includes(f.edges[0]) || S.why(s, { feature: f.i })) return; S.under(s, f.edges[0]).filter(u => S.SPECIAL.includes(u.kind) && !u.hold && !u.smash).forEach(u => { o.special++; if (!s.seen['under' + f.edges[0] + '/' + u.id]) o.unnamed++; }); });
    const ev = S.step(s); lines = S.halt(s, ev); o.halted = lines.length > 0; if (ev.some(e => e.type === 'line')) { o.stops++; o.lines = (o.lines || 0) + 1; } if (o.halted) { o.stops++; const e = worth(s), c = S.ready(s).some(x => !S.why(s, x) && worth(tried(s, x)) > e) || !!S.inHand(s); if (!c) o.idle++; }
  }
  return Object.assign(o, { rounds: s.marks.slice(), steps: s.steps, outside: s.outside, who: s.who, skill: s.skill, hard: s.hard, start: s.start, inside: s.streets.way - s.streets.out, gates: s.streets.gates.length, way: s.streets.way, units: s.units.length, sites: s.sites }, s.result);
}
/** The FIXER's and the POWER STATION's trap, and moved roadblocks, used when they buy something. */
function crew(s, o) {
  for (let k = 0; k < 3 && S.canAgain(s); k++) { const on = new Set([].concat(...S.onMap(s).map(u => S.route(s, u).slice(0, 8)))), n = S.sprungAt(s).filter(x => on.has(x)).pop(); if (n === undefined || S.rearm(s, n)) break; o.fires.REPAIR = (o.fires.REPAIR || 0) + 1; }
  for (let k = 0; k < 3 && s.phase === 'run' && s.moved < S.drives(s) && s.blocks.length; k++) { const b = bestDrive(s); if (!b || b.v < 2 || S.drive(s, b.e, b.to)) break; o.fires.MOVE = (o.fires.MOVE || 0) + 1; }
}
/** The move of a roadblock that buys most now: {e, to, v}, or null. */
function bestDrive(s) { const m = S.mapOf(s), u = leader(s); if (!u) return null; const r = S.route(s, u), e0 = S.eta(s); let b = null; for (let i = 1; i < Math.min(r.length, 14); i++) { const to = street(m, r[i - 1], r[i]); for (const e of s.blocks) { const c = S.copy(s); c.ghost = true; if (S.drive(c, e, to)) continue; const v = S.eta(c) - e0; if (!b || v > b.v) b = { e, to, v }; } } return b; }

// ---- four raids in a row ----
/** An upgrade by the wish list; with four it replaces the least wanted, or is left. */
const swapFor = (c, k) => { if (c.power.length < L.MAX_PICKS) return undefined; const worst = c.power.slice().sort((a, b) => WISH.indexOf(b) - WISH.indexOf(a))[0]; return WISH.indexOf(k) < WISH.indexOf(worst) ? worst : 'none'; };
/** What each kind of site saved in one raid where it could work, HQ (node bal.js sites). */
const KIND = { FREIGHT: 0.6, HARBOR: 0.3, MARKET: 0.6, POWER: 0.6, GARAGE: 0.6, RADIO: 0.3 };
const kindWorth = (c, i) => { const q = c.runs[i], have = c.held.filter(d => S.siteKind(c, d) === q.kind).length; return have >= L.SITE_MOST || S.preview(c, i).idle ? 0 : KIND[q.kind]; };
/** What a player sees in a netrun: their way through your ground, the blocks, the kind of site, the upgrade or the recruit, and the kind of raid it draws. want: 'hard', 'normal', 'blocks' or 'kind' look at that first. */
const worthRun = (c, i, want) => { const q = c.runs[i]; if (want === 'blocks') return q.size; if (want === 'kind') return 100 * kindWorth(c, i) + q.size; return 0.5 * S.preview(c, i).own + 0.12 * q.size + 2 * kindWorth(c, i) + (q.recruit ? 2.5 : q.power ? 0.2 * (WISH.length - WISH.indexOf(q.power)) : 0) + (want ? (q.hard === (want === 'hard') ? 99 : 0) : q.hard ? -1.5 : 0); };
/**
 * A campaign by one bot. The HQ is followed beside the campaign (hq, dead: the raid that took the last of it), and all four raids are played: the table is about what they cost.
 * opts: want: see worthRun; auto: traps spring by themselves; stay: see play; each(c): called before every raid; at: {raid, hq, yes}: at the first question to stay behind from that raid on, the HQ is set to hq and the answer is yes or no; then: the bot from there on.
 */
function campaign(bot, seed, opts) {
  const a = opts || {}, c = S.newCampaign(seed, false, a.auto), r = rand(seed * 131 + 7), out = [], first = S.blocksHeld(c); let total = 0, net = 0, hq = L.HQ, dead = -1, asked = -1, now = bot;
  while (c.phase !== 'end') {
    const careful = now === 'careful';
    if (c.phase === 'gain') { const k = careful ? c.offer.slice().sort((x, y) => WISH.indexOf(x) - WISH.indexOf(y))[0] : c.offer[Math.floor(r() * c.offer.length)], d = swapFor(c, k); S.pick(c, d === 'none' ? null : k, d); continue; }
    if (c.phase === 'map') { const i = careful || a.want ? c.runs.map((q, k) => ({ k, v: worthRun(c, k, a.want) })).sort((x, y) => y.v - x.v || x.k - y.k)[0].k : Math.floor(r() * c.runs.length), kind = c.runs[i].kind; c.hq = 99; S.run(c, i, c.runs[i].power ? swapFor(c, c.runs[i].power) : undefined); net += c.net; hq = Math.max(Math.min(1, hq), hq - c.net); out[out.length - 1].won = kind; continue; }
    if (a.each) a.each(c); c.s.hq = hq; let stay = a.stay; if (a.at && asked < 0) { stay = a.at.yes ? 'always' : 'never'; }
    const q = play(now, c.s, seed * 10 + c.raid, { stay, quick: a.quick }); if (a.at && asked < 0 && q.asked) { asked = c.raid; hq = a.at.hq; now = a.then || now; a.stay = 'never'; } q.raid = c.raid; q.power = c.s.power.slice(); q.bot = bot; q.seed = seed; q.crew = c.s.crew.map(x => x.kind); out.push(q); total += q.cost - q.back;
    hq -= q.cost; if (hq <= 0 && dead < 0) dead = c.raid; if (hq > 0) hq = Math.min(Math.max(hq, L.HQ), hq + q.back); c.hq = 99; S.closeRaid(c); q.held = S.blocksHeld(c); q.standing = c.standing.blocks.length + c.standing.traps.length;
  } return { bot, seed, raids: out, lost: total, net, hq, dead, asked, first, ground: S.blocksHeld(c), sites: c.held.length, crew: c.crew.length, power: out.reduce((n, q) => n + (q.raid < L.RAIDS - 1 ? q.up - q.drop : 0), 0) + out.length - 1, ups: c.power.length };
}

// ---- jobs ----
const solo = (seed, raid, o) => S.newRaid(S.raidSeed(seed, raid), Object.assign({ raid, world: seed }, o)), Q = { quick: true };
/** Ready-made builds: four upgrades and a crew that goes with them; the first holds the site. */
const BUILDS = {
  none: [['FIXER', 'SAPPER', 'GUNNER', 'HACKER']], glue: [['FIXER', 'SAPPER', 'SAPPER', 'GUNNER'], 'STICKY', 'DOUBLE', 'CHAIN', 'BURN'], sendback: [['FIXER', 'HACKER', 'GUNNER', 'HACKER'], 'PASS', 'DOOR', 'DOUBLE', 'BOOBY'],
  maze: [['SAPPER', 'SAPPER', 'GUNNER', 'HACKER'], 'LOOSE', 'BURN', 'NOMAN', 'DOUBLE'], ambush: [['SAPPER', 'GUNNER', 'HACKER', 'FIXER'], 'MINUTE', 'CRANE', 'DOUBLE', 'NOMAN'], night: [['HACKER', 'HACKER', 'SAPPER', 'FIXER'], 'NIGHT', 'CRANE', 'PASS', 'LOOSE']
};
const JOBS = {
  campaigns: (seed, a) => a.bots.split(',').map(b => campaign(b, seed)),
  choice: seed => ['hard', 'normal'].map(w => Object.assign(campaign('careful', seed, { want: w, quick: true }), { want: w })),
  auto: seed => [false, true].map(auto => Object.assign(campaign('careful', seed, { auto, quick: true }), { auto })),
  stay: seed => { const rows = []; [5, 24].forEach(hq => { const f = yes => campaign('plain', seed, { at: { hq, yes }, then: 'careful', quick: true, stay: 'never' }), n = f(false); if (n.asked < 0 || n.asked === L.RAIDS - 1) return; const y = f(true); rows.push({ seed, hq, no: n.hq, yes: y.hq, deadNo: n.dead >= 0, deadYes: y.dead >= 0 }); }); return rows; },
  sites: seed => { const rows = []; campaign('careful', seed, { quick: true, each: c => { const who = c.raid ? null : c.crew[0].sign, base = S.raidOf(c), n = play('careful', base, seed, Q); Object.keys(base.sites).forEach(k => { const idle = S.siteIdle(base, k), less = Object.assign({}, base.sites); less[k] = 0; if (idle) { rows.push({ seed, k, idle: true }); return; } const q = play('careful', S.raidOf(c, { sites: less }), seed, Q); rows.push({ seed, k, idle: false, left: q.left - n.left, hq: q.cost - q.back - n.cost + n.back }); }); } }); return rows; },
  kinds: seed => ['kind', 'blocks'].map(want => Object.assign(campaign('careful', seed, { want, quick: true }), { want })),
  builds: seed => { const r = rand(seed * 7 + 3), rows = Array.from({ length: 12 }, () => { const power = shuffle(S.POWERS, r).slice(0, L.MAX_PICKS).sort(), s = solo(seed, 3, { hard: true, power, crew: S.crewOf(['SAPPER', 'GUNNER', 'HACKER', 'FIXER']) }); S.guard(s, s.crew[seed % 4].sign); const q = play('careful', s, seed, Q); return { seed, power, left: q.left, cost: q.cost }; }); return rows.concat(Object.keys(BUILDS).map(b => { const s = solo(seed, 3, { hard: true, power: BUILDS[b].slice(1), crew: S.crewOf(BUILDS[b][0]) }); S.guard(s, s.crew[0].sign); const q = play('careful', s, s.seed, Q); return Object.assign({ build: b }, q, { seed }); })); },
  upgrades: seed => { const f = k => { const s = solo(seed, 3, { hard: true, who: 'MOTH', power: k ? [k] : [] }); return play('careful', s, seed, Q).left; }, q = { seed, none: f() }; S.POWERS.forEach(k => { q[k] = f(k); }); return [q]; },
  crew: seed => { const raid = 1 + seed % 3, K = S.CLASSES, q = { seed, raid, left: {}, hold: {} }; for (let a = 0; a < 4; a++) for (let b = a; b < 4; b++) for (let c = b; c < 4; c++) { if (a === c) continue; const s = solo(seed, raid, { hard: seed % 2 === 1, crew: S.crewOf([K[a], K[b], K[c]]) }), x = play('careful', s, s.seed, Q); q.left[[a, b, c].join('')] = x.left; } K.forEach(k => { const s = solo(seed, raid, { hard: seed % 2 === 1 }); S.guard(s, s.crew.find(z => z.kind === k).sign); q.hold[k] = play('careful', s, s.seed, Q).left; }); return q; }
};
const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), f1 = x => x.toFixed(1), say = (yes, text) => console.log((yes ? 'MET    ' : 'MISSED ') + text), check = (n, v, lo, hi) => say(v >= lo && v <= hi, n + ': ' + f1(v));
const share = (l, get) => 100 * avg(l.map(q => get(q) ? 1 : 0)), sums = (all, k) => { const o = {}; all.forEach(q => Object.keys(q[k]).forEach(x => { o[x] = (o[x] || 0) + q[k][x]; })); return o; };
const REPORT = {
  campaigns: rows => {
    console.log('bot        HQ lost in four raids (least-most)   by raid               clean%  campaigns lost%  stops  idle%  steps  round ends    ground first/last  operatives  upgrades won'); const by = {}; rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
    Object.keys(by).forEach(b => { const l = by[b], all = [].concat(...l.map(q => q.raids)), lost = l.map(q => q.lost), sum = k => all.reduce((a, q) => a + q[k], 0); console.log(b.padEnd(10), (f1(avg(lost)) + ' (' + Math.min(...lost) + '-' + Math.max(...lost) + ')').padEnd(36), [0, 1, 2, 3].map(i => f1(avg(all.filter(q => q.raid === i).map(q => q.cost - q.back)))).join(' / ').padEnd(22), f1(share(all, q => q.clean)).padStart(5), f1(share(l, q => q.dead >= 0)).padStart(12), f1(sum('stops') / all.length).padStart(10), f1(100 * sum('idle') / Math.max(1, sum('stops'))).padStart(6), f1(avg(all.map(q => q.steps))).padStart(6), ' ', [0, 1].map(i => f1(avg(all.filter(q => q.rounds.length > i).map(q => q.rounds[i])))).join(' / ').padEnd(12), (f1(avg(l.map(q => q.first))) + ' / ' + f1(avg(l.map(q => q.ground)))).padEnd(18), f1(avg(l.map(q => q.crew))).padStart(6), f1(avg(l.map(q => q.power))).padStart(12)); });
    const kind = l => [false, true].forEach(h => { const q = l.filter(x => x.hard === h); console.log('  ' + (h ? 'HARD  ' : 'NORMAL') + ' ' + q.length + ' raids: clean ' + f1(share(q, x => x.clean)) + '%, ' + f1(avg(q.map(x => x.cost))) + ' HQ, ' + f1(avg(q.map(x => x.left))) + ' left; bands from the worst ' + [0, 1, 2, 3, 4, 5].map(t => f1(share(q, x => x.band === t)) + '%').join(' ')); });
    if (by.nothing) check('placing nothing loses the campaign, % (95 or more)', share(by.nothing, q => q.dead >= 0), 95, 100); if (by.plain) { kind([].concat(...by.plain.map(q => q.raids))); check('plain bot loses the campaign, % (25-60)', share(by.plain, q => q.dead >= 0), 25, 60); } if (!by.careful) return;
    const all = [].concat(...by.careful.map(q => q.raids)), N = all.filter(q => !q.hard), H = all.filter(q => q.hard); kind(all); check('careful bot, HQ lost over four raids (6-12)', avg(by.careful.map(q => q.lost)), 6, 12); check('careful bot loses the campaign, % (5 or less)', share(by.careful, q => q.dead >= 0), 0, 5);
    const cn = share(N, q => q.clean), ch = share(H, q => q.clean); check('NORMAL raids clean, % (50-75)', cn, 50, 75); const r = ch / cn, x = avg(H.map(q => q.cost)) / avg(N.map(q => q.cost)); say(r >= 0.4 && r <= 0.6 || x >= 1.7 && x <= 2.4, 'HARD against NORMAL: clean ' + r.toFixed(2) + ' as often (0.4-0.6), or ' + x.toFixed(2) + ' times the HQ (1.7-2.4)'); check('HARD raids that take an operative, % (3-15)', share(H, q => q.gone), 3, 15);
    check('stops a raid (8-16)', avg(all.map(q => q.stops)), 8, 16); check('stops with nothing worth doing, % (20 or less)', 100 * all.reduce((a, q) => a + q.idle, 0) / all.reduce((a, q) => a + q.stops, 0), 0, 20); const both = [].concat(...rows.filter(q => q.bot !== 'nothing').map(q => q.raids)), sp = both.reduce((a, q) => a + q.special, 0), un = both.reduce((a, q) => a + q.unnamed, 0); check('a truck, bike or commander walks under a ready container unnamed, % of ' + sp + ' (under 5)', 100 * un / Math.max(1, sp), 0, 5); check('reports that were not what happened', both.reduce((a, q) => a + q.wrong, 0), 0, 0);
    Object.keys(by).filter(b => b !== 'nothing').forEach(b => { const m = {}; let n = 0; by[b].forEach(q => q.raids.forEach(z => { n++; Object.keys(z.moments).forEach(k => { m[k] = m[k] || [0, 0]; m[k][0] += z.moments[k][0]; m[k][1] += z.moments[k][1]; }); })); console.log('good moments let go (3 steps or more), ' + b + ', a raid, of them RUN had not named: ' + Object.keys(m).sort().map(k => k + ' ' + (m[k][0] / n).toFixed(2) + ', ' + (m[k][1] / n).toFixed(2)).join('; ')); });
    const picks = S.POWERS.map(k => [k, share(all.filter(q => q.raid > 1), q => q.power.includes(k))]), fires = sums(all, 'fires'), bought = sums(all, 'bought'), caught = sums(all, 'caught'); console.log('upgrades brought to raids 3 and 4: ' + picks.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', ')); console.log('used a raid, steps bought each, units caught: ' + Object.keys(fires).map(k => k + ' ' + f1(fires[k] / all.length) + ' x ' + f1((bought[k] || 0) / fires[k]) + (caught[k] ? ' (' + f1(caught[k] / fires[k]) + ')' : '')).join(', '));
    console.log('things sprung by round: ' + [0, 1, 2].map(i => f1(avg(all.map(q => q.played[i])))).join(' / ') + '; raids that reach round 3 ' + f1(share(all, q => q.rounds.length > 2)) + '%'); console.log('who held the site: ' + S.CLASSES.map(k => k + ' ' + f1(share(all, q => q.skill === k)) + '% (there in ' + f1(share(all, q => q.crew.includes(k))) + '%)').join(', ') + '; a card burned in ' + f1(share(all, q => q.card)) + '%; stayed behind in ' + f1(share(all, q => q.stayed)) + '%');
    console.log('way ' + f1(avg(all.map(q => q.way))) + ', of it on your ground ' + f1(avg(all.map(q => q.inside))) + ', gates ' + f1(avg(all.map(q => q.gates))) + ', evidence ' + f1(avg(all.map(q => q.start))) + '; upgrades by raid 4: ' + f1(avg(all.filter(q => q.raid === 3).map(q => q.power.length))) + '; units in raids 3 and 4 at most ' + Math.max(...all.filter(q => q.raid > 1).map(q => q.units)));
  },
  choice: rows => { const m = {}; ['hard', 'normal'].forEach(w => { const l = rows.filter(q => q.want === w), all = [].concat(...l.map(q => q.raids)).filter(q => q.raid); m[w] = { lost: avg(l.map(q => q.lost)), up: avg(l.map(q => q.power)), ground: avg(l.map(q => q.ground)) }; console.log(w.padEnd(8) + ' HQ lost ' + f1(m[w].lost) + ', campaigns lost ' + f1(share(l, q => q.dead >= 0)) + '%, upgrades won ' + f1(m[w].up) + ', blocks at the end ' + f1(m[w].ground) + ' of ' + f1(avg(l.map(q => q.first))) + ', operatives ' + f1(avg(l.map(q => q.crew))) + '; raids 2-4: HARD ' + f1(share(all, q => q.hard)) + '%, clean ' + f1(share(all, q => q.clean)) + '%'); }); check('always HARD against always NORMAL, HQ apart (4 or less)', Math.abs(m.hard.lost - m.normal.lost), 0, 4); check('HARD ahead in upgrades', m.hard.up - m.normal.up, 0.01, 99); check('HARD ahead in blocks', m.hard.ground - m.normal.ground, 0.01, 99); },
  auto: rows => { const f = a => rows.filter(q => q.auto === a), t = l => { const all = [].concat(...l.map(q => q.raids)); return f1(avg(l.map(q => q.lost))) + ' HQ, clean ' + f1(share(all, q => q.clean)) + '%, stops ' + f1(avg(all.map(q => q.stops))); }; console.log('by hand: ' + t(f(false)) + '; by themselves: ' + t(f(true))); check('by themselves against by hand, HQ apart over a campaign (3 or less)', avg(f(true).map(q => q.lost)) - avg(f(false).map(q => q.lost)), -3, 3); },
  stay: rows => [5, 24].forEach(h => { const l = rows.filter(q => q.hq === h), won = k => share(l, q => !q[k]), end = k => avg(l.map(q => Math.max(0, q[k]))); console.log('HQ ' + h + ', ' + l.length + ' times asked: leaving, the campaign is held in ' + f1(won('deadNo')) + '% and ends with HQ ' + f1(end('no')) + '; staying ' + f1(won('deadYes')) + '%, HQ ' + f1(end('yes'))); if (h < 7) say(won('deadYes') > won('deadNo'), 'staying pays with 6 HQ or less: held in ' + f1(won('deadYes') - won('deadNo')) + '% more'); else say(won('deadYes') <= won('deadNo') && end('yes') <= end('no'), 'staying does not pay with 20 HQ or more: ' + f1(end('yes') - end('no')) + ' HQ'); }),
  sites: rows => { const by = S.SITES.map(k => { const l = rows.filter(q => q.k === k), on = l.filter(q => !q.idle); return { k, idle: share(l, q => q.idle), n: on.length, left: avg(on.map(q => q.left)), hq: avg(on.map(q => q.hq)) }; }); by.forEach(q => console.log(S.SITE[q.k].name.padEnd(14) + ' nothing to do in ' + f1(q.idle).padStart(5) + '%; else saves ' + f1(q.left).padStart(4) + ' evidence, ' + q.hq.toFixed(2).padStart(5) + ' HQ a raid (' + q.n + ' raids)')); say(by.every(q => q.left > 0), 'every kind saves something where it can matter'); check('the best one, HQ a campaign of four raids (3 or less)', 4 * Math.max(...by.map(q => q.hq * (1 - q.idle / 100))), 0, 3); },
  kinds: rows => { const f = w => rows.filter(q => q.want === w), a = f('kind'), b = f('blocks'), d = a.map(q => b.find(x => x.seed === q.seed).lost - q.lost); console.log('HQ lost, netruns by kind ' + f1(avg(a.map(q => q.lost))) + ', by blocks ' + f1(avg(b.map(q => q.lost)))); const w = share(d, x => x > 0), l = share(d, x => x < 0); say(w >= 15 && l >= 15, 'by kind is better in ' + f1(w) + '% of campaigns and worse in ' + f1(l) + '%'); },
  builds: rows => {
    const free = rows.filter(q => !q.build), seeds = [...new Set(free.map(q => q.seed))], best = {}; S.POWERS.forEach(k => { best[k] = 0; }); seeds.forEach(i => { const l = free.filter(q => q.seed === i), v = Math.min(...l.map(q => q.left)), t = l.filter(q => q.left <= v); t.forEach(q => q.power.forEach(k => { best[k] += 100 / t.length / seeds.length; })); });
    console.log('in the best of 12 random builds of four, ties shared; evidence saved by having it: ' + S.POWERS.map(k => k + ' ' + f1(best[k]) + '% ' + f1(avg(free.filter(q => !q.power.includes(k)).map(q => q.left)) - avg(free.filter(q => q.power.includes(k)).map(q => q.left)))).join(', ')); check('most common upgrade in the best builds, % (60 or less)', Math.max(...Object.values(best)), 0, 60); check('rarest, % (10 or more)', Math.min(...Object.values(best)), 10, 100);
    const l = Object.keys(BUILDS).map(b => { const q = rows.filter(r => r.build === b), sp = [].concat(...q.map(r => r.spots)), fires = sums(q, 'fires'), n = q.length; return { b, cost: avg(q.map(r => r.cost - r.back)), left: avg(q.map(r => r.left)), clean: share(q, r => r.clean), spot: avg(sp), played: [0, 1, 2].map(i => avg(q.map(r => r.played[i]))), out: avg(q.map(r => r.outside)), fires: Object.keys(fires).sort((x, y) => fires[y] - fires[x]).slice(0, 5).map(k => k + ' ' + f1(fires[k] / n)).join(', ') }; });
    console.log('build      HQ in a HARD raid 4   left  clean%  blocks from the site  in the DMZ  sprung by round   most used'); l.forEach(q => console.log(q.b.padEnd(10), f1(q.cost).padStart(9), f1(q.left).padStart(16), f1(q.clean).padStart(7), f1(q.spot).padStart(12), f1(q.out).padStart(16), '      ' + q.played.map(f1).join(' / '), '  ' + q.fires)); const c = l.filter(q => q.b !== 'none').map(q => q.cost).sort((a, b) => a - b); check('third best build behind the best, HQ (3 or less)', c[2] - c[0], 0, 3);
  },
  crew: rows => {
    const K = S.CLASSES, best = q => { const v = Math.min(...Object.values(q.left)); return Object.keys(q.left).filter(k => q.left[k] <= v); }, inn = i => avg(rows.map(q => { const b = best(q); return 100 * b.filter(k => k.includes(i)).length / b.length; })); console.log('left on average by crew: ' + Object.keys(rows[0].left).map(k => [...k].map(i => K[i][0]).join('') + ' ' + f1(avg(rows.map(q => q.left[k])))).join(', '));
    const top = k => avg(rows.map(q => { const v = Math.min(...Object.values(q.hold)), t = K.filter(x => q.hold[x] <= v); return t.includes(k) ? 100 / t.length : 0; })); K.forEach((k, i) => check(k + ' in the best crew of three, ties shared, % (15 or more)', inn(i), 15, 100)); K.forEach(k => console.log(k + ' holding the site: ' + f1(avg(rows.map(q => q.hold[k]))) + ' left, best in ' + f1(top(k)) + '%, ties shared')); check('FIXER best holder, % (50 or less)', top('FIXER'), 0, 50);
  },
  upgrades: rows => S.POWERS.map(k => ({ k, v: avg(rows.map(q => q.none - q[k])), w: share(rows, q => q[k] < q.none), l: share(rows, q => q[k] > q.none) })).sort((a, b) => b.v - a.v).forEach(q => console.log(q.k.padEnd(10), f1(q.v).padStart(5) + ' evidence saved alone; better in ' + f1(q.w) + '%, worse in ' + f1(q.l) + '%'))
};

function main() {
  const job = process.argv[2], arg = {}; for (let i = 3; i < process.argv.length; i += 2) arg[process.argv[i].slice(2)] = process.argv[i + 1]; const a = Object.assign({ bots: 'nothing,plain,careful', from: 1, deals: 60, jobs: 4, set: '{}' }, arg); if (!JOBS[job]) { console.log('node bal.js ' + Object.keys(JOBS).join('|')); return; }
  const jobs = Math.min(4, +a.jobs), rows = [], t0 = Date.now(), todo = Array.from({ length: +a.deals }, (_, i) => +a.from + i); let open = jobs;
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']), next = () => { if (todo.length) p.send({ job, a, seed: todo.shift() }); else p.disconnect(); }; p.on('message', m => { rows.push(...m); next(); }); p.on('exit', code => { if (code) console.log('a worker failed'); if (!--open) { rows.sort((x, y) => x.seed - y.seed); console.log(job + ', seeds ' + a.from + '-' + (+a.from + +a.deals - 1) + (a.set !== '{}' ? ', ' + a.set : '') + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); REPORT[job](rows); } }); next(); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.assign(L, JSON.parse(m.a.set)); process.send([].concat(JOBS[m.job](m.seed, m.a))); }); else main(); }
module.exports = { play, campaign, PLANS, lay, late, stretchOf, planBlocks, setTraps, evenly, rollout, hold, greedy, catches, bestPlan, bestDrive, rand };
