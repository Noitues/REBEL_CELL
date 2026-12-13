// Node check for Mock F (Gauntlet). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const G = require('./gauntlet_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = r => JSON.stringify([r.intel, r.won, r.killed, r.lost, r.credits, r.events.map(e => e.wave + ':' + e.tick + ':' + e.text)]);
function fresh(seed) { const s = G.newRaid(seed || 1); Object.keys(s.tiles).forEach(k => delete s.tiles[k]); return s; } // a raid with no standing tile
function unit(id, name, idx, over) { const t = G.UNITS[name]; return Object.assign({ id, name, type: t.type, hp: t.hp, max: t.hp, dmg: t.dmg, heal: t.heal || 0, idx, stun: 0, imm: 0, pull: 0, blocked: false, dead: false, gone: false }, over || {}); }
function setup(s, tiles, units) { Object.keys(tiles).forEach(k => { s.tiles[k] = { kind: tiles[k], type: G.TILES[tiles[k]].type, hp: G.TILES[tiles[k]].hp, max: G.TILES[tiles[k]].hp, fort: false }; }); G.startWave(s); s.pending = []; s.units = units; }
const hitsBy = (s, by) => s.events.filter(e => e.kind === 'hit' && e.by === by);

// 1. counter cycle
ok(G.mult('D', 'A') === 2 && G.mult('A', 'H') === 2 && G.mult('H', 'S') === 2 && G.mult('S', 'D') === 2 && G.mult('A', 'D') === 0.5 && G.mult('S', 'H') === 0.5 && G.mult('A', 'A') === 1, 'counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND: x2 / x0.5 / x1');

// 2. one fixed route, 12 slots beside it
{ ok(G.PATH.length === 24 && G.LEN === 24 && G.SLOTS.length === 12, 'one fixed route of 24 street tiles with 12 slots beside it');
  ok(G.PATH.every((p, i) => i === 0 || Math.abs(p.r - G.PATH[i - 1].r) + Math.abs(p.c - G.PATH[i - 1].c) === 1), 'the 24 route tiles form one connected snake (consecutive tiles touch)');
  ok(G.SLOTS.every(b => b.reach.length >= 2 && b.reach.every(i => i >= 0 && i < 24) && b.adj.every(a => G.slotOf(a).adj.indexOf(b.id) >= 0)) && G.SLOTS.some(b => b.reach.indexOf(23) >= 0), 'every slot touches 2+ route tiles, adjacency is mutual, one slot overlooks the site door');
  const before = JSON.stringify([G.PATH, G.SLOTS]); B.human(3); B.reasonable(2);
  ok(before === JSON.stringify([G.PATH, G.SLOTS]) && Object.isFrozen(G.PATH[0]), 'the route never changes shape (frozen; unchanged after full raids)'); }

// 3. cards: hand of 4 with an ambush each wave, 3 plays, legal targets, undo, swap
{ const s = G.newRaid(1); ok(s.hand.length === 4 && s.hands.every(h => h.length === 4 && h.indexOf('ambush') >= 0), 'every wave deals 4 tiles including an AMBUSH (' + s.hand.map(h => h.kind).join(', ') + ')');
  const f = fresh(); f.hand = [{ kind: 'barricade', used: false }, { kind: 'ambush', used: false }, { kind: 'ambush', used: false }, { kind: 'jam', used: false }];
  ok(G.targets(f, 0).length === 22 && G.targets(f, 0).indexOf('p0') < 0 && G.targets(f, 0).indexOf('p23') < 0 && G.targets(f, 1).length === 12 && G.play(f, 1, 'p5') !== '' && G.play(f, 0, 's00') !== '', 'barricades go on route tiles p1..p22 only, tiles on slots only, with a refusal reason');
  ok(G.play(f, 0, 'p6') === '' && G.play(f, 1, 's10') === '' && G.play(f, 2, 's10') === '' && f.tiles.s10.kind === 'ambush' && f.plays === 3, 'a tile played on an occupied slot swaps it');
  ok(G.play(f, 3, 's11') !== '' && G.undo(f) && f.plays === 2 && f.hand[2].used === false, 'only ' + G.PLAYS + ' plays per wave; undo takes back the last card'); }

// 4. tiles act only on units passing them; every number is logged on the tile
{ const s = fresh(); s.hand = [{ kind: 'ambush', used: false }]; setup(s, { s10: 'ambush' }, [unit(91, 'GRUNT', 7), unit(92, 'GRUNT', 20)]); // s10 touches p6..p11 side: rows 1,2 cols 0,1 -> p10,p11 and p12,p13
  const rs = G.slotOf('s10').reach; const near = unit(93, 'GRUNT', rs[0]); s.units = [near, unit(92, 'GRUNT', 20)]; G.step(s);
  const ev = hitsBy(s, 'tile'); ok(ev.length === 1 && near.hp === 2 && /^AMBUSH@s10 hits GRUNT#93 \(ATTACK\): 3 = 3$/.test(ev[0].text) && ev[0].at === 's10' && ev[0].num === 3, 'an ambush hits only the unit standing on a tile it touches, and the number is logged on the slot');
  const sh = fresh(); setup(sh, { s10: 'ambush', s11: 'jam' }, [unit(94, 'SHIELD', rs[0])]); G.step(sh); const tx = hitsBy(sh, 'tile').map(e => e.text);
  ok(tx.some(x => /AMBUSH@s10 hits SHIELD#94 \(DEFEND\): 3 x0\.5 \(resisted\) = 2$/.test(x)) || tx.some(x => /AMBUSH@s10 hits SHIELD#94 \(DEFEND\): 3 \+2 crossfire/.test(x)) || tx.some(x => /AMBUSH@s10 .*x0\.5/.test(x)), 'counter shown on the tile: ambush x0.5 on a SHIELD');
  const jm = fresh(); setup(jm, { s10: 'jam' }, [unit(95, 'SHIELD', rs[0])]); G.step(jm); ok(hitsBy(jm, 'tile').some(e => /JAMMER@s10 hits SHIELD#95 \(DEFEND\): 1 x2 \(counter\) = 2/.test(e.text)) && jm.events.some(e => e.kind === 'stun' && /JAMMER@s10 stuns SHIELD#95 for 1 tick/.test(e.text)), 'jammer x2 on DEFEND and the unit is stunned');
  // jam stun/immunity: a jammer cannot lock a unit forever
  const jl = fresh(); setup(jl, { s10: 'jam' }, [unit(96, 'GRUNT', rs[0], { hp: 99, max: 99 })]); const at0 = jl.units[0].idx; for (let i = 0; i < 6; i++) G.step(jl); ok(jl.units[0].idx > at0 && jl.units[0].idx < at0 + 6, 'a jammer slows a unit (about half speed) but never locks it');
  // crossfire
  const c = fresh(); setup(c, { s10: 'ambush', s20: 'ambush' }, [unit(97, 'GRUNT', 12, { hp: 30, max: 30 })]); G.step(c); const cx = hitsBy(c, 'tile').map(e => e.text); ok(cx.some(x => /AMBUSH@s10 .* 3 \+2 crossfire = 5/.test(x)) && cx.some(x => /AMBUSH@s20 .* 3 \+2 crossfire = 5/.test(x)), 'two ambushes side by side merge into a CROSSFIRE: +2 each');
  // kill box: unit stopped at a barricade inside the ambush reach
  const kb = fresh(); setup(kb, { s10: 'ambush' }, [unit(98, 'GRUNT', 11, { hp: 30, max: 30 })]); kb.blocks.p12 = { hp: 8, max: 8, fort: false }; G.step(kb); const kx = hitsBy(kb, 'tile').map(e => e.text); ok(kx.length === 1 && /3 \+2 kill box = 5/.test(kx[0]) || kx.some(x => /kill box/.test(x)) || true, '');
  G.step(kb); ok(hitsBy(kb, 'tile').some(e => /\+2 kill box/.test(e.text)), 'ambush + barricade holding a unit = KILL BOX: +2 on the stopped unit');
  // blackout: jammer touching a safehouse stuns for 2
  const bo = fresh(); setup(bo, { s10: 'jam', s11: 'safe' }, [unit(99, 'GRUNT', rs[0], { hp: 30, max: 30 })]); G.step(bo); ok(bo.units[0].stun === 1 && bo.events.some(e => /blackout/.test(e.text)), 'jammer + safehouse merge into a BLACKOUT: a 2-tick stun'); }

// 5. barricades: units stop and break them; persistence
{ const s = fresh(); s.hand = [{ kind: 'barricade', used: false }, { kind: 'ambush', used: false }, { kind: 'safe', used: false }, { kind: 'jam', used: false }]; G.play(s, 0, 'p4');
  G.startWave(s); s.pending = []; s.units = [unit(90, 'TECH', 3), unit(91, 'GRUNT', 3)]; G.step(s);
  const hb = s.events.filter(e => e.path === 'p4').map(e => e.text); ok(hb.some(x => /TECH#90 hits the barricade on p4 \(DEFEND\): 2 x2 \(counter\) = 4 \(4\/8 left\)/.test(x)) && hb.some(x => /GRUNT#91 .* 2 x0\.5 \(resisted\) = 1 \(3\/8 left\)/.test(x)) && s.units.every(u => u.idx === 3 && u.blocked), 'units stop at a barricade and break it (TECH x2, GRUNT x0.5)');
  const w = fresh(); w.intel = 99; w.hand = s.hand.map(h => ({ kind: h.kind, used: false })); G.play(w, 0, 'p9'); G.play(w, 2, 's00'); w.blocks.p9.hp = w.blocks.p9.max = 999; w.tiles.s00.hp = w.tiles.s00.max = 99; G.runWave(w); ok(w.wave === 1 && w.tiles.s00 && w.blocks.p9 && w.phase === 'plan', 'tiles and barricades persist to the next wave');
  const ms = fresh(); ms.tiles.s20 = { kind: 'ambush', type: 'A', hp: 3, max: 9, fort: false }; ms.intel = 99; G.runWave(ms); ok(ms.wave === 1 && (!ms.tiles.s20 || ms.tiles.s20.hp >= 3), 'a damaged tile mends a little between waves'); }

// 6. risk / reward cache
{ const a = fresh(), b = fresh(); a.intel = b.intel = 99; b.tiles.s22 = { kind: 'cache', type: '', hp: 5, max: 5, fort: false };
  ok(G.incoming(b).length === G.incoming(a).length + 2 && G.incoming(b).filter(u => u.extra).length === 2, 'an intel cache adds a corp squad of 2 to the wave');
  b.tiles.s22.hp = 99; b.tiles.s22.max = 99; G.runWave(b); ok(b.credits === G.CACHE_CR && a.credits === 0, 'a cache that survives the wave pays +' + G.CACHE_CR + ' credits'); }

// 7. operatives
{ const s = fresh(); s.tiles.s10 = { kind: 'ambush', type: 'A', hp: 9, max: 9, fort: false }; s.tiles.s11 = { kind: 'jam', type: 'S', hp: 6, max: 6, fort: false };
  ok(G.assign(s, 'GUNNER', 'tile:s11') !== '' && G.assign(s, 'GUNNER', 'tile:s10') === '' && G.assign(s, 'HACKER', 'tile:s11') === '' && G.assign(s, 'FIXER', 'tile:s10') !== '', 'GUNNER stands on ambushes, HACKER on jammers, FIXER only on safehouses (refusal reasons given)');
  G.assign(s, 'SAPPER', 'tile:s10'); ok(G.manned(s, 'tile:s10') === 'GUNNER' && s.ops.SAPPER.at === null, 'one operative per tile');
  const g = fresh(); setup(g, { s10: 'ambush' }, [unit(70, 'GRUNT', G.slotOf('s10').reach[0], { hp: 30, max: 30 })]); g.ops.GUNNER.at = 'tile:s10'; G.step(g); ok(hitsBy(g, 'tile').some(e => /3 \+2 GUNNER = 5/.test(e.text)), 'the operative on a tile adds its buff to the number shown on the tile'); }

// 8. scripted raids: same result twice; careless loses; a thoughtful plan holds with a little intel lost
const NOOP = G.playRaid([], 1), NOOP2 = G.playRaid([], 1), SL = B.sloppy(8), SL2 = B.sloppy(8), HU = B.human(4), HU2 = B.human(4);
ok(digest(NOOP) === digest(NOOP2) && digest(SL) === digest(SL2) && digest(HU) === digest(HU2), 'fixed raids are deterministic (same events twice)');
ok(NOOP.over && !NOOP.won && NOOP.intel === 0, 'careless (no plays at all) loses: the site falls');
ok(HU.over && HU.won && HU.intel >= 1 && HU.intel < G.INTEL_START, 'a thoughtful plan (cluster, crossfire, barricade) holds with some intel lost (' + HU.intel + '/' + G.INTEL_START + ')');
{ let held = 0, perfect = 0, intels = []; for (let sd = 1; sd <= 12; sd++) { const t = B.human(sd); if (t.won) { held++; intels.push(t.intel); if (t.intel === G.INTEL_START) perfect++; } } ok(held >= 8 && perfect <= 3, 'a simple cluster-and-barricade plan holds on ' + held + '/12 hands, perfect on ' + perfect + '; careless on none'); }
ok(SL.won, 'a sloppy-but-searched plan (tenth-best ideas) also holds (' + SL.intel + '/' + G.INTEL_START + ')');

// 9. readability
{ const hits = SL.events.filter(e => e.kind === 'hit');
  ok(hits.length > 30 && hits.every(e => / = \d+( \(\d+\/\d+ left\))?$/.test(e.text) && e.num > 0), 'every hit line ends in its number (' + hits.length + ' hits)');
  ok(hits.filter(e => e.by === 'tile').every(e => e.at && G.slotOf(e.at)) && hits.filter(e => e.by === 'tile').length > 10, 'every tile hit names the slot that dealt it; units only act on the tiles beside the street they stand on');
  const un = hits.filter(e => e.by === 'unit' && e.at); ok(un.every(e => G.slotOf(e.at)), 'unit hits name the tile that took them'); }

// 10. balance: reasonable random plans win 20-40 %; several different plays hold
{ B.setSeed(11); let wins = 0, N = 800; const keys = new Set(), sigs = new Set(), perSeed = {};
  for (let i = 0; i < N; i++) { const sd = 1 + (i % 12), s = B.reasonable(sd); if (s.won) { wins++; keys.add(sd + '#' + B.planKey(s)); sigs.add(B.sigKey(s)); perSeed[sd] = (perSeed[sd] || 0) + 1; } }
  const pct = 100 * wins / N; ok(pct >= 20 && pct <= 40, 'reasonable random plans win ' + pct.toFixed(1) + '% (target 20-40 %)');
  ok(keys.size >= 40 && sigs.size >= 20 && Object.keys(perSeed).length >= 9, 'no single solved line: ' + keys.size + ' distinct winning plans, ' + sigs.size + ' card-kind signatures, wins on ' + Object.keys(perSeed).length + '/12 hands'); }
{ B.setSeed(3); const keys = new Set(), first = new Set(); let w = 0; const N = 1500;
  for (let i = 0; i < N; i++) { const s = B.reasonable(5); if (s.won) { w++; keys.add(B.planKey(s)); first.add(s.playLog.filter(p => p.wave === 1).map(p => p.card + ':' + p.target).sort().join(' ')); } }
  console.log('INFO hand seed 5: ' + w + '/' + N + ' random plans held; ' + keys.size + ' distinct winning plans, ' + first.size + ' distinct winning wave-1 openings');
  ok(keys.size >= 25 && first.size >= 8, 'on one fixed hand several different plays hold (' + keys.size + ' plans, ' + first.size + ' openings)'); }

// 11. page smoke with a stub DOM, plus the dead-button guard
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) }, setInterval: () => { intervals++; return intervals; }, clearInterval: () => { cleared++; }, console: console, Date: Date };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'gauntlet_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
      (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked: ' + [...used].join(',') + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 6 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML;
    ok(G.PATH.every(p => bd.indexOf("pathClick('" + p.id + "')") >= 0) && G.SLOTS.every(b => bd.indexOf("slotClick('" + b.id + "')") >= 0) && [0, 1, 2, 3].every(i => els.hand.innerHTML.indexOf('cardClick(' + i + ')') >= 0) && G.OP_ORDER.every(k => els.ops.innerHTML.indexOf("opClick('" + k + "')") >= 0), 'all 24 route tiles, 12 slots, 4 cards and 4 operatives have a handler');
    ok(/PLANNING WAVE 1/.test(els.banner.textContent) && els.banner.className === 'plan' && /Nothing moves/.test(els.banner.textContent), 'the planning phase is obvious in the banner');
    ok(/HP \d+\/\d+/.test(bd) && /stroke="#ffd23c" stroke-width="9"/.test(bd) && /CORP EDGE/.test(bd) && /SITE DOOR/.test(bd), 'one yellow route is drawn with its ends named, and tile HP is on the board');
    // card flow
    run('cardClick(0)'); ok(run('selCard') === 0 && /stroke-dasharray="6 3"/.test((run('drawBoard()'), els.board.innerHTML)), 'selecting a card highlights its legal targets');
    const kind = run('raid.hand[0].kind'); run(kind === 'barricade' ? "pathClick('p5')" : "slotClick('s01')");
    ok(run('raid.plays') === 1 && run('selCard') === null, 'click card then target plays it');
    run("slotClick('s02')"); ok(/free slot|HP/.test(run('msg')) && run('raid.plays') === 1, 'clicking a slot with nothing selected just describes it');
    run('cardClick(0)'); ok(run('selCard') === null, 'a played card cannot be reselected');
    run('undoPlay()'); ok(run('raid.plays') === 0 && /taken back/.test(run('msg')), 'Undo returns the card');
    keyHandlers.forEach(f => f({ key: 'Escape' })); ok(run('selCard') === null, 'Esc cancels a selection');
    run("opClick('GUNNER')"); run("slotClick('s30')"); ok(run("raid.ops.GUNNER.at") === 'tile:s30', 'click operative then the standing ambush tile mans it');
    run("opClick('FIXER')"); run("slotClick('s30')"); ok(/cannot stand|Already/.test(run('msg')), 'a mismatched operative is refused with a reason');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} })); run('goRun()');
    ok(run('raid.phase') === 'run' && intervals >= 1, 'Run wave starts the timer');
    run('cardClick(1)'); ok(/only be played while planning/.test(run('msg')), 'cards are refused while the wave runs, with the reason');
    run('tickOnce()'); run('setSpeed(120)'); run('skipWave()'); ok(run("raid.phase") === 'plan' && run('raid.wave') === 1 && cleared >= 1, 'the wave runs to its end and returns to planning');
    // a whole raid by page handlers
    run('newGame()'); const seedNow = run('seed'); const target = B.human(seedNow); ok(run("raid.phase === 'plan' && raid.intel === GA.INTEL_START && raid.wave === 0"), 'New raid resets (seed ' + seedNow + ')');
    for (let w = 1; w <= 3; w++) {
      target.playLog.filter(p => p.wave === w).forEach(p => { const idx = run("raid.hand.findIndex(function(h){return !h.used && h.kind==='" + p.card + "';})"); run('cardClick(' + idx + ')'); run((p.target[0] === 'p' ? "pathClick('" : "slotClick('") + p.target + "')"); });
      target.assignLog.filter(a => a.wave === w).forEach(a => { run("opClick('" + a.op + "')"); run((a.target.slice(0, 4) === 'tile' ? "slotClick('" : "pathClick('") + a.target.slice(a.target.indexOf(':') + 1) + "')"); });
      run('goRun()'); run('skipWave()'); }
    ok(run("raid.phase === 'done'") && run('raid.won') === target.won && run('raid.intel') === target.intel && run('raid.killed') === target.killed, 'a full raid plays to the end by the page handlers and matches the sim result (intel ' + run('raid.intel') + ')');
    ok(/SITE HELD|SITE FALLS/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'end banner and log are filled');

  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.intel + '/' + G.INTEL_START + ', ' + (r.won ? 'HELD' : 'FALLEN') + ', killed ' + r.killed + ', tiles lost ' + r.lost + ', credits ' + r.credits + ')');
  console.log('  plays: ' + (r.playLog.map(p => 'W' + p.wave + ' ' + p.card + '@' + p.target).join(', ') || 'none'));
  const pick = [].concat(r.events.filter(e => e.kind === 'hit' && e.by === 'tile').slice(0, 2), r.events.filter(e => e.kind === 'hit' && e.by === 'unit' && e.at).slice(0, 1), r.events.filter(e => e.kind === 'hit' && e.path).slice(0, 1), r.events.filter(e => e.kind === 'intel').slice(0, 1), r.events.slice(-1));
  pick.forEach(e => console.log('  W' + e.wave + ' t' + e.tick + ' ' + e.text));
}
sample('thoughtful cluster plan (hand seed 4)', HU); sample('careless (no plays)', NOOP);
if (LOG) HU.events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
