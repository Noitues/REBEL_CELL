// Balance helpers for Mock F: bots that play the sim through its public API (no DOM). Usage: node bal.js [N]  (win-rate table)
'use strict';
const G = require('./gauntlet_sim.js');
let seedv = 1;
function setSeed(n) { seedv = n >>> 0; }
function rnd() { seedv = (Math.imul(seedv, 1664525) + 1013904223) >>> 0; return seedv / 4294967296; }
function ri(n) { return Math.floor(rnd() * n); }

function score(s) { return s.intel * 100 + s.killed * 4 - s.lost * 12 + (s.won ? 50 : 0) + Object.keys(s.tiles).length; }
function simWave(s) { const c = G.clone(s); c.snaps = []; G.runWave(c); return c; }
function autoAssign(s) { // greedy: each operative takes the target that scores best in a simulated wave
  G.OP_ORDER.forEach(op => { let best = null, bv = -1e9; const cur = s.ops[op].at;
    G.legalAssign(s, op).forEach(t => { if (G.manned(s, t) && G.manned(s, t) !== op) return; const c = G.clone(s); G.assign(c, op, t); const v = score(simWave(c)); if (v > bv + 1e-9) { bv = v; best = t; } });
    if (best !== null) G.assign(s, op, best); else if (cur) G.assign(s, op, null); });
}
function allMoves(s) { const out = []; s.hand.forEach((h, i) => { if (!h.used) G.targets(s, i).forEach(t => out.push([i, t])); }); return out; }
function planWave(s, pickFn) {
  for (let k = 0; k < G.PLAYS; k++) {
    const moves = allMoves(s).map(m => { const c = G.clone(s); G.play(c, m[0], m[1]); autoAssign(c); return { m, v: score(simWave(c)) }; });
    if (!moves.length) break; moves.sort((a, b) => b.v - a.v);
    const ch = pickFn ? pickFn(moves) : moves[0]; G.play(s, ch.m[0], ch.m[1]);
  }
  autoAssign(s);
}
function thoughtful(seed, pickFn) { const s = G.newRaid(seed); while (!s.over) { planWave(s, pickFn); G.runWave(s); } return s; }
function sloppy(seed) { const R = [9, 9, 9]; let n = 0; return thoughtful(seed, ms => ms[Math.min(ms.length - 1, R[n++ % 3])]); } // takes the 3rd-best idea at two of three plays
// A "reasonable" random plan: random cards, tiles on slots that overlook the route (all of them do), barricades on the middle of the route, random legal operatives
function reasonable(seed) {
  const s = G.newRaid(seed);
  while (!s.over) {
    for (let k = 0; k < G.PLAYS; k++) {
      const idx = []; s.hand.forEach((h, i) => { if (!h.used) idx.push(i); }); const i = idx[ri(idx.length)];
      let ts = G.targets(s, i); if (s.hand[i].kind === 'barricade') ts = ts.filter(t => G.pathId(t) >= 3 && G.pathId(t) <= 20);
      G.play(s, i, ts[ri(ts.length)]);
    }
    G.OP_ORDER.forEach(op => { const l = G.legalAssign(s, op).filter(t => !G.manned(s, t)); if (l.length) G.assign(s, op, l[ri(l.length)]); });
    G.runWave(s);
  }
  return s;
}
// A human-like plan without a simulator: cluster tiles in the slots that overlook the most route, ambush pairs side by side, barricade in front of them
const PREF = ['s21', 's20', 's11', 's10', 's31', 's30', 's12', 's22', 's01', 's00', 's02', 's32'];
function human(seed) {
  const s = G.newRaid(seed);
  while (!s.over) {
    const order = ['ambush', 'jam', 'barricade', 'safe', 'cache'];
    const cards = s.hand.map((h, i) => ({ h, i })).filter(x => x.h.kind !== 'cache').sort((a, b) => order.indexOf(a.h.kind) - order.indexOf(b.h.kind)).slice(0, 3);
    cards.forEach(c => { const ts = G.targets(s, c.i);
      if (c.h.kind === 'barricade') { const spots = [10, 14, 17, 8, 12, 20, 5]; const t = spots.map(n => 'p' + n).filter(t => ts.indexOf(t) >= 0)[0]; G.play(s, c.i, t); }
      else { const free = PREF.filter(p => !s.tiles[p]); G.play(s, c.i, free[0]); } });
    G.OP_ORDER.forEach(op => { const l = G.legalAssign(s, op).filter(t => !G.manned(s, t)); if (l.length) G.assign(s, op, l[0]); });
    G.runWave(s);
  }
  return s;
}
function planKey(s) { return s.playLog.map(p => p.wave + p.card + ':' + p.target).sort().join(' '); }
function sigKey(s) { return [1, 2, 3].map(w => s.playLog.filter(p => p.wave === w).map(p => p.card).sort().join('+')).join(' | '); }
module.exports = { human, allMoves, setSeed, rnd, ri, thoughtful, sloppy, reasonable, planKey, sigKey, autoAssign, score };
if (require.main === module) {
  const N = +process.argv[2] || 600; setSeed(7); let w = 0, intelSum = 0; const keys = new Set(), sigs = {};
  for (let i = 0; i < N; i++) { const s = reasonable(1 + (i % 12)); if (s.won) { w++; intelSum += s.intel; keys.add(s.seed + '#' + planKey(s)); const k = sigKey(s); sigs[k] = (sigs[k] || 0) + 1; } }
  console.log('reasonable random plans win ' + (100 * w / N).toFixed(1) + '% (' + w + '/' + N + '), avg intel on wins ' + (w ? (intelSum / w).toFixed(2) : '-') + ', distinct winning plans ' + keys.size + ', signatures ' + Object.keys(sigs).length);
  let nw = 0; for (let sd = 1; sd <= 12; sd++) { const n = G.playRaid([], sd); const t = sloppy(sd), h = human(sd); console.log('seed ' + sd + ': careless ' + (n.won ? 'HELD' : 'FALLEN') + ' | sloppy-thoughtful ' + (t.won ? 'HELD' : 'FALLEN') + ' intel ' + t.intel + ' | human ' + (h.won ? 'HELD' : 'FALLEN') + ' intel ' + h.intel); }
}
