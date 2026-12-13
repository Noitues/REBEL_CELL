#!/usr/bin/env node
// Breach raid: Monte Carlo runner. N random raids (Heat x layout x seeded crew roll x bot x one-raid bonus package),
// all deterministic from --seed0, in well under a minute. Tables per Heat; --sweep reruns per lever value.
//   node mc.js [--n 2000] [--heat 25,50] [--layout square,L] [--bots random,greedy,planner,smart] [--credits 7]
//              [--seed0 1000] [--iters 8] [--fast] [--sweep lever=a,b,c]
// --iters  = hill-climb steps per wave for the smart bot (the rollout-heavy one); lower = faster.
// --sweep  = rerun the whole batch per value of a lever: LEVERS key (wallPerDefend), a dotted path into LEVERS
//            (heatMult.50), or into UNITS / CLASSES (UNITS.B.hp). One compact table: held % per Heat and mean pulls.
const Sim = require('./sim.js');
const Bots = require('./bots.js');

function arg(name, def) { const i = process.argv.indexOf('--' + name); return i >= 0 ? process.argv[i + 1] : def; }
const FAST = process.argv.indexOf('--fast') >= 0;   // R6: the 28 x 28 board makes the bots slower; --fast = fewer raids, no random bot, a short hill-climb
const N = Number(arg('n', FAST ? 240 : 2000));
const HEATS = arg('heat') ? arg('heat').split(',').map(Number) : [25, 50, 75, 100];
const LAYS = arg('layout') ? arg('layout').split(',') : Sim.layouts.ORDER;
const BOTS = arg('bots') ? arg('bots').split(',') : FAST ? ['greedy', 'planner', 'smart'] : Bots.BOTS;
const CREDITS = Number(arg('credits', Sim.LEVERS.creditsDefault));
const SEED0 = Number(arg('seed0', 1000));
const OWN = arg('pkg') === 'own';   // R7: --pkg own = every bot buys its own bonuses (bot + boost) instead of a random one-raid package: the "good build" reading
Sim.LEVERS.smartIters = Number(arg('iters', FAST ? 2 : 8));
const CLASSES = ['GUNNER', 'SAPPER', 'FIXER', 'HACKER', 'BOT'];
const BONUS = ['bot', 'boost', 'car', 'roadblock', 'slow'];

function pad(s, n) { s = String(s); return s.length >= n ? s : s + ' '.repeat(n - s.length); }
function lpad(s, n) { s = String(s); return s.length >= n ? s : ' '.repeat(n - s.length) + s; }
function pct(a, b) { return b ? (100 * a / b).toFixed(0) + '%' : '-'; }

// every one-raid bonus package the raid credits can pay for (fixed order, so the pick is seeded)
function packages(credits) {
  const cost = { bot: Sim.LEVERS.botCost, boost: Sim.LEVERS.boostCost, car: Sim.LEVERS.toolCosts.car, roadblock: Sim.LEVERS.toolCosts.roadblock, slow: Sim.LEVERS.toolCosts.slow }, out = [];
  for (let m = 0; m < 32; m++) {
    const p = { bot: !!(m & 1), boost: !!(m & 2), car: !!(m & 4), roadblock: !!(m & 8), slow: !!(m & 16) };
    let c = 0; for (const b of BONUS) if (p[b]) c += cost[b];
    if (c <= credits) out.push(p);
  }
  return out;
}

function runOne(i) {
  // R7: the bots are PAIRED: raid j of every bot has the same Heat, layout, seed (crew roll) and package, so held % differences are the bot's
  const per = Math.max(HEATS.length * LAYS.length, Math.floor(N / BOTS.length)), j = i % per;
  const heat = HEATS[j % HEATS.length], layout = LAYS[Math.floor(j / HEATS.length) % LAYS.length];
  const bot = BOTS[Math.min(BOTS.length - 1, Math.floor(i / per))], seed = SEED0 + j;
  const rng = Sim.mulberry32(seed * 31 + heat);
  const pk = packages(CREDITS), pkg = pk[Math.floor(rng() * pk.length)];
  const S = Sim.newRaid({ heat: heat, layout: layout, seed: seed, credits: CREDITS });
  const hq0 = S.hq, dmg = {}, usage = {}; let heldOff = 0;
  // damage per class: wrap playWave through applyMove's send by reading the result of each wave
  const orig = Sim.playWave;
  Sim.playWave = function (T, f, pre) { const r = orig(T, f, pre); for (const c of Object.keys(r.dmg)) dmg[c] = (dmg[c] || 0) + r.dmg[c]; heldOff += r.heldOff; return r; };
  try { Bots.playRaid(S, bot, rng, usage, { pkg: OWN ? undefined : pkg }); } finally { Sim.playWave = orig; }
  return { heat: heat, layout: layout, bot: bot, pkg: pkg, held: !!S.result.held, fell: !!S.result.fell, pulls: S.result.pulls,
    hqLoss: hq0 - S.hq, heldOff: heldOff, dmg: dmg, usage: usage, wp: S.wavePulls.slice(), syn: Object.keys(S.synSeen || {}) };
}

function aggregate(recs) {
  const A = {};
  for (const r of recs) {
    const h = A[r.heat] = A[r.heat] || { n: 0, held: 0, fell: 0, pulls: 0, hq: 0, hist: [0, 0, 0, 0, 0, 0], wp: [0, 0, 0], dmg: {}, bonus: {}, bots: {}, usage: {}, heldOff: 0 };
    const rows = [h, h.bots[r.bot] = h.bots[r.bot] || { n: 0, held: 0, fell: 0, pulls: 0, hq: 0, hist: [0, 0, 0, 0, 0, 0], wp: [0, 0, 0] }];
    for (const x of rows) { x.n++; if (r.held) x.held++; if (r.fell) x.fell++; x.pulls += r.pulls; x.hq += r.hqLoss; x.hist[Math.min(5, r.pulls)]++; for (let w = 0; w < 3; w++) x.wp[w] += r.wp[w] || 0; }
    h.heldOff += r.heldOff;
    for (const c of Object.keys(r.dmg)) h.dmg[c] = (h.dmg[c] || 0) + r.dmg[c];
    for (const b of BONUS) {
      const t = h.bonus[b] = h.bonus[b] || { withN: 0, withH: 0, noN: 0, noH: 0 };
      if (r.pkg[b]) { t.withN++; if (r.held) t.withH++; } else { t.noN++; if (r.held) t.noH++; }
    }
    // synergies active at the start of some wave of the raid, per bot (R7): raids with it, and how many of those held
    h.syn = h.syn || {}; h.syn[r.bot] = h.syn[r.bot] || { n: 0, held: 0 };
    h.syn[r.bot].n++; if (r.held) h.syn[r.bot].held++;
    for (const sid of r.syn) { const t = h.syn[r.bot][sid] = h.syn[r.bot][sid] || { act: 0, heldAct: 0 }; t.act++; if (r.held) t.heldAct++; }
    const u = h.usage[r.layout] = h.usage[r.layout] || {};
    for (const k of Object.keys(r.usage)) u[k] = (u[k] || 0) + r.usage[k];
  }
  return A;
}

function top3(u) {
  const v = Object.keys(u).map(function (k) { return u[k]; }).sort(function (a, b) { return b - a; }), sum = v.reduce(function (a, b) { return a + b; }, 0);
  return sum ? v.slice(0, 3).reduce(function (a, b) { return a + b; }, 0) / sum : 0;
}

function report(A) {
  for (const heat of HEATS) {
    const h = A[heat]; if (!h) continue;
    console.log('== Heat ' + heat + ' (' + h.n + ' raids) ==');
    console.log(pad('bot', 9) + lpad('n', 5) + lpad('held%', 7) + '   pulls 0/1/2/3/4/5+          ' + lpad('HQ loss', 8) + lpad('fell%', 7) + '   pulls per wave 1/2/3');
    const row = function (name, x) {
      console.log(pad(name, 9) + lpad(x.n, 5) + lpad((100 * x.held / x.n).toFixed(0), 7) + '   ' + pad(x.hist.map(function (c) { return (100 * c / x.n).toFixed(0); }).join('/') + ' %', 26) +
        lpad((x.hq / x.n).toFixed(2), 8) + lpad((100 * x.fell / x.n).toFixed(0), 7) + '   ' + x.wp.map(function (v) { return (v / x.n).toFixed(2); }).join(' / '));
    };
    for (const b of BOTS) if (h.bots[b]) row(b, h.bots[b]);
    row('all', h);
    const tot = CLASSES.reduce(function (a, c) { return a + (h.dmg[c] || 0); }, 0);
    console.log('damage share  ' + CLASSES.filter(function (c) { return h.dmg[c]; }).map(function (c) { return c + ' ' + pct(h.dmg[c], tot); }).join('  '));
    console.log('units held off by the clock per raid  ' + (h.heldOff / h.n).toFixed(2));
    console.log('held %  with / without a bonus   ' + BONUS.map(function (b) { const t = h.bonus[b]; return b + ' ' + pct(t.withH, t.withN) + ' / ' + pct(t.noH, t.noN); }).join('   '));
    const sh = LAYS.filter(function (l) { return h.usage[l]; }).map(function (l) { return l + ' ' + (100 * top3(h.usage[l])).toFixed(0) + '%'; });
    for (const b of BOTS) {
      const t = h.syn && h.syn[b]; if (!t) continue;
      console.log('synergies active (raids with it / of those held)  ' + pad(b, 8) + Sim.SYN_IDS.map(function (id) { const x = t[id] || { act: 0, heldAct: 0 }; return id + ' ' + x.act + '/' + x.heldAct; }).join('  ') + '   (held ' + t.held + ' of ' + t.n + ')');
    }
    console.log('top-3 perch share (of all defender placements)   ' + sh.join('  '));
    console.log('');
  }
}

function runAll() {
  const recs = [];
  for (let i = 0; i < N; i++) recs.push(runOne(i));
  return aggregate(recs);
}

function setPath(path, v) {
  const parts = path.split('.');
  let root = Sim.LEVERS;
  if (['UNITS', 'CLASSES', 'HEATS'].indexOf(parts[0]) >= 0) root = Sim[parts.shift()];
  let o = root;
  for (let i = 0; i < parts.length - 1; i++) { if (!(parts[i] in o)) throw new Error('no lever ' + path); o = o[parts[i]]; }
  const last = parts[parts.length - 1];
  if (!(last in o)) throw new Error('no lever ' + path);
  const old = o[last]; o[last] = v; Sim.resetBoards();
  return function () { o[last] = old; Sim.resetBoards(); };
}

const t0 = Date.now();
const sweep = arg('sweep');
if (sweep) {
  const eqi = sweep.indexOf('='), lever = sweep.slice(0, eqi), vals = sweep.slice(eqi + 1).split(',').map(function (x) { return x.indexOf('/') >= 0 ? x.split('/').map(Number) : Number(x); });  // a/b/c = an array lever (retreatTicks.25=22/24/26)
  console.log('sweep ' + lever + ' over ' + vals.join(', ') + ' (' + N + ' raids per value, credits ' + CREDITS + ', bots ' + BOTS.join(',') + ')');
  console.log(pad(lever, 14) + HEATS.map(function (h) { return lpad('H' + h + ' held%', 12) + lpad('pulls', 8); }).join('') + lpad('fell% all', 11));
  for (const v of vals) {
    const undo = setPath(lever, v), A = runAll();
    let line = pad(v, 14), fell = 0, n = 0;
    for (const h of HEATS) { const x = A[h]; line += lpad((100 * x.held / x.n).toFixed(0), 12) + lpad((x.pulls / x.n).toFixed(2), 8); fell += x.fell; n += x.n; }
    console.log(line + lpad((100 * fell / n).toFixed(0), 11));
    undo();
  }
} else {
  const A = runAll();
  report(A);
}
console.log('mc: ' + N + ' raids x ' + (sweep ? sweep.split('=')[1].split(',').length + ' values ' : '') + 'in ' + ((Date.now() - t0) / 1000).toFixed(1) + ' s (seed0 ' + SEED0 + ')');
