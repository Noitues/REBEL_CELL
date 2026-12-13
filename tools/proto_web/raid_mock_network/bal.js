// Balance helpers for Mock G: bots that play the sim through its public API (no DOM). Usage: node bal.js [N]  (win-rate table)
'use strict';
const G = require('./network_sim.js');
let seedv = 1;
function setSeed(n) { seedv = n >>> 0; }
function rnd() { seedv = (Math.imul(seedv, 1664525) + 1013904223) >>> 0; return seedv / 4294967296; }
function ri(n) { return Math.floor(rnd() * n); }

function score(s) { return s.intel * 100 + s.killed * 4 - s.lost * 12 + (s.won ? 50 : 0); }
function simWave(s) { const c = G.clone(s); c.snaps = []; G.runWave(c); return c; }
function routeSet(s) { const R = G.routes(s.tiles), set = {}; Object.keys(R).forEach(e => ['big', 'small'].forEach(z => (R[e][z] || []).forEach(id => { set[id] = 1; }))); return set; }
/** Rooftops (no tile, a street within range) with how many route cells they could shoot. */
function roofs(s) {
  const rs = routeSet(s), out = [];
  for (let r = 0; r < G.N; r++) for (let c = 0; c < G.N; c++) {
    if (s.tiles[G.cid(r, c)]) continue; let n = 0;
    for (let dr = -1; dr <= 1; dr++) for (let dc = -1; dc <= 1; dc++) if (rs[G.cid(r + dr, c + dc)]) n++;
    if (n) out.push({ r, c, n });
  }
  return out;
}
function autoAssign(s, ranks) { // greedy: each operative takes the rooftop (of the 14 best-covering) that scores best in a simulated wave; ranks[op] = how many better ones to skip (a less careful player)
  const rf = roofs(s).sort((a, b) => b.n - a.n || a.r - b.r || a.c - b.c).slice(0, 14);
  G.OP_ORDER.forEach(op => { if (s.ops[op].down > 0) return; const sc = [];
    rf.forEach(t => { if (G.opWhy(s, op, t.r, t.c)) return; const c = G.clone(s); G.assign(c, op, t.r, t.c); sc.push({ t, v: score(simWave(c)) }); });
    sc.sort((a, b) => b.v - a.v || a.t.r - b.t.r || a.t.c - b.t.c); const pick = sc[Math.min(sc.length - 1, (ranks && ranks[op]) || 0)];
    if (pick) G.assign(s, op, pick.t.r, pick.t.c); });
}
function allMoves(s) { const out = []; s.hand.forEach((h, i) => { if (h.used) return; for (let r = 0; r < G.N; r++) for (let c = 0; c < G.N; c++) for (let rot = 0; rot < 4; rot++) if (!G.why(s, i, r, c, rot)) out.push([i, r, c, rot]); }); return out; }
/** Cheap value of a tile move: a longer route past more rooftop coverage. */
function moveValue(s, m) {
  const c = G.clone(s); G.place(c, m[0], m[1], m[2], m[3]); const R = G.routes(c.tiles); let v = 0;
  Object.keys(R).forEach(e => { v += R[e].big.length * 3 + R[e].small.length; });
  const rs = routeSet(c), cov = roofs(c).reduce((a, x) => a + Math.min(x.n, 6), 0); return v + cov * 0.2 + 0 * Object.keys(rs).length;
}
function planWave(s, pickFn, ranks) {
  for (let k = 0; k < G.PLAYS; k++) {
    const moves = allMoves(s).map(m => ({ m, v: moveValue(s, m) })); if (!moves.length) break;
    const cd = m => Math.abs(m[1] - 4) + Math.abs(m[2] - 4); // ties go to the cell nearest the middle of the district, then card, cell, rotation
    moves.sort((a, b) => b.v - a.v || cd(a.m) - cd(b.m) || a.m[0] - b.m[0] || a.m[1] - b.m[1] || a.m[2] - b.m[2] || a.m[3] - b.m[3]);
    const ch = pickFn ? pickFn(moves) : moves[0]; G.place(s, ch.m[0], ch.m[1], ch.m[2], ch.m[3]);
  }
  autoAssign(s, ranks);
}
function thoughtful(seed, pickFn, ranks) { const s = G.newRaid(seed); while (!s.over) { planWave(s, pickFn, ranks); G.runWave(s); } return s; }
const CARELESS_OPS = { GUNNER: 3, SAPPER: 2, FIXER: 1, HACKER: 3 }, FAIR_OPS = { GUNNER: 8, SAPPER: 6, FIXER: 5, HACKER: 8 };
function sloppy(seed) { return thoughtful(seed, null, CARELESS_OPS); } // good tile ideas, but each operative takes a 2nd to 4th best rooftop (a hurried player)
function human(seed) { return thoughtful(seed, null, CARELESS_OPS); }
function rough(seed) { return thoughtful(seed, null, FAIR_OPS); } // a poor placement of every operative (8th best rooftop and so on)
/** A "reasonable" random plan: random cards on random legal cells, operatives on random rooftops beside the path. */
function reasonable(seed) {
  const s = G.newRaid(seed);
  while (!s.over) {
    for (let k = 0; k < G.PLAYS; k++) {
      const idx = []; s.hand.forEach((h, i) => { if (!h.used) idx.push(i); }); const i = idx[ri(idx.length)];
      for (let tries = 0; tries < 60; tries++) { if (!G.place(s, i, ri(G.N), ri(G.N), ri(4))) break; }
    }
    G.OP_ORDER.forEach(op => { if (s.ops[op].down > 0) return; const rf = roofs(s).filter(t => t.n >= 3 && !G.opWhy(s, op, t.r, t.c)); if (rf.length) { const t = rf[ri(rf.length)]; G.assign(s, op, t.r, t.c); } });
    G.runWave(s);
  }
  return s;
}
function planKey(s) { return s.playLog.map(p => p.wave + p.card + ':' + p.r + p.c + 'r' + p.rot).sort().join(' ') + ' / ' + s.assignLog.map(a => a.wave + a.op + a.r + a.c).join(' '); }
function sigKey(s) { return [1, 2, 3].map(w => s.playLog.filter(p => p.wave === w).map(p => p.card).sort().join('+')).join(' | '); }
module.exports = { human, rough, allMoves, setSeed, rnd, ri, thoughtful, sloppy, reasonable, planKey, sigKey, autoAssign, score, roofs };
if (require.main === module) {
  const N = +process.argv[2] || 400; setSeed(7); let w = 0, intelSum = 0; const keys = new Set(), sigs = {};
  for (let i = 0; i < N; i++) { const s = reasonable(1 + (i % 12)); if (s.won) { w++; intelSum += s.intel; keys.add(s.seed + '#' + planKey(s)); const k = sigKey(s); sigs[k] = (sigs[k] || 0) + 1; } }
  console.log('reasonable random plans win ' + (100 * w / N).toFixed(1) + '% (' + w + '/' + N + '), avg intel on wins ' + (w ? (intelSum / w).toFixed(2) : '-') + ', distinct winning plans ' + keys.size + ', signatures ' + Object.keys(sigs).length);
  if (process.argv[3]) for (let sd = 1; sd <= 12; sd++) { const n = G.playRaid([], sd); const t = sloppy(sd), h = human(sd), th = thoughtful(sd); console.log('seed ' + sd + ': careless ' + (n.won ? 'HELD' : 'FALLEN') + ' | human ' + (h.won ? 'HELD ' + h.intel : 'FALLEN') + ' | sloppy ' + (t.won ? 'HELD ' + t.intel : 'FALLEN') + ' | greedy ' + (th.won ? 'HELD ' + th.intel : 'FALLEN')); }
}
