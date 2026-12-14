// Balance bots for Mock J (Program Table): they program the table through the sim's public API (no DOM). Usage: node bal.js [seeds=12] [bestTries=4]
// Prints evidence lost per bot (mean / min / max over the deals) and whether the targets are met:
// random programs lose 6+, smart programs lose 1-3, and the best program found reaches 0 in some deals.
'use strict';
const S = require('./program_sim.js');
const L = S.LEVERS;

function rngOf(n) { let x = (n * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; }
const shuffle = (a, rnd) => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
/** Lower is better: evidence lost first, then a later first arrival. */
const cost = s => { const r = S.outcome(s); return r.lost * 1000 - (r.kind === 'none' ? 999 : r.tick); };
const chipsFor = (op, cell) => S.OPSET[op][cell.split('.')[1] === 'if' ? 'if' : 'act'];

/** Try every value for one thing, keep the best (the current value wins ties). Returns true if it changed. */
function bestCell(s, op, cell) {
  const cur = s.prog[op][cell]; let best = cost(s), pick = cur;
  [null].concat(chipsFor(op, cell)).forEach(ch => { if (ch === cur) return; const c = S.clone(s); if (S.setCell(c, op, cell, ch) !== '') return; const v = cost(c); if (v < best) { best = v; pick = ch; } });
  if (pick !== cur) { S.setCell(s, op, cell, pick); return true; } return false;
}
function bestRoof(s, op) {
  const cur = s.ops[op]; let best = cost(s), pick = cur;
  for (let b = 0; b < 16; b++) { if (b === cur) continue; const c = S.clone(s); if (S.assign(c, op, b) !== '') continue; const v = cost(c); if (v < best) { best = v; pick = b; } }
  if (pick !== cur) { S.assign(s, op, pick); return true; } return false;
}
function bestPatch(s) { // spend a patch when it helps (the patcher idles for a while, so it is a real cost)
  let best = cost(s), pick = null;
  ['HACKER', 'FIXER'].forEach(op => s.hacks.forEach(h => { const c = S.clone(s); if (S.patch(c, op, h.id) !== '') return; const v = cost(c); if (v < best) { best = v; pick = [op, h.id]; } }));
  if (pick) { S.patch(s, pick[0], pick[1]); return true; } return false;
}
/** One coordinate-descent sweep over the whole table. */
function sweep(s, rnd, withRoofs) {
  let ch = false; const ops = rnd ? shuffle(S.OP_ORDER, rnd) : S.OP_ORDER;
  ops.forEach(op => { if (withRoofs && bestRoof(s, op)) ch = true; (rnd ? shuffle(S.CELLS, rnd) : S.CELLS).forEach(cell => { if (bestCell(s, op, cell)) ch = true; }); });
  return ch;
}
/** Joint IF + THEN moves per line (a lone IF or a lone THEN does nothing, so single-cell search cannot find them). */
function pairs(s, rnd) {
  let ch = 0;
  (rnd ? shuffle(S.OP_ORDER, rnd) : S.OP_ORDER).forEach(op => ['P', 'M'].forEach(line => {
    let best = cost(s), pick = null; const ci = line + '.if', ct = line + '.then';
    if (S.whyCell(s, op, ci, null) || S.whyCell(s, op, ct, null)) return;
    chipsFor(op, ci).forEach(a => chipsFor(op, ct).forEach(b => { if (s.prog[op][ci] === a && s.prog[op][ct] === b) return; const c = S.clone(s); S.setCell(c, op, ci, a); S.setCell(c, op, ct, b); const v = cost(c); if (v < best) { best = v; pick = [a, b]; } }));
    if (pick) { S.setCell(s, op, ci, pick[0]); S.setCell(s, op, ct, pick[1]); ch = 1; }
  }));
  return ch;
}
/** Put each unplaced operative on a busy rooftop: blocks ranked by how many corp routes (every entry, every unit type) run along their streets. */
function seedRoofs(s, rnd) {
  const cover = []; for (let b = 0; b < 16; b++) cover[b] = 0;
  S.ENTRIES.forEach(e => S.SQUAD_TYPES.forEach(t => { const p = S.routeOf(s, e, t); for (let i = 0; i + 1 < p.length; i++) { const sg = S.segBetween(p[i], p[i + 1]); S.SEGBLOCKS[sg].forEach(b => cover[b]++); } }));
  const rank = cover.map((v, b) => ({ b, v: v + (rnd ? rnd() * 2 : 0) })).sort((x, y) => y.v - x.v || x.b - y.b).map(x => x.b);
  S.OP_ORDER.forEach(op => { if (s.ops[op] === null) for (let k = 0; k < rank.length; k++) if (S.assign(s, op, rank[k]) === '') break; });
}
function seedProgram(s) { // a cell needs a condition before its action matters: start every operative with "IF a unit is here THEN its main action"
  const first = { GUNNER: ['TWO', 'SUPPRESS'], SAPPER: ['PATROL', 'ROADBLOCK'], HACKER: ['SCOUT', 'JAM'], FIXER: ['BROKEN', 'REBUILD'] };
  S.OP_ORDER.forEach(op => { if (s.prog[op]['M.if'] === null) { S.setCell(s, op, 'M.if', first[op][0]); S.setCell(s, op, 'M.then', first[op][1]); } });
}

const BOTS = {
  random(s, rnd) { // random rooftops, random legal chips in about 70% of the cells (never patches)
    const blocks = shuffle(Array.from({ length: 16 }, (_, i) => i), rnd);
    S.OP_ORDER.forEach((op, i) => S.assign(s, op, blocks[i]));
    S.OP_ORDER.forEach(op => S.CELLS.forEach(cell => { const cs = chipsFor(op, cell); S.setCell(s, op, cell, rnd() < 0.7 ? cs[Math.floor(rnd() * cs.length)] : null); }));
  },
  greedy(s) { // one sweep of the table per pause, nothing smarter
    seedProgram(s); seedRoofs(s); S.OP_ORDER.forEach(op => bestRoof(s, op)); sweep(s, null, false);
  },
  smart(s) { // roofs, then sweeps until nothing improves, a patch if it pays, then roofs and sweeps again
    seedProgram(s); seedRoofs(s); S.OP_ORDER.forEach(op => bestRoof(s, op));
    for (let k = 0; k < 3 && (sweep(s, null, true) | pairs(s)); k++);
    if (bestPatch(s)) for (let k = 0; k < 2 && sweep(s, null, true); k++);
  },
  variant(s, rnd) { // randomized sweep order: the "best found" family
    seedProgram(s); seedRoofs(s, rnd); S.OP_ORDER.forEach(op => bestRoof(s, op));
    for (let k = 0; k < 3 && (sweep(s, rnd, true) | pairs(s, rnd)); k++);
    if (bestPatch(s)) sweep(s, rnd, true);
  }
};
function playBot(name, seed, variant) {
  const s = S.newRaid(seed), rnd = rngOf(seed * 7 + (variant || 0) * 131 + 1);
  while (s.phase !== 'done') { BOTS[name](s, rnd); S.resume(s); }
  return s.result;
}
/** The best result found for a deal: the smart bot plus randomized variants. */
function best(seed, tries) { let r = playBot('smart', seed); for (let v = 1; v <= tries; v++) { const x = playBot('variant', seed, v); if (x.lost * 1000 - x.tick < r.lost * 1000 - r.tick) r = x; } return r; }

function stats(rs) { const c = rs.map(r => r.lost), m = c.reduce((a, b) => a + b, 0) / c.length; return { mean: m, min: Math.min(...c), max: Math.max(...c), zeros: c.filter(x => x === 0).length }; }
function table(N, tries) {
  const seeds = []; for (let i = 1; i <= N; i++) seeds.push(i);
  return { random: stats(seeds.map(sd => playBot('random', sd))), greedy: stats(seeds.map(sd => playBot('greedy', sd))), smart: stats(seeds.map(sd => playBot('smart', sd))), best: stats(seeds.map(sd => best(sd, tries))) };
}
function report(N, tries) {
  const t = table(N, tries), f = x => x.toFixed(2);
  console.log('Program Table balance over ' + N + ' deals (evidence lost of ' + L.EVIDENCE + '). Levers: SCRUB_N ' + L.SCRUB_N + ', BREAK_K ' + L.BREAK_K + ', NOISE_AT ' + L.NOISE_AT.join('/') + ', HACKS ' + L.HACKS.join('/') + '; best = smart + ' + tries + ' randomized variants.');
  console.log('bot     mean   min  max  zero-loss deals');
  Object.keys(t).forEach(k => console.log(k.padEnd(7) + ' ' + f(t[k].mean).padStart(5) + ' ' + String(t[k].min).padStart(4) + ' ' + String(t[k].max).padStart(4) + ' ' + String(t[k].zeros).padStart(6)));
  const okR = t.random.mean >= 6, okS = t.smart.mean >= 1 && t.smart.mean <= 3, okB = t.best.min === 0;
  console.log('targets: random loses 6+ ' + (okR ? 'MET' : 'MISSED') + ' (' + f(t.random.mean) + '), smart loses 1-3 ' + (okS ? 'MET' : 'MISSED') + ' (' + f(t.smart.mean) + '), best found reaches 0 in some deals ' + (okB ? 'MET' : 'MISSED') + ' (' + t.best.zeros + ' of ' + N + ')');
  return okR && okS && okB;
}
module.exports = { BOTS, playBot, best, table, report, cost };
if (require.main === module) { const ok = report(+process.argv[2] || 12, +process.argv[3] || 4); console.log(ok ? 'targets met' : 'targets NOT met'); process.exit(ok ? 0 : 1); }
