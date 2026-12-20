// Bots and feel checks for Mock S, version 3. Every run splits over at most 4 processes.
// node bal.js campaigns [--bots plain,careful] [--from 1] [--deals 60] [--netruns 0]   four raids in a row: HQ lost, stops, kinds and picks in cheap raids
// node bal.js builds    [--from 1] [--deals 60]     raid 4 with each ready-made build: HQ lost
// node bal.js recipe    [--from 1] [--deals 60]     every round of a careful campaign from the same streets: which plan is best
// node bal.js driver    [--from 1] [--deals 60]     round 1 of raid 3 without traps: nothing, three fixed roadblocks, the moved one
// --set '{"LOUD": 6}' tries other numbers.
// walk: nothing. plain: places on the way they take, springs whatever catches 2 or more, never packs a prize. careful: tries several plans, springs a trap when waiting
// would not make it buy more, packs prizes only with evidence to spare, takes a loan or a card when it pays.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'), L = S.LEVERS, BIG = 999;
/** Builds round one piece of gear, five picks each. */
const BUILD = {
  none: [], crowd: ['CROWD', 'FURNACE', 'JAM2', 'FOAM2', 'DARK2'], loner: ['LONER', 'ORDERS2', 'FOAM2', 'TINKER', 'WELDER'], chain: ['CHAIN', 'ORDERS2', 'TINKER', 'DARK2', 'FOAM2'],
  deadend: ['NOWAY', 'ORDERS2', 'FIRE2', 'TINKER', 'JAM2'], streets: ['DRIVER', 'WELDER', 'FIRE2', 'PACKER', 'NOWAY']
};
const WISH = ['TINKER', 'ORDERS2', 'CHAIN', 'WELDER', 'FOAM2', 'JAM2', 'LONER', 'FIRE2', 'FURNACE', 'DRIVER', 'CROWD', 'DARK2', 'NOWAY', 'PACKER'];
const rand = seed => { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const street = (m, a, b) => m.adj[a].find(l => l.to === b).e;

// ---- planning ----
/** The part of a way that can still be planned and lies in this round. */
function stretchOf(s, ns) { const m = S.mapOf(s), end = s.round < m.lines.length ? m.lines[s.round] : 0; return ns.filter(n => n !== m.exit && S.ahead(s, n) && m.rest[n] >= end - 1); }
const leader = s => S.front(s);
/** Roadblocks one after the other, each where the first unit loses most; as good, where most units still share the way. */
function planBlocks(s, n, together) {
  const m = S.mapOf(s), sum = () => { const a = S.arrivals(s); let v = S.eta(s) * 1000; S.live(s).forEach(u => { v += a[u.id]; }); return v + (together ? together * 1000 * shared(s) : 0); };
  for (let k = 0; k < n && s.stock.blocks > 0; k++) {
    const u = leader(s); if (!u) return; const r = S.route(s, u), on = new Set(stretchOf(s, r)), list = []; r.forEach((x, i) => { if (i && on.has(r[i - 1]) && (on.has(x) || x === m.exit)) list.push(street(m, r[i - 1], x)); }); let b = -1, v = sum() + 200;
    for (const e of list) { if (S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b < 0) return; S.block(s, b);
  }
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

// ---- springing ----
const tried = (s, x) => { const c = S.copy(s); S.spring(c, x); return c; }, worth = s => S.eta(s) + s.extra;
/** What can be sprung now: traps, and the street features just ahead of the first unit. */
function options(s) {
  const o = s.traps.map(t => ({ trap: t.n })), u = leader(s), m = S.mapOf(s); if (u && m.features.length) { const r = S.route(s, u).slice(0, 4), es = r.slice(1).map((n, i) => street(m, r[i], n)); m.features.forEach(f => { if (es.includes(f.edges[0]) && !S.spent(s, f)) o.push({ feature: f.i }); }); } return o.filter(x => !S.why(s, x));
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
function rollout(s, policy, span) { const c = S.copy(s); if (c.phase === 'plan') S.start(c); c.ev = BIG; c.ghost = true; const t0 = c.steps, r0 = c.round, x0 = c.extra; let late = 0; for (let g = 0; g < 90 && c.phase === 'run'; g++) { if (c.round > r0 && ++late > (span || 3)) break; policy(c); S.step(c); } return c.steps - t0 + c.extra - x0 + (c.phase === 'run' ? S.eta(c) : 0); }

// ---- whole plans, for the comparison of styles ----
const PLANS = {
  // version 2's recipe: roadblocks that keep one way for all, traps close together on it, sprung on the bunch
  recipe: (s, r) => { planBlocks(s, s.stock.blocks, 0.5); const u = leader(s), w = stretchOf(s, S.route(s, u)), i = Math.max(0, Math.floor(w.length * 0.55)); setTraps(s, w.slice(i).concat(w.slice(0, i).reverse()), shuffle(kindsLeft(s), r)); },
  spread: (s, r) => { planBlocks(s, s.stock.blocks, 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, s.stock.traps), shuffle(kindsLeft(s), r)); },
  // traps beside and beyond the way, for the units that get sent round
  flank: (s, r) => { planBlocks(s, 1, 0); randomTraps(s, r, s.stock.traps); planBlocks(s, s.stock.blocks, 0); },
  // one roadblock and one trap are kept for a later round
  save: (s, r) => { planBlocks(s, Math.max(1, s.stock.blocks - 1), 0); const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, evenly(w, s.stock.traps - 1), shuffle(kindsLeft(s), r)); },
  // no detours now: every roadblock is kept, the traps do the work early
  early: (s, r) => { const w = stretchOf(s, S.route(s, leader(s))); setTraps(s, w.slice(1, 1 + 2 * s.stock.traps).filter((_, i) => i % 2 === 0), shuffle(kindsLeft(s), r)); }
};
const saved = s => ({ blocks: s.placed.blocks.slice(), traps: s.traps.filter(t => s.placed.traps.includes(t.n)) }), lay = (s, p) => { p.blocks.forEach(e => S.block(s, e)); p.traps.forEach(t => S.trap(s, t.n, t.kind)); };
/** What is still in hand is worth something later, when there is a later. */
const inHand = s => s.round < L.ROUNDS - 1 ? 1.2 * s.stock.traps + 0.8 * s.stock.blocks : 0;
/** The best of some plans by playing this round out. Leaves it on the streets and returns {v, style, by}. */
function bestPlan(s, r, tries) {
  let best = null; const by = {}; for (const style of Object.keys(PLANS)) for (let i = 0; i < tries; i++) { PLANS[style](s, r); const v = rollout(s, hold) + inHand(s); if (!(by[style] >= v)) by[style] = v; if (!best || v > best.v) best = { v, style, plan: saved(s) }; wipe(s); } lay(s, best.plan); return { v: best.v, style: best.style, by };
}

// ---- a raid ----
/** Plays one raid for a bot and returns its numbers. opts: look(s): called on every plan (for the comparison). */
function play(bot, s, seed, opts) {
  const r = rand(seed * 977 + 5), o = { stops: 0, idle: 0, fires: {}, bought: {}, loans: [], packed: 0, rounds: [], styles: [] }, careful = bot === 'careful', look = (opts || {}).look, kindOf = x => x.trap !== undefined ? s.traps.find(t => t.n === x.trap).kind : S.mapOf(s).features[x.feature].type, tally = (x, b) => { const k = kindOf(x); o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; };
  for (let g = 0; g < 400 && s.phase !== 'done'; g++) {
    if (s.phase === 'hack') { S.hack(s, careful && seed % 2 ? 'loud' : 'quiet'); continue; }
    if (s.phase === 'loan') {
      let k = null; if (careful) { const quick = x => { const c = S.copy(s), q = rand(seed * 31 + s.round); S.loan(c, x); let v = 0; for (let i = 0; i < 2; i++) { PLANS.spread(c, q); v = Math.max(v, rollout(c, greedy) + inHand(c)); wipe(c); } return v; }, base = quick(null); let v = 1; s.offer.forEach(x => { const y = quick(x) - base - S.LOANS[x].price; if (y > v) { v = y; k = x; } }); } S.loan(s, k); if (k) o.loans.push(k); continue;
    }
    if (s.phase === 'plan') {
      if (look) look(s, r); if (careful) o.styles.push(bestPlan(s, r, 3).style); else if (bot === 'plain') { const m = S.mapOf(s), u = leader(s), n = s.stock.blocks; for (let i = 0; i < n; i++) { const w = stretchOf(s, S.route(s, u)), q = w[Math.floor((i + 0.5) * w.length / n)], w2 = S.route(s, u), j = w2.indexOf(q); if (j >= 0 && j + 1 < w2.length) S.block(s, street(m, q, w2[j + 1])); } setTraps(s, evenly(stretchOf(s, S.route(s, u)), s.stock.traps), shuffle(kindsLeft(s), r)); }
      S.start(s); S.tell(s, S.news(s)); continue;
    }
    if (careful) {
      hold(s, tally); if (s.phase !== 'run') break; crew(s, o);
      if (!s.sacrificed && s.cards.length && s.round === L.ROUNDS - 1 && S.eta(s) <= 2 && s.ev > S.eta(s)) { const e = S.eta(s), q = s.cards.map(k => { const c = S.copy(s); if (S.sacrifice(c, k).err) return { k, v: -1 }; return { k, v: k === 'OVERCLOCK' ? Math.min(L.CARD_FAST, S.eta(c)) : k === 'REWIRE' ? rollout(c, greedy) - e : S.eta(c) - e }; }).sort((a, b) => b.v - a.v)[0]; if (q.v > 0) { S.sacrifice(s, q.k); o.card = q.k; } }
      if (s.stretch) { const t = S.eta(s) + s.traps.length, i = s.prizes.findIndex(p => p.got < p.need); if (s.loot < 0 && i >= 0 && s.ev + s.prizes[i].need - s.prizes[i].got <= t) { S.loot(s, i); o.packed++; } else if (s.loot >= 0 && s.ev > t + 2) S.loot(s, s.loot); }
    } else if (bot === 'plain') { if (o.halted) catches(2)(s, tally); }
    if (s.phase !== 'run') break; const ev = S.step(s); o.halted = S.halt(s, ev).length > 0; if (ev.some(e => e.type === 'line')) { o.stops++; o.lines = (o.lines || 0) + 1; } if (o.halted) { o.stops++; const e = worth(s), c = S.ready(s).some(x => !S.why(s, x) && worth(tried(s, x)) > e) || s.stretch && s.prizes.some(p => p.got < p.need); if (!c) o.idle++; }
  }
  o.rounds = s.marks.slice(); o.steps = s.steps; o.left = s.ev; o.cost = S.hqCost(s.ev); o.clean = s.result.clean; o.haul = s.haul.length; return o;
}
/** TINKER and DRIVER, used when they buy something. */
function crew(s, o) {
  if (S.has(s, 'TINKER') && !s.rearmed && s.fired.length) { const on = new Set([].concat(...S.onMap(s).map(u => S.route(s, u).slice(0, 8)))), t = s.fired.slice().reverse().find(q => on.has(q.n) && !s.traps.some(z => z.n === q.n)); if (t && !S.rearm(s, t.n)) o.fires.TINKER = (o.fires.TINKER || 0) + 1; }
  if (S.has(s, 'DRIVER') && !s.moved && s.blocks.length && s.steps % 2 === 0) { const b = bestDrive(s); if (b && b.v >= 2 && !S.drive(s, b.e, b.to)) o.fires.DRIVER = (o.fires.DRIVER || 0) + 1; }
}
/** The move of a roadblock that buys most now: {e, to, v}, or null. */
function bestDrive(s) { const m = S.mapOf(s), u = leader(s); if (!u) return null; const r = S.route(s, u), e0 = S.eta(s); let b = null; for (let i = 1; i < Math.min(r.length, 14); i++) { const to = street(m, r[i - 1], r[i]); for (const e of s.blocks) { const c = S.copy(s); if (S.drive(c, e, to)) continue; const v = S.eta(c) - e0; if (!b || v > b.v) b = { e, to, v }; } } return b; }

// ---- four raids in a row ----
function campaign(bot, seed, netruns, look) {
  const c = S.newCampaign(seed, false), r = rand(seed * 131 + 7), out = []; let total = 0, net = 0;
  while (c.phase !== 'end') {
    if (c.phase === 'pick') { const k = bot === 'careful' ? c.offer.slice().sort((a, b) => WISH.indexOf(a) - WISH.indexOf(b))[0] : c.offer[Math.floor(r() * c.offer.length)], worst = c.power.slice().sort((a, b) => WISH.indexOf(b) - WISH.indexOf(a))[0]; if (c.power.length >= L.MAX_PICKS && WISH.indexOf(k) > WISH.indexOf(worst)) S.pick(c, null); else S.pick(c, k, worst); continue; }
    const q = play(bot, c.s, seed * 10 + c.raid, { look }); q.raid = c.raid; q.power = c.s.power.slice(); q.bot = bot; q.seed = seed; out.push(q); total += q.cost; S.closeRaid(c); net += c.net; if (!netruns) { c.hq = Math.max(1, L.HQ - total); if (c.phase === 'end' && c.raid < L.RAIDS) { c.phase = 'pick'; c.picks = 1 + q.haul; S.offerPicks(c); } }
  } return { bot, seed, raids: out, lost: total, net, hq: c.hq };
}

// ---- jobs ----
const JOBS = {
  campaigns: (seed, a) => a.bots.split(',').map(b => campaign(b, seed, +a.netruns)),
  builds: seed => Object.keys(BUILD).map(b => { const id = S.raidSeed(seed, 3), s = S.newRaid(id, { raid: 3, power: BUILD[b] }), q = play('careful', s, id); return { build: b, seed, cost: q.cost, left: q.left, clean: q.clean, steps: q.steps, haul: q.haul }; }),
  recipe: seed => { const rows = []; campaign('careful', seed, 0, (s, r) => { const by = bestPlan(s, r, 3).by; wipe(s); rows.push({ seed, raid: s.raid, round: s.round, by }); }); return rows; },
  driver: seed => {
    const id = S.raidSeed(seed, 2), fresh = p => { const s = S.newRaid(id, { raid: 2, power: p }); S.hack(s, 'quiet'); S.loan(s, null); s.ghost = true; s.ev = BIG; return s; }, go = (s, move) => { S.start(s); let k = 0; while (s.phase === 'run' && s.round === 0 && k++ < 90) { if (move && !s.moved) move(s); S.step(s); } return s.steps; };
    const none = go(fresh([])), a = fresh([]); planBlocks(a, 3, 0); const plan = a.placed.blocks.slice(), fixed = go(a); let best = fixed;
    // the driver's best moment: every step of the round, with the move that buys most then
    for (let t = 0; t < 14; t++) { const s = fresh(['DRIVER']); plan.forEach(e => S.block(s, e)); best = Math.max(best, go(s, q => { if (q.steps === t) { const b = bestDrive(q); if (b && b.v > 0) S.drive(q, b.e, b.to); } })); } return [{ seed, none, fixed, driver: best }];
  }
};
const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), f1 = x => x.toFixed(1), check = (n, v, lo, hi) => console.log((v >= lo && v <= hi ? 'MET    ' : 'MISSED ') + n + ': ' + f1(v));
const REPORT = {
  campaigns: rows => {
    console.log('bot        HQ lost in four raids (least-most)   by raid               clean%  stops  idle%  steps  round ends       haul'); const by = {}; rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
    Object.keys(by).forEach(b => { const l = by[b], all = [].concat(...l.map(q => q.raids)), lost = l.map(q => q.lost), sum = k => all.reduce((a, q) => a + q[k], 0); console.log(b.padEnd(10), (f1(avg(lost)) + ' (' + Math.min(...lost) + '-' + Math.max(...lost) + ')').padEnd(36), [0, 1, 2, 3].map(i => f1(avg(all.filter(q => q.raid === i).map(q => q.cost)))).join(' / ').padEnd(22), f1(100 * avg(all.map(q => q.clean ? 1 : 0))).padStart(5), f1(sum('stops') / all.length).padStart(6), f1(100 * sum('idle') / Math.max(1, sum('stops'))).padStart(6), f1(avg(all.map(q => q.steps))).padStart(6), ' ', [0, 1].map(i => f1(avg(all.filter(q => q.rounds.length > i).map(q => q.rounds[i])))).join(' / ').padEnd(14), f1(avg(all.map(q => q.haul)))); });
    if (by.plain) check('plain bot, HQ lost over four raids (12-20)', avg(by.plain.map(q => q.lost)), 12, 20); if (!by.careful) return; const all = [].concat(...by.careful.map(q => q.raids)), cheap = all.filter(q => q.cost <= 2), share = (l, get) => 100 * avg(l.map(q => get(q) ? 1 : 0));
    check('careful bot, HQ lost over four raids (3-9)', avg(by.careful.map(q => q.lost)), 3, 9); console.log('of the stops, round lines: ' + f1(avg(all.map(q => q.lines || 0))) + ' a raid'); check('RUN stops a raid, careful (14-20)', avg(all.map(q => q.stops)), 14, 20); check('stops with nothing worth doing, % (25 or less)', 100 * all.reduce((a, q) => a + q.idle, 0) / all.reduce((a, q) => a + q.stops, 0), 0, 25);
    const kinds = S.KINDS.map(k => [k, share(cheap, q => q.fires[k])]), picks = S.POWERS.map(k => [k, share(cheap.filter(q => q.raid > 0), q => q.power.includes(k))]); console.log('cheap raids (2 HQ or less): ' + cheap.length + ' of ' + all.length + '; traps sprung in them: ' + kinds.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', ')); console.log('picks brought to them: ' + picks.map(q => q[0] + ' ' + f1(q[1]) + '%').join(', '));
    const acts = {}; all.forEach(q => Object.keys(q.fires).forEach(k => { const a = acts[k] = acts[k] || [0, 0]; a[0] += q.fires[k]; a[1] += q.bought[k] || 0; })); console.log('sprung a raid, steps bought each: ' + Object.keys(acts).map(k => k + ' ' + f1(acts[k][0] / all.length) + ' x ' + f1(acts[k][1] / acts[k][0])).join(', ')); console.log('loans: ' + Object.keys(S.LOANS).map(k => k + ' ' + f1(share(all, q => q.loans.includes(k))) + '%').join(', ') + '; prizes packed a raid ' + f1(avg(all.map(q => q.packed))) + '; a card burned in ' + f1(share(all, q => q.card)) + '%');
    check('most used trap kind, % of cheap raids (80 or less)', Math.max(...kinds.map(q => q[1])), 0, 80); check('most brought pick, % of cheap raids (80 or less)', Math.max(...picks.map(q => q[1])), 0, 80);
  },
  builds: rows => { const l = Object.keys(BUILD).map(b => { const q = rows.filter(r => r.build === b); return { b, cost: avg(q.map(r => r.cost)), left: avg(q.map(r => r.left)), clean: 100 * avg(q.map(r => r.clean ? 1 : 0)), steps: avg(q.map(r => r.steps)), haul: avg(q.map(r => r.haul)) }; }); console.log('build      HQ lost in raid 4   left  clean%  steps  haul'); l.forEach(q => console.log(q.b.padEnd(10), f1(q.cost).padStart(9), f1(q.left).padStart(14), f1(q.clean).padStart(7), f1(q.steps).padStart(6), f1(q.haul).padStart(5))); const c = l.filter(q => q.b !== 'none').map(q => q.cost).sort((a, b) => a - b); check('third best build behind the best, HQ (3 or less)', c[2] - c[0], 0, 3); check('worst build behind the best, HQ', c[c.length - 1] - c[0], 0, 3); },
  recipe: rows => { const styles = Object.keys(PLANS), top = q => { const v = Math.max(...styles.map(k => q.by[k])); return styles.filter(k => q.by[k] >= v); }, alone = {}, part = {}; styles.forEach(k => { alone[k] = part[k] = 0; }); rows.forEach(q => { const t = top(q); t.forEach(k => { part[k] += 1 / t.length; }); if (t.length === 1) alone[t[0]]++; }); console.log(rows.length + ' rounds. Best plan, ties shared: ' + styles.map(k => k + ' ' + f1(100 * part[k] / rows.length) + '%').join(', ')); console.log('alone at the top: ' + styles.map(k => k + ' ' + f1(100 * alone[k] / rows.length) + '%').join(', ') + '; steps it lasts on average: ' + styles.map(k => k + ' ' + f1(avg(rows.map(q => q.by[k])))).join(', ')); const any = 100 * avg(rows.map(q => top(q).includes('recipe') ? 1 : 0)); check('recipe best or level with the best, % of rounds (60 or less)', any, 0, 60); [0, 1, 2].forEach(i => console.log('  round ' + (i + 1) + ': recipe best or level in ' + f1(100 * avg(rows.filter(q => q.round === i).map(q => top(q).includes('recipe') ? 1 : 0))) + '%')); },
  driver: rows => { const a = k => avg(rows.map(q => q[k])); console.log('round 1 lasts, steps: nothing ' + f1(a('none')) + ', three fixed ' + f1(a('fixed')) + ', one of them moved ' + f1(a('driver')) + '; the move beats the fixed ones by 4 or more in ' + rows.filter(q => q.driver >= q.fixed + 4).length + ' of ' + rows.length); check('what the move adds to three fixed ones (version 2: 5.6; the aim of under 12 against 9.8 is under 2.2)', a('driver') - a('fixed'), 0, 2.2); }
};

function main() {
  const job = process.argv[2], arg = {}; for (let i = 3; i < process.argv.length; i += 2) arg[process.argv[i].slice(2)] = process.argv[i + 1]; const a = Object.assign({ bots: 'plain,careful', from: 1, deals: 60, jobs: 4, netruns: 0, set: '{}' }, arg); if (!JOBS[job]) { console.log('node bal.js ' + Object.keys(JOBS).join('|')); return; }
  const jobs = Math.min(4, +a.jobs), rows = [], t0 = Date.now(), todo = Array.from({ length: +a.deals }, (_, i) => +a.from + i); let open = jobs;
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']), next = () => { if (todo.length) p.send({ job, a, seed: todo.shift() }); else p.disconnect(); }; p.on('message', m => { rows.push(...m); next(); }); p.on('exit', code => { if (code) console.log('a worker failed'); if (!--open) { rows.sort((x, y) => x.seed - y.seed); console.log(job + ', seeds ' + a.from + '-' + (+a.from + +a.deals - 1) + (a.set !== '{}' ? ', ' + a.set : '') + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); REPORT[job](rows); } }); next(); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.assign(L, JSON.parse(m.a.set)); process.send([].concat(JOBS[m.job](m.seed, m.a))); }); else main(); }
module.exports = { play, campaign, BUILD, PLANS, planBlocks, setTraps, evenly, stretchOf, rollout, hold, greedy, catches, bestPlan, bestDrive, rand };
