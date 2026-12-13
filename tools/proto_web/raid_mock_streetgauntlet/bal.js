// Balance helpers for Mock H: bots that play the sim through its public API (no DOM). Usage: node bal.js [N]  (win-rate table + search)
'use strict';
const G = require('./gauntlet_sim.js');
let seedv = 1;
function setSeed(n) { seedv = n >>> 0; }
function rnd() { seedv = (Math.imul(seedv, 1664525) + 1013904223) >>> 0; return seedv / 4294967296; }
function ri(n) { return Math.floor(rnd() * n); }

function score(s) { // higher is better, read after a simulated wave
  return s.intel * 100 + s.killed * 4 - s.lost * 12 + (s.won ? 50 : 0) + Object.keys(s.pos).length;
}
function simWave(s) { const c = G.clone(s); c.snaps = []; G.runWave(c); return c; }
function autoAssign(s) { // greedy: each operative takes the target that scores best in a simulated wave (ties: first)
  G.OP_ORDER.forEach(op => { let best = null, bv = -1e9; const cur = s.ops[op].at;
    G.legalAssign(s, op).forEach(t => { if (G.manned(s, t) && G.manned(s, t) !== op) return; const c = G.clone(s); G.assign(c, op, t); const v = score(simWave(c)); if (v > bv + 1e-9) { bv = v; best = t; } });
    if (best !== null) G.assign(s, op, best); else if (cur) G.assign(s, op, null); });
}
function allMoves(s) { const out = []; s.hand.forEach((h, i) => { if (!h.used) G.targets(s, i).forEach(t => out.push([i, t])); }); return out; }
// one planning phase: play 3 cards; pickFn(scoredMoves) chooses which scored move to take (best by default)
function planWave(s, pickFn) {
  for (let k = 0; k < G.PLAYS; k++) {
    const moves = allMoves(s).map(m => { const c = G.clone(s); G.play(c, m[0], m[1]); autoAssign(c); return { m, v: score(simWave(c)) }; });
    if (!moves.length) break; moves.sort((a, b) => b.v - a.v);
    const ch = pickFn ? pickFn(moves) : moves[0]; G.play(s, ch.m[0], ch.m[1]);
  }
  autoAssign(s);
}
function thoughtful(seed, pickFn) { const s = G.newRaid(seed); while (!s.over) { planWave(s, pickFn); G.runWave(s); } return s; }
function sloppy(seed) { // thoughtful but takes the 3rd-best idea at each play after the first
  let n = 0; return thoughtful(seed, ms => ms[Math.min(ms.length - 1, (n++ % 3 === 0) ? 0 : 2)]);
}
// A "reasonable" random plan: random cards and targets, but positions only on buildings that overlook some segment the corp can use, and street ops on usable streets
function reasonable(seed) {
  const s = G.newRaid(seed);
  while (!s.over) {
    for (let k = 0; k < G.PLAYS; k++) {
      const idx = []; s.hand.forEach((h, i) => { if (!h.used) idx.push(i); }); const i = idx[ri(idx.length)];
      let ts = G.targets(s, i); const kind = s.hand[i].kind;
      const use = {}; entriesOf(s).forEach(e => G.route(s, e, false).concat(G.route(s, e, true)).forEach(x => use[x] = 1));
      if (!G.CARDS[kind].street) { const good = ts.filter(t => G.bldgOf(t).reach.some(r => use[r] || r === 'SITE')); if (good.length) ts = good; }
      else if (kind !== 'open') { const good = ts.filter(t => use[t]); if (good.length) ts = good; }
      G.play(s, i, ts[ri(ts.length)]);
    }
    G.OP_ORDER.forEach(op => { const l = G.legalAssign(s, op).filter(t => !G.manned(s, t)); if (l.length) G.assign(s, op, l[ri(l.length)]); });
    G.runWave(s);
  }
  return s;
}
function entriesOf(s) { const o = []; G.WAVES[s.wave].forEach(x => { if (o.indexOf(x.e) < 0) o.push(x.e); }); return o; }
// A human-like plan without a simulator: score the corp route by how much attack / stun cover it walks through, then take the 3 plays that raise it most
const W = { sniper: 1.2, rig: 1.0, jam: 1.0, safe: 0.2 };
function cover(s) {
  let tot = 0;
  entriesOf(s).forEach(e => { G.route(s, e, false).concat(['SITE']).forEach(id => {
    const ticks = id === 'SITE' ? G.PULL : G.cost(s, G.segOf(id)) + (s.blocks[id] ? 3 : 0); let v = 0;
    G.BLDGS.forEach(b => { const p = s.pos[b.id]; if (!p || b.reach.indexOf(id) < 0) return; v += W[p.kind] + (b.adj.some(a => s.pos[a] && s.pos[a].kind !== 'safe') && p.kind !== 'safe' ? 0.3 : 0); });
    tot += v * ticks; }); });
  return tot;
}
function human(seed, noise) {
  const s = G.newRaid(seed);
  while (!s.over) {
    for (let k = 0; k < G.PLAYS; k++) {
      const base = cover(s), moves = allMoves(s).map(m => { const c = G.clone(s); G.play(c, m[0], m[1]); return { m, v: cover(c) - base + (G.CARDS[s.hand[m[0]].kind].street ? 0 : 0.01) }; });
      if (!moves.length) break; moves.sort((a, b) => b.v - a.v || a.m[0] - b.m[0] || (a.m[1] < b.m[1] ? -1 : 1)); const ch = noise ? moves[Math.min(moves.length - 1, ri(3))] : moves[0]; G.play(s, ch.m[0], ch.m[1]);
    }
    G.OP_ORDER.forEach(op => { const l = G.legalAssign(s, op).filter(t => !G.manned(s, t)); if (l.length) G.assign(s, op, l[0]); });
    G.runWave(s);
  }
  return s;
}
function planKey(s) { return s.playLog.map(p => p.wave + p.card + ':' + p.target).sort().join(' '); }
function sigKey(s) { return [1, 2, 3].map(w => s.playLog.filter(p => p.wave === w).map(p => p.card).sort().join('+')).join(' | '); }
module.exports = { human, cover, entriesOf, allMoves, setSeed, rnd, ri, thoughtful, sloppy, reasonable, planKey, sigKey, autoAssign, score };
if (require.main === module) {
  const N = +process.argv[2] || 600; setSeed(7); let w = 0, intelSum = 0; const keys = new Set(), sigs = {};
  for (let i = 0; i < N; i++) { const s = reasonable(1 + (i % 12)); if (s.won) { w++; intelSum += s.intel; keys.add(s.seed + '#' + planKey(s)); const k = sigKey(s); sigs[k] = (sigs[k] || 0) + 1; } }
  console.log('reasonable random plans win ' + (100 * w / N).toFixed(1) + '% (' + w + '/' + N + '), avg intel on wins ' + (w ? (intelSum / w).toFixed(2) : '-') + ', distinct winning plans ' + keys.size + ', distinct card-kind signatures ' + Object.keys(sigs).length);
  for (let sd = 1; sd <= 12; sd++) { const t = human(sd), l = human(sd, true); console.log('seed ' + sd + ': human ' + (t.won ? 'HELD' : 'FALLEN') + ' intel ' + t.intel + ' | human+noise ' + (l.won ? 'HELD' : 'FALLEN') + ' intel ' + l.intel); }
}
