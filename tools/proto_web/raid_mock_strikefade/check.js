// Rule tests for Mock Q, plus the page's drawing and handlers on a stub DOM. Usage: node check.js  (exit 0 = pass)
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const S = require('./sim.js'), B = require('./bal.js'), { Game } = require('./node_api.js'); const L = S.LEVERS;
let fails = 0; function ok(c, m) { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; }
const M = S.MAPS.CANAL, key = s => JSON.stringify(s, (k, v) => k === 'undo' ? undefined : v);
/** A raid on the Canal map with no tricks, the given squads and the given cell places. */
function rig(squads, cells, opt) {
  const s = S.newRaid(3, 'CANAL'); s.due = []; s.events = []; s.site = 33; ['RED', 'WIPE', 'DECOY'].forEach(p => S.pick(s, p)); S.start(s);
  squads.forEach((q, i) => s.squads.push(Object.assign(S.freshSquad({ id: i + 1, kind: q[1] || 'PATROL', entry: q[0] }), q[2] || {}))); (cells || [28, 29, 34, 35]).forEach((n, i) => { s.cells[i].n = n; }); return Object.assign(s, opt || {});
}
const E = id => M.byId[id].i;

// maps
S.MAP_ORDER.forEach(k => {
  const m = S.MAPS[k], st = m.nodes.filter(n => !n.yard); ok(st.length === 36 && m.bridges.length === 2 && m.edges.some(e => e.alley), m.name + ': 36 junctions, 2 bridges, alleys');
  ok([1, 2, 3, 4, 5, 6, 7, 8].every(d => { const s = S.newRaid(d, k), f = S.field(s, s.site, 0); return st.every(n => f.dist[n.id] < 40) && s.due.every(q => { const t = S.routeDue(s, q).turns; return t >= 5 && t <= 10; }); }), m.name + ': every junction reaches the site, a straight walk is 5-10 turns');
});
// the deal
{ const a = S.newRaid(5, 'CANAL'), b = S.newRaid(5, 'CANAL'); ok(key(a) === key(b), 'the same seed deals the same raid'); B.planMaze(b); ok(JSON.stringify([a.due, a.events]) === JSON.stringify([b.due, b.events]), 'the corp deal never reads the plan');
  ok([...Array(40).keys()].every(d => { const s = S.newRaid(d, 'OLDTOWN'), sp = new Set(s.due.map(q => q.kind).filter(x => x !== 'PATROL')); return sp.size === 2 && s.due.length === 5 && s.due.filter(q => q.kind !== 'PATROL').length === 2 && s.events.length === 2 && s.due.filter(q => q.at === 0).every(q => q.kind !== 'TRUCK'); }), 'two special squads of two kinds a raid, two events, no riot truck in the first group'); }
// tricks
{ const s = S.newRaid(2, 'CANAL'); s.site = 33; s.due.forEach(x => { x.entry = 4; x.kind = 'PATROL'; }); const d = s.due[0], r0 = S.routeDue(s, d), nr = () => { const t = S.newRaid(2, 'CANAL'); t.site = 33; return t; }; let longer = 0, over = 0;
  M.edges.filter(e => !e.alley).forEach(e => { const t = nr(); S.trick(t, 'closure', e.i); const r = S.routeDue(t, d); if (r.turns > r0.turns) longer++; if (r.turns > r0.turns + L.CLOSURE_DETOUR) over++; });
  ok(longer > 0 && over === 0, 'a false closure adds at most ' + L.CLOSURE_DETOUR + ' streets (' + longer + ' streets change this route)');
  M.edges.forEach(e => { if (!e.alley) s.close.push(e.i); }); ok(S.routeDue(s, d).turns < 20, 'nothing seals: with every street falsely closed the corp still walks through');
  const t = nr(), n = r0.path[2]; S.trick(t, 'light', n); ok(S.routeDue(t, d).turns === r0.turns + L.LIGHT_STOP, 'a jammed light on the route holds a squad ' + L.LIGHT_STOP + ' turn');
  ok(S.trick(t, 'light', n) !== '' && S.untrick(t, 'light', n) === '' && S.routeDue(t, d).turns === r0.turns, 'a trick can be taken back while planning');
  const a = M.nodes.find(x => !x.yard && r0.path.indexOf(x.id) < 0 && M.adj[x.id].some(y => !y.alley && r0.path.indexOf(y.to) > 0) && !s.entries.includes(x.id)); if (a) { const u = nr(); S.trick(u, 'address', a.id); const r = S.routeDue(u, d); ok(r.path.includes(a.id) && r.turns >= r0.turns, 'a squad next to a false address checks it, then goes on'); } else ok(false, 'found a spot for the address test');
  const T = { id: 9, kind: 'TRUCK', entry: d.entry }, c = nr(), tr0 = S.routeDue(c, T); c.close.push(M.adj[tr0.path[0]].find(x => x.to === tr0.path[1]).e); ok(S.routeDue(c, T).turns === tr0.turns, 'a riot truck drives through false closures'); }
// strikes
{ let s = rig([[14], [14]], [15, 29, 34, 35]); S.doStrike(s, 0, 1, false, 15); ok(s.squads[0].stop === L.PIN.quiet && s.squads[1].stop === 0 && s.ev === 100 + L.LEAVES.quiet, 'a quiet GUNNER pins one squad, +' + L.LEAVES.quiet + ' evidence');
  s = rig([[14], [14]], [15, 29, 34, 35]); S.doStrike(s, 0, 1, true, 15); ok(s.squads.every(q => q.stop === L.PIN.loud) && s.ev === 100 + L.LEAVES.loud, 'a loud one pins every squad on the junction, +' + L.LEAVES.loud);
  const at = s.squads.map(q => q.n); for (let i = 0; i < L.PIN.loud; i++) S.endTurn(s); ok(s.squads.every((q, i) => q.n === at[i]), 'pinned squads stand still for ' + L.PIN.loud + ' turns'); ok(s.squads.every(q => q.steady), 'then they cannot be stopped before they take a step'); s.cells[0].n = 15; ok(S.doStrike(s, 0, 1, true, 15) !== '' && s.squads[0].stop === 0, 'so they are no target'); S.endTurn(s); ok(s.squads[0].n !== at[0], 'and they move');
  s = rig([[14, 'PATROL', { wary: 1 }]], [15, 29, 34, 35]); S.doStrike(s, 0, 1, true, 15); ok(s.squads[0].stop === Math.floor(L.PIN.loud * L.WARY), 'the same trick again works at half');
  s = rig([[14], [13]], [34, 29, 15, 35]); S.doStrike(s, 2, 14, true, 15); ok(s.squads[0].stop === L.DARK.loud && s.squads[1].stop === L.DARK.loud && S.isDark(s, 13) && !S.sees(s, s.squads[0], 15), 'a loud HACKER darkens a junction and its neighbors: squads stop and lose sight');
  s = rig([[14]], [34, 15, 29, 35]); const r0 = S.routeOf(s, s.squads[0]), e = r0.path.slice(1).map((n, i) => M.adj[r0.path[i]].find(x => x.to === n).e).find(e => S.walk(Object.assign(S.clone(s), { fires: [{ e, t: L.FIRE.loud, fire: true }] }), s.squads[0]).turns > r0.turns); s.cells[1].n = M.edges[e].a; S.doStrike(s, 1, e, true); ok(S.routeOf(s, s.squads[0]).turns > r0.turns && s.fires.length === 1 && S.targets(s, 1, true).indexOf(e) < 0, 'a SAPPER closes a street, once a raid, and the route gets longer');
  s = rig([[14], [14]], [34, 29, 35, 15]); const spot = S.callSpots(s, s.squads[0], true)[0]; S.doStrike(s, 3, 1, true, 15, spot); ok(s.squads.every(q => q.call === spot), 'a loud FIXER calls every squad on the junction away'); let k = 0; while (s.squads[0].call >= 0 && k++ < 9) S.endTurn(s); ok(k <= L.CALL.loud, 'and they walk there first'); }
// hot, sight, chase, capture
{ let s = rig([[14], [12]], [13, 29, 34, 35]); S.doStrike(s, 0, 1, false, 13); ok(s.cells[0].hot === L.HOT.quiet && S.sees(s, s.squads[1], 13), 'a cell that strikes is hot for ' + L.HOT.quiet + ' turns (' + L.HOT.loud + ' after a loud one) and is seen along a straight street');
  const it = S.intents(s); ok(it[2].mode === 'chase' && it[2].catches === 0, 'the shown next step says who chases and who catches'); const ev = s.ev; S.endTurn(s); ok(s.cells[0].out && s.ev === ev - L.BURN + L.CAUGHT, 'a squad that reaches a hot cell identifies it: out, +' + L.CAUGHT);
  s = rig([[14]], [14, 29, 34, 35]); s.cells[0].hot = 2; S.endTurn(s); ok(s.cells[0].out, 'a hot cell on a squad\'s own junction is identified too');
  s = rig([[14]], [14, 29, 34, 35]); S.endTurn(s); ok(!s.cells[0].out, 'a cold cell is never identified');
  s = rig([[14, 'PATROL', { led: L.PATIENCE }]], [17, 29, 34, 35]); s.cells[0].hot = 3; s.cells[0].n = 15; ok(S.quarry(s, s.squads[0]) === null, 'a squad chases at most ' + L.PATIENCE + ' turns a raid');
  s = rig([[8]], [37, 29, 34, 35]); s.cells[0].hot = 3; const yard = M.nodes.find(n => n.yard && M.hop[8][n.id] === 1); s.cells[0].n = yard.id; ok(!S.sees(s, s.squads[0], yard.id), 'a patrol does not see into a yard'); s.squads[0].kind = 'DRONE'; ok(S.sees(s, s.squads[0], yard.id), 'a drone does');
  s.squads[0].kind = 'PATROL'; s.cells[0].acted = false; S.doLow(s, 0); ok(s.cells[0].hot === 0, 'LIE LOW out of sight: the cell goes cold');
  s = rig([[14, 'TRACER']], [15, 29, 34, 35]); s.squads[0].wary = 1; s.cells[0].cls = 'FIXER'; S.doStrike(s, 0, 1, true, M.adj[15].find(a => a.to !== 14).to, S.callSpots(s, s.squads[0], true)[0]); ok(S.hunted(s, 0) && S.quarry(s, s.squads[0]), 'a tracer follows the cell that struck near it');
  s = rig([[14, 'ANALYST']], [34, 29, 28, 35]); const nx = S.routeOf(s, s.squads[0]).path[1]; s.scenes.push({ n: nx, ev: 6, loud: true }); const e0 = s.ev; S.endTurn(s); ok(s.ev === e0 - L.BURN + 6 && !s.scenes.length, 'an analyst on a strike scene adds its evidence again'); }
// preview = result, undo, replay, ending
{ let same = true, undoOk = true, turns = 0, r = 7; const rnd = n => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r % n; };
  for (let d = 1; d <= 24; d++) { const g = new Game({ seed: d, map: S.MAP_ORDER[d % 3] }); B.planMaze(g.s); B.dealPicks(d).forEach(p => S.pick(g.s, p)); g.apply({ type: 'start' });
    while (g.s.phase === 'raid') { turns++; const b4 = key(g.s); let n = 0; for (let i = 0; i < 5; i++) { const l = g.legal().filter(m => m.type !== 'end' && m.type !== 'undo'); if (l.length) { const e = g.apply(l[rnd(l.length)]); if (e) { same = false; console.log(e); } n++; } } const mid = g.moves.length; const keep = S.clone(g.s); if (d % 2) { while (n--) g.apply({ type: 'undo' }); if (key(g.s) !== b4) undoOk = false; } const it = S.intents(g.s), ids = g.s.squads.map(q => q.id); g.apply({ type: 'end' }); ids.forEach(id => { const q = S.squad(g.s, id), p = it[id].path; if (g.s.result && g.s.result.kind === 'clean') return; if (q.n !== p[p.length - 1] && !g.s.result) same = false; }); if (mid < 0 || !keep) same = false; }
    const g2 = new Game({ seed: d, map: S.MAP_ORDER[d % 3] }); B.planMaze(g2.s); B.dealPicks(d).forEach(p => S.pick(g2.s, p)); g.moves.forEach(m => g2.apply(m)); if (key(g2.s) !== key(g.s)) same = false; }
  ok(same, 'the shown next steps are what happens, and the same moves give the same raid (24 raids, ' + turns + ' turns)'); ok(undoOk, 'undo takes back a whole turn of orders');
  const s = rig([[27]]); S.endTurn(s); ok(s.phase === 'done' && s.result.kind === 'arrive' && s.result.left === 96 && s.result.tier === 'OPERATIVE', 'one squad at the site ends the raid with what is left'); const z = rig([[1]]); z.ev = 4; S.endTurn(z); ok(z.result.kind === 'clean', 'evidence at 0: the cells vanish clean before the corp moves');
  const u = rig([[14]], [14, 29, 34, 35]); S.doMove(u, 0, 15); S.endTurn(u); ok(!S.undo(u), 'undo never crosses a turn'); }
// events, plays
{ const s = rig([[14]], [15, 29, 34, 35]); s.plays = ['SWAP']; s.cells[0].hot = 3; ok(!S.play(s, 'SWAP', 0, 1) && s.cells[0].n === 29 && s.cells[1].n === 15 && !s.cells[0].hot && !s.cells[1].hot, 'Swap trades places and cools both cells'); }
{ const s = rig([[14]], [15, 29, 34, 35]); s.events = [{ kind: 'BRIDGE', at: 2, arg: M.bridges[0], done: false }]; ok(S.warned(s).length === 1, 'events are announced ' + L.WARN + ' turns ahead'); s.events[0].at = 3; ok(S.warned(s).length === 0, 'and not before'); S.endTurn(s); S.endTurn(s); S.endTurn(s); ok(s.fires.some(f => f.e === M.bridges[0] && !f.fire), 'a bridge shuts on its turn');
  S.PLAY_ORDER.forEach(p => { const t = rig([[14, 'PATROL', { wary: 7 }]], [15, 29, 34, 35]); t.plays = [p, 'RED']; t.cells[0].hot = 3; t.scenes.push({ n: 8, ev: 6, loud: true }); const a = p === 'DECOY' ? 12 : p === 'CLOSE' ? E('h2_0') : p === 'FRESH' ? 14 : 0, b = p === 'SWAP' ? 1 : p === 'RUN' ? 16 : undefined, b4 = key(t), e = S.play(t, p, a, b); const ch = key(t) !== b4, again = S.play(t, 'RED'); ok(!e && ch && again !== '' && S.undo(t) && key(t) === b4, 'play ' + S.PLAYS[p].name + ' works, one a turn, and undoes'); }); }
{ const rows = [1, 2, 3, 4, 5, 6].map(d => B.raid('low', d, S.MAP_ORDER[d % 3])); ok(rows.every(r => r.burned >= 36 && r.burned <= 68 && r.caught === 0), 'the maze alone burns about half: ' + rows.map(r => r.burned).join(', ')); }

// ---- the page on a stub DOM ----
{ const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'), js = html.split('<script>')[1].split('</script>')[0], els = {}, timers = []; let onkey = null;
  const el = id => els[id] || (els[id] = { id, innerHTML: '', className: '', value: '', setAttribute() { } });
  const ctx = { console, document: { getElementById: el, addEventListener: (t, f) => { if (t === 'keydown') onkey = f; } }, setTimeout: f => { timers.push(f); return timers.length; }, clearTimeout: () => { timers.length = 0; }, parseInt, Math, JSON, Object, String, Map }; ctx.window = ctx; vm.createContext(ctx);
  vm.runInContext(fs.readFileSync(path.join(__dirname, 'sim.js'), 'utf8'), ctx); vm.runInContext(js, ctx);
  const acts = () => { const o = [], all = el('board').innerHTML + el('side').innerHTML, re = /<(\w+)([^>]*?)onmousedown="([^"]+)"/g; let m; while ((m = re.exec(all))) if (!/ disabled/.test(m[2])) o.push(m[3]); return o; };
  const flush = () => { let k = 0; while (timers.length && k++ < 500) timers.shift()(); return k < 500; }, run = a => vm.runInContext(a, ctx), st = () => ctx.UI.state();
  const clean = () => !/undefined|NaN|\[object/.test(el('board').innerHTML + el('side').innerHTML + el('top').innerHTML + el('tick').innerHTML);
  ok(/<svg/.test(el('board').innerHTML) && clean(), 'the page draws the plan'); let bad = 0, n = 0, r = 5, done = 0, rnd = k => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return (r >>> 8) % k; };
  for (let d = 0; d < 6; d++) {
    run('UI.map("' + S.MAP_ORDER[d % 3] + '")'); for (let k = 0; k < 14; k++) { const a = acts().filter(x => /put|trick|take|startAt|post/.test(x)); run(a[rnd(a.length)]); n++; if (!clean()) bad++; }
    while (st().s.picks.length < 3) { const a = acts().filter(x => /UI.pick/.test(x)); run(a[rnd(a.length)]); } run('UI.start()');
    let guard = 0; while (st().s.phase === 'raid' && guard++ < 60) { for (let k = 0; k < 9; k++) { const a = acts().filter(x => !/end\(|again|same|start\(/.test(x)); if (!a.length) break; run(a[rnd(a.length)]); n++; if (!clean()) bad++; } onkey({ key: ' ', target: {}, preventDefault() { } }); if (!flush()) bad++; if (!clean()) bad++; } if (st().s.phase === 'done' && /Vanished|falls/.test(el('side').innerHTML)) done++; run('UI.again()');
  }
  ok(bad === 0, 'every button and board mark runs and draws cleanly (' + n + ' clicks)'); ok(done === 6, '6 raids play start to end on the page'); ok(!/onclick=/.test(html), 'clicks are handled on mouse down');
  run('UI.seed(4)'); ['DECOY', 'RED', 'WIPE'].forEach(p => run('UI.pick("' + p + '")')); run('UI.start()'); ['1', 'm', 'q', 'l', 'w', 'z', 'escape', '4'].forEach(k => onkey({ key: k, target: {}, preventDefault() { } })); ok(clean() && st().sel === 3, 'keys work'); const sp = { key: ' ', target: {}, preventDefault() { } }; onkey(sp); onkey(sp); ok(!st().busy && st().s.turn === 1 && clean(), 'Space ends the turn, Space again skips the walk');
  run('UI.seed(4)'); ['DECOY', 'RED', 'WIPE'].forEach(p => run('UI.pick("' + p + '")')); run('UI.start()'); const sq0 = st().s.squads.length; onkey({ key: 'x', target: {}, preventDefault() { } }); flush(); const w = st(); ok(clean() && !w.busy && !w.waiting && w.s.turn >= 1 && w.s.turn <= 6 && (w.s.turn === 6 || w.s.squads.length !== sq0 || S.warned(w.s).length > 0 || w.s.cells.some((c, i) => ['GUNNER', 'HACKER', 'FIXER'].includes(c.cls) && S.targets(w.s, i, false).length)), 'WAIT ends turns until something changes (' + w.s.turn + ')'); }
console.log(fails ? fails + ' FAILED' : 'ALL PASS'); process.exit(fails ? 1 : 0);
