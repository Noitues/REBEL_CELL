// Node check for Mock C. Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./floorplan_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;

// 1. counter cycle
ok(S.mult('D', 'A') === 2 && S.mult('A', 'H') === 2 && S.mult('H', 'S') === 2 && S.mult('S', 'D') === 2, 'counter x2 along the cycle');
ok(S.mult('A', 'D') === 0.5 && S.mult('H', 'A') === 0.5 && S.mult('S', 'H') === 0.5 && S.mult('D', 'S') === 0.5 && S.mult('A', 'A') === 1, 'counter x0.5 against, x1 neutral');

// 2. shapes: rotation keeps cell count, normalizes to 0,0, rotates stars with the piece
let shapesOk = true;
S.ORDER.forEach(id => { for (let r = 0; r < 4; r++) { const s = S.shape(id, r); if (s.cells.length !== S.PIECES[id].cells.length) shapesOk = false;
  if (Math.min(...s.cells.map(c => c[0])) !== 0 || Math.min(...s.cells.map(c => c[1])) !== 0) shapesOk = false; } });
ok(shapesOk, 'every piece keeps its cell count and normalizes in all 4 rotations');
ok(JSON.stringify(S.shape('GUNNER', 1).cells.slice().sort()) === JSON.stringify([[0, 0], [1, 0]]) && S.shape('GUNNER', 1).stars[0].d === 1, 'GUNNER 1x2 rotates to 2x1 and its star turns east to south');
ok(S.shape('SAPPER', 2).stars[0].d === 2, 'star direction turns with rotation');
ok(S.whyNot('SAPPER', { x: 2, y: 1, rot: 0 }, {}) !== '' && S.whyNot('HACKER', { x: 2, y: 2, rot: 0 }, {}) !== '' && S.whyNot('HACKER', { x: 3, y: 0, rot: 0 }, {}) !== '', 'cannot place on the core room or outside the L');
ok(S.whyNot('FIXER', { x: 0, y: 0, rot: 0 }, { GUNNER: { x: 0, y: 1, rot: 0 } }) !== '', 'cannot overlap another piece');

// 3. stars: a touching neighbor gets the buff, an empty edge does nothing
{ const L = S.links({ GUNNER: { x: 0, y: 3, rot: 0 }, HACKER: { x: 1, y: 3, rot: 0 } });
  const g = L.find(l => l.from === 'GUNNER');
  ok(g && g.active && g.to === 'HACKER' && g.fx === 'dmg', 'GUNNER star touches HACKER (active link drawn)');
  const L2 = S.links({ GUNNER: { x: 0, y: 3, rot: 0 }, HACKER: { x: 3, y: 3, rot: 0 } });
  ok(!L2.find(l => l.from === 'GUNNER').active, 'no neighbor, star inactive');
  const w = S.startWave(S.newRaid(), { SAPPER: { x: 0, y: 3, rot: 0 }, GUNNER: { x: 2, y: 3, rot: 0 } });
  ok(w.byId.GUNNER.buf.hp === 4 && w.byId.GUNNER.max === 14 && w.byId.GUNNER.hp === 14, 'SAPPER star gives the touching GUNNER +4 HP'); }

// 4. fixed raids, same result twice
const GOOD = { GUNNER: { x: 2, y: 4, rot: 3 }, SAPPER: { x: 1, y: 0, rot: 0 }, FIXER: { x: 3, y: 3, rot: 2 }, HACKER: { x: 0, y: 0, rot: 0 },
  TURRET: { x: 2, y: 3, rot: 1 }, BARRICADE: { x: 1, y: 3, rot: 1 }, JAMMER: { x: 5, y: 3, rot: 2 } };
const CARELESS = { GUNNER: { x: 0, y: 0, rot: 0 }, HACKER: { x: 2, y: 0, rot: 0 }, SAPPER: { x: 0, y: 2, rot: 0 }, FIXER: { x: 3, y: 3, rot: 0 },
  TURRET: { x: 2, y: 1, rot: 0 }, BARRICADE: { x: 4, y: 2, rot: 1 }, JAMMER: { x: 1, y: 1, rot: 0 } };
function digest(r) { return JSON.stringify([r.raid.hq, r.raid.won, r.raid.history, r.waves.map(w => w.events.map(e => e.text))]); }
const g1 = S.playRaid(GOOD), g2 = S.playRaid(GOOD), c1 = S.playRaid(CARELESS), c2 = S.playRaid(CARELESS);
ok(digest(g1) === digest(g2) && digest(c1) === digest(c2), 'both fixed raids are deterministic (same events twice)');
ok(g1.raid.over && g1.raid.won && g1.raid.hq >= 4, 'thoughtful arrangement holds the site (intel ' + g1.raid.hq + '/' + S.HQ_START + ')');
ok(c1.raid.over && !c1.raid.won, 'careless arrangement loses the site (intel ' + c1.raid.hq + ')');

// 5. readability: every hit has its number, counters shown, cooldown bars fill, intel pulls explained
const texts = g1.waves.concat(c1.waves).flatMap(w => w.events.filter(e => e.kind === 'hit').map(e => e.text));
ok(texts.length > 20 && texts.every(t => / = \d+/.test(t)), 'every hit line ends in its number (' + texts.length + ' hits)');
ok(texts.some(t => /x2 \(counter\)/.test(t)) && texts.some(t => /x0\.5 \(resisted\)/.test(t)), 'log shows x2 counters and x0.5 resisted hits');
ok(g1.waves.concat(c1.waves).flatMap(w => w.events).filter(e => e.kind === 'intel').every(e => /intel -1/.test(e.text)) && c1.waves.some(w => w.events.some(e => e.kind === 'intel')), 'every intel pull says why');
{ const w = S.startWave(S.newRaid(), GOOD); let prev = 0, filled = false, mono = true, sawBar = false;
  const t = w.byId.GUNNER; // GUNNER bar fills 1 per tick up to its cooldown
  for (let i = 0; i < 12 && !w.over; i++) { S.step(w); if (t.cdc > 0 && t.cdc > prev) filled = true; if (t.cdc > S.effCd(t)) mono = false; prev = t.cdc; if (w.doors.some(d => d.bar > 0)) sawBar = true; }
  ok(filled && mono, 'GUNNER cooldown bar fills (cdc up to ' + S.effCd(t) + ') and never overflows');
  const w2 = S.startWave(S.newRaid(), { HACKER: { x: 0, y: 3, rot: 0 } }); for (let i = 0; i < 4; i++) S.step(w2);
  ok(w2.doors.some(d => d.bar > 0), 'breach bar fills with an unblocked door'); }

// 6. blocking: a piece on the entry cell slows the push to a third
{ const open = S.startWave(S.newRaid(), { HACKER: { x: 3, y: 3, rot: 0 } }), blk = S.startWave(S.newRaid(), { HACKER: { x: 1, y: 4, rot: 0 } });
  S.step(open); S.step(blk);
  ok(open.doors[2].bar === 3 && blk.doors[2].bar === 1 && blk.doors[2].blocked, 'entry cell occupied: breach bar grows 1 instead of 3 per tick'); }

// 7. knocked-out pieces rest next wave and cannot be placed
{ const raid = S.newRaid(); const w = S.playWave(raid, { HACKER: { x: 2, y: 3, rot: 0 } });
  ok(raid.resting.length === 1 && raid.resting[0] === 'HACKER', 'a lone HACKER is knocked out and rests');
  let threw = false; try { S.startWave(raid, { HACKER: { x: 2, y: 3, rot: 0 } }); } catch (e) { threw = true; }
  ok(threw, 'resting piece is rejected next wave'); }

// 8. balance: random full arrangements win 20-40 %, careless clumps lose
{ B.setSeed(11); let wins = 0, N = 3000, perfect = 0;
  for (let i = 0; i < N; i++) { const r = S.playRaid(B.randomPlan()).raid; if (r.won) { wins++; if (r.hq === S.HQ_START) perfect++; } }
  const pct = 100 * wins / N;
  ok(pct >= 20 && pct <= 40, 'random arrangements win ' + pct.toFixed(1) + '% (target 20-40 %); perfect holds ' + (100 * perfect / N).toFixed(1) + '%'); }

// 9. page smoke: drive the page's handlers with a stub DOM (place, rotate, start watch, play to the end)
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
  const code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0;
  function mk() { return { innerHTML: '', textContent: '', style: {}, disabled: false, scrollTop: 0, classList: { add() {}, remove() {} } }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) },
    setInterval: () => { intervals++; return intervals; }, clearInterval: () => { cleared++; }, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx);
  vm.runInContext(fs.readFileSync(path.join(__dirname, 'floorplan_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx);
    const run = s => vm.runInContext(s, ctx);
    // every handler named in the HTML or in rendered markup exists (catches dead buttons)
    const used = new Set(); const scan = t => (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 10 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked' + (missing.length ? ', missing ' + missing : '') + ')');
    // place by click: select GUNNER, rotate twice, click a cell
    run("grab('GUNNER'); drop(-1,-1)"); // a tray press then a drop off the board does nothing harmful
    run("grab('GUNNER'); rotateSel(); rotateSel(); lastDrop = 0; cellClick(0, 3)");
    ok(run("plan.GUNNER && plan.GUNNER.rot === 2 && plan.GUNNER.x === 0 && plan.GUNNER.y === 3"), 'click-place with rotation puts GUNNER on the plan (rot 2)');
    // R key rotates the selected piece
    run("grab('SAPPER')"); keyHandlers.forEach(f => f({ key: 'r' }));
    ok(run('selRot') === 1, 'R key rotates the selected piece');
    // drag-place: mouse down on tray piece, mouse up on a cell
    run("drop(3, 3)");
    ok(run("!!plan.SAPPER && plan.SAPPER.x === 3 && plan.SAPPER.y === 3"), 'drag from tray and drop on a cell places SAPPER');
    // invalid drop: overlap gives a message and keeps the piece selected
    run("grab('HACKER'); drop(0, 3)");
    ok(run("!plan.HACKER && sel === 'HACKER' && /cannot go there/.test(msg)"), 'overlapping drop is refused with a reason');
    // pick up a placed piece with a click, move it
    run("lastDrop = 0; cellClick(1, 4)"); // sel HACKER: place at 1,4
    ok(run("!!plan.HACKER && sel === null"), 'click-place HACKER');
    run("cellDown(1, 4); drop(1, 4)");
    ok(run("sel === 'HACKER' && !plan.HACKER"), 'mouse down + up on a placed piece picks it up');
    run("removeSel()"); ok(run("sel === null && !plan.HACKER"), 'Unplace removes the picked-up piece');
    // finish arrangement and start the watch
    run("var P = " + JSON.stringify(GOOD) + "; plan = P; sel = null; render()");
    run('startWatch()');
    ok(run("phase === 'watch' && !!w") && intervals >= 1, 'start watch begins the timed run');
    for (let i = 0; i < 5; i++) run('tickOnce()');
    ok(run('w.tick') === 5 && /BREACH|BLOCKED/.test(els.board.innerHTML) && /font-weight="900"/.test(els.board.innerHTML), 'watch ticks and redraws (breach bars and hit numbers on screen)');
    run('setSpeed(70)'); ok(intervals >= 2, 'speed buttons restart the timer');
    run('skipWave()');
    ok(run("phase === 'between' || phase === 'done'") && els.log.innerHTML.indexOf('class="intel"') >= -1 && els.log.innerHTML.length > 100, 'skip plays the wave out and fills the log');
    let guard = 0;
    while (run("phase !== 'done'") && guard++ < 6) { if (run("phase === 'between'")) run('nextWave()'); run('startWatch()'); run('skipWave()'); }
    ok(run("phase === 'done' && raid.over && raid.won"), 'a full raid plays to the end by handlers (site held, intel ' + run('raid.hq') + ')');
    run('newGame()'); ok(run("phase === 'plan' && raid.hq === 6 && Object.keys(plan).length === 0"), 'New raid resets');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.raid.hq + '/' + S.HQ_START + ', ' + (r.raid.won ? 'HELD' : 'FALLEN') + ')');
  r.waves.forEach(w => { const hits = w.events.filter(e => e.kind === 'hit'); const pick = hits.slice(0, 3).concat(w.events.filter(e => e.kind === 'intel').slice(0, 1), w.events.slice(-1));
    console.log(' wave ' + (r.waves.indexOf(w) + 1) + ': ' + pick.map(e => e.text).join(' | ')); });
}
sample('thoughtful', g1); sample('careless', c1);
if (LOG) g1.waves[0].events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
