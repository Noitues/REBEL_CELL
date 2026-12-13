// Balance explorer for Mock D. Usage: node bal.js [N]
'use strict';
const S = require('./streethold_sim.js');
let seed = 1; function rnd() { seed ^= seed << 13; seed >>>= 0; seed ^= seed >>> 17; seed ^= seed << 5; seed >>>= 0; return seed / 4294967296; }
function setSeed(v) { seed = v >>> 0 || 1; }
// random reasonable plan: each shown van is met (80 %) by a random free squad; idle squads return to the site (60 %)
function randomScript() {
  const s = S.newRaid(), script = []; let g = 0;
  while (!s.over && g++ < 100) {
    const free = S.OP_ORDER.filter(id => S.byId(s, id).ko === 0 && !S.here(s, S.byId(s, id).seg).some(x => x.side === 'corp'));
    const chosen = {};
    S.vansShown(s).forEach(v => { if (free.length && rnd() < 0.8) { const id = free.splice(Math.floor(rnd() * free.length), 1)[0]; chosen[id] = v.seg; } });
    free.forEach(id => { if (S.byId(s, id).dest !== 'SITE' && rnd() < 0.6) chosen[id] = 'SITE'; });
    Object.keys(chosen).forEach(id => { script.push({ tick: s.tick, id, dest: chosen[id] }); S.order(s, id, chosen[id]); });
    S.runToBeat(s);
  }
  return script;
}
// thoughtful policy: each shown van goes to its counter squad; others guard the site. Returns the orders it issued (a fixed script).
function thoughtful() {
  const s = S.newRaid(), script = []; let g = 0;
  const want = { A: 'SAPPER', D: 'HACKER', H: 'GUNNER', S: 'FIXER' };
  while (!s.over && g++ < 100) {
    const dest = {}; S.OP_ORDER.forEach(id => { dest[id] = 'SITE'; });
    S.vansShown(s).forEach(v => { const id = want[S.UNITS[v.unit].type]; if (dest[id] === 'SITE') dest[id] = v.seg; });
    S.OP_ORDER.forEach(id => { const q = S.byId(s, id);
      if (q.ko > 0) return;
      const fighting = S.here(s, q.seg).some(x => x.side === 'corp');
      if (fighting && dest[id] === 'SITE') return; // finish the fight
      if (q.dest !== dest[id]) { script.push({ tick: s.tick, id, dest: dest[id] }); S.order(s, id, dest[id]); } });
    S.runToBeat(s);
  }
  return script;
}
module.exports = { randomScript, thoughtful, setSeed, rnd };
if (require.main === module) {
  const N = +process.argv[2] || 2000; setSeed(11); let w = 0;
  for (let i = 0; i < N; i++) if (S.playRaid(randomScript()).won) w++;
  console.log('random plans win ' + (100 * w / N).toFixed(1) + '%');
  const sc = thoughtful(), r = S.playRaid(sc); console.log('thoughtful: ' + (r.won ? 'HELD' : 'FALLEN') + ' intel ' + r.intel + ' tick ' + r.tick + ' orders ' + JSON.stringify(sc));
  const none = S.playRaid([]); console.log('no orders: ' + (none.won ? 'HELD' : 'FALLEN') + ' intel ' + none.intel);
}
