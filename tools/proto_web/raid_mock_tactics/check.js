// Node check for Mock B: node tools/proto_web/raid_mock_tactics/check.js [--sample]
const S = require('./sim.js');
const fs = require('fs');
let bad = 0;
function ok(c, m) { console.log((c ? 'ok   ' : 'FAIL ') + m); if (!c) bad++; }

// 1. A full raid with fixed inputs gives the same result twice (the bot is deterministic under a fixed rng seed).
const a = S.playBot(4242, 'sensible', 9), b = S.playBot(4242, 'sensible', 9);
ok(S.hash(a.s) === S.hash(b.s) && a.s.over, 'fixed inputs, same result twice (' + a.s.over + ', hash ' + S.hash(a.s) + ')');
const rp = S.replay(4242, a.cmds);
ok(S.hash(rp) === S.hash(a.s), 'replaying the recorded commands reproduces the raid');

// 2. Undo inside a turn restores the exact state; it cannot cross End turn.
const g = new S.Game(7), h0 = S.hash(g.s), snap = JSON.stringify(g.s);
const c1 = S.reach(g.s, 'gunner').find(c => c[0] !== 3 || c[1] !== 8);
g.do({ c: 'move', op: 'gunner', cell: c1 });
const t1 = S.targets(g.s, 'gunner', 'shot');
if (t1.length) g.do({ c: 'act', op: 'gunner', kind: 'shot', cell: t1[0].cell });
g.undo(); g.undo();
ok(JSON.stringify(g.s) === snap && S.hash(g.s) === h0, 'undo x2 restores the turn start exactly');
g.do({ c: 'end' });
ok(!g.undo(), 'undo cannot cross End turn');

// 3. Preview equals result: a shot preview number, a push-crash preview, a barricade absorbing a hit.
const s = S.newState(11);
const u = s.units[0];
s.ops.forEach(o => { o.pos = [0, 9]; o.down = true; }); // clear the way, then place the gunner by hand
const gun = s.ops[0]; gun.down = false; gun.pos = [u.pos[0], Math.min(9, u.pos[1] + 2)];
if (s.walls[gun.pos[0] + ',' + gun.pos[1]]) gun.pos = [u.pos[0] + 1, u.pos[1]];
const tg = S.targets(s, 'gunner', 'role').find(t => t.cell[0] === u.pos[0] && t.cell[1] === u.pos[1]);
if (tg) {
  const before = u.hp; S.act(s, 'gunner', 'role', u.pos);
  const after = s.units.find(x => x.id === u.id);
  const real = before - (after ? after.hp : 0);
  ok(tg.text.startsWith('-' + Math.min(real, before)), 'gunner preview "' + tg.text + '" equals real damage ' + real);
} else ok(true, 'gunner preview skipped (no line of sight in this layout)');

const p = S.newState(3), pu = p.units[0];
p.units.forEach(x => { if (x !== pu) p.units.splice(p.units.indexOf(x), 1); });
pu.pos = [4, 2]; // above the block: pushing it south (hacker above it) crashes into the block wall
p.ops.forEach(o => { o.down = true; }); const hk = p.ops[2]; hk.down = false; hk.pos = [4, 1];
const pv = S.targets(p, 'hacker', 'push').find(t => t.cell[0] === 4 && t.cell[1] === 2);
const hp0 = pu.hp; S.act(p, 'hacker', 'push', [4, 2]);
ok(pv && pv.text.indexOf('crash -1') === 0 && pu.hp === hp0 - 1, 'push preview "' + (pv && pv.text) + '" equals real collision damage');

const q = S.newState(5), qu = q.units[0];
qu.pos = [1, 4]; qu.type = 'grunt'; q.units = [qu]; qu.intent = { to: [1, 4], path: [], attack: [1, 5], dmg: 1, pull: false };
q.ops.forEach(o => { o.down = true; }); const sp = q.ops[1]; sp.down = false; sp.pos = [0, 4]; sp.hp = 4;
q.bars.push({ pos: [1, 5], hp: 2 });
S.endTurn(q);
ok(q.bars.length === 1 && q.bars[0].hp === 1 && sp.hp === 4, 'barricade absorbs the shown hit (hp 2 -> 1, operative untouched)');

// 4. Stun crosses out an intent; the unit does nothing.
const st = S.newState(21); st.ops.forEach(o => { o.down = true; });
const hk2 = st.ops[2]; hk2.down = false; const su = st.units[0]; hk2.pos = [su.pos[0], su.pos[1] === 0 ? 1 : su.pos[1] - 1];
const pos0 = su.pos.slice(); S.act(st, 'hacker', 'stun', su.pos); st.ops[2].down = true;
st.ops[0].down = false; st.ops[0].pos = [0, 9];
S.endTurn(st);
const su2 = st.units.find(x => x.id === su.id);
ok(su2 && su2.pos[0] === pos0[0] && su2.pos[1] === pos0[1], 'a stunned unit skips its intent');

// 5. Balance bands (60 seeds each; the designer finds raids too hard).
function rate(level, n) {
  let w = 0, hq = 0;
  for (let i = 0; i < n; i++) { const r = S.playBot(1000 + i, level, 77 + i); if (r.s.over === 'held') { w++; hq += S.CFG.HQ - r.s.hq; } }
  return { win: w / n, hq: w ? hq / w : 0 };
}
const care = rate('careless', 60), sens = rate('sensible', 60), exp = rate('expert', 40);
console.log('careless ' + (care.win * 100).toFixed(0) + '%  sensible ' + (sens.win * 100).toFixed(0) + '% (avg HQ lost ' + sens.hq.toFixed(1) + ')  expert ' + (exp.win * 100).toFixed(0) + '%');
ok(care.win <= 0.05, 'careless play loses (win <= 5%)');
ok(sens.win >= 0.2 && sens.win <= 0.4, 'sensible plans win 20-40%');
ok(exp.win > sens.win, 'better play wins more often than sensible play');

// 6. The page script parses.
const html = fs.readFileSync(__dirname + '/index.html', 'utf8');
const m = html.match(/<script>([\s\S]*)<\/script>/);
let parsed = true; try { new Function(m[1]); } catch (e) { parsed = false; console.log(e.message); }
ok(parsed, 'index.html script parses');

if (process.argv.includes('--sample')) {
  function show(label, level, rs) {
    const r = S.playBot(1000 + rs, level, 77 + rs);
    console.log('\n--- ' + label + ' (' + level + ', seed ' + (1000 + rs) + '): ' + r.s.over.toUpperCase() + ', HQ ' + r.s.hq + '/' + S.CFG.HQ + ', down ' + r.s.ops.filter(o => o.down).length + ' ---');
    r.s.log.forEach(l => console.log(l));
  }
  let ws = -1, ls = -1;
  for (let i = 0; i < 40 && (ws < 0 || ls < 0); i++) {
    const r = S.playBot(1000 + i, 'sensible', 77 + i);
    if (r.s.over === 'held' && ws < 0) ws = i;
    const c = S.playBot(1000 + i, 'careless', 77 + i);
    if (c.s.over === 'lost' && ls < 0) ls = i;
  }
  show('SENSIBLE WIN', 'sensible', ws); show('CARELESS LOSS', 'careless', ls);
}
console.log(bad ? bad + ' check(s) FAILED' : 'ALL CHECKS PASSED');
process.exit(bad ? 1 : 0);
