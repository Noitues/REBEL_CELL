// Node check for Mock G (Street Network). Usage: node check.js [--log]   (exit 0 = pass). No browser needed.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const G = require('./network_sim.js');
const B = require('./bal.js');
let fails = 0;
function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const LOG = process.argv.indexOf('--log') >= 0;
const digest = r => JSON.stringify([r.intel, r.won, r.killed, r.lost, r.events.map(e => e.wave + ':' + e.tick + ':' + e.text)]);
const T = (kind, rot, extra) => Object.assign({ kind, rot: rot || 0, fixed: false }, extra || {});
function giveHand(s, kinds) { s.hand = kinds.map(k => ({ kind: k, used: false })); s.plays = 0; s.snaps = []; }
function unitAt(s, name, entry, idx, over) { const t = G.UNITS[name], rt = G.routes(s.tiles)[entry][t.big ? 'big' : 'small'], p = G.parse(rt[idx]);
  return Object.assign({ id: s.nextUid++, name, type: t.type, hp: t.hp, max: t.hp, dmg: t.dmg, heal: t.heal || 0, big: t.big, entry, route: rt, idx, r: p.r, c: p.c, stun: 0, imm: 0, pull: 0, wait: 0, dead: false, gone: false }, over || {}); }
function arena(units) { const s = G.newRaid(1); G.startWave(s); s.pending = []; s.units = units(s); return s; }
const hitsBy = (s, by) => s.events.filter(e => e.kind === 'hit' && e.by === by);
const len = (s, e, z) => G.routes(s.tiles)[e][z || 'big'].length;
const has = (rt, id) => rt.indexOf(id) >= 0;

// 1. counter cycle
ok(G.mult('D', 'A') === 2 && G.mult('A', 'H') === 2 && G.mult('H', 'S') === 2 && G.mult('S', 'D') === 2 && G.mult('A', 'D') === 0.5 && G.mult('S', 'H') === 0.5 && G.mult('A', 'A') === 1, 'counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 / x0.5)');

// 2. the district: 9x9, corp entries on one edge, a live route from each
{ const s = G.newRaid(1), R = G.routes(s.tiles);
  ok(G.N === 9 && G.ENTRIES.length === 2 && G.ENTRIES.every(e => e.r === 0) && G.SITE.r === 8, 'a 9x9 district: corp entries ' + G.ENTRIES.map(e => e.id).join('/') + ' on the top edge, the site door on the bottom');
  ok(G.ENTRIES.every(e => R[e.id].big && R[e.id].big[0] === G.cid(e.r, e.c) && R[e.id].big[R[e.id].big.length - 1] === G.cid(G.SITE.r, G.SITE.c)), 'the corp path runs from each entry to the site door (' + len(s, 'A') + ' and ' + len(s, 'B') + ' tiles)');
  // independent shortest-path check: plain breadth-first search over the street graph (no overpass or plaza here)
  const bfs = (tiles, from) => { const dist = { [from]: 0 }, q = [from]; while (q.length) { const id = q.shift(), p = G.parse(id), t = tiles[id]; for (let d = 0; d < 4; d++) { if (!G.hasOpen(t, d)) continue; const nid = G.cid(p.r + G.DIRS[d][0], p.c + G.DIRS[d][1]), nt = tiles[nid]; if (!nt || !G.hasOpen(nt, (d + 2) % 4) || dist[nid] !== undefined) continue; dist[nid] = dist[id] + 1; q.push(nid); } } return dist[G.cid(G.SITE.r, G.SITE.c)]; };
  ok(G.ENTRIES.every(e => R[e.id].big.length - 1 === bfs(s.tiles, G.cid(e.r, e.c))), 'the route is the shortest legal route (matches an independent breadth-first search)'); }

// 3. tiles: open sides rotate; every kind does what its card says
{ ok(G.opens(T('corner', 0)).join() === '0,1' && G.opens(T('corner', 1)).join() === '1,2' && G.opens(T('tee', 0)).join() === '1,2,3' && G.opens(T('tee', 3)).join() === '0,1,2' && G.opens(T('dead', 2)).join() === '2', 'tile sides rotate clockwise');
  // dead end: closing a street diverts the corp (A uses the cross street to column 6)
  const d = G.newRaid(1); giveHand(d, ['dead', 'plaza', 'alley']); const before = len(d, 'A');
  ok(G.place(d, 0, 5, 2, 0) === '' && len(d, 'A') > before && has(G.routes(d.tiles).A.big, 'r2c6') && !has(G.routes(d.tiles).A.big, 'r5c2'), 'a DEAD END replacing a street closes it: the corp path redraws around it (' + before + ' -> ' + len(d, 'A') + ' tiles)');
  // plaza: slow
  const p = G.newRaid(1); giveHand(p, ['plaza', 'straight', 'straight']); G.place(p, 0, 4, 6, 0); G.startWave(p); p.pending = [{ t: 0, name: 'GRUNT', entry: 'B', big: false }]; let tk = 0; while (p.phase === 'run' && p.intel === G.INTEL_START && tk++ < 200) G.step(p);
  const q = G.newRaid(1); G.startWave(q); q.pending = [{ t: 0, name: 'GRUNT', entry: 'B', big: false }]; let tk2 = 0; while (q.phase === 'run' && q.intel === G.INTEL_START && tk2++ < 200) G.step(q);
  ok(tk === tk2 + 1, 'a PLAZA is slow: a unit crossing one arrives 1 tick later (' + tk + ' vs ' + tk2 + ' ticks)');
  // alley: only small units
  const a = G.newRaid(1); giveHand(a, ['alley', 'straight', 'straight']); G.place(a, 0, 4, 2, 0); const R = G.routes(a.tiles);
  ok(!has(R.A.big, 'r4c2') && has(R.A.small, 'r4c2') && R.A.big.length > R.A.small.length, 'an ALLEY: small units cut through it (' + R.A.small.length + ' tiles), SHIELD and BRUTE must go around (' + R.A.big.length + ')');
  // overpass: straight through only
  const base = { r0c2: T('straight', 0, { fixed: true }), r1c2: T('straight', 0), r8c4: T('over', 0, { fixed: true, site: true }) };
  const col = (kind, rot) => { const t = Object.assign({}, base); t.r2c2 = T(kind, rot); [3, 4, 5].forEach(c => { t['r2c' + c] = T('straight', 1); }); t.r2c4 = T('tee', 2); for (let r = 3; r <= 7; r++) t['r' + r + 'c4'] = T('straight', 0); return t; };
  ok(G.route(col('corner', 1), 'A', true) === null && G.route(col('corner', 2), 'A', true) === null && G.route(col('corner', 0), 'A', true) === null, 'sanity: a corner that does not face east gives no route');
  ok(G.route(col('corner', 1), 'A', true) === null && G.route(col('over', 0), 'A', true) === null, 'an OVERPASS cannot be turned at: the corp goes straight through it or not at all');
  const t2 = { r0c2: T('straight', 0, { fixed: true }), r1c2: T('straight', 0), r2c2: T('over', 0), r3c2: T('straight', 0), r4c2: T('corner', 0), r4c3: T('straight', 1), r4c4: T('corner', 2), r8c4: T('over', 0, { fixed: true, site: true }) };
  for (let r = 5; r <= 7; r++) t2['r' + r + 'c4'] = T('straight', 0);
  ok(G.route(t2, 'A', true) !== null && has(G.route(t2, 'A', true), 'r2c2') && has(G.route(t2, 'A', true), 'r4c4'), 'the overpass carries a street across another street (straight through it, then on)');
  const rs = G.newRaid(1).tiles; ok(['straight', 'corner', 'tee', 'plaza', 'alley', 'dead', 'over'].every(k => G.TILES[k] && G.TILES[k].rule.length > 10) && G.TILE_ORDER.length === 7, 'all 7 tile kinds exist and carry a one-line rule shown on the card'); }

// 4. placement: the path is always there; refusal with a reason; deal of 3, place 2; undo
{ const s = G.newRaid(1); ok(s.hand.length === G.DRAW && G.DRAW === 3 && G.PLAYS === 2, 'each wave draws 3 tiles and places 2 (' + s.hand.map(h => h.kind).join(', ') + ')');
  giveHand(s, ['dead', 'dead', 'straight']); const tilesBefore = JSON.stringify(s.tiles);
  const m = G.place(s, 0, 2, 2, 0); ok(/^Refused: no route would remain from corp entry A/.test(m) && JSON.stringify(s.tiles) === tilesBefore && s.plays === 0 && !s.hand[0].used, 'a placement that leaves no path is refused with the reason, and nothing changes (' + m + ')');
  ok(G.place(s, 0, 0, 2, 0) !== '' && /corp entry/.test(G.place(s, 0, 0, 2, 0)) && /site door/.test(G.place(s, 0, 8, 4, 0)), 'the corp entries and the site door cannot be built over');
  ok(G.place(s, 0, 4, 4, 0) === '' && G.place(s, 1, 6, 4, 0) === '' && /already placed 2/.test(G.place(s, 2, 1, 1, 0)) && s.plays === 2, 'only 2 tiles per wave; the 3rd is refused with the reason');
  ok(G.undo(s) && s.plays === 1 && s.hand[1].used === false && !s.tiles.r6c4 && G.undo(s) && s.plays === 0 && !G.undo(s), 'Undo takes back tile placements one by one');
  const rep = G.newRaid(1); giveHand(rep, ['corner', 'tee', 'plaza']); const l0 = JSON.stringify(G.routes(rep.tiles));
  G.place(rep, 0, 2, 2, 0); ok(JSON.stringify(G.routes(rep.tiles)) !== l0 && rep.tiles.r2c2.kind === 'corner', 'replacing an old tile is allowed, and the live route changes as soon as it is placed');
  rep.ops.GUNNER.r = 3; rep.ops.GUNNER.c = 3; ok(/GUNNER stands on that rooftop/.test(G.place(rep, 1, 3, 3, 0)), 'a rooftop with an operative on it cannot be built over'); }

// 5. operatives: rooftops beside the network only; range 1; every number logged
{ const s = G.newRaid(1);
  ok(/street, not a rooftop/.test(G.opWhy(s, 'GUNNER', 3, 2)) && /No street within 1/.test(G.opWhy(s, 'GUNNER', 4, 4)) && G.opWhy(s, 'GUNNER', 4, 3) === '' && /Already manned/.test((G.assign(s, 'GUNNER', 4, 3), G.opWhy(s, 'SAPPER', 4, 3))), 'operatives stand on rooftops (lots) beside a street, one per roof; streets and far-off roofs are refused with a reason');
  const g = arena(x => [unitAt(x, 'GRUNT', 'A', 4), unitAt(x, 'GRUNT', 'A', 4), unitAt(x, 'MEDIC', 'A', 2)]); g.ops.GUNNER.r = 3; g.ops.GUNNER.c = 3; G.step(g);
  const u = g.units[0], hits = hitsBy(g, 'op');
  ok(hits.length === 1 && u.hp === 5 - 4 && /^GUNNER hits GRUNT#\d+ \(ATTACK\) at r4c2: 4 = 4$/.test(hits[0].text) && hits[0].num === 4, 'a rooftop operative hits the unit nearest the site within 1 tile, and the number is on the line: ' + (hits[0] && hits[0].text));
  const far = arena(x => [unitAt(x, 'GRUNT', 'A', 0)]); far.ops.GUNNER.r = 7; far.ops.GUNNER.c = 5; G.step(far); ok(hitsBy(far, 'op').length === 0 && far.units[0].hp === 5, 'a unit more than 1 tile away is never hit');
  const co = arena(x => [unitAt(x, 'MEDIC', 'A', 4)]); co.ops.GUNNER.r = 4; co.ops.GUNNER.c = 3; G.step(co); ok(hitsBy(co, 'op').some(e => / x2 \(counter\) = 8$/.test(e.text)) && co.units[0].dead, 'counters are shown: GUNNER (ATTACK) x2 on a MEDIC (HEAL): 4 x2 = 8');
  const re = arena(x => [unitAt(x, 'SHIELD', 'A', 4)]); re.ops.GUNNER.r = 4; re.ops.GUNNER.c = 3; G.step(re); ok(hitsBy(re, 'op').some(e => / x0\.5 \(resisted\) = 2$/.test(e.text)), 'resisted hits are shown: GUNNER on a SHIELD (DEFEND): 4 x0.5 = 2');
  const hk = arena(x => [unitAt(x, 'GRUNT', 'A', 4, { hp: 30, max: 30 })]); hk.ops.HACKER.r = 4; hk.ops.HACKER.c = 3; G.step(hk); const at = hk.units[0].idx; G.step(hk);
  ok(hk.events.some(e => e.kind === 'stun') && hk.units[0].idx === at, 'the HACKER stuns the unit for 2 ticks: it does not move');
  const sp = arena(x => [unitAt(x, 'GRUNT', 'A', 4, { hp: 30, max: 30 }), unitAt(x, 'GRUNT', 'A', 5, { hp: 30, max: 30 }), unitAt(x, 'GRUNT', 'A', 3, { hp: 30, max: 30 })]); sp.ops.SAPPER.r = 4; sp.ops.SAPPER.c = 3; G.step(sp);
  ok(hitsBy(sp, 'op').length === 2 && hitsBy(sp, 'op').every(e => /: 3 x2 \(counter\) = 6$/.test(e.text)), 'the SAPPER (DEFEND) hits up to 2 units within 1 tile: 3 x2 on ATTACK units = 6 each');
  const fx = arena(x => [unitAt(x, 'GRUNT', 'A', 1, { hp: 30, max: 30 })]); fx.ops.GUNNER.r = 3; fx.ops.GUNNER.c = 3; fx.ops.GUNNER.hp = 3; fx.ops.FIXER.r = 4; fx.ops.FIXER.c = 3; G.step(fx);
  ok(fx.events.some(e => /^FIXER mends GUNNER at r3c3: \+3 \(6\/8\)$/.test(e.text)), 'the FIXER mends operatives within 1 tile of itself: +3');
  const ko = arena(x => [unitAt(x, 'BRUTE', 'A', 3, { hp: 99, max: 99 })]); ko.ops.GUNNER.r = 4; ko.ops.GUNNER.c = 3; ko.ops.GUNNER.hp = 2; G.step(ko);
  ok(ko.ops.GUNNER.down === G.NWAVES - 1 && ko.ops.GUNNER.r === null && ko.events.some(e => e.kind === 'opdown'), 'units hit operatives beside the street; a downed operative is knocked out for 2 waves (' + hitsBy(ko, 'unit').map(e => e.text)[0] + ')'); }

// 6. waves: a unit reaching the site door pulls intel
{ const s = arena(x => [unitAt(x, 'GRUNT', 'A', 10)]); const end = s.units[0].route.length - 1; s.units[0].idx = end; const p = G.parse(s.units[0].route[end]); s.units[0].r = p.r; s.units[0].c = p.c; G.step(s); G.step(s);
  ok(s.intel === G.INTEL_START - 1 && s.events.some(e => e.kind === 'intel' && /intel -1 \(7 left\)/.test(e.text)), 'a unit that stands ' + G.PULL + ' ticks at the site door pulls 1 of ' + G.INTEL_START + ' intel'); }

// 7. scripted raids: deterministic; careless loses; a thoughtful plan holds with a little intel lost
const NOOP = G.playRaid([], 1), NOOP2 = G.playRaid([], 1), SL = B.sloppy(4), SL2 = B.sloppy(4), HU = B.human(4), HU2 = B.human(4);
ok(digest(NOOP) === digest(NOOP2) && digest(SL) === digest(SL2) && digest(HU) === digest(HU2), 'fixed raids are deterministic (same events twice)');
ok(NOOP.over && !NOOP.won && NOOP.intel === 0, 'careless (no tiles, no operatives) loses: the site falls');
ok(HU.over && HU.won && HU.intel >= 1 && HU.intel < G.INTEL_START, 'a thoughtful plan holds with some intel lost (' + HU.intel + '/' + G.INTEL_START + ')');
{ let held = 0, perfect = 0; for (let sd = 1; sd <= 12; sd++) { const t = B.human(sd); if (t.won) { held++; if (t.intel === G.INTEL_START) perfect++; } } ok(held >= 10 && perfect <= 2, 'a careful plan holds on ' + held + '/12 hands, with a little intel lost on nearly all (' + perfect + ' perfect)'); }
{ let worse = 0, lost = 0; for (let sd = 1; sd <= 12; sd++) { const t = B.rough(sd), h = B.human(sd); if (!t.won) lost++; if ((t.won ? t.intel : 0) < h.intel) worse++; } ok(worse >= 10 && lost >= 10, 'badly placed operatives do worse than careful ones on ' + worse + '/12 hands (' + lost + ' lost outright)'); }

// 8. readability: every hit has its number and the cell that took it
{ const hits = SL.events.filter(e => e.kind === 'hit');
  ok(hits.length > 30 && hits.every(e => / = \d+( \(\d+\/\d+ left\))?$/.test(e.text) && e.num > 0 && /r\dc\d/.test(e.text)), 'every hit line ends in its number and names its cell (' + hits.length + ' hits)');
  ok(SL.events.filter(e => e.kind === 'hit' && e.by === 'op').every(e => G.cheb({ r: e.r, c: e.c }, SL.assignLog.filter(a => a.op === e.op).map(a => ({ r: a.r, c: a.c })).reduce((best, a) => best && G.cheb(best, { r: e.r, c: e.c }) <= G.cheb(a, { r: e.r, c: e.c }) ? best : a, null)) <= 1) , 'operative hits only land on units within 1 tile of a rooftop that operative stood on'); }

// 9. balance: reasonable random plans win 20-40 %; several different plays hold
{ B.setSeed(11); let wins = 0, N = 500; const keys = new Set(), sigs = new Set(), perSeed = {};
  for (let i = 0; i < N; i++) { const sd = 1 + (i % 12), s = B.reasonable(sd); if (s.won) { wins++; keys.add(sd + '#' + B.planKey(s)); sigs.add(B.sigKey(s)); perSeed[sd] = (perSeed[sd] || 0) + 1; } }
  const pct = 100 * wins / N; ok(pct >= 20 && pct <= 40, 'reasonable random plans win ' + pct.toFixed(1) + '% (target 20-40 %)');
  ok(keys.size >= 40 && sigs.size >= 20 && Object.keys(perSeed).length >= 9, 'no single solved line: ' + keys.size + ' distinct winning plans, ' + sigs.size + ' tile-kind signatures, wins on ' + Object.keys(perSeed).length + '/12 hands'); }
{ B.setSeed(3); const keys = new Set(), shapes = new Set(); let w = 0; const N = 800;
  for (let i = 0; i < N; i++) { const s = B.reasonable(5); if (s.won) { w++; keys.add(B.planKey(s)); shapes.add(s.assignLog.slice(0, 4).map(a => a.op[0] + a.r + a.c).join(' ')); } }
  console.log('INFO hand seed 5: ' + w + '/' + N + ' random plans held; ' + keys.size + ' distinct winning plans, ' + shapes.size + ' distinct winning wave-1 operative layouts');
  ok(keys.size >= 25 && shapes.size >= 8, 'on one fixed hand several different plays hold (' + keys.size + ' plans, ' + shapes.size + ' operative layouts)'); }

// 10. page smoke with a stub DOM, plus the dead-button guard
{
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), code = (html.match(/<script>([\s\S]*?)<\/script>/) || [])[1];
  const els = {}; const keyHandlers = []; let intervals = 0, cleared = 0;
  function mk() { return { innerHTML: '', textContent: '', className: '', style: {}, disabled: false, scrollTop: 0 }; }
  const ctx = { document: { getElementById: id => els[id] || (els[id] = mk()), addEventListener: (t, f) => keyHandlers.push(f) }, setInterval: () => { intervals++; return intervals; }, clearInterval: () => { cleared++; }, console: console, Math: Math, JSON: JSON, Object: Object, Array: Array, String: String };
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(fs.readFileSync(path.join(__dirname, 'network_sim.js'), 'utf8'), ctx);
  let err = null;
  try {
    vm.runInContext(code, ctx); const run = s => vm.runInContext(s, ctx);
    const used = new Set(); let buttons = 0, dead = 0;
    const scan = t => { (t.match(/on\w+="(?:event\.stopPropagation\(\);)?(\w+)\(/g) || []).forEach(m => used.add(m.replace(/^on\w+="(?:event\.stopPropagation\(\);)?/, '').replace(/\($/, '')));
      (t.match(/<button\b[^>]*>/g) || []).forEach(b => { buttons++; if (!/onclick="/.test(b)) dead++; }); };
    scan(html); run('render()'); Object.keys(els).forEach(k => scan(els[k].innerHTML));
    const missing = [...used].filter(n => run('typeof ' + n) !== 'function');
    ok(used.size >= 8 && missing.length === 0, 'every inline handler resolves to a function (' + used.size + ' checked: ' + [...used].join(',') + (missing.length ? ', missing ' + missing : '') + ')');
    ok(buttons >= 8 && dead === 0, 'dead-button guard: every one of the ' + buttons + ' buttons has a click handler');
    const bd = els.board.innerHTML;
    ok(81 === (bd.match(/cellClick\(/g) || []).length && [0, 1, 2].every(i => els.hand.innerHTML.indexOf('cardClick(' + i + ')') >= 0) && G.OP_ORDER.every(k => els.ops.innerHTML.indexOf("opClick('" + k + "')") >= 0), 'every one of the 81 cells, 3 cards and 4 operatives has a click handler');
    ok(/PLANNING WAVE 1/.test(els.banner.textContent) && els.banner.className === 'plan' && /Nothing moves/.test(els.banner.textContent), 'the planning phase is obvious in the banner');
    ok(/stroke="#ffd23c" stroke-width="9"/.test(bd) && /CORP A/.test(bd) && /CORP B/.test(bd) && /SITE DOOR/.test(bd) && /Entry A: \d+ tiles/.test(els.info.innerHTML), 'the live corp route is drawn as one yellow line per entry with the ends named, lengths shown');
    // card flow with the live route
    const routeBefore = (els.board.innerHTML.match(/<polyline points="[^"]*"/g) || []).join('');
    run("raid.hand[0] = { kind: 'alley', used: false }"); run('cardClick(0)'); ok(run('selCard') === 0, 'selecting a card selects it');
    run('cellHover(5, 2)'); ok(/stroke-dasharray="8 5"/.test(els.board.innerHTML) && /opacity="0.55"/.test(els.board.innerHTML), 'hovering a cell previews the tile and the route it would give (dashed white line)');
    run('rotateSel()'); run('rotateSel()'); run('rotateSel()'); run('cellHover(5, 2)'); run('cellClick(5, 2)'); run('rot = 0');
    ok(run('raid.plays') === 1 && run('selCard') === null, 'click card then cell places it'); ok((els.board.innerHTML.match(/<polyline points="[^"]*"/g) || []).join('') !== routeBefore, 'the corp route redraws after the placement');
    run("raid.hand[1] = { kind: 'dead', used: false }"); run('cardClick(1)'); run('cellHover(1, 2)'); ok(/no route would remain/.test(els.msg.textContent) && els.msg.className === 'bad' && /fill="#ff5555"/.test(els.board.innerHTML), 'hovering a placement that would cut the path shows the refusal and a red X');
    run('cellClick(1, 2)'); ok(run('raid.plays') === 1 && /no route would remain/.test(els.msg.textContent), 'clicking it refuses with the reason; nothing is placed');
    keyHandlers.forEach(f => f({ key: 'Escape' })); ok(run('selCard') === null && run('selOp') === null, 'Esc cancels a selection');
    run('undoPlay()'); ok(run('raid.plays') === 0 && /taken back/.test(run('msg')), 'Undo returns the tile');
    run("opClick('GUNNER')"); run('cellClick(3, 3)'); ok(run('raid.ops.GUNNER.r') === 3, 'click operative then a rooftop stands it there');
    run("opClick('FIXER')"); run('cellClick(2, 3)'); ok(/street, not a rooftop/.test(run('msg')) && run('raid.ops.FIXER.r') === null, 'an operative on a street is refused with a reason');
    keyHandlers.forEach(f => f({ key: ' ', preventDefault() {} }));
    ok(run('raid.phase') === 'run' && intervals >= 1, 'Run wave starts the timer');
    run('cardClick(1)'); ok(/only be placed while planning/.test(run('msg')), 'cards are refused while the wave runs, with the reason');
    run('tickOnce()'); run('setSpeed(60)'); run('skipWave()'); ok(run('raid.phase') !== 'run' && cleared >= 1, 'the wave runs to its end');
    // a whole raid by page handlers
    run('newGame()'); const seedNow = run('seed'), target = B.human(seedNow); ok(run("raid.phase === 'plan' && raid.intel === NW.INTEL_START && raid.wave === 0"), 'New raid resets (seed ' + seedNow + ')');
    for (let w = 1; w <= 3 && run("raid.phase") !== 'done'; w++) {
      target.playLog.filter(p => p.wave === w).forEach(p => { const idx = run("raid.hand.findIndex(function(h){return !h.used && h.kind==='" + p.card + "';})"); run('cardClick(' + idx + ')'); for (let i = 0; i < p.rot; i++) run('rotateSel()'); run('cellClick(' + p.r + ',' + p.c + ')'); run('rot = 0'); });
      target.assignLog.filter(a => a.wave === w).forEach(a => { run("opClick('" + a.op + "')"); run('cellClick(' + a.r + ',' + a.c + ')'); });
      run('goRun()'); run('skipWave()'); }
    ok(run("raid.phase === 'done'") && run('raid.won') === target.won && run('raid.intel') === target.intel && run('raid.killed') === target.killed, 'a full raid plays to the end by the page handlers and matches the sim result (intel ' + run('raid.intel') + ', ' + (run('raid.won') ? 'held' : 'fallen') + ')');
    ok(/SITE HELD|SITE FALLS/.test(els.banner.textContent) && els.log.innerHTML.length > 200, 'end banner and log are filled');
  } catch (e) { err = e; console.log(e.stack); }
  ok(!err, 'page handlers ran with no errors');
}

// sample raids (short)
function sample(name, r) {
  console.log('--- sample raid: ' + name + ' (final intel ' + r.intel + '/' + G.INTEL_START + ', ' + (r.won ? 'HELD' : 'FALLEN') + ', killed ' + r.killed + ', operatives downed ' + r.lost + ')');
  console.log('  tiles: ' + (r.playLog.map(p => 'W' + p.wave + ' ' + p.card + '@' + G.cid(p.r, p.c) + ' rot' + p.rot).join(', ') || 'none'));
  console.log('  operatives (last wave): ' + (r.assignLog.filter(a => a.wave === Math.max(1, Math.min(3, r.wave))).slice(-4).map(a => a.op + '@' + G.cid(a.r, a.c)).join(', ') || 'none'));
  const pick = [].concat(r.events.filter(e => e.kind === 'hit' && e.by === 'op').slice(0, 2), r.events.filter(e => e.kind === 'hit' && e.by === 'unit').slice(0, 1), r.events.filter(e => e.kind === 'intel').slice(0, 1), r.events.filter(e => e.kind === 'end'));
  pick.forEach(e => console.log('  W' + e.wave + ' t' + e.tick + ' ' + e.text));
}
sample('careful plan (hand seed 4)', HU); sample('careless (nothing placed)', NOOP);
if (LOG) HU.events.forEach(e => console.log(e.text));
console.log(fails ? '\n' + fails + ' FAILED' : '\nall checks passed'); process.exit(fails ? 1 : 0);
