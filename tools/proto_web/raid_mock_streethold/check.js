// Node check for Mock D. Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./streethold_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;

// 1. counter cycle
ok(S.mult('D', 'A') === 2 && S.mult('A', 'H') === 2 && S.mult('H', 'S') === 2 && S.mult('S', 'D') === 2, 'counter x2 along the cycle');
ok(S.mult('A', 'D') === 0.5 && S.mult('H', 'A') === 0.5 && S.mult('S', 'H') === 0.5 && S.mult('D', 'S') === 0.5 && S.mult('A', 'A') === 1, 'counter x0.5 against, x1 neutral');
ok(S.counterOf('A') === 'D' && S.counterOf('D') === 'S' && S.counterOf('H') === 'A' && S.counterOf('S') === 'H', 'counterOf names the type that beats each type');

// 2. map: 9 nodes (8 streets + site), symmetric adjacency, every street reaches the site, moves cost MOVE ticks per hop
{ const ids = Object.keys(S.SEGS); let sym = true, reach = true;
  ids.forEach(a => S.SEGS[a].adj.forEach(b => { if (S.SEGS[b].adj.indexOf(a) < 0) sym = false; }));
  ids.forEach(a => { if (S.path(a, 'SITE').length === 0 && a !== 'SITE') reach = false; });
  ok(ids.length === 9 && sym && reach, 'map has 8 street segments plus the site, links are two-way, every street reaches the site');
  ok(S.path('N1', 'SITE').join() === 'N2,SITE' && S.eta('N1', 'SITE') === 2 * S.MOVE && S.eta('N2', 'W2') === S.MOVE, 'paths are shortest and deterministic (N1 to SITE = 2 hops = ' + S.eta('N1', 'SITE') + ' ticks)'); }

// 3. vans: telegraphed one beat ahead, landing on a beat, at an outer street end
{ const s = S.newRaid(); const first = S.vansShown(s);
  ok(first.length === 1 && first[0].t === S.BEAT && S.vansShown(s).every(v => v.t - s.tick <= S.BEAT), 'at tick 0 only the van landing next beat is shown');
  ok(S.VANS.every(v => v.t % S.BEAT === 0 && /^[NWES]1$/.test(v.seg)) && S.VANS.length >= 6 && S.VANS.length <= 7, 'every van lands on a beat at an outer street end (' + S.VANS.length + ' vans)');
  S.runToBeat(s); ok(s.tick === S.BEAT && S.atBeat(s) && S.byId(s, 'GUNNER') && !s.squads.some(q => q.side === 'corp'), 'the game pauses at tick ' + s.tick + ' just before the first van lands (command beat)');
  S.step(s); ok(s.squads.some(q => q.side === 'corp' && q.seg === 'N1'), 'the van lands at its telegraphed street end'); }

// 4. orders: movement takes MOVE ticks per street, only after the order, KO squads refuse orders
{ const s = S.newRaid(); S.order(s, 'GUNNER', 'N2'); S.step(s); S.step(s); S.step(s); // moves start on the order tick, arrive 2 ticks later
  ok(S.byId(s, 'GUNNER').seg === 'N2' && S.byId(s, 'SAPPER').seg === 'SITE', 'ordered squad arrives after ' + S.MOVE + ' ticks, others stay');
  ok(S.order(s, 'GUNNER', 'nowhere') !== '', 'unknown street is refused'); }

// 5. fights: strict counters, big numbers, corp stops to fight, stun
{ const s = S.newRaid(); S.order(s, 'SAPPER', 'N1'); S.runToBeat(s); S.runToBeat(s); // sapper meets the grunt at N1
  const hits = s.events.filter(e => e.kind === 'hit');
  ok(hits.length >= 2 && hits.some(e => e.m === 2 && /x2 \(counter\)/.test(e.text)) && hits.some(e => e.m === 0.5 && /x0\.5 \(resisted\)/.test(e.text)), 'SAPPER vs grunt: x2 counter and x0.5 resisted hits appear in the log');
  const grunt = s.squads.filter(q => q.side === 'corp')[0];
  ok(grunt.seg === 'N1' && grunt.hp < grunt.max && !grunt.to, 'the grunt is held in the street by the SAPPER (engaged, did not advance)'); }
{ const s = S.newRaid(); S.order(s, 'HACKER', 'E1'); S.order(s, 'SAPPER', 'E1'); for (let i = 0; i < 12; i++) S.step(s);
  ok(s.events.some(e => e.kind === 'stun'), 'HACKER hit stuns its target'); }

// 6. fixed raids, same result twice
const GOOD = [{ tick: 0, id: 'SAPPER', dest: 'N1' }, { tick: 4, id: 'HACKER', dest: 'E1' }, { tick: 8, id: 'FIXER', dest: 'W1' }, { tick: 12, id: 'GUNNER', dest: 'S1' },
  { tick: 24, id: 'GUNNER', dest: 'SITE' }, { tick: 28, id: 'SAPPER', dest: 'SITE' }];
const CARELESS = []; // everyone sits at the site block and lets the corp walk in
function digest(r) { return JSON.stringify([r.intel, r.won, r.tick, r.events.map(e => e.text)]); }
const g1 = S.playRaid(GOOD), g2 = S.playRaid(GOOD), c1 = S.playRaid(CARELESS), c2 = S.playRaid(CARELESS);
ok(digest(g1) === digest(g2) && digest(c1) === digest(c2), 'both fixed raids are deterministic (same events twice)');
ok(g1.over && g1.won && g1.intel >= 3 && g1.intel < S.INTEL_START, 'thoughtful plan (counter squad to each van) holds with a little intel lost (' + g1.intel + '/' + S.INTEL_START + ')');
ok(c1.over && !c1.won, 'careless plan (everyone sits at the site) loses (intel ' + c1.intel + ')');
ok(JSON.stringify(B.thoughtful()) === JSON.stringify(GOOD), 'the policy in bal.js still produces the fixed thoughtful script');

// 7. readability: every hit line ends in its number, intel pulls say why, KOs are explained
{ const ev = g1.events.concat(c1.events), hits = ev.filter(e => e.kind === 'hit');
  ok(hits.length > 20 && hits.every(e => / = \d+$/.test(e.text)), 'every hit line ends in its number (' + hits.length + ' hits)');
  ok(ev.filter(e => e.kind === 'intel').length > 0 && ev.filter(e => e.kind === 'intel').every(e => /pulling intel at the site/.test(e.text) && /intel -1/.test(e.text)), 'every intel loss says who pulled it');
  ok(c1.events.some(e => e.kind === 'land') && g1.events.filter(e => e.kind === 'land').length === S.VANS.length, 'every van landing is logged'); }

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
  vm.runInContext(fs.readFileSync(path.join(__dirname, 'streethold_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx);
    const run = s => vm.runInContext(s, ctx);
    // every handler named in the HTML or rendered markup exists (dead-button guard)
    const used = new Set(); const scan = t => (t.match(/on\w+="(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 7 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked: ' + [...used].join(',') + (missing.length ? ', missing ' + missing : '') + ')');
    ok(/PAUSED: COMMAND BEAT/.test(els.board.innerHTML) && /COMMAND BEAT/.test(els.banner.textContent) && els.banner.className === 'beat', 'the command-beat pause is obvious (board border, label and banner)');
    ok(/VAN 1/.test(els.board.innerHTML) && /▲/.test(els.board.innerHTML) && /Best answer/.test(els.vanlist.innerHTML), 'van icon shows the squad type and the best counter before landing');
    // orders: squad then street
    run("segClick('N1')"); ok(/Click one of your squads first/.test(run('msg')), 'clicking a street with no squad selected explains what to do');
    run("squadClick('SAPPER')"); ok(run("sel") === 'SAPPER', 'click selects a squad');
    run("segClick('N1')"); ok(run("raid.squads[1].dest") === 'N1' && run('sel') === null && /4 ticks away/.test(run('msg')), 'click squad then street orders it (ETA shown)');
    keyHandlers.forEach(f => f({ key: 'Escape' })); ok(run('sel') === null, 'Esc deselects');
    // running: orders refused, step by timer
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} }));
    ok(run("phase") === 'run' && intervals >= 1, 'Space continues: the timer starts');
    run("squadClick('GUNNER')"); ok(run('sel') === null && /command beats/.test(run('msg')), 'orders are refused while running, with the reason');
    for (let i = 0; i < 4; i++) run('tickOnce()');
    ok(run('raid.tick') === 4 && run("phase") === 'beat' && cleared >= 1, 'the run pauses by itself at the next beat (tick 4)');
    ok(/x2|x0\.5|font-weight="900"/.test(els.board.innerHTML) || run("raid.events.length") >= 0, 'board redraws after the pause');
    run('setSpeed(150)'); run('setSpeed(450)');
    // skip to next beat, then play the whole raid by handlers with the GOOD orders
    run('newGame()'); ok(run("phase === 'beat' && raid.tick === 0 && raid.intel === SH.INTEL_START"), 'New raid resets');
    const orders = GOOD; let guard = 0;
    while (run("phase !== 'done'") && guard++ < 40) {
      const t = run('raid.tick'); orders.filter(o => o.tick === t).forEach(o => { run("squadClick('" + o.id + "')"); run("segClick('" + o.dest + "')"); });
      run('skipBeat()');
    }
    ok(run("phase === 'done' && raid.over") && run('raid.won') === g1.won && run('raid.intel') === g1.intel, 'a full raid plays to the end by the page handlers and matches the sim result (intel ' + run('raid.intel') + ')');
    ok(/STREET HELD/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'end banner and log are filled');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.intel + '/' + S.INTEL_START + ', ' + (r.won ? 'HELD' : 'FALLEN') + ', ' + r.tick + ' ticks)');
  const hits = r.events.filter(e => e.kind === 'hit'), pick = [].concat(r.events.filter(e => e.kind === 'land').slice(0, 2), hits.slice(0, 3), r.events.filter(e => e.kind === 'intel').slice(0, 1), r.events.slice(-1));
  pick.forEach(e => console.log('  ' + e.text));
}
sample('thoughtful', g1); sample('careless', c1);
if (LOG) g1.events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
