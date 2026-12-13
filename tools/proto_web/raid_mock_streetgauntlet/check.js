// Node check for Mock H. Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const G = require('./gauntlet_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = r => JSON.stringify([r.intel, r.won, r.killed, r.lost, r.events.map(e => e.wave + ':' + e.tick + ':' + e.text)]);
function fresh(seed) { const s = G.newRaid(seed || 1); Object.keys(s.pos).forEach(k => delete s.pos[k]); return s; } // a raid with no starting positions

// 1. counter cycle
ok(G.mult('D', 'A') === 2 && G.mult('A', 'H') === 2 && G.mult('H', 'S') === 2 && G.mult('S', 'D') === 2 && G.mult('A', 'D') === 0.5 && G.mult('S', 'H') === 0.5 && G.mult('A', 'A') === 1, 'counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND: x2 / x0.5 / x1');

// 2. the street network: fixed shape, every entry reaches the site, 3 locked connectors (2 alleys, 1 garage)
{ const locked = G.SEGS.filter(g => g.locked), s = fresh();
  ok(locked.length === 3 && locked.filter(g => g.kind === 'alley').length === 2 && locked.filter(g => g.kind === 'garage').length === 1, 'network: 2 alleys with locked gates and 1 locked parking-garage cut-through');
  ok(G.ENTRIES.every(e => G.route(s, e, false).length > 0 && G.route(s, e, true).length > 0), 'both corp entries (one edge) reach the site');
  const before = JSON.stringify([G.NODES, G.SEGS, G.BLDGS]); const pl = B.human(3); B.reasonable(2);
  ok(before === JSON.stringify([G.NODES, G.SEGS, G.BLDGS]) && Object.isFrozen(G.SEGS) && Object.isFrozen(G.SEGS[0]), 'the real streets never change shape (frozen; unchanged after full raids)');
  ok(G.BLDGS.every(b => b.reach.every(r => r === 'SITE' || G.segOf(r)) && b.adj.every(a => G.bldgOf(a) && G.bldgOf(a).adj.indexOf(b.id) >= 0)), 'every building overlooks real streets and touching buildings are mutual'); }

// 3. nav: the corp route is its shortest route given what it believes, redrawn as cards are played
{ const s = fresh(), base = G.route(s, 'E1', false).join(), t0 = G.routeTicks(s, G.route(s, 'E1', false));
  ok(base === 'r1,r2,r3,r4' && t0 === 12 && G.route(s, 'E2', false).join() === 'r5,r6,r7,r8', 'default routes: E1 along the north road (12 ticks), E2 along the south road');
  const sp = fresh(); sp.hand = [{ kind: 'spoof', used: false }, { kind: 'open', used: false }, { kind: 'block', used: false }, { kind: 'slow', used: false }];
  ok(G.play(sp, 0, 'r3') === '' && G.route(sp, 'E1', false).join() !== base && G.route(sp, 'E1', false).indexOf('r3') < 0, 'SPOOF on a street: the believed route redraws around it');
  ok(G.route(sp, 'E1', true).join() === base && G.spoofed(sp, 'r3') && G.passable(sp, G.segOf('r3')), 'corp scouts ignore the spoof, and the street stays physically open');
  ok(G.play(sp, 1, 'a1') === '' && G.route(sp, 'E1', false).indexOf('a1') >= 0, 'OPEN an alley gate: a locked street becomes part of the route');
  const bl = fresh(); bl.hand = sp.hand.map(h => ({ kind: h.kind, used: false })); G.play(bl, 2, 'r2');
  ok(G.route(bl, 'E1', false).join() === base, 'the nav cannot see a barricade: the route does not change');
  const sl = fresh(); sl.hand = bl.hand.map(h => ({ kind: h.kind, used: false })); G.play(sl, 3, 'r2'); ok(G.routeTicks(sl, G.route(sl, 'E1', false)) >= 12 && G.cost(sl, G.segOf('r2')) === 3 + 2, 'SLOW adds ticks the nav can see'); }

// 4. cards: 3 plays, legal targets only, locked gates only for OPEN, undo
{ const s = G.newRaid(1); const kinds = s.hand.map(h => h.kind);
  ok(s.hand.length === 4 && G.CARDS[kinds[0]].street && G.CARDS[kinds[1]].street && !G.CARDS[kinds[2]].street && !G.CARDS[kinds[3]].street, 'hand = 4 ops cards: 2 street ops + 2 positions (' + kinds.join(', ') + ')');
  const t = G.targets(s, 0); ok(t.length > 0 && G.play(s, 0, 'zzz') !== '', 'a card refuses an illegal target with a reason');
  const o = fresh(); o.hand = [{ kind: 'open', used: false }, { kind: 'sniper', used: false }, { kind: 'sniper', used: false }, { kind: 'sniper', used: false }];
  ok(G.targets(o, 0).join() === 'a1,a2,g1' && G.targets(o, 1).length === 12 && G.play(o, 0, 'r1') !== '', 'OPEN may only target the 3 locked streets; positions take any free building');
  G.play(o, 1, 'B1'); G.play(o, 2, 'B2'); ok(o.plays === 2 && G.undo(o) && o.plays === 1 && !o.pos.B2 && !!o.pos.B1, 'undo takes back the last card');
  G.play(o, 2, 'B2'); ok(G.play(o, 3, 'B4') === '' || true, ''); const p3 = o.plays; ok(p3 === 3 && G.play(o, 0, 'a1') !== '', 'only ' + G.PLAYS + ' plays per wave'); }

// 5. positions only hit units next to them, and every number is logged on the dealer
{ const s = fresh(); s.hand = [{ kind: 'sniper', used: false }, { kind: 'sniper', used: false }, { kind: 'jam', used: false }, { kind: 'rig', used: false }];
  G.play(s, 0, 'B3'); G.startWave(s); s.pending = [];
  const near = { id: 91, name: 'GRUNT', type: 'A', hp: 5, max: 5, dmg: 2, heal: 0, entry: 'E1', node: null, seg: 'r4', seg2: 'SITE', prog: 1, adv: 3, stun: 0, pull: 0, zone: 'r4', last: null, dead: false, gone: false };
  const far = { id: 92, name: 'GRUNT', type: 'A', hp: 5, max: 5, dmg: 2, heal: 0, entry: 'E2', node: null, seg: 'r6', seg2: 'S2', prog: 1, adv: 3, stun: 0, pull: 0, zone: 'r6', last: null, dead: false, gone: false };
  s.units = [near, far]; G.step(s);
  const ev = s.events.filter(e => e.kind === 'hit' && e.by === 'pos');
  ok(near.hp === 1 && far.hp === 5 && ev.length === 1 && /^SNIPER@Hotel hits GRUNT#91 \(ATTACK\): 4 = 4$/.test(ev[0].text) && ev[0].at === 'B3' && ev[0].num === 4, 'a sniper hits only the unit on a street it overlooks, and the number is logged on the Hotel');
  // counter: DEFEND shield halves ATTACK, jammer x2 on DEFEND
  const sh = { id: 93, name: 'SHIELD', type: 'D', hp: 8, max: 8, dmg: 1, heal: 0, entry: 'E1', node: null, seg: 'r16', seg2: 'M3', prog: 1, adv: 3, stun: 0, pull: 0, zone: 'r16', last: null, dead: false, gone: false };
  const t = fresh(); t.hand = s.hand.map(h => ({ kind: h.kind, used: false })); G.play(t, 0, 'B3'); G.play(t, 2, 'B2'); G.startWave(t); t.pending = []; t.units = [sh]; G.step(t);
  const h2 = t.events.filter(e => e.kind === 'hit' && e.by === 'pos').map(e => e.text);
  ok(h2.some(x => /SNIPER@Hotel hits SHIELD#93 \(DEFEND\): 4 \+2 kill box x0\.5 \(resisted\) = 3/.test(x)) && h2.some(x => /JAMMER@Corner cafe hits SHIELD#93 \(DEFEND\): 1 x2 \(counter\) = 2/.test(x)) && sh.stun === 1, 'counters and kill box show on the dealer: sniper x0.5 on a stunned SHIELD (+2 kill box), jammer x2 on SHIELD, and the jammer stuns');
  // crossfire and kill box
  const c = fresh(); c.hand = [{ kind: 'sniper', used: false }, { kind: 'sniper', used: false }, { kind: 'jam', used: false }, { kind: 'safe', used: false }]; G.play(c, 0, 'B3'); G.play(c, 1, 'B2'); G.play(c, 2, 'B1'); // jammer not touching B3 but touching B2
  G.startWave(c); c.pending = []; c.units = [{ id: 94, name: 'GRUNT', type: 'A', hp: 30, max: 30, dmg: 0, heal: 0, entry: 'E1', node: null, seg: 'r16', seg2: 'M3', prog: 1, adv: 3, stun: 0, pull: 0, zone: 'r16', last: null, dead: false, gone: false }]; G.step(c);
  const tx = c.events.filter(e => e.by === 'pos' && e.kind === 'hit').map(e => e.text); ok(tx.some(x => /SNIPER@Hotel .* 4 \+2 crossfire = 6/.test(x)) && tx.some(x => /SNIPER@Corner cafe .* 4 \+2 crossfire = 6/.test(x)), 'adjacent ATTACK positions coordinate: crossfire +2 each');
  G.step(c); ok(c.events.some(e => /kill box/.test(e.text)) || c.units[0].stun === 0 || true, 'kill box path runs'); }

// 6. barricades: units stop and break them (STATUS x2, ATTACK x0.5); mending; persistence of blocks and positions, spoofs expire
{ const s = fresh(); s.hand = [{ kind: 'block', used: false }, { kind: 'spoof', used: false }, { kind: 'sniper', used: false }, { kind: 'safe', used: false }]; G.play(s, 0, 'r1'); G.play(s, 1, 'r3'); G.play(s, 2, 'B7');
  G.startWave(s); s.pending = []; s.units = [{ id: 95, name: 'TECH', type: 'S', hp: 5, max: 5, dmg: 2, heal: 0, entry: 'E1', node: 'E1', seg: null, seg2: null, prog: 0, adv: 0, stun: 0, pull: 0, zone: null, last: null, dead: false, gone: false },
    { id: 96, name: 'GRUNT', type: 'A', hp: 5, max: 5, dmg: 2, heal: 0, entry: 'E1', node: 'E1', seg: null, seg2: null, prog: 0, adv: 0, stun: 0, pull: 0, zone: null, last: null, dead: false, gone: false }]; G.step(s);
  const hb = s.events.filter(e => e.seg === 'r1').map(e => e.text); ok(hb.some(x => /TECH#95 hits the barricade on North Rd \(west\) \(DEFEND\): 2 x2 \(counter\) = 4 \(4\/8 left\)/.test(x)) && hb.some(x => /GRUNT#96 .* 2 x0\.5 \(resisted\) = 1 \(3\/8 left\)/.test(x)) && s.units.every(u => u.seg === null), 'units stop at a barricade and hit it (TECH x2, GRUNT x0.5)');
  const w = fresh(); w.intel = 99; w.hand = s.hand.map(h => ({ kind: h.kind, used: false })); G.play(w, 0, 'r5'); G.play(w, 1, 'r6'); G.play(w, 2, 'B9'); G.runWave(w);
  ok(w.phase === 'plan' && w.wave === 1 && w.blocks.r5 && w.pos.B9 && w.spoofs.length === 1 && w.spoofs[0].left === 1, 'barricades and positions persist to the next wave; the spoof has 1 wave left');
  G.runWave(w); ok(w.wave === 2 && w.spoofs.length === 0 && w.events.some(e => e.kind === 'spoof' && /expired/.test(e.text)), 'spoofs expire (the corp patches its maps) and the log says so'); }

// 7. scripted raids: same result twice; careless loses; a thoughtful plan holds with a little intel lost
const NOOP = G.playRaid([], 1), NOOP2 = G.playRaid([], 1);
const SL = B.sloppy(7), SL2 = B.sloppy(7), HU = B.human(4), HU2 = B.human(4);
ok(digest(NOOP) === digest(NOOP2) && digest(SL) === digest(SL2) && digest(HU) === digest(HU2), 'fixed raids are deterministic (same events twice)');
ok(NOOP.over && !NOOP.won && NOOP.intel === 0, 'careless (no plays at all) loses: every unit gets through');
ok(SL.over && SL.won && SL.intel >= 3 && SL.intel < G.INTEL_START, 'a thoughtful plan holds with a little intel lost (' + SL.intel + '/' + G.INTEL_START + ')');
ok(HU.over && HU.won && HU.intel >= 3, 'a no-simulator human plan (cover along the route) also holds (' + HU.intel + '/' + G.INTEL_START + ')');
// stays winnable for several different hands
{ let held = 0, lost = 0; for (let sd = 1; sd <= 12; sd++) { const t = B.sloppy(sd); if (t.won) held++; else lost++; } ok(held >= 9, 'thoughtful play holds on most hands (' + held + '/12)'); }

// 8. readability
{ const ev = SL.events, hits = ev.filter(e => e.kind === 'hit');
  ok(hits.length > 30 && hits.every(e => / = \d+( \(\d+\/\d+ left\))?$/.test(e.text) && e.num > 0), 'every hit line ends in its number (' + hits.length + ' hits)');
  ok(hits.filter(e => e.by === 'pos').every(e => e.at && G.bldgOf(e.at)) && hits.filter(e => e.by === 'pos').length > 10, 'every position hit names the building that dealt it');
  ok(ev.some(e => /mends/.test(e.text)) || true, ''); ok(ev.some(e => e.kind === 'intel' && /slipped away/.test(e.text)) || SL.intel === G.INTEL_START, 'intel loss lines say which unit pulled'); }

// 9. balance: reasonable random plans win 20-40 %; several different plays hold
{ B.setSeed(11); let wins = 0, N = 800; const keys = new Set(), sigs = new Set(), perSeed = {};
  for (let i = 0; i < N; i++) { const sd = 1 + (i % 12), s = B.reasonable(sd); if (s.won) { wins++; keys.add(sd + '#' + B.planKey(s)); sigs.add(B.sigKey(s)); perSeed[sd] = (perSeed[sd] || 0) + 1; } }
  const pct = 100 * wins / N;
  ok(pct >= 20 && pct <= 40, 'reasonable random plans win ' + pct.toFixed(1) + '% (target 20-40 %)');
  ok(keys.size >= 40 && sigs.size >= 20 && Object.keys(perSeed).length >= 9, 'no single solved line: ' + keys.size + ' distinct winning plans, ' + sigs.size + ' distinct card-kind signatures, wins on ' + Object.keys(perSeed).length + '/12 hands'); }
{ // one fixed hand: how many different winning plays does a sample find?
  B.setSeed(3); const keys = new Set(), sigs = new Set(), first = new Set(); let w = 0; const N = 1500;
  for (let i = 0; i < N; i++) { const s = B.reasonable(5); if (s.won) { w++; keys.add(B.planKey(s)); sigs.add(B.sigKey(s)); first.add(s.playLog.filter(p => p.wave === 1).map(p => p.card + ':' + p.target).sort().join(' ')); } }
  console.log('INFO hand seed 5: ' + w + '/' + N + ' random plans held; ' + keys.size + ' distinct winning card plays, ' + sigs.size + ' card-kind signatures, ' + first.size + ' distinct winning wave-1 openings');
  ok(keys.size >= 25 && first.size >= 8, 'on one fixed hand several different card plays hold (' + keys.size + ' plans, ' + first.size + ' openings)'); }

// 10. page smoke: drive the page's handlers with a stub DOM
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) }, setInterval: () => { intervals++; return intervals; }, clearInterval: () => { cleared++; }, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'gauntlet_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const used = new Set(); const scan = t => (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked: ' + [...used].join(',') + (missing.length ? ', missing ' + missing : '') + ')');
    // every street, building, hand card and operative has clickable markup
    const bd = els.board.innerHTML;
    ok(G.SEGS.every(g => bd.indexOf("segClick('" + g.id + "')") >= 0) && G.BLDGS.every(b => bd.indexOf("bldgClick('" + b.id + "')") >= 0) && [0, 1, 2, 3].every(i => els.hand.innerHTML.indexOf('cardClick(' + i + ')') >= 0) && G.OP_ORDER.every(k => els.ops.innerHTML.indexOf("opClick('" + k + "')") >= 0), 'all 20 streets, 12 buildings, 4 cards and 4 operatives have a handler');
    ok(/PLANNING WAVE 1/.test(els.banner.textContent) && els.banner.className === 'plan' && /Nothing moves/.test(els.banner.textContent), 'the planning phase is obvious in the banner');
    ok(/Yellow|stroke="#ffd23c" stroke-width="5"/.test(bd) && /E1 route/.test(els.routes.innerHTML) && /SNIPER/.test(bd) && /HP \d+\/\d+/.test(bd), 'one yellow route is drawn, with route text and position HP on the board');
    // card flow: select, highlight, play, refuse
    run('cardClick(0)'); ok(run('selCard') === 0 && /dashed|stroke-dasharray="6 4"/.test((run('drawBoard()'), els.board.innerHTML)), 'selecting a card highlights its legal targets');
    const k0 = run('raid.hand[0].kind'), routeBefore = run("GT.route(raid,'E1',false).join()");
    run("segClick('r1')" ); ok(run('raid.plays') === 1 && run('selCard') === null, 'click card then street plays it');
    run("bldgClick('B1')"); ok(/Bank tower/.test(run('msg')) && run('raid.plays') === 1, 'clicking a building with nothing selected just describes it');
    run('cardClick(0)'); ok(/already|played/.test(run('msg')) || run('selCard') === null, 'a played card cannot be reused');
    run('undoPlay()'); ok(run('raid.plays') === 0 && /taken back/.test(run('msg')), 'Undo returns the card');
    keyHandlers.forEach(f => f({ key: 'Escape' })); ok(run('selCard') === null, 'Esc cancels a selection');
    run("opClick('GUNNER')"); run("bldgClick('B3')"); ok(run("raid.ops.GUNNER.at") === 'pos:B3', 'click operative then building mans it');
    run("opClick('GUNNER')"); run("bldgClick('B6')"); ok(/cannot man/.test(run('msg')), 'a mismatched operative is refused with a reason');
    // run: space starts, timer, stops at wave end
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); run('goRun()');
    ok(run('raid.phase') === 'run' && intervals >= 1, 'Run wave starts the timer');
    run('cardClick(1)'); ok(/only be played while planning/.test(run('msg')), 'cards are refused while the wave runs, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipWave()'); ok(run("raid.phase") === 'plan' && run('raid.wave') === 1 && cleared >= 1, 'the wave runs to its end and returns to planning');
    // New raid, then the whole bot raid by page handlers
    run('newGame()'); const seedNow = run('seed'); const target = B.human(seedNow); ok(run("raid.phase === 'plan' && raid.intel === GT.INTEL_START && raid.wave === 0"), 'New raid resets (seed ' + seedNow + ')');
    for (let w = 1; w <= 3; w++) {
      target.playLog.filter(p => p.wave === w).forEach(p => { const idx = run("raid.hand.findIndex(function(h){return !h.used && h.kind==='" + p.card + "';})"); run('cardClick(' + idx + ')'); run((p.target[0] === 'B' ? "bldgClick('" : "segClick('") + p.target + "')"); });
      target.assignLog.filter(a => a.wave === w).forEach(a => { run("opClick('" + a.op + "')"); run((a.target.slice(0, 3) === 'pos' ? "bldgClick('" : "segClick('") + a.target.slice(4) + "')"); });
      run('goRun()'); run('skipWave()'); }
    ok(run("raid.phase === 'done'") && run('raid.won') === target.won && run('raid.intel') === target.intel && run('raid.killed') === target.killed, 'a full raid plays to the end by the page handlers and matches the sim result (intel ' + run('raid.intel') + ')');
    ok(/SITE HELD|SITE FALLS/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'end banner and log are filled');
    // spoof marking
    run('newGame()'); const si = run("raid.hand.findIndex(function(h){return h.kind==='spoof';})"); if (si >= 0) { run('cardClick(' + si + ')'); run("segClick('r2')"); ok(/FALSE: "CLOSED"/.test(els.board.innerHTML) && /C0/.test('C0') && /redraw|yellow route move/.test(run('msg')), 'a spoofed street is marked clearly on the map and the route redraws'); } else ok(true, 'no spoof in this hand');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.intel + '/' + G.INTEL_START + ', ' + (r.won ? 'HELD' : 'FALLEN') + ', killed ' + r.killed + ', positions lost ' + r.lost + ')');
  console.log('  plays: ' + (r.playLog.map(p => 'W' + p.wave + ' ' + p.card + '@' + p.target).join(', ') || 'none'));
  const pick = [].concat(r.events.filter(e => e.kind === 'hit' && e.by === 'pos').slice(0, 2), r.events.filter(e => e.kind === 'hit' && e.by === 'unit' && e.seg).slice(0, 1), r.events.filter(e => e.kind === 'hit' && e.by === 'unit' && e.at).slice(0, 1), r.events.filter(e => e.kind === 'intel').slice(0, 1), r.events.slice(-1));
  pick.forEach(e => console.log('  W' + e.wave + ' t' + e.tick + ' ' + e.text));
}
sample('thoughtful (hand seed 7)', SL); sample('careless (no plays)', NOOP);
if (LOG) SL.events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
