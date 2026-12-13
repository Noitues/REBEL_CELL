// Balance bots for Mock I (Scrub): they play the sim through its public API (no DOM). Usage: node bal.js [seeds=12] [bestTries=6]
// Prints evidence lost per bot (mean / min / max over the deals) and whether the targets are met. The burned stash of a wipe counts WIPE_COST.
'use strict';
const S = require('./scrub_sim.js');
const L = S.LEVERS;
const INF = 999;
const val = s => { const e = S.eta(s); return e === null ? INF : e; };

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }

/** Every playable (card, target) pair now, in a stable order. */
function moves(s) { const out = []; s.hand.forEach((h, i) => { if (h.used) return; S.targets(s, i).forEach(t => out.push([i, t])); }); return out; }
function tryMove(s, m) { const c = S.clone(s); c.log = []; return S.play(c, m[0], m[1]) === '' ? c : null; }

function placeOps(s, rnd) { // greedy: each operative takes the rooftop that delays the corp most (keeps its place unless a move strictly helps)
  const order = rnd ? S.OP_ORDER.slice().sort(() => rnd() - 0.5) : S.OP_ORDER;
  order.forEach(op => {
    let best = val(s), pick = s.ops[op];
    for (let b = 0; b < 16; b++) { if (b === s.ops[op]) continue; const c = S.clone(s); if (S.assign(c, op, b) !== '') continue; const v = val(c); if (v > best) { best = v; pick = b; } }
    if (pick !== s.ops[op]) S.assign(s, op, pick);
  });
}
function greedyCards(s, rnd) {
  for (let k = 0; k < L.PLAYS; k++) {
    const base = val(s), sc = [];
    moves(s).forEach(m => { const c = tryMove(s, m); if (c) sc.push({ m, v: val(c) }); });
    sc.sort((a, b) => b.v - a.v);
    const top = sc.filter(x => x.v > base); if (!top.length) break;
    const pick = rnd ? top[Math.min(top.length - 1, Math.floor(rnd() * rnd() * 4))] : top[0];
    S.play(s, pick.m[0], pick.m[1]);
  }
}
function smartCards(s) { // two-card lookahead over the best 6 first cards, then greedy for the rest
  for (let k = 0; k < L.PLAYS; k++) {
    const base = val(s), sc = [];
    moves(s).forEach(m => { const c = tryMove(s, m); if (c) sc.push({ m, c, v: val(c) }); });
    sc.sort((a, b) => b.v - a.v);
    let best = null, bv = base;
    sc.slice(0, 6).forEach(f => {
      if (f.v > bv) { bv = f.v; best = f.m; }
      if (k < L.PLAYS - 1) moves(f.c).forEach(m2 => { const c2 = tryMove(f.c, m2); if (c2) { const v2 = val(c2); if (v2 > bv) { bv = v2; best = f.m; } } });
    });
    if (!best) break; S.play(s, best[0], best[1]);
  }
}
function wipeIfBetter(s) { const a = S.outcome(s), c = S.clone(s); S.wipe(c); const b = S.outcome(c); if (b.cost < a.cost) S.wipe(s); }

const BOTS = {
  random(s, rnd) { // random rooftops, random legal cards (never wipes)
    const blocks = []; for (let b = 0; b < 16; b++) blocks.push(b); blocks.sort(() => rnd() - 0.5);
    S.OP_ORDER.forEach((op, i) => S.assign(s, op, blocks[i]));
    for (let k = 0; k < L.PLAYS; k++) { const ms = moves(s); if (!ms.length) break; const m = ms[Math.floor(rnd() * ms.length)]; S.play(s, m[0], m[1]); }
  },
  greedy(s) { placeOps(s); greedyCards(s); placeOps(s); },
  smart(s) { placeOps(s); smartCards(s); placeOps(s); wipeIfBetter(s); }
};
function playBot(name, seed, variant) {
  const s = S.newRaid(seed), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1);
  while (s.phase !== 'done') {
    if (name === 'variant') { placeOps(s, rnd); greedyCards(s, rnd); placeOps(s, rnd); wipeIfBetter(s); } else BOTS[name](s, rnd);
    S.resume(s);
  }
  return s.result;
}
/** The best result found for a deal: the smart bot plus randomized-greedy variants. */
function best(seed, tries) { let r = playBot('smart', seed); for (let v = 1; v <= tries; v++) { const x = playBot('variant', seed, v); if (x.cost < r.cost) r = x; } return r; }

function stats(rs) { const c = rs.map(r => r.cost), m = c.reduce((a, b) => a + b, 0) / c.length; return { mean: m, min: Math.min(...c), max: Math.max(...c), wipes: rs.filter(r => r.wiped).length, none: rs.filter(r => r.kind === 'none').length }; }
function table(N, tries) {
  const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  const rows = {
    random: stats(seeds.map(sd => playBot('random', sd))), greedy: stats(seeds.map(sd => playBot('greedy', sd))),
    smart: stats(seeds.map(sd => playBot('smart', sd))), best: stats(seeds.map(sd => best(sd, tries)))
  };
  return rows;
}
function report(N, tries) {
  const t = table(N, tries), f = x => x.toFixed(2);
  console.log('Scrub balance over ' + N + ' deals (evidence lost of ' + L.EVIDENCE + '; a wipe counts ' + L.WIPE_COST + ' for the burned stash). Levers: SCRUB_N ' + L.SCRUB_N + ', BREAK_K ' + L.BREAK_K + ', WIPE_TICKS ' + L.WIPE_TICKS + ', NOISE_AT ' + L.NOISE_AT.join('/') + '.');
  console.log('bot     mean   min  max  wipes');
  Object.keys(t).forEach(k => console.log(k.padEnd(7) + ' ' + f(t[k].mean).padStart(5) + ' ' + String(t[k].min).padStart(4) + ' ' + String(t[k].max).padStart(4) + ' ' + String(t[k].wipes).padStart(5)));
  const okR = t.random.mean >= 6, okS = t.smart.mean >= 1 && t.smart.mean <= 3, okB = t.best.min >= 1;
  console.log('targets: random loses 6+ ' + (okR ? 'MET' : 'MISSED') + ' (' + f(t.random.mean) + '), smart loses 1-3 ' + (okS ? 'MET' : 'MISSED') + ' (' + f(t.smart.mean) + '), best found loses at least 1 ' + (okB ? 'MET' : 'MISSED') + ' (min ' + t.best.min + ')');
  return okR && okS && okB;
}
module.exports = { BOTS, playBot, best, table, report, val, moves };
if (require.main === module) { const ok = report(+process.argv[2] || 12, +process.argv[3] || 6); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
