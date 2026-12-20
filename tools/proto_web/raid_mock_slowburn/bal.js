// Bots and feel checks for Mock S. Usage: node bal.js [--from 1] [--deals 60] [--jobs 3] [--bots greedy,look] [--set '{"BRIDGE":4}']
// walk: nothing. blocks: roadblocks only. contact: springs at first contact. greedy: springs whatever buys time now, most first. hold: springs a trap
// only when waiting would not make it buy more. look: tries several plans and looks ahead through the stage (a narrow beam). contact, greedy and hold play one shared plan.
'use strict';
const S = require('./sim.js'), { fork } = require('child_process'); const L = S.LEVERS;
const BOTS = ['walk', 'blocks', 'contact', 'greedy', 'hold', 'look', 'noloan', 'cards'];
const STRONG = { look: {}, noloan: { noloan: true }, cards: { cards: true } };

// ---- planning ----
function rand(seed) { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), a | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
/** How many corners everyone passes. */
function shared(s) { const w = S.live(s).map(u => S.route(s, u)); return w[0].filter(n => w.every(x => x.includes(n))).length; }
/** Roadblocks one after the other, each where the route gets longest; then one more look at each. together > 0 also likes corners the whole column passes. */
function planBlocks(s, together) {
  const m = S.mapOf(s), n = S.limits(s).blocks, ways = truck => { const p = S.planner(s, truck), memo = {}; return (function go(x) { if (x === m.exit) return 1; if (memo[x] === undefined) { memo[x] = 0; m.adj[x].forEach(l => { if (!s.blocks.includes(l.e) && !(truck && m.edges[l.e].kind === 'alley') && p.at(l.to, 0) === p.at(x, 0) - 1) memo[x] += go(l.to); }); } return memo[x]; })(m.entry); };
  const near = () => { const on = new Set(); S.live(s).forEach(u => { const r = S.route(s, u); r.forEach((x, i) => { if (i) on.add(m.adj[r[i - 1]].find(l => l.to === x).e); }); }); return [...on].sort((a, b) => a - b); };
  // longer is better; as long, fewer ways of that length is better
  const sum = () => { const a = S.arrivals(s); return S.eta(s) * 1000 + S.live(s).reduce((t, u) => t + a[u.id], 0) - 20 * Math.min(40, ways(false)) + (together ? together * 1000 * shared(s) : 0); };
  const add = () => { let b = -1, v = sum(); for (const e of near()) { if (s.blocks.includes(e) || S.block(s, e)) continue; const w = sum(); if (w > v) { v = w; b = e; } S.block(s, e); } if (b >= 0) S.block(s, b); return b >= 0; };
  while (s.blocks.length < n && add()); for (let k = 0; k < 2; k++) for (const e of s.blocks.slice()) { S.block(s, e); if (!add()) S.block(s, e); }
}
/** The shared plan: traps evenly along the way of whoever gets there first, on the corners most of them pass; FOAM one corner beside it when there is one. */
function planTraps(s) {
  const m = S.mapOf(s), a = S.arrivals(s), us = S.live(s), lead = us.slice().sort((x, y) => a[x.id] - a[y.id] || x.id - y.id)[0], r = S.route(s, lead), ways = us.map(u => S.route(s, u)), pass = x => ways.filter(w => w.includes(x)).length, kinds = [], n = S.limits(s).traps; for (let i = 0; i < 3; i++) S.KINDS.forEach(k => { if (s.kit[k] > i) kinds.push(k); });
  const spots = r.slice(2, -1).filter(x => pass(x) >= us.length * 0.8), on = spots.length >= n ? spots : r.slice(1, -1);
  for (let i = 0; i < n && i < kinds.length; i++) { let at = on[Math.round((on.length - 1) * i / Math.max(1, n - 1))]; if (kinds[i] === 'FOAM') { const side = m.adj[at].find(l => !ways.some(w => w.includes(l.to)) && l.to !== m.entry && l.to !== m.exit); if (side) at = side.to; } if (s.traps.some(t => t.n === at)) at = on.concat(r).find(x => x !== m.entry && x !== m.exit && !s.traps.some(t => t.n === x)); S.trap(s, at, kinds[i]); }
}
/** A random plan near the route. */
function randomTraps(s, r) {
  const m = S.mapOf(s), w = S.route(s, S.live(s)[0]), spots = new Set(w); w.forEach(n => m.adj[n].forEach(l => { if (r() < 0.4) spots.add(l.to); })); const at = [...spots].filter(n => n !== m.entry && n !== m.exit), kinds = []; S.KINDS.forEach(k => { for (let i = 0; i < s.kit[k]; i++) kinds.push(k); });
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
function tried(s, x) { const c = S.copy(s); S.spring(c, x); return c; }
const contact = s => { S.contact(s).forEach(x => { if (!S.why(s, x)) S.spring(s, x); }); };
function greedy(s) { for (;;) { const e = S.eta(s); let b = null, v = 0; for (const x of S.ready(s)) { if (S.why(s, x)) continue; const g = S.eta(tried(s, x)) - e; if (g > v) { v = g; b = x; } } if (!b) return; S.spring(s, b); } }
/** Holds fire: springs a trap only when waiting up to five more steps would not make that same trap buy more. */
function hold(s) {
  for (;;) {
    const list = S.ready(s), gain = c => { const e = S.eta(c); return list.map(x => S.why(c, x) ? 0 : S.eta(tried(c, x)) - e); }, now = gain(s); if (!now.some(g => g > 0)) return;
    const later = list.map(() => 0); let c = S.copy(s); c.ev = 999; for (let k = 0; k < 5; k++) { S.step(c); if (c.phase !== 'run') break; gain(c).forEach((g, i) => { if (g > later[i]) later[i] = g; }); }
    let b = -1; list.forEach((x, i) => { if (now[i] > 0 && now[i] >= later[i] && (b < 0 || now[i] > now[b])) b = i; }); if (b < 0) return; S.spring(s, list[b]);
  }
}
const POLICY = { walk: () => {}, blocks: () => {}, contact, greedy, hold };
/** Plays the stage out with a policy and returns the steps it lasted. */
function rollout(s, policy) { const c = S.copy(s); if (c.phase === 'plan') S.start(c); c.ev = 999; let g = 0; while (c.phase === 'run' && g++ < 150) { policy(c); S.step(c); } return c.stageSteps; }

/** A narrow beam through the stage: at every step spring nothing, one thing, or one thing after another. Returns {steps, acts by step}. */
function beam(s, width) {
  let cur = [{ c: S.copy(s), acts: [] }], best = null; cur[0].c.ev = 999; const key = c => c.units.map(u => u.out ? 'x' : u.n + '.' + u.wait + '.' + u.hold + '.' + u.back + '.' + u.cut).join() + '|' + c.traps.map(t => t.n + (t.found ? 'f' : '')).join() + '|' + c.used.join() + JSON.stringify(c.closedN) + JSON.stringify(c.closedE) + c.dark.length;
  for (let t = 0; t < 120 && cur.length; t++) {
    const seen = new Map();
    for (const q of cur) { let fr = [{ c: q.c, acts: q.acts }]; for (let depth = 0; depth < 3 && fr.length; depth++) { const nx = []; for (const f of fr) { add(seen, f); for (const x of S.ready(f.c)) if (!S.why(f.c, x)) nx.push({ c: tried(f.c, x), acts: f.acts.concat({ t, x }) }); } nx.forEach(f => { f.v = value(f.c); }); nx.sort((a, b) => b.v - a.v); fr = nx.slice(0, 4); } fr.forEach(f => add(seen, f)); }
    cur = [...seen.values()].sort((a, b) => b.v - a.v).slice(0, width); const nx = [];
    for (const q of cur) { const c = S.copy(q.c); S.step(c); if (c.phase !== 'run') { if (!best || c.stageSteps > best.steps) best = { steps: c.stageSteps, acts: q.acts }; } else nx.push({ c, acts: q.acts }); }
    cur = nx;
  }
  return best;
  function add(seen, f) { const k = key(f.c); if (!seen.has(k)) { if (f.v === undefined) f.v = value(f.c); seen.set(k, f); } }
}
/** How long the stage will last if nothing more is sprung, and a part of what is still set ahead of them. */
function value(c) { const a = S.eta(c); if (c.phase !== 'run') return c.stageSteps; const us = S.onMap(c), ahead = new Set(); us.forEach(u => S.route(c, u).forEach(n => ahead.add(n))); let v = c.stageSteps + a; for (const x of S.ready(c)) { if (x.trap !== undefined) { const t = c.traps.find(q => q.n === x.trap); if (S.reach(c, t).some(n => ahead.has(n))) v += 0.6 * worth(c, x); } else if (S.mapOf(c).features[x.feature].edges.some(e => ahead.has(S.mapOf(c).edges[e].a) && ahead.has(S.mapOf(c).edges[e].b))) v += 0.6 * worth(c, x); } return v; }

function strongPlan(s, r, tries) {
  const all = []; for (const tog of s.stage ? [0, 0.4] : [0]) { s.blocks = []; s.traps = []; planBlocks(s, tog); const blocks = s.blocks; for (let i = 0; i < tries; i++) { s.traps = []; if (i) randomTraps(s, r); else planTraps(s); all.push({ blocks, traps: s.traps.slice(), v: rollout(s, hold) }); } } all.sort((a, b) => b.v - a.v);
  let best = null; for (const p of all.slice(0, 3)) { s.blocks = p.blocks; s.traps = p.traps.map(t => Object.assign({}, t)); const c = S.copy(s); S.start(c); const b = beam(c, 5); if (!best || b.steps > best.b.steps) best = { b, traps: p.traps, blocks: p.blocks }; } s.traps = best.traps.map(t => Object.assign({}, t)); s.blocks = best.blocks; return best.b;
}

// ---- a raid ----
/** Plays one raid and returns its numbers. */
function play(bot, seed) {
  const s = S.newRaid(seed), r = rand(seed * 977 + 5), st = STRONG[bot], o = { bot, seed, stages: [], stops: 0, choice: 0, better: 0, fires: {}, bought: {}, loans: [], cards: 0 }; S.hack(s, seed % 2 ? 'quiet' : 'loud');
  while (s.phase !== 'done') {
    let acts = null;
    if (st) {
      const quick = k => { const c = S.copy(s), rr = rand(seed * 31 + s.stage); S.loan(c, k); planBlocks(c); const bl = c.blocks; let v = 0; for (let i = 0; i < 10; i++) { c.traps = []; c.blocks = bl.slice(); randomTraps(c, rr); v = Math.max(v, rollout(c, hold)); } return v; };
      let pick = null; if (!st.noloan) { const base = quick(null); let v = 0; for (const k of s.offer) { const g = (quick(k) - base) * S.LOANS[k].stages - S.LOANS[k].price; if (g > v) { v = g; pick = k; } } } S.loan(s, pick); if (pick) o.loans.push(pick); acts = strongPlan(s, r, 30).acts;
    } else { S.loan(s, null); if (bot === 'blocks') planBlocks(s); else if (bot !== 'walk') sharedPlan(s, r); }
    S.start(s); let t = 0;
    while (s.phase === 'run') {
      const near = S.contact(s);
      if (near.length && bot !== 'walk' && bot !== 'blocks') { o.stops++; const e = S.eta(s); const g = near.map(x => S.eta(tried(s, x)) - e); if (g.some(x => x > 0)) { o.choice++; if (near.some((x, i) => g[i] > 0 && g[i] < worth(s, x))) o.better++; } }
      if (st && st.cards && !s.sacrificed && s.stretch) { const want = ['GHOST', 'OVERCLOCK', 'SPIKE', 'REWIRE', 'KILL'].find(k => s.cards.includes(k)); if (!S.sacrifice(s, want).err) o.cards++; if (want !== 'OVERCLOCK') acts = beam(s, 5).acts.map(a => ({ t: a.t + t, x: a.x })); }
      const n0 = s.fired.length + s.used.length;
      if (acts) acts.filter(a => a.t === t).forEach(a => { const k = kindOf(s, a.x), e = S.eta(s); S.spring(s, a.x); tally(k, S.eta(s) - e); }); else { const f0 = s.fired.length, e = S.eta(s); POLICY[bot](s); s.fired.slice(f0).forEach(q => tally(q.kind, (S.eta(s) - e) / Math.max(1, s.fired.length + s.used.length - n0))); }
      S.step(s); t++;
    }
    o.stages.push(s.stageSteps); if (s.phase === 'fall') { const keep = s.traps.slice().sort((a, b) => WORTH[b.kind](s) - WORTH[a.kind](s))[0]; S.fall(s, keep ? keep.n : null); }
  }
  o.steps = s.steps; o.left = s.ev; o.pct = 100 * S.burned(s) / S.total(s); o.clean = s.result.clean; return o;
  function tally(k, b) { o.fires[k] = (o.fires[k] || 0) + 1; o.bought[k] = (o.bought[k] || 0) + b; }
}
const kindOf = (s, x) => x.trap !== undefined ? s.traps.find(t => t.n === x.trap).kind : S.mapOf(s).features[x.feature].type;

// ---- the table ----
function table(rows) {
  const avg = l => l.reduce((a, b) => a + b, 0) / Math.max(1, l.length), by = {}, f1 = x => x.toFixed(1); rows.forEach(r => { (by[r.bot] = by[r.bot] || []).push(r); });
  console.log('bot       burned%  clean%  steps  stage 1/2/3 (full stages)   stops  worth it%  early%');
  BOTS.filter(b => by[b]).forEach(b => { const l = by[b], sum = k => l.reduce((a, r) => a + r[k], 0), ps = [0, 1, 2].map(i => f1(avg(l.filter(r => r.stages.length > i && !(r.clean && i === r.stages.length - 1)).map(r => r.stages[i])))); console.log(b.padEnd(9), f1(avg(l.map(r => r.pct))).padStart(6), f1(100 * avg(l.map(r => r.clean ? 1 : 0))).padStart(7), f1(avg(l.map(r => r.steps))).padStart(6), '  ' + ps.join(' / ').padEnd(26), f1(sum('stops') / l.length).padStart(5), (sum('stops') ? f1(100 * sum('choice') / sum('stops')) : '-').padStart(9), (sum('stops') ? f1(100 * sum('better') / sum('stops')) : '-').padStart(8)); });
  const good = (by.look || []).filter(r => r.clean), share = (k, get) => f1(100 * avg(good.map(r => get(r, k) ? 1 : 0)));
  if (good.length) { const all = {}; let n = 0; (by.look || []).forEach(r => Object.keys(r.fires).forEach(k => { const q = all[k] = all[k] || [0, 0]; q[0] += r.fires[k]; q[1] += r.bought[k]; n += r.fires[k]; })); console.log('sprung by look: ' + Object.keys(all).map(k => k + ' ' + f1(100 * all[k][0] / n) + '% of acts, buys ' + f1(all[k][1] / all[k][0]) + ', in ' + share(k, (r, x) => r.fires[x]) + '% of clean raids').join('; ')); console.log('loans in clean raids: ' + Object.keys(S.LOANS).map(k => k + ' ' + share(k, (r, x) => r.loans.includes(x)) + '%').join(', ')); }
  const a = b => by[b] ? avg(by[b].map(r => r.pct)) : NaN, c = by.look ? 100 * avg(by.look.map(r => r.clean ? 1 : 0)) : NaN, stage = by.walk ? avg([].concat(...by.walk.map(r => r.stages))) : NaN, check = (n, v, lo, hi) => { if (!isNaN(v)) console.log((v >= lo && v <= hi ? 'MET    ' : 'MISSED ') + n + ': ' + f1(v)); };
  check('empty streets, steps a stage (10-12)', stage, 10, 12); check('roadblocks alone, burned % (45-55)', a('blocks'), 45, 55); check('greedy, burned % (70-80)', a('greedy'), 70, 80); check('look ahead, clean % (50-70)', c, 50, 70); check('hold minus contact, points (10+)', a('hold') - a('contact'), 10, 100);
  if (by.look) { const most = (get, ks) => Math.max.apply(null, ks.map(k => 100 * avg(good.map(r => get(r, k) ? 1 : 0)))); check('most used trap kind, % of clean raids (60 or less)', most((r, k) => r.fires[k], S.KINDS), 0, 60); check('most taken loan, % of clean raids (60 or less)', most((r, k) => r.loans.includes(k), Object.keys(S.LOANS)), 0, 60); check('steps in a raid, look (45-65)', avg(by.look.map(r => r.steps)), 45, 65); check('stops with something worth springing, %, look (50+)', 100 * by.look.reduce((t, r) => t + r.choice, 0) / by.look.reduce((t, r) => t + r.stops, 0), 50, 100); }
}

function main() {
  const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i < 0 ? d : process.argv[i + 1]; }, from = +arg('from', 1), n = +arg('deals', 60), jobs = Math.min(3, +arg('jobs', 3)), bots = arg('bots', BOTS.join()).split(','), set = arg('set', '{}'), rows = []; let open = jobs; const t0 = Date.now();
  for (let j = 0; j < jobs; j++) { const p = fork(__filename, ['worker']); p.send({ set, work: [].concat(...bots.map(b => Array.from({ length: n }, (_, i) => [b, from + i]))).filter((_, i) => i % jobs === j) }); p.on('message', m => rows.push(...m)); p.on('exit', () => { if (!--open) { rows.sort((a, b) => a.seed - b.seed); console.log('deals ' + from + '-' + (from + n - 1) + ', ' + Math.round((Date.now() - t0) / 1000) + ' s'); table(rows); } }); }
}
if (require.main === module) { if (process.argv[2] === 'worker') process.on('message', m => { Object.assign(L, JSON.parse(m.set)); process.send(m.work.map(w => play(w[0], w[1])), () => process.exit(0)); }); else main(); }
module.exports = { play, planBlocks, planTraps, rollout, beam, hold, greedy, contact, strongPlan, sharedPlan };
