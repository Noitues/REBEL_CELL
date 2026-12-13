// Balance explorer for Mock E. Usage: node bal.js [N]
'use strict';
const S = require('./siege_sim.js');
let seed = 1; function rnd() { seed ^= seed << 13; seed >>>= 0; seed ^= seed >>> 17; seed ^= seed << 5; seed >>>= 0; return seed / 4294967296; }
function setSeed(v) { seed = v >>> 0 || 1; }
function pick(a) { return a[Math.floor(rnd() * a.length)]; }
// a reasonable random plan: each beat, each operative goes (40 %) to its own system room, to a random inner room (30 %) or stays; power is reshuffled at 50 % of beats
function randomScript() {
  const s = S.newRaid(), script = []; let g = 0;
  while (!s.over && g++ < 200) {
    S.OP_ORDER.forEach(id => { const q = S.byId(s, id); if (q.ko > 0) return; const r = rnd(); let dest = null;
      if (r < 0.4) dest = S.SYSTEMS[S.SYS_ORDER.filter(k => S.SYSTEMS[k].op === id)[0]].room; else if (r < 0.7) dest = pick(S.INNER);
      if (dest && dest !== q.dest) { script.push({ tick: s.tick, kind: 'move', id: id, room: dest }); S.order(s, id, dest); } });
    if (rnd() < 0.5) { const bars = [0, 0, 0, 0]; let left = S.powerCap(s), g2 = 0; while (left > 0 && g2++ < 50) { const i = Math.floor(rnd() * 4); if (bars[i] < S.POWER_CAP) { bars[i]++; left--; } }
      S.SYS_ORDER.forEach((k, i) => { if (S.setPower(s, k, 0) === '') {} }); S.SYS_ORDER.forEach((k, i) => { script.push({ tick: s.tick, kind: 'pow', sys: k, bars: bars[i] }); });
      S.SYS_ORDER.forEach((k, i) => { S.setPower(s, k, bars[i]); }); }
    S.runToBeat(s);
  }
  return script;
}
// thoughtful policy (a fixed script it records): systems stay manned; SAPPER stands in the room of the most damaged door that corp units are working on;
// power follows the threat: turret when the lobby is hit, jammer when a STATUS/BRUTE is up, locks when doors fall.
function thoughtful(sloppy) {
  const s = S.newRaid(), script = []; let g = 0;
  function mv(id, room) { const q = S.byId(s, id); if (q.ko === 0 && q.dest !== room) { script.push({ tick: s.tick, kind: 'move', id: id, room: room }); S.order(s, id, room); } }
  function pw(k, b) { if (s.power[k] !== b) { script.push({ tick: s.tick, kind: 'pow', sys: k, bars: b }); S.setPower(s, k, b); } }
  while (!s.over && g++ < 200) {
    const inc = S.incoming(s), soon = inc.filter(w => !w.landed);
    const att = soon.filter(w => w.at === 'L').length, gar = soon.filter(w => w.at === 'G').length, roof = soon.filter(w => w.at === 'R').length;
    // sapper to where the pressure is: garage if garage units are coming (or the lobby's neighbor), else lobby
    const sapRoom = gar >= att ? 'GARAGE' : 'LOBBY';
    mv('GUNNER', 'LOBBY'); mv('FIXER', 'UPPER'); mv('HACKER', (s.wave === 2 && !sloppy) ? 'GARAGE' : 'ROOF'); mv('SAPPER', sapRoom);
    // power: zero everything, then set by priority
    S.SYS_ORDER.forEach(k => S.setPower(s, k, 0));
    const want = att >= gar ? { turret: 3, locks: 1, med: 1, jam: 1 } : { turret: 2, locks: 2, med: 1, jam: 1 };
    if (roof > 0) { want.jam = 2; want.locks = Math.max(0, 3 - want.jam + (att >= gar ? 0 : 0)); }
    S.SYS_ORDER.forEach(k => { if (S.setPower(s, k, want[k]) !== '') S.setPower(s, k, S.POWER_CAP - 1); });
    S.SYS_ORDER.forEach(k => { script.push({ tick: s.tick, kind: 'pow', sys: k, bars: s.power[k] }); });
    S.runToBeat(s);
  }
  return script;
}
module.exports = { randomScript, thoughtful, setSeed, rnd };
if (require.main === module) {
  const N = +process.argv[2] || 2000; setSeed(11); let w = 0, intelSum = 0;
  for (let i = 0; i < N; i++) { const r = S.playRaid(randomScript()); if (r.won) { w++; intelSum += r.intel; } }
  console.log('random plans win ' + (100 * w / N).toFixed(1) + '% (mean intel when won ' + (w ? (intelSum / w).toFixed(2) : '-') + ')');
  const sl = S.playRaid(thoughtful(true)); console.log('sloppy-thoughtful: ' + (sl.won ? 'HELD' : 'FALLEN') + ' intel ' + sl.intel); const sc = thoughtful(), r = S.playRaid(sc); console.log('thoughtful: ' + (r.won ? 'HELD' : 'FALLEN') + ' intel ' + r.intel + ' tick ' + r.tick + ' orders ' + sc.length);
  const none = S.playRaid([]); console.log('no orders: ' + (none.won ? 'HELD' : 'FALLEN') + ' intel ' + none.intel);
}
