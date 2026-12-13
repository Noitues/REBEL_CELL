// Balance probe (not part of the check): win rate per play level.
const S = require('./sim.js');
const n = +process.argv[2] || 60;
if (process.argv[3]) S.setSensible(+process.argv[3], +process.argv[4] || 6);
for (const lvl of ['careless', 'sensible', 'expert']) {
  let w = 0, hq = 0, down = 0;
  const t0 = Date.now();
  for (let i = 0; i < n; i++) {
    const g = S.playBot(1000 + i, lvl, 77 + i);
    if (g.s.over === 'held') { w++; hq += 6 - g.s.hq; }
    down += g.s.ops.filter(o => o.down).length;
  }
  console.log(lvl, 'win', (100 * w / n).toFixed(0) + '%', 'avgHQloss(wins)', (hq / Math.max(1, w)).toFixed(1), 'avgDown', (down / n).toFixed(1), (Date.now() - t0) + 'ms');
}
