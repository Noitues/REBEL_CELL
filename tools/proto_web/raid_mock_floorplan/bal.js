// Balance explorer: random arrangements. node bal.js [N]
'use strict';
const S = require('./floorplan_sim.js');
let seed = 11; function rnd() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; }
function randomPlan() {
  for (let tries = 0; tries < 50; tries++) {
    const plan = {}; let okAll = true;
    for (const id of S.ORDER) {
      let ok = false;
      for (let k = 0; k < 60 && !ok; k++) {
        const p = { x: Math.floor(rnd() * S.W), y: Math.floor(rnd() * S.H), rot: Math.floor(rnd() * 4) };
        if (!S.whyNot(id, p, plan)) { plan[id] = p; ok = true; }
      }
      if (!ok) { okAll = false; break; }
    }
    if (okAll) return plan;
  }
  return null;
}
module.exports = { randomPlan, rnd, setSeed: function (s) { seed = s; } };
if (require.main === module) {
  const N = +process.argv[2] || 3000; let wins = 0; const hist = {}; let best = null, bestHq = -1;
  for (let i = 0; i < N; i++) {
    const pl = randomPlan(); const r = S.playRaid(pl).raid;
    if (r.won) { wins++; hist[r.hq] = (hist[r.hq] || 0) + 1; if (r.hq > bestHq) { bestHq = r.hq; best = pl; } }
  }
  console.log('random wins', wins + '/' + N, (100 * wins / N).toFixed(1) + '%', 'win intel hist', JSON.stringify(hist), 'best', bestHq);
  console.log(JSON.stringify(best));
}
