// Bots and feel checks for Mock S. Usage: node bal.js [--raid 1] [--from 1] [--deals 60] [--jobs 3] [--bots greedy,look] [--build none|picks|crowd|...|JAM2,CROWD] [--set '{"BRIDGE":4}']
// walk: nothing. blocks: roadblocks only. contact: springs as soon as something is in reach. greedy: springs whatever buys time now, most first. hold: springs a trap
// only when waiting would not make it buy more. look: tries several plans and looks ahead through the stage (a narrow beam). contact, greedy and hold play one shared plan.
// timed: the shared plan too, but looks ahead to spring at the right moment, and again every 4 steps.
// early: the plan and loans of look, but everything sprung at first contact.
// asTRUCK, asBIKE, asCOMMANDER: timed, planning and springing as if that unit were a plain trooper.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'); const L = S.LEVERS;
const BOTS = ['walk', 'blocks', 'contact', 'greedy', 'hold', 'timed', 'look', 'early', 'noloan', 'cards', 'asTRUCK', 'asBIKE', 'asCOMMANDER'], USUAL = ['walk', 'blocks', 'contact', 'greedy', 'hold', 'look'];
const STRONG = { look: {}, early: { early: true }, noloan: { noloan: true }, cards: { cards: true } };
/** Builds round one piece of gear, six picks each; the first is what a player would look for first. picks: the same wish list met with what is really offered. */
const BUILD = {
  none: [], crowd: ['CROWD', 'DARK2', 'JAM2', 'FOAM2', 'TINKER', 'WELDER'], loner: ['LONER', 'ORDERS2', 'FOAM2', 'TINKER', 'WELDER', 'JAM2'], chain: ['CHAIN', 'ORDERS2', 'TINKER', 'DARK2', 'FOAM2', 'WELDER'],
  deadend: ['NOWAY', 'ORDERS2', 'FIRE2', 'TINKER', 'WELDER', 'JAM2'], furnace: ['FURNACE', 'JAM2', 'DARK2', 'FOAM2', 'TINKER', 'WELDER']
};
const WISH = ['TINKER', 'ORDERS2', 'CHAIN', 'WELDER', 'FOAM2', 'JAM2', 'FIRE2', 'FURNACE', 'LONER', 'DARK2', 'NOWAY', 'CROWD', 'DRIVER', 'PACKER'];
/** What a player brings to this raid with the given build. picks: JUMP_PICKS a raid, the best one on the wish list each time it is offered. */
function bring(build, seed, raid) { if (BUILD[build]) return BUILD[build]; if (build !== 'picks') return build.split('+'); const c = { seed, raid: 0, power: [], offer: [] }; for (c.raid = 1; c.raid <= raid; c.raid++) for (let i = 0; i < L.JUMP_PICKS; i++) { S.offerPicks(c); c.power.push(c.offer.slice().sort((a, b) => WISH.indexOf(a) - WISH.indexOf(b))[0]); } return c.power; }

// ---- planning ----
function rand(seed) { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
/** How many corners everyone passes. */
function shared(s) { const w = S.live(s).map(u => S.route(s, u)); return w[0].filter(n => w.every(x => x.includes(n))).length; }
/** Roadblocks one after the other, each where the route gets longest; then one more look at each. together > 0 also likes corners the whole column passes. */
function planBlocks(s, together) {
  const m = S.mapOf(s), n = S.limits(s).blocks, ways = truck => { const p = S.planner(s, truck ? 'T' : 'F'), memo = {}; return (function go(x) { if (x === m.exit) return 1; if (memo[x] === undefined) { memo[x] = 0; m.adj[x].forEach(l => { if (!s.blocks.includes(l.e) && !(truck && m.edges[l.e].kind === 'alley') && p.at(l.to, 0) === p.at(x, 0) - 1) memo[x] += go(l.to); }); } return memo[x]; })(m.entry); };
  const near = () => { const on = new Set(); S.live(s).forEach(u => { const r = S.route(s, u); r.forEach((x, i) => { if (i) on.add(m.adj[r[i - 1]].find(l => l.to === x).e); }); }); return [...on].sort((a, b) => a - b); };
  // longer is better; as long, fewer ways of that length is better
  const sum = () => { const a = S.arrivals(s); return S.eta(s) * 1000 + S.live(s).reduce((t, u) => t + a[u.id], 0) - 20 * Math.min(40, ways(false)) + (together ? together * 1000 * shared(s) : 0); };
  const add = () => { let b = -1, v = sum(); for (const e of near()) { if (s.blocks.includes(e) || S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b >= 0) S.block(s, b); return b >= 0; };
  while (s.blocks.length < n && add()); for (let k = 0; k < 2; k++) for (const e of s.blocks.slice()) { S.block(s, e); if (!add()) S.block(s, e); }
}
/** The shared plan: traps evenly along the way of whoever gets there first, on the corners most of them pass; FOAM one corner beside it when there is one. */
function planTraps(s) {
  const m = S.mapOf(s), a = S.arrivals(s), us = S.live(s), lead = us.slice().sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0], r = S.route(s, lead), ways = us.map(u => S.route(s, u)), pass = x => ways.filter(w => w.includes(x)).length, kinds = [], n = S.limits(s).traps; for (let i = 0; i < 3; i++) S.KINDS.forEach(k => { if (s.kit[k] > i) kinds.push(k); });
  const ok = r.filter(x => !m.lead.includes(x)), spots = ok.slice(0, -1).filter(x => pass(x) >= us.length * 0.8), on = spots.length >= n ? spots : ok.slice(0, -1);
  for (let i = 0; i < n && i < kinds.length; i++) { let at = on[Math.round((on.length - 1) * i / Math.max(1, n - 1))]; if (kinds[i] === 'FOAM') { const side = m.adj[at].find(l => !ways.some(w => w.includes(l.to)) && !m.lead.includes(l.to) && l.to !== m.exit); if (side) at = side.to; } if (s.traps.some(t => t.n === at)) at = on.concat(r).find(x => !m.lead.includes(x) && x !== m.exit && !s.traps.some(t => t.n === x)); S.trap(s, at, kinds[i]); }
}
/** A random plan near the route. */
function randomTraps(s, r) {
  const m = S.mapOf(s), w = S.route(s, S.live(s)[0]), spots = new Set(w); w.forEach(n => m.adj[n].forEach(l => { if (r() < 0.4) spots.add(l.to); })); const at = [...spots].filter(n => !m.lead.includes(n) && n !== m.exit), kinds = []; S.KINDS.forEach(k => { for (let i = 0; i < s.kit[k]; i++) kinds.push(k); });
  while (s.traps.length < S.limits(s).traps && at.length && kinds.length) S.trap(s, at.splice(Math.floor(r() * at.length), 1)[0], kinds.splice(Math.floor(r() * kinds.length), 1)[0]);
}

/** The plan contact, greedy and hold all play: the best of 24 for the first and the last of them together. */
function sharedPlan(s, r) {
  let best = null; for (const tog of s.stage ? [0, 0.4] : [0]) { s.blocks = []; s.traps = []; planBlocks(s, tog); const blocks = s.blocks; for (let i = 0; i < 12; i++) { s.traps = []; if (i) randomTraps(s, r); else planTraps(s); const v = rollout(s, contact) + rollout(s, hold); if (!best || v > best.v) best = { v, blocks, traps: s.traps.slice() }; } }
  s.blocks = best.blocks; s.traps = best.traps.map(t => Object.assign({}, t)); s.undo = [];
}

// ---- springing ----
const WORTH = { JAM: s => S.trapLen(s, 'JAM'), FOAM: s => S.trapLen(s, 'FOAM'), ORDERS: s => 2 * S.trapLen(s, 'ORDERS') - 1, FIRE: s => S.trapLen(s, 'FIRE') - 1, DARK: s => S.trapLen(s, 'DARK') / 2 };
const worth = (s, x) => x.trap !== undefined ? WORTH[s.traps.find(t => t.n === x.trap).kind](s) : S.mapOf(s).features[x.feature].type === 'BRIDGE' ? S.bridgeLen(s) - 1 : 3;
function act(s, x) { if (x.rearm !== undefined) S.rearm(s, x.rearm); else if (x.drive) S.drive(s, x.drive[0], x.drive[1]); else S.spring(s, x); }
function tried(s, x) { const c = S.copy(s); act(c, x); return c; }
/** How good things stand: steps to come, and what gear has burned on top. */
const worthNow = s => S.eta(s) + s.extra;
/** First contact: anything that has someone on it, or that the one in front is about to walk into. */
const contact = s => { const u = S.front(s), l = u && u.n >= 0 && !u.hold && !u.back && S.planner(s, S.cls(u)).next(u.n, 0); S.ready(s).forEach(x => { if (s.phase !== 'run' || S.why(s, x)) return; const t = x.trap !== undefined && s.traps.find(q => q.n === x.trap); if (t ? S.caught(s, t).length || l && (t.kind === 'JAM' || t.kind === 'FIRE') && S.reach(s, t).includes(l.to) : l && S.mapOf(s).features[x.feature].edges.includes(l.e)) S.spring(s, x); }); };
function greedy(s) { for (;;) { const e = worthNow(s); let b = null, v = 0; for (const x of S.ready(s)) { if (S.why(s, x)) continue; const g = worthNow(tried(s, x)) - e; if (g > v) { v = g; b = x; } } if (!b) return; S.spring(s, b); } }
/** Holds fire: springs a trap only when waiting up to five more steps would not make that same trap buy more. */
function hold(s) {
  for (;;) {
    const list = S.ready(s), gain = c => { const e = worthNow(c); return list.map(x => S.why(c, x) ? 0 : worthNow(tried(c, x)) - e); }, now = gain(s); if (!now.some(g => g > 0)) return;
    const later = list.map(() => 0); let c = S.copy(s); c.ev = 999; for (let k = 0; k < 5; k++) { S.step(c); if (c.phase !== 'run') break; gain(c).forEach((g, i) => { if (g > later[i]) later[i] = g; }); }
    let b = -1; list.forEach((x, i) => { if (now[i] > 0 && now[i] >= later[i] && (b < 0 || now[i] > now[b])) b = i; }); if (b < 0) return; S.spring(s, list[b]);
  }
}
const POLICY = { walk: () => {}, blocks: () => {}, contact, greedy, hold };
/** Plays the stage out with a policy and returns the steps it lasted. */
function rollout(s, policy) { const c = S.copy(s); if (c.phase === 'plan') S.start(c); c.ev = 999; let g = 0; while (c.phase === 'run' && g++ < 150) { policy(c); S.step(c); } return c.stageSteps + c.extra; }

/** A narrow beam through the stage: at every step spring nothing, one thing, or one thing after another. Returns {steps, acts by step}. */
function beam(s, width) {
  let cur = [{ c: S.copy(s), acts: [] }], best = null; cur[0].c.ev = 999; const key = c => c.units.map(u => u.out ? 'x' : u.n + '.' + u.wait + '.' + u.hold + '.' + u.back + '.' + u.cut).join() + '|' + c.traps.map(t => t.n + (t.found ? 'f' : '')).join() + '|' + c.used.join() + JSON.stringify(c.closedN) + JSON.stringify(c.closedE) + c.dark.length + '/' + c.foam.length + '/' + c.blocks.join() + (c.rearmed ? 'r' : '') + (S.has(c, 'CHAIN') ? Math.min(3, c.steps - c.last) : '');
  /** Everything a player could do now. */
  const options = c => { const o = S.ready(c).filter(x => !S.why(c, x)); if (S.has(c, 'TINKER') && !c.rearmed) c.fired.forEach(t => o.push({ rearm: t.n })); if (S.has(c, 'DRIVER') && !c.moved) { const u = S.front(c), l = u.n >= 0 && !u.hold && !u.back && S.planner(c, S.cls(u)).next(u.n, 0); if (l) c.blocks.forEach(e => { if (e !== l.e && !S.drive(S.copy(c), e, l.e)) o.push({ drive: [e, l.e] }); }); } return o; };
  for (let t = 0; t < 120 && cur.length; t++) {
    const seen = new Map();
    for (const q of cur) { let fr = [{ c: q.c, acts: q.acts }]; for (let depth = 0; depth < 3 && fr.length; depth++) { const nx = []; for (const f of fr) { add(seen, f); if (f.c.phase === 'run') for (const x of options(f.c)) nx.push({ c: tried(f.c, x), acts: f.acts.concat({ t, x }) }); } nx.forEach(f => { f.v = value(f.c); }); nx.sort((a, b) => b.v - a.v); fr = nx.slice(0, 4); } fr.forEach(f => add(seen, f)); }
    cur = [...seen.values()].sort((a, b) => b.v - a.v).slice(0, width); const nx = [];
    for (const q of cur) { const c = S.copy(q.c); S.step(c); if (c.phase !== 'run') { const v = c.stageSteps + c.extra; if (!best || v > best.steps) best = { steps: v, acts: q.acts }; } else nx.push({ c, acts: q.acts }); }
    cur = nx;
  }
  return best;
  function add(seen, f) { const k = key(f.c); if (!seen.has(k)) { if (f.v === undefined) f.v = value(f.c); seen.set(k, f); } }
}
/** How long the stage will last if nothing more is sprung, and a part of what is still set ahead of them. */
function value(c) { const a = S.eta(c); if (c.phase !== 'run') return c.stageSteps + c.extra; const us = S.onMap(c), ahead = new Set(); us.forEach(u => S.route(c, u).forEach(n => ahead.add(n))); let v = c.stageSteps + c.extra + a; if (S.has(c, 'TINKER') && !c.rearmed) v += 2; for (const x of S.ready(c)) { if (x.trap !== undefined) { const t = c.traps.find(q => q.n === x.trap); if (S.reach(c, t).some(n => ahead.has(n))) v += 0.6 * worth(c, x); } else if (S.mapOf(c).features[x.feature].edges.some(e => ahead.has(S.mapOf(c).edges[e].a) && ahead.has(S.mapOf(c).edges[e].b))) v += 0.6 * worth(c, x); } return v; }

function strongPlan(s, r, tries) {
  const all = []; for (const tog of s.stage ? [0, 0.4] : [0]) { s.blocks = []; s.traps = []; planBlocks(s, tog); const blocks = s.blocks; for (let i = 0; i < tries; i++) { s.traps = []; if (i) randomTraps(s, r); else planTraps(s); all.push({ blocks, traps: s.traps.slice(), v: rollout(s, hold) }); } } all.sort((a, b) => b.v - a.v);
  let best = null; for (const p of all.slice(0, 3)) { s.blocks = p.blocks; s.traps = p.traps.map(t => Object.assign({}, t)); const c = S.copy(s); S.start(c); const b = beam(c, 5); if (!best || b.steps > best.b.steps) best = { b, traps: p.traps, blocks: p.blocks }; } s.traps = best.traps.map(t => Object.assign({}, t)); s.blocks = best.blocks; return best.b;
}

// ---- a raid ----
/** Plays one raid and returns its numbers. seed: the campaign; raid: 0 to 3. */
function play(bot, seed, raid, build) {
  const power = bring(build || 'none', seed, raid || 0), s = S.newRaid(seed * 10 + (raid || 0), { raid: raid || 0, power }), r = rand(seed * 977 + 5), st = STRONG[bot], o = { bot, seed, power, stages: [], stops: 0, idle: 0, early: 0, fires: {}, bought: {}, loans: [], gear: {} }; S.hack(s, seed % 2 ? 'quiet' : 'loud');
  // what the bot believes: as it is, or one kind of unit taken for a trooper
  const blind = bot.startsWith('as') ? bot.slice(2) : null, think = q => { const c = S.copy(q); if (blind) c.units.forEach(u => { if (u.kind === blind) { u.kind = 'TROOPER'; u.smash = null; } }); return c; };
  while (s.phase !== 'done') {
    let acts = null; const again = bot === 'timed' || blind;
    if (st) {
      const quick = k => { const c = S.copy(s), rr = rand(seed * 31 + s.stage); S.loan(c, k); planBlocks(c); const bl = c.blocks; let v = 0; for (let i = 0; i < 8; i++) { c.traps = []; c.blocks = bl.slice(); randomTraps(c, rr); v = Math.max(v, rollout(c, hold)); } return v; };
      let pick = null; if (!st.noloan) { const base = quick(null); let v = 0; for (const k of s.offer) { const g = (quick(k) - base) * S.LOANS[k].stages - S.LOANS[k].price; if (g > v) { v = g; pick = k; } } } S.loan(s, pick); if (pick) o.loans.push(pick); acts = strongPlan(s, r, 24).acts; if (st.early) acts = null;
    } else { S.loan(s, null); if (bot !== 'walk') { const c = think(s); if (bot === 'blocks') planBlocks(c); else sharedPlan(c, r); c.blocks.forEach(e => S.block(s, e)); s.traps = c.traps; } }
    S.start(s); S.tell(s, S.news(s)); let t = 0, ev = [];
    while (s.phase === 'run') {
      if (st && st.cards && !s.sacrificed && (s.stage === 2 || s.ev <= 12) && s.stretch) { const want = ['GHOST', 'OVERCLOCK', 'SPIKE', 'REWIRE', 'KILL'].find(k => s.cards.includes(k)); if (!S.sacrifice(s, want).err && want !== 'OVERCLOCK') acts = beam(s, 5).acts.map(a => ({ t: a.t + t, x: a.x })); }
      if (again && t % 4 === 0) acts = beam(think(s), 3).acts.map(a => ({ t: a.t + t, x: a.x }));
      if (acts) acts.filter(a => a.t === t).forEach(a => { if (s.phase !== 'run' || again && (a.x.rearm === undefined && !a.x.drive && S.why(s, a.x))) return; const k = kindOf(s, a.x), g = a.x.trap !== undefined ? S.power(s, s.traps.find(q => q.n === a.x.trap)).gear : [], e = worthNow(s); act(s, a.x); g.forEach(q => { o.gear[q] = (o.gear[q] || 0) + 1; }); tally(k, worthNow(s) - e); });
      else if (POLICY[bot] || st && st.early) { const f0 = s.fired.length, n0 = s.fired.length + s.used.length, e = worthNow(s); (POLICY[bot] || contact)(s); s.fired.slice(f0).forEach(q => tally(q.kind, (worthNow(s) - e) / Math.max(1, s.fired.length + s.used.length - n0))); }
      if (s.phase !== 'run') break; ev = S.step(s); t++;
      if (S.halt(s, ev).length) { o.stops++; const e = worthNow(s); if (!S.ready(s).some(x => !S.why(s, x) && worthNow(tried(s, x)) > e)) o.idle++; }
    }
    o.stages.push(s.stageSteps); if (s.phase === 'fall') { const keep = s.traps.slice().sort((a, b) => WORTH[b.kind](s) - WORTH[a.kind](s))[0]; S.fall(s, keep ? keep.n : null); }
  }
  o.steps = s.steps; o.left = s.ev; o.pct = 100 * S.burned(s) / S.total(s); o.clean = s.result.clean; o.units = S.SPECIAL.filter(k => s.units.some(u => u.kind === k)); return o;
  function tally(k, b) { o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; }
}
const kindOf = (s, x) => x.rearm !== undefined ? 'TINKER' : x.drive ? 'DRIVER' : x.trap !== undefined ? s.traps.find(t => t.n === x.trap).kind : S.mapOf(s).features[x.feature].type;

// ---- the table ----
function table(rows, raid) {
  const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), by = {}, f1 = x => x.toFixed(1); rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
  console.log('bot         burned%  clean%  left  steps  stage 1/2/3 (full stages)   stops  idle%');
  BOTS.filter(b => by[b]).forEach(b => { const l = by[b], sum = k => l.reduce((a, r) => a + r[k], 0), ps = [0, 1, 2].map(i => f1(avg(l.filter(r => r.stages.length > i && !(r.clean && i === r.stages.length - 1)).map(r => r.stages[i])))); console.log(b.padEnd(11), f1(avg(l.map(r => r.pct))).padStart(6), f1(100 * avg(l.map(r => r.clean ? 1 : 0))).padStart(7), f1(avg(l.map(r => r.left))).padStart(5), f1(avg(l.map(r => r.steps))).padStart(6), '  ' + ps.join(' / ').padEnd(26), f1(sum('stops') / l.length).padStart(5), (sum('stops') ? f1(100 * sum('idle') / sum('stops')) : '-').padStart(6)); });
  const look = by.look || [], good = look.filter(r => r.clean), share = (k, get) => f1(100 * avg(good.map(r => get(r, k) ? 1 : 0)));
  if (good.length) {
    const all = {}; let n = 0; look.forEach(r => Object.keys(r.fires).forEach(k => { const q = all[k] = all[k] || [0, 0]; q[0] += r.fires[k]; q[1] += r.bought[k]; n += r.fires[k]; })); console.log('sprung by look: ' + Object.keys(all).sort().map(k => k + ' ' + f1(100 * all[k][0] / n) + '% of acts, buys ' + f1(all[k][1] / all[k][0]) + ', in ' + share(k, (r, x) => r.fires[x]) + '% of clean raids').join('; '));
    console.log('loans in clean raids: ' + Object.keys(S.LOANS).map(k => k + ' ' + share(k, (r, x) => r.loans.includes(x)) + '%').join(', ')); const own = k => look.filter(r => r.power.includes(k)), gone = k => look.filter(r => !r.power.includes(k)), cl = l => l.length ? f1(100 * avg(l.map(r => r.clean ? 1 : 0))) : '-';
    const held = S.POWERS.filter(k => own(k).length && gone(k).length); if (held.length) console.log('picks (share of raids with it: clean with / without): ' + held.map(k => k + ' ' + f1(100 * own(k).length / look.length) + '%: ' + cl(own(k)) + ' / ' + cl(gone(k))).join(', ')); const g = {}; look.forEach(r => Object.keys(r.gear).forEach(k => { g[k] = (g[k] || 0) + r.gear[k]; })); if (Object.keys(g).length) console.log('gear at work, times a raid: ' + Object.keys(g).map(k => k + ' ' + f1(g[k] / look.length)).join(', '));
  }
  const a = b => by[b] ? avg(by[b].map(r => r.pct)) : NaN, check = (n, v, lo, hi) => { if (!isNaN(v)) console.log((v >= lo && v <= hi ? 'MET    ' : 'MISSED ') + n + ': ' + f1(v)); };
  if (look.length) { const most = (get, ks) => Math.max(...ks.map(k => 100 * avg(good.map(r => get(r, k) ? 1 : 0)))); check('look ahead, clean % (50-70)', 100 * avg(look.map(r => r.clean ? 1 : 0)), 50, 70); check('steps in a raid, look (45-70)', avg(look.map(r => r.steps)), 45, 70); check('RUN stops a raid, look (12-20)', avg(look.map(r => r.stops)), 12, 20); check('stops with nothing worth springing, % (under 25)', 100 * look.reduce((t, r) => t + r.idle, 0) / look.reduce((t, r) => t + r.stops, 0), 0, 25); if (good.length) { check('most used trap kind, % of clean raids (60 or less)', most((r, k) => r.fires[k], S.KINDS), 0, 60); check('most taken loan, % of clean raids (60 or less)', most((r, k) => r.loans.includes(k), Object.keys(S.LOANS)), 0, 60); } }
  check('hold minus contact, points (10+)', a('hold') - a('contact'), 10, 100); check('timed minus contact, points (10+)', a('timed') - a('contact'), 10, 100); check('look minus its own plan sprung at first contact, points (10+)', a('look') - a('early'), 10, 100);
  S.SPECIAL.forEach(k => { const l = by['as' + k]; if (!l || !by.timed) return; const ok = l.filter(r => r.units.includes(k)), ids = ok.map(r => r.seed), h = by.timed.filter(r => ids.includes(r.seed)); check('taking the ' + k + ' for a trooper costs, points (8+; ' + ids.length + ' raids)', avg(h.map(r => r.pct)) - avg(ok.map(r => r.pct)), 8, 100); });
}

function main() {
  const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i < 0 ? d : process.argv[i + 1]; }, from = +arg('from', 1), n = +arg('deals', 60), jobs = Math.min(3, +arg('jobs', 3)), raid = +arg('raid', 1), build = arg('build', 'none'), bots = arg('bots', USUAL.join()).split(','), set = arg('set', '{}'), rows = []; let open = jobs; const t0 = Date.now();
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']); p.send({ set, raid, build, work: [].concat(...bots.map(b => Array.from({ length: n }, (_, i) => [b, from + i]))).filter((_, i) => (i + Math.floor(i / n)) % jobs === j) }); p.on('message', m => rows.push(...m)); p.on('exit', () => { if (!--open) { rows.sort((a, b) => a.seed - b.seed); console.log('raid ' + raid + ', brings ' + build + ', deals ' + from + '-' + (from + n - 1) + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); table(rows); } }); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.assign(L, JSON.parse(m.set)); process.send(m.work.map(w => play(w[0], w[1], m.raid - 1, m.build)), () => process.exit(0)); }); else main(); }
module.exports = { play, bring, BUILD, planBlocks, planTraps, rollout, beam, hold, greedy, contact, strongPlan, sharedPlan };
