// Node check for Mock E. Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./siege_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;

// 1. counter cycle
ok(S.mult('D', 'A') === 2 && S.mult('A', 'H') === 2 && S.mult('H', 'S') === 2 && S.mult('S', 'D') === 2, 'counter x2 along the cycle');
ok(S.mult('A', 'D') === 0.5 && S.mult('H', 'A') === 0.5 && S.mult('S', 'H') === 0.5 && S.mult('D', 'S') === 0.5 && S.mult('A', 'A') === 1, 'counter x0.5 against, x1 neutral');
ok(S.counterOf('A') === 'D' && S.counterOf('D') === 'S' && S.counterOf('H') === 'A' && S.counterOf('S') === 'H', 'counterOf names the type that beats each type');

// 2. building: 6 rooms, 3 breach points, two-way doors, every room reaches the core
{ const inner = S.INNER, outs = S.ROOM_ORDER.filter(r => S.ROOMS[r].out);
  ok(inner.length === 6 && outs.length === 3 && S.DOORS.length === 9, '6 rooms, 3 breach points (lobby door, garage, roof), 9 doors');
  const s = S.newRaid(); ok(inner.every(r => r === 'CORE' || S.pathRooms(r, 'CORE') !== null) && outs.every(r => S.route(s, r).length > 0), 'every room and every breach point reaches the server core');
  ok(S.SYS_ORDER.length === 4 && S.SYS_ORDER.map(k => S.SYSTEMS[k].type).join('') === 'ADHS' && S.SYSTEMS.turret.room === 'LOBBY' && S.SYSTEMS.med.room === 'UPPER' && S.SYSTEMS.jam.room === 'ROOF', 'four systems: turret ATTACK (lobby), locks DEFEND, med bay HEAL (upper), jammer STATUS (roof)'); }

// 3. power: 6 bars, 3 per system, refused with a reason, reactor room adds a bar, losing the reactor strips a bar
{ const s = S.newRaid(); S.SYS_ORDER.forEach(k => S.setPower(s, k, 0));
  ok(S.setPower(s, 'turret', 3) === '' && S.setPower(s, 'locks', 3) === '' && S.setPower(s, 'med', 1) !== '' && S.powerUsed(s) === 6, 'only 6 bars to share: the 7th is refused with a reason');
  ok(S.setPower(s, 'turret', 9) === '' && s.power.turret === 3, 'a system holds at most ' + S.POWER_CAP + ' bars');
  S.order(s, 'SAPPER', 'POWER'); for (let i = 0; i < 4; i++) S.step(s);
  ok(S.byId(s, 'SAPPER').room === 'POWER' && S.powerCap(s) === 7 && S.setPower(s, 'med', 1) === '', 'a crew member in the power room adds a 7th bar');
  S.order(s, 'SAPPER', 'UPPER'); for (let i = 0; i < 4; i++) S.step(s);
  ok(S.powerCap(s) === 6 && S.powerUsed(s) <= 6 && s.events.some(e => e.kind === 'power'), 'leaving the power room strips the extra bar (and says so)'); }

// 4. doors: ATTACK breakers are resisted (x0.5), STATUS breakers counter (x2); doors count as DEFEND
{ const s = S.newRaid(), grunt = { id: 91, name: 'GRUNT', type: 'A', hp: 8, max: 8, dmg: 3, room: 'OUT_L', stun: 0, pull: 0, dead: false, heal: 0 };
  s.pending = []; s.corp = [grunt]; S.SYS_ORDER.forEach(k => S.setPower(s, k, 0)); S.step(s);
  ok(S.door(s, 'BL').hp === 10 - 2 && s.events.some(e => /GRUNT#91 hits lobby door \(DEFEND\): 3 x0\.5 \(resisted\) = 2/.test(e.text)), 'GRUNT (ATTACK) on a door: x0.5 resisted = 2');
  const s2 = S.newRaid(), tech = { id: 92, name: 'TECH', type: 'S', hp: 6, max: 6, dmg: 2, room: 'OUT_L', stun: 0, pull: 0, dead: false, heal: 0 };
  s2.pending = []; s2.corp = [tech]; S.SYS_ORDER.forEach(k => S.setPower(s2, k, 0)); S.step(s2);
  ok(S.door(s2, 'BL').hp === 10 - 4 && s2.events.some(e => /TECH#92 hits lobby door \(DEFEND\): 2 x2 \(counter\) = 4/.test(e.text)), 'TECH (STATUS) on a door: x2 counter = 4');
  // route prefers the weaker door
  const s3 = S.newRaid(); const r0 = S.route(s3, 'OUT_L').map(h => h.door.id).join(); S.door(s3, 'UL').hp = 1; S.door(s3, 'LG').hp = 8; S.door(s3, 'UC').hp = 8;
  const r1 = S.route(s3, 'OUT_L').map(h => h.door.id).join();
  ok(r0 !== '' && /BL,/.test(r0) && r1 === 'BL,UL,UC', 'corp route follows the cheapest doors (' + r0 + ' then ' + r1 + ' after the stair door is damaged)'); }

// 5. crew orders and fights: movement takes a tick per room, KO crew refuse orders, turret fires on the lobby breach
{ const s = S.newRaid(); ok(S.order(s, 'GUNNER', 'LOBBY') === '' && S.eta(s, 'GUNNER', 'LOBBY') === 1 && S.order(s, 'GUNNER', 'MOON') !== '', 'orders: ETA is one tick per room; unknown room refused');
  S.step(s); ok(S.byId(s, 'GUNNER').room === 'LOBBY', 'crew arrives after its ETA');
  S.byId(s, 'FIXER').ko = 3; ok(S.order(s, 'FIXER', 'ROOF') !== '', 'a knocked-out operative refuses orders');
  const t = S.newRaid(); S.order(t, 'GUNNER', 'LOBBY'); S.step(t); t.pending = []; t.corp = [{ id: 93, name: 'MEDIC', type: 'H', hp: 30, max: 30, dmg: 2, room: 'OUT_L', stun: 0, pull: 0, dead: false, heal: 2 }];
  S.step(t); ok(t.events.some(e => /TURRET hits MEDIC#93 \(HEAL\): \d+ x2 \(counter\) = 10/.test(e.text)) && S.manned(t, 'turret'), 'the turret shoots the breach point and is MANNED by the GUNNER'); }

// 6. fixed raids, same result twice
const GOOD = B.thoughtful(), SLOPPY = B.thoughtful(true);
const CARELESS = S.OP_ORDER.map(id => ({ tick: 0, kind: 'move', id: id, room: 'POWER' })); // everyone hides in the power room
function digest(r) { return JSON.stringify([r.intel, r.won, r.tick, r.events.map(e => e.text)]); }
const g1 = S.playRaid(GOOD), g2 = S.playRaid(GOOD), c1 = S.playRaid(CARELESS), c2 = S.playRaid(CARELESS), l1 = S.playRaid(SLOPPY);
ok(digest(g1) === digest(g2) && digest(c1) === digest(c2), 'both fixed raids are deterministic (same events twice)');
ok(g1.over && g1.won && g1.intel >= 3, 'thoughtful plan (counters at each breach, power follows the threat) holds with little intel lost (' + g1.intel + '/' + S.INTEL_START + ')');
ok(l1.over && l1.won && l1.intel < S.INTEL_START && l1.intel >= 1, 'a thoughtful-but-sloppy plan holds with some intel lost (' + l1.intel + '/' + S.INTEL_START + ')');
ok(c1.over && !c1.won, 'careless plan (everyone hides in the power room) loses (intel ' + c1.intel + ')');
ok(!S.playRaid([]).won, 'giving no orders at all (everyone stays in the upper floor) loses');
ok(JSON.stringify(B.thoughtful()) === JSON.stringify(GOOD), 'the policy in bal.js still produces the fixed thoughtful script');

// 7. readability: every hit line ends in its number, pulls and intel say who, KOs are explained, repair between waves
{ const ev = g1.events.concat(c1.events, l1.events), hits = ev.filter(e => e.kind === 'hit');
  ok(hits.length > 40 && hits.every(e => / = \d+$/.test(e.text) && / x(0\.5|1|2)/.test(e.text)), 'every hit line ends in its number and shows the counter x2 / x1 / x0.5 (' + hits.length + ' hits)');
  ok(hits.some(e => e.to === 'door') && hits.some(e => e.to === 'crew') && hits.some(e => e.to === 'corp'), 'hits on doors, crew and corp units are all logged');
  const il = ev.filter(e => e.kind === 'intel' && /finished pulling/.test(e.text));
  ok(il.length > 0 && il.every(e => /intel -1/.test(e.text)) && c1.events.some(e => e.kind === 'pull'), 'every intel loss says who pulled it');
  ok(ev.some(e => e.kind === 'ko' && /knocked out/.test(e.text)) && ev.some(e => e.kind === 'breach') && g1.events.some(e => e.kind === 'repair'), 'KOs, breaches and between-wave repair are all logged');
  ok(g1.events.filter(e => e.kind === 'land').length === S.WAVES.reduce((a, w) => a + w.length, 0), 'every landing is logged'); }

// 8. balance: reasonable random plans win 20-40 %
{ B.setSeed(11); let wins = 0, N = 3000;
  for (let i = 0; i < N; i++) if (S.playRaid(B.randomScript()).won) wins++;
  const pct = 100 * wins / N;
  ok(pct >= 20 && pct <= 40, 'reasonable random plans win ' + pct.toFixed(1) + '% (target 20-40 %)'); }

// 9. page smoke: drive the page's handlers with a stub DOM
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
  const code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0, classList: { add() {}, remove() {} } }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) },
    setInterval: () => { intervals++; return intervals; }, clearInterval: () => { cleared++; }, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx);
  vm.runInContext(fs.readFileSync(path.join(__dirname, 'siege_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx);
    const run = s => vm.runInContext(s, ctx);
    // dead-button guard: every handler named in the HTML or the rendered markup exists
    const used = new Set(); const scan = t => (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 7 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked: ' + [...used].join(',') + (missing.length ? ', missing ' + missing : '') + ')');
    // every room, crew marker and power button is clickable markup
    const b = els.board.innerHTML;
    ok(S.ROOM_ORDER.every(r => b.indexOf("roomClick('" + r + "')") >= 0) && S.OP_ORDER.every(id => b.indexOf("crewClick('" + id + "')") >= 0 || els.roster.innerHTML.indexOf("crewClick('" + id + "')") >= 0) &&
      S.SYS_ORDER.every(k => els.power.innerHTML.indexOf("powClick('" + k + "',1)") >= 0 && els.power.innerHTML.indexOf("powClick('" + k + "',-1)") >= 0), 'all 9 rooms, 4 crew and 4 power +/- pairs have a handler');
    ok(/PAUSED: COMMAND BEAT/.test(b) && /COMMAND BEAT/.test(els.banner.textContent) && els.banner.className === 'beat', 'the command-beat pause is obvious (board border, label and banner)');
    // readability on the board: door HP, system power bars, units inside
    ok(/10\/10/.test(b) && /▮▮▯|▮▯▯|▮▮▮/.test(b) && /TURRET/.test(b) && /JAMMER/.test(b) && /MED BAY/.test(b) && /DOOR LOCKS/.test(b), 'the board shows door HP and system power bars in every room');
    ok(/Best answer/.test(els.vanlist.innerHTML) && /GRUNT/.test(els.vanlist.innerHTML), 'the incoming list names each unit and its best counter');
    // orders: crew then room
    run("roomClick('LOBBY')"); ok(/Click one of your crew first/.test(run('msg')), 'clicking a room with no crew selected explains what to do');
    run("crewClick('GUNNER')"); ok(run('sel') === 'GUNNER', 'click selects a crew member');
    run("roomClick('LOBBY')"); ok(run("raid.crew[0].dest") === 'LOBBY' && run('sel') === null && /1 ticks away/.test(run('msg')), 'click crew then room orders it (ETA shown)');
    run("crewClick('SAPPER')"); keyHandlers.forEach(f => f({ key: 'Escape' })); ok(run('sel') === null, 'Esc deselects');
    run("powClick('med',-1)"); run("powClick('turret',1)"); ok(run('raid.power.turret') === 2 && run('raid.power.med') === 1, 'power +/- buttons change the split');
    run("powClick('jam',1)"); run("powClick('jam',1)"); ok(/Only 6 power bars/.test(run('msg')), 'an over-budget raise is refused with a reason');
    // running: orders refused, step by timer
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} }));
    ok(run("phase") === 'run' && intervals >= 1, 'Space continues: the timer starts');
    run("crewClick('GUNNER')"); ok(run('sel') === null && /command beats/.test(run('msg')), 'orders are refused while running, with the reason');
    run("powClick('turret',1)"); ok(/command beats/.test(run('msg')), 'power changes are refused while running');
    for (let i = 0; i < 5; i++) run('tickOnce()');
    ok(run('raid.wt') === 5 && run("phase") === 'beat' && cleared >= 1, 'the run pauses by itself at the next beat (wave tick 5)');
    run('setSpeed(150)'); run('setSpeed(450)');
    // New raid, then the whole GOOD script by the page handlers
    run('newGame()'); ok(run("phase === 'beat' && raid.tick === 0 && raid.intel === SG.INTEL_START"), 'New raid resets');
    let guard = 0; const sync = tk => {
      GOOD.filter(o => o.tick === tk && o.kind === 'move').forEach(o => { run("crewClick('" + o.id + "')"); run("roomClick('" + o.room + "')"); });
      const pw = GOOD.filter(o => o.tick === tk && o.kind === 'pow');
      pw.filter(o => o.bars < run("raid.power['" + o.sys + "']")).forEach(o => { while (run("raid.power['" + o.sys + "']") > o.bars) run("powClick('" + o.sys + "',-1)"); });
      pw.forEach(o => { while (run("raid.power['" + o.sys + "']") < o.bars) { const before = run("raid.power['" + o.sys + "']"); run("powClick('" + o.sys + "',1)"); if (run("raid.power['" + o.sys + "']") === before) break; } }); };
    while (run("phase !== 'done'") && guard++ < 80) { sync(run('raid.tick')); run('skipBeat()'); }
    ok(run("phase === 'done' && raid.over") && run('raid.won') === g1.won && run('raid.intel') === g1.intel && run('raid.tick') === g1.tick, 'a full raid plays to the end by the page handlers and matches the sim result (intel ' + run('raid.intel') + ', tick ' + run('raid.tick') + ')');
    ok(/BUILDING HELD/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'end banner and log are filled');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.intel + '/' + S.INTEL_START + ', ' + (r.won ? 'HELD' : 'FALLEN') + ', ' + r.tick + ' ticks)');
  const hits = r.events.filter(e => e.kind === 'hit'), pick = [].concat(r.events.filter(e => e.kind === 'land').slice(0, 2), hits.filter(e => e.m === 2).slice(0, 2), hits.filter(e => e.to === 'door').slice(0, 1),
    r.events.filter(e => e.kind === 'breach').slice(0, 1), r.events.filter(e => e.kind === 'intel').slice(0, 1), r.events.slice(-1));
  pick.forEach(e => console.log('  ' + e.text));
}
sample('thoughtful', g1); sample('careless', c1);
if (LOG) g1.events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
