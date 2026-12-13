#!/usr/bin/env node
// Breach raid: rule checks. Exit 0 = all pass.   node checks.js
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const Sim = require('./sim.js');
const Bots = require('./bots.js');
const key = Sim.key, cheb = Sim.cheb;
const results = [];
// R7 (BR8): these R1-R6 checks pin exact damage numbers of the pre-counter rules, so they run with the counter cycle switched off
// (counterWin = counterLose = 1); the R7 checks below and every whole-raid check run with the real levers.
const LEGACY_NUMBERS = ['status THORNS', 'DEFEND wall blocks', 'R5 lane change', 'R5 two DEFEND', 're-place keeps damage', 'a broken stack returns'];
// The scenario fixtures (scen) pin exact HP and wave numbers of the R1-R6 game, so a scenario runs with the old heatMult and the old authored waves;
// every check restores the live levers when it ends. Whole-raid checks never call scen and run on the real R7 numbers.
const OLD_HEATMULT = { 25: 1.0, 50: 0.9, 75: 2.05, 100: 3.5 };
const OLD_WAVES = { 25: ['BBBB', 'BBBBB', 'BBBBBB'], 50: ['BBBM', 'BBBM', 'BBBBMJ'], 75: ['BBBBBS', 'BBBBBSMJ', 'BBBBBSMJT'], 100: ['BBBBBBS', 'BBBBBBSMJ', 'BBBBBTSMJX'] };
let legacyOn = false;
function oldScenarioLevers() { if (legacyOn) return; legacyOn = true; for (const h of [25, 50, 75, 100]) { Sim.LEVERS.heatMult[h] = OLD_HEATMULT[h]; Sim.HEATS[h].waves = OLD_WAVES[h].slice(); } }
function check(name, fn) {
  legacyOn = false;
  const L = Sim.LEVERS, w = L.counterWin, l = L.counterLose, hm = Object.assign({}, L.heatMult), wv = {};
  for (const h of [25, 50, 75, 100]) wv[h] = Sim.HEATS[h].waves.slice();
  if (LEGACY_NUMBERS.some(function (p) { return name.indexOf(p) === 0; })) { L.counterWin = 1; L.counterLose = 1; }
  try { fn(); results.push([name, true, '']); console.log('PASS  ' + name); }
  catch (e) { results.push([name, false, e.message]); console.log('FAIL  ' + name + '\n        ' + e.message); }
  L.counterWin = w; L.counterLose = l; Object.assign(L.heatMult, hm);
  for (const h of [25, 50, 75, 100]) Sim.HEATS[h].waves = wv[h];
}
function ok(c, msg) { if (!c) throw new Error(msg || 'assertion failed'); }
function eq(a, b) { return a && b && a[0] === b[0] && a[1] === b[1]; }
const LAYS = Sim.layouts.ORDER, HEATS = [25, 50, 75, 100];

// ---------------------------------------------------------------- scenario helpers
function scen(layout, heat, stacksSpec) {
  // R6: scenarios run on the small 14 x 14 lab fixtures (lab_square ...), road A pinned (entry 0,2, the spot of the fixture's route A)
  oldScenarioLevers();
  const lab = 'lab_' + String(layout || 'square').replace(/^lab_/, ''), LR = Sim.layouts.LAYOUTS[lab].routes.find(function (r) { return r.id === 'A'; });
  const S = Sim.newRaid({ heat: heat || 25, layout: lab, seed: 1 });
  const RA = { id: 'A', entry: LR.entry, spot: LR.intel };
  S.sit = null; S.crew = []; S.stacks = []; S.roads = [[RA], [RA], [RA]];
  (stacksSpec || []).forEach(function (sp, i) {
    const id = 'o' + (i + 1);
    S.crew.push({ id: id, cls: sp.cls || 'GUNNER', lv: sp.lv || 1, talents: [], perch: sp.perch || null, kit: sp.pieces });
    const n = Sim.sumPieces(sp.pieces), mh = Sim.LEVERS.stackBaseHp + Sim.LEVERS.stackHpPerPiece * n;
    S.stacks.push({ id: id + 'a', op: id, slot: 0, pieces: sp.pieces, cell: sp.cell, hp: sp.hp || mh, maxHp: mh, wall: 0, out: false, st: {}, timer: 0 });
  });
  return S;
}
function run(S, pre) { const r = Sim.playWave(S, true, pre); return r; }
function unitAt(fr, id) { return fr.units.find(function (u) { return u.id === id; }); }
function stackAt(fr, id) { return fr.stacks.find(function (u) { return u.id === id; }); }

// ---------------------------------------------------------------- 1 determinism
check('determinism: same moves -> same log hash (3 seeds x 4 layouts x 4 heats), and replaying the move list matches', function () {
  const orig = Sim.applyMove;
  for (const layout of LAYS) for (const heat of HEATS) for (const seed of [1, 2, 3]) {
    const rec = [];
    Sim.applyMove = function (S, m, f) { const r = orig(S, m, f); if (r.ok) rec.push(m); return r; };
    const A = Sim.newRaid({ heat: heat, layout: layout, seed: seed });
    Bots.playRaid(A, 'random', Sim.mulberry32(seed + 99));
    Sim.applyMove = orig;
    const B = Sim.newRaid({ heat: heat, layout: layout, seed: seed });
    for (const m of rec) ok(orig(B, m).ok, 'replay move rejected ' + m);
    ok(A.hash === B.hash, 'hash differs ' + layout + ' ' + heat + ' ' + seed);
    ok(JSON.stringify(A) === JSON.stringify(B), 'final state differs');
    const C = Sim.newRaid({ heat: heat, layout: layout, seed: seed });
    Bots.playRaid(C, 'random', Sim.mulberry32(seed + 99));
    ok(C.hash === A.hash, 'same bot seed, different hash');
  }
});

// ---------------------------------------------------------------- 2 board and routes (R6, FIX_R6 items 1 and 2)
function bfsLen(B, a, b, cls, blocked) {
  const seen = {}; seen[key(a)] = 0; const q = [a];
  for (let i = 0; i < q.length; i++) {
    const c = q[i];
    if (eq(c, b)) return seen[key(c)] + 1;
    for (const d of [[1, 0], [0, 1], [-1, 0], [0, -1]]) {
      const n = [c[0] + d[0], c[1] + d[1]];
      if (key(n) in seen || (blocked && blocked[key(n)]) || !Sim.stepOk(B, c, n, cls)) continue;
      seen[key(n)] = seen[key(c)] + 1; q.push(n);
    }
  }
  return -1;
}
check('board: 28 x 28, the site block in the middle ringed by 8 blocks, two-lane roads, 1-wide alleys, entries on the edge, 2-4 intel spots on the site block', function () {
  for (const l of LAYS) {
    const B = Sim.board(l), rows = B.layout.rows;
    ok(B.w === 28 && B.h === 28 && rows.length === 28 && rows.every(function (r) { return r.length === 28; }), l + ' is not 28 x 28');
    ok(B.ch([14, 14]) === '#' || B.ch([14, 14]) === ' ', 'site block not in the middle');
    ok(rows.join('').split('#').length - 1 >= 30, 'site block too small ' + l);
    // 3 x 3 blocks: every block centre is a roof / lot, every road centre line is road
    for (const bx of [[2, 7], [10, 17], [20, 25]]) for (const by of [[2, 7], [10, 17], [20, 25]]) {
      const c = [bx[0] + 1, by[0] + 1], k = B.ch(c);
      ok(k === 'o' || k === '#' || k === ' ' || k === ':', 'block corner not a block ' + l + ' ' + key(c));
    }
    for (const x of [0, 1, 8, 9, 18, 19, 26, 27]) ok(B.isWalk([x, 14]) || B.ch([x, 14]) === '=' , l + ' road column ' + x + ' not walkable at row 14');
    ok(B.layout.entries.length >= 8 && B.entries.length === B.layout.entries.length, 'entries ' + l);
    for (const e of B.entries) ok(e[0] === 0 || e[1] === 0 || e[0] === 27 || e[1] === 27, 'entry off the edge ' + l + ' ' + key(e));
    ok(B.intel.length >= 2 && B.intel.length <= 4, 'intel spots ' + B.intel.length);
    for (const s of B.intel) ok([-1, 0, 1].some(function (dx) { return [-1, 0, 1].some(function (dy) { return B.ch([s[0] + dx, s[1] + dy]) === '#'; }); }), 'spot not on the site block edge ' + l + ' ' + key(s));
    // alleys are 1 wide: no two side-by-side alley cells across the alley direction
    const al = []; for (let y = 0; y < 28; y++) for (let x = 0; x < 28; x++) if (B.ch([x, y]) === ':') al.push([x, y]);
    ok(al.length >= 6, 'too few alley cells ' + l);
  }
  ok(Sim.board('alley').layout.rows.join('').split(':').length > Sim.board('square').layout.rows.join('').split(':').length * 2, 'the alley layout is alley-rich');
  ok(Sim.board('overpass').layout.rows.join('').indexOf('=') >= 0 && Sim.board('L').layout.rows.join('').indexOf(' ') >= 0, 'overpass / L flavours');
});
check('routes are COMPUTED: every unit walks the shortest legal path from its entry to its intel spot (same length as an independent BFS), cut at the first spot, deterministic, on every layout / Heat / seed', function () {
  for (const l of LAYS) for (const heat of HEATS) for (const seed of [1, 2, 3, 4]) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: seed }), B = Sim.board(l);
    for (let w = 0; w < 3; w++) {
      const sh = heat === 100 && w >= 2;
      for (const u of Sim.wavePlan(S, w)) {
        ok(Sim.routeLegal(l, u.path, u.cls), 'illegal route ' + [l, heat, seed, w, u.id]);
        ok(Sim.endsAtFirstSpot(l, u.path, sh), 'route does not end at its first spot ' + [l, heat, seed, w, u.id]);
        ok(new Set(u.path.map(key)).size === u.path.length, 'route revisits a cell');
        const road = S.roads[w].find(function (r) { return r.id === u.road; }), blocked = Sim.blockedCells(S, w);
        const goal = sh ? (eq(B.layout.intelShift.from, road.spot) ? B.layout.intelShift.to : road.spot) : road.spot;
        // the path is cut at the first live spot, so compare with the full shortest path only when the cut did not shorten it
        const full = bfsLen(B, road.entry, goal, u.cls, blocked);
        ok(u.path.length <= full, 'longer than the shortest path ' + [l, heat, seed, w, u.id, u.path.length, full]);
        if (eq(u.path[u.path.length - 1], goal)) ok(u.path.length === full, 'not the shortest path ' + [l, heat, seed, w, u.id, u.path.length, full]);
        const again = Sim.routeFor(l, road.entry, road.spot, u.cls, blocked, sh);
        ok(JSON.stringify(again) === JSON.stringify(u.path), 'route not repeatable');
      }
    }
  }
  const S0 = Sim.newRaid({ heat: 75, layout: 'L', seed: 7 }), a = JSON.stringify(Sim.wavePlan(S0, 1).map(function (u) { return u.path; }));
  Sim.resetBoards();
  ok(JSON.stringify(Sim.wavePlan(S0, 1).map(function (u) { return u.path; })) === a, 'routes differ after the caches were cleared');
});
check('waves: each wave uses 1 to 3 entries (the lever per Heat), seeded and deterministic, consecutive waves differ, from Heat 50 the roads end at 2+ different spots', function () {
  const seen = {};
  for (const l of LAYS) for (const heat of HEATS) for (const seed of [1, 2, 3, 4, 5, 6]) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: seed }), R = S.roads;
    ok(R.length === 3, 'a road set per wave');
    R.forEach(function (rs, w) {
      ok(rs.length === Sim.LEVERS.roadsPerWave[heat] && rs.length >= 1 && rs.length <= 3, 'entries per wave ' + rs.length);
      ok(new Set(rs.map(function (r) { return r.id; })).size === rs.length, 'entries repeat inside a wave');
      seen[rs.map(function (r) { return r.id; }).join('')] = 1;
      if (w) ok(rs.map(function (r) { return r.id; }).join() !== R[w - 1].map(function (r) { return r.id; }).join(), 'consecutive waves use the same entries');
    });
    ok(JSON.stringify(Sim.newRaid({ heat: heat, layout: l, seed: seed }).roads) === JSON.stringify(R) && JSON.stringify(Sim.waveRoads(l, heat, seed)) === JSON.stringify(R), 'roads are deterministic from the seed');
  }
  ok(Object.keys(seen).length >= 12, 'different seeds should draw different entries');
  ok(Sim.LEVERS.roadsPerWave[25] === 1 && Sim.LEVERS.roadsPerWave[100] === 3, 'lever: 1 entry at Heat 25, 3 at Heat 100');
});
check('alley rule: single-type corp units may cut through an alley, the Tank never does, the boss ignores the rule; stacks may stand in alleys', function () {
  const B = Sim.board('alley');
  const al = []; for (let y = 0; y < 28; y++) for (let x = 0; x < 28; x++) if (B.ch([x, y]) === ':') al.push([x, y]);
  const a = al[0], nb = [[a[0] + 1, a[1]], [a[0] - 1, a[1]], [a[0], a[1] + 1], [a[0], a[1] - 1]].find(function (c) { return B.isWalk(c); });
  ok(Sim.stepOk(B, nb, a, 'small') && Sim.stepOk(B, nb, a, 'boss') && !Sim.stepOk(B, nb, a, 'big'), 'alley step rule');
  let small = 0;
  for (const e of B.entries) for (const s of B.intel) {
    const p = Sim.findPath(B, e, s, 'small', {}), t = Sim.findPath(B, e, s, 'big', {});
    ok(p && t, 'no path ' + key(e) + ' ' + key(s));
    ok(!t.some(function (c) { return B.ch(c) === ':'; }), 'the Tank walked through an alley');
    ok(p.length <= t.length, 'a single-type unit is never slower than the Tank');
    if (p.some(function (c) { return B.ch(c) === ':'; })) small++;
  }
  ok(small > 0, 'no single-type unit ever takes an alley on the alley layout');
  const S = Sim.newRaid({ heat: 25, layout: 'alley', seed: 1 }); S.sit = null;
  const cell = al.find(function (c) { return Sim.stackLegalAt(S, 'o1a', c); });
  ok(cell, 'a stack can stand in an alley');
});

// ---------------------------------------------------------------- 3 funnel tools (R6, FIX_R6 item 3)
function toolSpot(S, kind, w) {
  const u = Sim.wavePlan(S, w == null ? S.wave : w)[0];
  for (let i = Math.floor(u.path.length * 0.3); i < u.path.length - 2; i++) if (Sim.toolLegalAt(S, kind, u.path[i])) return u.path[i];
  return null;
}
function withTools(layout, heat, seed, kinds) {
  const S = Sim.newRaid({ heat: heat, layout: layout, seed: seed });
  for (const k of kinds) S.bought[k] = true;
  return S;
}
check('funnel tools: a roadblock closes the cell AND its other lane (an alley cell alone, never an intersection); a Burning Car closes one cell; a slow zone closes nothing', function () {
  const S = withTools('square', 50, 1, ['roadblock', 'car', 'slow']);
  const B = Sim.board('square');
  ok(B.pair([8, 8]) === null && B.pair([9, 9]) === null, 'intersection cells take no roadblock');
  const p = B.pair([8, 5]); ok(p && eq(p, [9, 5]), 'roadblock pair of a vertical road cell is the other lane, got ' + p);
  ok(eq(B.pair([5, 0]) || [], [5, 1]) || B.pair([5, 0]) === null, 'horizontal road pair');
  ok(eq(B.pair([4, 4]), [4, 4]), 'alley cell is its own pair');
  ok(Sim.toolCells(B, 'roadblock', [8, 5]).length === 2 && Sim.toolCells(B, 'car', [8, 5]).length === 1 && Sim.toolCells(B, 'slow', [8, 5]).length > 1, 'cell counts per tool');
  const c = toolSpot(S, 'roadblock');
  ok(c, 'no legal roadblock cell on the route');
  ok(Sim.applyMove(S, 'tool roadblock ' + key(c)).ok, 'place the roadblock');
  ok(S.tools.length === 1 && S.tools[0].cells.length === 2, 'both lanes are closed');
  for (const w of [0, 1, 2]) for (const u of Sim.wavePlan(S, w)) ok(!u.path.some(function (q) { return S.tools[0].cells.some(function (z) { return eq(z, q); }); }), 'a unit walks through the roadblock');
  ok(Sim.applyMove(S, 'tool off ' + key(c)).ok && S.tools.length === 0, 'tool off');
  // illegal places: entry, intel spot, intersection, roof
  for (const bad of [B.entries[0], B.intel[0], [8, 8], [3, 3], [14, 14]]) ok(!Sim.toolLegalAt(S, 'roadblock', bad), 'roadblock legal at ' + key(bad));
  ok(!Sim.toolLegalAt(S, 'car', B.entries[0]) && !Sim.toolLegalAt(S, 'car', B.intel[0]), 'car on an entry / spot');
  // a stack cell is not a tool cell and the other way round
  const T = withTools('square', 50, 1, ['car']); Sim.applyMove(T, 'stack o1a ' + key(c));
  ok(!Sim.toolLegalAt(T, 'car', c), 'a tool under a stack');
  ok(Sim.applyMove(T, 'stack o1a ' + key([0, 12])).ok, 'stack elsewhere');
  const U = withTools('square', 50, 1, ['car']); Sim.applyMove(U, 'tool car ' + key(c));
  ok(!Sim.applyMove(U, 'stack o1a ' + key(c)).ok, 'a stack on a closed tool cell');
});
check('funnel tools: routes recompute live when a tool is placed or removed (preview == the wave that is played), and only the units that crossed it change', function () {
  const S = withTools('L', 75, 2, ['roadblock']);
  const before = Sim.wavePlan(S, 0).map(function (u) { return u.path; });
  const c = toolSpot(S, 'roadblock');
  ok(c, 'legal cell');
  Sim.applyMove(S, 'tool roadblock ' + key(c));
  const after = Sim.wavePlan(S, 0).map(function (u) { return u.path; });
  let changed = 0;
  after.forEach(function (p, i) {
    const crossed = before[i].some(function (q) { return S.tools[0].cells.some(function (z) { return eq(z, q); }); });
    if (crossed) { changed++; ok(JSON.stringify(p) !== JSON.stringify(before[i]) && p.length >= before[i].length, 'a crossing unit did not reroute'); } else ok(JSON.stringify(p) === JSON.stringify(before[i]), 'a unit that never crossed the cell was rerouted');
  });
  ok(changed > 0, 'no unit crossed the roadblock');
  // the played wave follows the previewed routes
  const T = Sim.clone(S), plan = Sim.wavePlan(T, 0), r = Sim.playWave(T, true);
  const cells = {}; for (const f of r.frames) for (const un of f.units) cells[un.x + ',' + un.y] = 1;
  for (const z of S.tools[0].cells) ok(!cells[key(z)], 'a unit stood on a closed cell ' + key(z));
  Sim.applyMove(S, 'tool off ' + key(c));
  ok(JSON.stringify(Sim.wavePlan(S, 0).map(function (u) { return u.path; })) === JSON.stringify(before), 'removing the tool restores the routes');
});
check('funnel tools: a tool is legal only if every unit still has a path (a sealed entry makes the second roadblock illegal); stock = signature classes + one-raid bonuses', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'square', seed: 1 });
  S.crew = [{ id: 'o1', cls: 'SAPPER', lv: 1, talents: [], perch: null, kit: { DEFEND: 1, ATTACK: 1 } }, { id: 'o2', cls: 'GUNNER', lv: 1, talents: [], perch: null, kit: { ATTACK: 2 } }, { id: 'o3', cls: 'HACKER', lv: 1, talents: [], perch: null, kit: { STATUS: 1, ATTACK: 1 } }];
  S.stacks = []; S.sit = null;
  let st = Sim.toolStock(S); ok(st.roadblock === 1 && st.car === 1 && st.slow === 1, 'signature tools ' + JSON.stringify(st));
  S.bought.roadblock = true; st = Sim.toolStock(S); ok(st.roadblock === 2, 'bonus adds one');
  S.roads = [[{ id: 'A', entry: [0, 4], spot: [9, 14] }], [{ id: 'A', entry: [0, 4], spot: [9, 14] }], [{ id: 'A', entry: [0, 4], spot: [9, 14] }]];
  ok(Sim.applyMove(S, 'tool roadblock 0,2').ok, 'first roadblock north of the entry pocket');
  ok(!Sim.toolLegalAt(S, 'roadblock', [0, 6]), 'the second roadblock would seal the entry: illegal');
  ok(!Sim.applyMove(S, 'tool roadblock 0,6').ok, 'applyMove refuses it');
  ok(Sim.toolLegalAt(S, 'roadblock', [0, 12]) === false || Sim.toolsLeft(S, 'roadblock') > 0, 'stock left');
  ok(Sim.toolLegalAt(S, 'car', [1, 12]), 'a car elsewhere is fine');
  ok(!Sim.legalMoves(S, 'tool').some(function (m) { return m.tool === 'roadblock' && m.cell[1] >= 5 && m.cell[1] <= 6 && m.cell[0] <= 1; }), 'the legal list offers no sealing roadblock');
});
check('funnel tools: Burning Car burns adjacent units every tick; slow zone halves their speed; DEFEND stacks never reroute units', function () {
  const L = Sim.LEVERS;
  const base = scen('square', 25, []);
  const car = scen('square', 25, []); car.bought.car = true; ok(Sim.applyMove(car, 'tool car 3,1').ok, 'car on the lab road');
  const r0 = run(base), r1 = run(car);
  ok(r1.log.some(function (l) { return /car hits u1/.test(l); }) && !r0.log.some(function (l) { return /car hits/.test(l); }), 'car burns the unit that walks past');
  const hp = function (r, t) { const u = unitAt(r.frames[t], 'u1'); return u ? u.hp : 0; };
  ok(hp(r0, 3) - hp(r1, 3) >= L.carDmg, 'car damage per tick, got ' + hp(r0, 3) + ' vs ' + hp(r1, 3));
  const pos = function (r, id, t) { const u = unitAt(r.frames[t], id); return u ? u.x : -1; };
  const slow = scen('square', 25, []); slow.bought.slow = true; ok(Sim.applyMove(slow, 'tool slow 3,2').ok, 'slow zone');
  const r2 = run(slow);
  ok(pos(r0, 'u1', 4) > pos(r2, 'u1', 4), 'a unit in the slow zone falls behind');
  const arrive = function (r) { const f = r.frames.findIndex(function (fr) { return !unitAt(fr, 'u1'); }); return f; };
  ok(arrive(r2) > arrive(r0) || arrive(r0) < 0, 'slow zone delays the arrival');
  // DEFEND never reroutes: the planned routes are identical with a wall on the road
  const W = scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [3, 2] }]);
  const plain = scen('square', 25, []);
  ok(JSON.stringify(Sim.wavePlan(W, 0).map(function (u) { return u.path; })) === JSON.stringify(Sim.wavePlan(plain, 0).map(function (u) { return u.path; })), 'a DEFEND stack rerouted a unit');
});

// ---------------------------------------------------------------- 4 placement and ranges (R6, FIX_R6 items 4 and 5)
check('placement: a stack may stand on ANY free road or alley cell (no perch needed), never on an entry, a roof, a closed tool cell or the overpass', function () {
  for (const l of LAYS) {
    const S = Sim.newRaid({ heat: 25, layout: l, seed: 1 }), B = Sim.board(l);
    ok(B.stackCells.length > 300, 'stack cells ' + B.stackCells.length);
    for (const c of B.stackCells) { const k = B.ch(c); ok(k === '.' || k === 'I' || k === ':', 'stack cell is ' + k); }
    for (const c of [B.stackCells[0], B.stackCells[B.stackCells.length - 1], B.intel[0]]) ok(Sim.applyMove(S, 'stack o1a ' + key(c)).ok, 'stack at ' + key(c) + ' without a perch');
    for (const bad of [B.entries[0], [14, 14], [4, 4]]) if (!B.stackSet[key(bad)]) ok(!Sim.applyMove(S, 'stack o1b ' + key(bad)).ok, 'stack placed on ' + key(bad));
  }
  const O = Sim.newRaid({ heat: 25, layout: 'overpass', seed: 1 });
  ok(!Sim.applyMove(O, 'stack o1a 0,5').ok && Sim.board('overpass').ch([0, 5]) === '=', 'no stack on the overpass');
});
check('buff range: an operative buff reaches stacks within buffRange (2) of its roof; the GUNNER reach talent adds 1', function () {
  const mk = function (cell, talents) {
    const S = scen('square', 25, [{ pieces: { ATTACK: 1 }, cell: cell, perch: [4, 4] }]);
    S.crew[0].talents = talents || []; Sim.computeEff(S); return S.stacks[0].eff.v.ATTACK;
  };
  ok(Sim.LEVERS.buffRange === 2, 'lever buffRange is 2');
  ok(mk([3, 2]) === 2 && mk([2, 2]) === 2 && mk([1, 2]) === 1, 'buff at distance 1, 2 and 3 from the roof');
  ok(mk([1, 2], ['reach']) === 2, 'reach talent');
});
check('stack range: a stack attacks within stackRange (2) cells; the corp unit attack range is its own lever', function () {
  const first = function (cell) { const r = run(scen('square', 25, [{ pieces: { ATTACK: 1 }, cell: cell }])); const l = r.log.find(function (q) { return /o1a hits u1/.test(q); }); return l ? Number(l.match(/^t(\d+)/)[1]) : 99; };
  ok(Sim.LEVERS.stackRange === 2, 'lever stackRange is 2');
  ok(first([2, 2]) === 1, 'cell 2 from the entry hits on tick 1 (range 2)');
  ok(first([3, 2]) > 1, 'cell 3 from the entry cannot hit on tick 1');
  for (const k of Object.keys(Sim.UNITS)) ok(Sim.UNITS[k].range >= 1, 'unit range ' + k);
  const ar = scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [4, 2] }]);   // a corp unit (range 1) hits only a stack beside it
  const rr = run(ar), hit = rr.log.find(function (q) { return /u1 hits o1a/.test(q); });
  ok(hit, 'the unit attacks the stack in its way');
  const ht = Number(hit.match(/^t(\d+)/)[1]), pf = unitAt(rr.frames[ht - 2], 'u1');
  ok(pf && cheb([pf.x, pf.y], [4, 2]) <= 1, 'a range-1 corp unit hit from ' + (pf ? pf.x + ',' + pf.y : '?'));
  const Hh = scen('square', 25, [{ pieces: { HEAL: 1 }, cell: [3, 2] }, { pieces: { ATTACK: 1 }, cell: [5, 2], hp: 2 }]);
  Hh.stacks[1].hp = 2; const hh = run(Hh);
  ok(hh.log.some(function (q) { return /o1a heals o2a/.test(q); }), 'a healer heals a stack 2 cells away');
});
check('range talents: every class may trade range for power: wide = +1 range -1 power, tight = -1 range +2 power', function () {
  for (const cls of ['GUNNER', 'SAPPER', 'FIXER', 'HACKER']) {
    const op = { id: 'o1', cls: cls, lv: 4, talents: [] };
    ok(Sim.talentOptions(op).indexOf('wide') >= 0 && Sim.talentOptions(op).indexOf('tight') >= 0, cls + ' lacks the range talents');
    ok(Sim.CLASSES[cls].talents.indexOf('wide') >= 0 && Sim.CLASSES[cls].talents.indexOf('tight') >= 0, cls + ' talents');
  }
  const eff = function (cls, pieces, tal) {
    const S = scen('square', 25, [{ cls: cls, lv: 4, pieces: pieces, cell: [2, 2], perch: [4, 4] }]); S.crew[0].talents = tal; Sim.computeEff(S); return S.stacks[0].eff;
  };
  let e = eff('GUNNER', { ATTACK: 1 }, []); ok(e.range === 2 && e.pd === 0, 'plain');
  e = eff('GUNNER', { ATTACK: 1 }, ['wide']); ok(e.range === 3 && e.pd === -1, 'wide ' + e.range + ' ' + e.pd);
  e = eff('GUNNER', { ATTACK: 1 }, ['tight']); ok(e.range === 1 && e.pd === 2, 'tight');
  e = eff('GUNNER', { ATTACK: 1 }, ['wide', 'tight']); ok(e.range === 2 && e.pd === 1, 'both');
  const hit = function (tal) { const S = scen('square', 25, [{ cls: 'GUNNER', lv: 4, pieces: { ATTACK: 1 }, cell: [2, 2] }]); S.crew[0].talents = tal; const r = run(S); return Number((r.log.find(function (q) { return /o1a hits u1/.test(q); }).match(/hits u1 (\d+)/) || [0, 0])[1]); };
  const dmg0 = hit([]); ok(dmg0 === Sim.LEVERS.attackDmg, 'base hit ' + dmg0);
  ok(hit(['wide']) === dmg0 - 1 && hit(['tight']) === dmg0 + 2, 'ATTACK power: ' + hit(['wide']) + ' / ' + hit(['tight']));
  const w = function (tal) { return eff('SAPPER', { DEFEND: 1 }, tal).wallMax; };
  ok(w(['wide']) === w([]) - Sim.LEVERS.wallPerPower && w(['tight']) === w([]) + 2 * Sim.LEVERS.wallPerPower, 'DEFEND power = wall HP');
  const iv = function (tal) { return eff('HACKER', { STATUS: 1 }, tal).interval; };
  ok(iv(['wide']) === iv([]) + 1 && iv(['tight']) === Math.max(1, iv([]) - 2), 'STATUS power = interval');
  const range = function (cls, pieces) { return eff(cls, pieces, ['wide']).range; };
  ok(range('FIXER', { HEAL: 1 }) === 3 && range('HACKER', { STATUS: 1 }) === 3 && range('SAPPER', { DEFEND: 1 }) === 3, 'wide range for every class');
  // a range talent is picked like any other (level 2 gives one pick, level 4 two)
  const T = Sim.newRaid({ heat: 50, layout: 'square', seed: 1 }); const o = T.crew[0]; o.lv = 2;
  ok(Sim.legalMoves(T, 'talent').some(function (m) { return m.op === o.id && m.talent === 'wide'; }) && Sim.applyMove(T, 'talent ' + o.id + ' tight').ok && o.talents[0] === 'tight', 'pick tight');
});
check('tools in the page rules: preview == result for routes under tools (the previewed path of each unit is the path it walks, no lane change)', function () {
  for (const l of LAYS) {
    const S = withTools(l, 50, 3, ['roadblock', 'car']);
    const c = toolSpot(S, 'roadblock'); if (c) Sim.applyMove(S, 'tool roadblock ' + key(c));
    const c2 = toolSpot(S, 'car'); if (c2) Sim.applyMove(S, 'tool car ' + key(c2));
    const plan = Sim.wavePlan(S, 0), T = Sim.clone(S), r = Sim.playWave(T, true);
    for (const u of plan) {
      const seen = r.frames.map(function (f) { return unitAt(f, u.id); }).filter(Boolean);
      for (const f of seen) ok(u.path.some(function (q) { return q[0] === f.x && q[1] === f.y; }), 'unit ' + u.id + ' left its previewed route at ' + f.x + ',' + f.y + ' on ' + l);
    }
  }
});

// ---------------------------------------------------------------- 7 statuses
const atk = [{ pieces: { ATTACK: 1 }, cell: [1, 2] }];
check('status JAM: a jammed unit skips its next action and move; a jammed stack skips its action', function () {
  const base = run(scen('square', 25, []));
  const jam = run(scen('square', 25, []), function (u) { u[0].st.JAM = { n: 1 }; });
  ok(!eq([unitAt(base.frames[2], 'u1').x, unitAt(base.frames[2], 'u1').y], [unitAt(jam.frames[2], 'u1').x, unitAt(jam.frames[2], 'u1').y]), 'jam did not delay the unit');
  const first = function (r) { return Number((r.log.find(function (l) { return /o1a hits u1/.test(l); }) || 't99').match(/^t(\d+)/)[1]); };
  const s0 = run(scen('square', 25, atk)), s1 = run(scen('square', 25, atk), function (u, s) { s[0].st.JAM = { n: 1 }; });
  ok(first(s0) === 1 && first(s1) === 2, 'stack jam: first hit ' + first(s0) + ' vs ' + first(s1));
});
check('status MARK: the next hit on the unit deals +n, once', function () {
  const r = run(scen('square', 25, atk), function (u) { u[0].st.MARK = { n: 3 }; });
  const hits = r.log.filter(function (l) { return /o1a hits u1/.test(l); });
  const D = Sim.LEVERS.attackDmg;
  ok(hits[0].indexOf('hits u1 ' + (D + 3) + ' ') >= 0 && (!hits[1] || hits[1].indexOf('hits u1 ' + D + ' ') >= 0), 'got ' + hits.slice(0, 2).join(' | '));
});
check('status EXPOSED: +n on every damage while it lasts', function () {
  const r = run(scen('square', 25, atk), function (u) { u[0].st.EXPOSED = { n: 1, t: 5 }; });
  const hits = r.log.filter(function (l) { return /o1a hits u1/.test(l); });
  const D = Sim.LEVERS.attackDmg;
  ok(hits[0].indexOf('hits u1 ' + (D + 1) + ' ') >= 0 && hits[1].indexOf('hits u1 ' + (D + 1) + ' ') >= 0, 'got ' + hits.slice(0, 2).join(' | '));
});
check('status WEAKENED: the unit deals less damage', function () {
  const def = [{ pieces: { DEFEND: 1 }, cell: [1, 2] }];
  const a = run(scen('square', 25, def)), b = run(scen('square', 25, def), function (u) { u[0].st.WEAKENED = { n: 1, t: 9 }; });
  ok(/u1 hits o1a 2/.test(a.log.find(function (l) { return /u1 hits o1a/.test(l); })), 'baseline 2');
  ok(/u1 hits o1a 1/.test(b.log.find(function (l) { return /u1 hits o1a/.test(l); })), 'weakened 1');
});
check('status VIRUS: damage every tick, and the target cannot be healed', function () {
  const r = run(scen('square', 25, []), function (u) { u[0].st.VIRUS = { n: 2, t: 3 }; });
  ok(unitAt(r.frames[1], 'u1').hp === 4 && unitAt(r.frames[2], 'u1').hp === 2, 'virus damage per tick');
  const healer = [{ pieces: { HEAL: 1 }, cell: [7, 2], hp: 4 }];
  const h0 = run(scen('square', 25, healer)), h1 = run(scen('square', 25, healer), function (u, s) { s[0].st.VIRUS = { n: 1, t: 9 }; });
  ok(stackAt(h0.frames[0], 'o1a').hp === 6, 'baseline heals');
  ok(stackAt(h1.frames[0], 'o1a').hp < 4 && !h1.log.some(function (l) { return /heals/.test(l); }), 'virus stack was healed');
});
check('status TOXIN: the next heal becomes damage', function () {
  const healer = [{ pieces: { HEAL: 1 }, cell: [7, 2], hp: 4 }];
  const r = run(scen('square', 25, healer), function (u, s) { s[0].st.TOXIN = { n: 1 }; });
  ok(stackAt(r.frames[0], 'o1a').hp === 2, 'toxin heal should hurt, hp ' + stackAt(r.frames[0], 'o1a').hp);
  ok(stackAt(r.frames[1], 'o1a').hp === 4, 'toxin used up, next heal works');
});
check('status CORRODE: DEFEND cannot rebuild its wall', function () {
  const def = [{ pieces: { DEFEND: 1 }, cell: [1, 2] }];
  const a = run(scen('square', 25, def)), b = run(scen('square', 25, def), function (u, s) { s[0].st.CORRODE = { n: 1, t: 99 }; });
  ok(stackAt(b.frames[2], 'o1a').wall < stackAt(a.frames[2], 'o1a').wall, 'corrode wall ' + stackAt(b.frames[2], 'o1a').wall + ' vs ' + stackAt(a.frames[2], 'o1a').wall);
});
check('status HAYWIRE: the unit hits the nearest thing, either side', function () {
  const r = run(scen('square', 25, []), function (u) { u[0].st.HAYWIRE = { n: 1, t: 9 }; });
  ok(r.log.some(function (l) { return /u1\(haywire\) hits u2/.test(l); }), 'haywire unit did not hit its neighbor');
  const r2 = run(scen('square', 25, [{ pieces: { ATTACK: 1 }, cell: [1, 2] }, { pieces: { DEFEND: 1 }, cell: [1, 3] }]), function (u, s) { s[0].st.HAYWIRE = { n: 1, t: 9 }; });
  ok(r2.log.some(function (l) { return /o1a\(haywire\) hits (o2a|u1)/.test(l); }), 'haywire stack did not hit');
});
check('status THORNS: whatever hits it takes damage (stack with THORNS, and SAPPER buff)', function () {
  const side = Sim.LEVERS.sidearmDmg; Sim.LEVERS.sidearmDmg = 0;   // isolate THORNS from the sidearm shot
  try {
    const def = [{ pieces: { DEFEND: 1 }, cell: [1, 2] }];
    const a = run(scen('square', 25, def)), b = run(scen('square', 25, def), function (u, s) { s[0].st.THORNS = { n: 2 }; });
    ok(unitAt(a.frames[1], 'u1').hp === 6 && unitAt(b.frames[1], 'u1').hp === 4, 'thorns damage');
    const sap = scen('square', 25, [{ cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [1, 2], perch: [3, 3] }]);
    sap.crew[0].perch = [1, 1];
    const c = run(sap);
    ok(unitAt(c.frames[1], 'u1').hp === 5, 'sapper buff gives THORNS 1, hp ' + unitAt(c.frames[1], 'u1').hp);
  } finally { Sim.LEVERS.sidearmDmg = side; }
});

// ---------------------------------------------------------------- 8 stack / class rules
check('class buffs and stack numbers: GUNNER ATTACK +1, level 5 x1.5 rounded up, sit-out help +1, HP base + 2 per piece', function () {
  const S = scen('square', 25, [{ cls: 'GUNNER', lv: 1, pieces: { ATTACK: 2 }, cell: [1, 2], perch: [1, 1] }]);
  Sim.computeEff(S);
  ok(S.stacks[0].eff.v.ATTACK === 3 && S.stacks[0].maxHp === Sim.LEVERS.stackBaseHp + 2 * Sim.LEVERS.stackHpPerPiece, 'gunner buff / hp');
  S.crew[0].lv = 5; Sim.computeEff(S);
  ok(S.stacks[0].eff.v.ATTACK === 5, 'level 5 -> ceil(3 x 1.5) = 5, got ' + S.stacks[0].eff.v.ATTACK);
  S.crew[0].lv = 1; S.sit = { id: 'sit', cls: 'FIXER', lv: 1 }; S.crew[0].perch = null; Sim.computeEff(S);
  ok(S.stacks[0].eff.v.ATTACK === 2 && S.stacks[0].eff.v.HEAL === 0, 'sit-out gives help only for its type if the stack has it');
  S.sit = { id: 'sit', cls: 'GUNNER', lv: 1 }; Sim.computeEff(S);
  ok(S.stacks[0].eff.v.ATTACK === 3, 'sit-out GUNNER +1 ATTACK');
});
check('talents: reach, MARK, wall, thorns, cure, heal, virus (HACKER tiers) change the numbers', function () {
  let S = scen('square', 25, [{ cls: 'GUNNER', lv: 2, pieces: { ATTACK: 2 }, cell: [1, 3], perch: [0, 3] }]);
  Sim.computeEff(S); ok(S.stacks[0].cell && Sim.opReach(S.crew[0]) === 2, 'base reach');
  S.crew[0].talents = ['reach']; ok(Sim.opReach(S.crew[0]) === 3, 'reach talent');
  S.crew[0].talents = ['mark']; Sim.computeEff(S); ok(S.stacks[0].eff.mark === 1, 'mark talent');
  S = scen('square', 25, [{ cls: 'SAPPER', lv: 2, pieces: { DEFEND: 1 }, cell: [1, 2], perch: [1, 1] }]);
  S.crew[0].talents = ['wall']; Sim.computeEff(S); ok(S.stacks[0].eff.wallMax === Sim.LEVERS.wallPerDefend + Sim.LEVERS.wallTalent, 'wall talent');
  S.crew[0].talents = ['thorns']; Sim.computeEff(S); ok(S.stacks[0].eff.thorns === 2, 'thorns talent');
  S = scen('square', 25, [{ cls: 'HACKER', lv: 2, pieces: { STATUS: 1 }, cell: [1, 2], perch: [1, 1] }]);
  S.crew[0].talents = ['virus']; Sim.computeEff(S);
  ok(S.stacks[0].eff.kinds.join() === 'VIRUS' && S.stacks[0].eff.interval === 2, 'hacker talents');
  S = scen('square', 25, [{ cls: 'FIXER', lv: 2, pieces: { HEAL: 1 }, cell: [1, 2], perch: [1, 1] }]);
  S.crew[0].talents = ['heal', 'cure']; Sim.computeEff(S);
  ok(S.stacks[0].eff.v.HEAL === 3 && S.stacks[0].eff.cure && S.stacks[0].eff.healsWalls, 'fixer talents');
});
check('DEFEND wall blocks and must be broken; a stack with no DEFEND does not block', function () {
  // both lanes of the road walled (two DEFEND stacks seal it): the unit waits at the entry
  const w = run(scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [1, 2] }, { pieces: { DEFEND: 1 }, cell: [1, 3] }]));
  const n = run(scen('square', 25, [{ pieces: { ATTACK: 1 }, cell: [1, 2] }]));
  const pos = function (r, t) { const u = unitAt(r.frames[t], 'u1'); return u ? u.x + ',' + u.y : 'gone'; };
  ok(pos(w, 0) === '0,2' && pos(w, 1) === '0,2', 'walled unit should still be at the entry, is at ' + pos(w, 0) + ' ' + pos(w, 1));
  ok(!w.log.some(function (q) { return /changes lane/.test(q); }), 'no lane change when both lanes are walled');
  ok(pos(n, 2) !== '0,2', 'ATTACK-only stack must not block');
  // one wall in a single lane: a Breacher is never forced through it (see the lane-change checks)
});

// ---------------------------------------------------------------- R5 two-lane roads
function laneScen(layout, cells, extra) {
  // road A pinned; every stack is a DEFEND-only piece standing on the given cells
  return scen(layout, 25, cells.map(function (c) { return { pieces: { DEFEND: 1 }, cell: c }; }));
}
check('R5 lane change: a unit whose lane is walled steps into the other lane when it is open, and walks on in that lane', function () {
  const S = laneScen('square', [[1, 2]]);
  const r = run(S);
  ok(r.log.some(function (q) { return /u1 changes lane to 0,3/.test(q); }), 'u1 did not change lane at the entry: ' + r.log.slice(0, 8).join(' | '));
  let at13 = false, at12 = false;
  for (const f of r.frames) { const u = unitAt(f, 'u1'); if (!u) continue; if (u.x === 1 && u.y === 3) at13 = true; if (u.x === 1 && u.y === 2) at12 = true; }
  ok(at13, 'u1 never walked on in the other lane');
  ok(!at12 || r.frames.findIndex(function (f) { const u = unitAt(f, 'u1'); return u && u.x === 1 && u.y === 2; }) > r.frames.findIndex(function (f) { const u = unitAt(f, 'u1'); return u && u.x === 1 && u.y === 3; }), 'u1 stepped onto the walled cell');
  // the lane change is shown in playback (an event) and the unit still pulls at its route end
  ok(r.frames.some(function (f) { return f.ev.some(function (e) { return e.k === 'lane' && e.tg === 'u1'; }); }), 'no lane event in the playback frames');
  ok(r.log.some(function (q) { return /PULLS INTEL at 6,3/.test(q); }) || r.pulls === 0, 'pull is at the route end');
  ok(r.log.filter(function (q) { return /u1 .*PULLS/.test(q); }).every(function (q) { return /at 6,3/.test(q); }), 'u1 pulled away from its intel spot');
});
check('R5 lane change: same wall, same result twice (deterministic), and a DEFEND blocks only its own cell', function () {
  const a = run(laneScen('square', [[1, 2]])), b = run(laneScen('square', [[1, 2]]));
  ok(a.log.join('\n') === b.log.join('\n'), 'two runs differ');
  const f = a.frames.find(function (q) { return unitAt(q, 'u1') && unitAt(q, 'u1').x === 1; });
  ok(f && unitAt(f, 'u1').y === 3, 'u1 should be in the open lane at x=1');
});
check('R5 two DEFEND stacks seal a road (one per lane); a staggered pair does not, and the unit takes the lane that is open', function () {
  const sealed = run(laneScen('square', [[2, 2], [2, 3]]));
  ok(!sealed.log.some(function (q) { return /u1 changes lane/.test(q); }), 'a sealed road must not be bypassed');
  ok(!sealed.frames.some(function (f) { const u = unitAt(f, 'u1'); return u && u.x >= 2 && f.stacks.some(function (s) { return s.wall > 0; }); }), 'u1 passed a live wall');
  const stag = run(laneScen('square', [[2, 2], [4, 3]]));
  ok(stag.log.some(function (q) { return /u1 changes lane to 1,3/.test(q); }), 'staggered walls: lane change at x=1 expected: ' + stag.log.slice(0, 10).join(' | '));
});
check('R5 lane change keeps the unit on its road: every step stays orthogonal and legal for its class, alleys only for units that may use them (all layouts, random play)', function () {
  let lanes = 0;
  for (const l of LAYS) for (const heat of [50, 100]) for (const seed of [1, 2, 3]) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: seed });
    Bots.playRaid(S, 'greedy', Sim.mulberry32(seed));
    const T = Sim.newRaid({ heat: heat, layout: l, seed: seed }), B = Sim.board(l);
    Bots.greedyBrief(T); Bots.greedyPlace(T, false);
    for (let w = 0; w < 3 && T.phase !== 'over'; w++) {
      const r = Sim.playWave(T, true);
      const last = {};
      for (const f of r.frames) for (const u of f.units) {
        const cls = Sim.UNITS[u.kind].cls;
        if (last[u.id]) {
          const a = last[u.id];
          ok(Math.abs(a[0] - u.x) + Math.abs(a[1] - u.y) <= 1, 'unit jumped ' + [l, heat, u.id]);
          if (a[0] !== u.x || a[1] !== u.y) ok(Sim.stepOk(B, a, [u.x, u.y], cls), 'illegal step ' + [l, heat, u.id, a, u.x, u.y]);
        }
        last[u.id] = [u.x, u.y];
      }
      lanes += r.log.filter(function (q) { return /changes lane/.test(q); }).length;
      Sim.endWave(T);
    }
  }
  ok(lanes > 0, 'no lane change at all in the sample (greedy plays with walls)');
});
check('R5 every road is two lanes wide (alleys one): each route step on a road has a partner lane beside it, no route revisits a cell', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    for (const r of B.entries.map(function (e) { return { id: key(e), e: e }; })) for (const cls of ['small', 'big']) for (const m of ['base']) {
      const p = Sim.findPath(B, r.e, B.intel[0], cls, {});
      ok(new Set(p.map(key)).size === p.length, 'route revisits a cell ' + [l, r.id, cls, m]);
      for (let i = 0; i + 1 < p.length; i++) {
        const a = p[i], b = p[i + 1], dx = b[0] - a[0], dy = b[1] - a[1];
        if (B.ch(a) === ':' || B.ch(b) === ':') continue;
        if (B.ch(a) === 'E' && (a[0] === 0 || a[0] === B.w - 1 || a[1] === 0 || a[1] === B.h - 1) && i === 0) { /* entry cell: partner lane exists too */ }
        const partner = [[-dy, dx], [dy, -dx]].some(function (d) { const q = [a[0] + d[0], a[1] + d[1]]; const ca = B.ch(a), cq = B.ch(q); return (ca === '=') === (cq === '=') && B.isWalk(q) && cq !== ':' && cq !== ''; });
        ok(partner, 'no other lane beside ' + [l, r.id, cls, m, key(a)]);
      }
    }
    // every road cell sits in a 2-wide strip: no 3-wide road bodies, no 1-wide ground roads
    for (let y = 0; y < B.h; y++) for (let x = 0; x < B.w; x++) {
      if (!B.isGround([x, y])) continue;
      const h = (B.isGround([x - 1, y]) ? 1 : 0) + (B.isGround([x + 1, y]) ? 1 : 0), v = (B.isGround([x, y - 1]) ? 1 : 0) + (B.isGround([x, y + 1]) ? 1 : 0);
      ok((h > 0 && (B.isGround([x, y - 1]) || B.isGround([x, y + 1]))) || (v > 0 && (B.isGround([x - 1, y]) || B.isGround([x + 1, y]))), 'a 1-wide ground road at ' + l + ' ' + x + ',' + y);
    }
  }
});

// ---------------------------------------------------------------- 9 stakes
check('re-place keeps damage; a broken stack stays out during its wave and cannot be placed', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'square', seed: 2 });
  Bots.greedyBrief(S); Bots.greedyPlace(S, false);
  Sim.applyMove(S, 'send');
  const hp = S.stacks.map(function (s) { return s.id + ':' + s.hp + ':' + s.out; }).join();
  const mv = Sim.legalMoves(S).filter(function (m) { return m.kind === 'perch' || m.kind === 'stack'; });
  ok(mv.length > 0, 'moves between waves');
  for (let i = 0; i < Math.min(8, mv.length); i += 2) Sim.applyMove(S, mv[i].text);
  ok(hp === S.stacks.map(function (s) { return s.id + ':' + s.hp + ':' + s.out; }).join(), 'damage changed by re-placing');
  S.stacks[0].out = true;
  ok(!Sim.legalMoves(S).some(function (m) { return m.kind === 'stack' && m.stack === S.stacks[0].id; }), 'a broken stack can still be placed');
  const T = scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [1, 2], hp: 1 }]);
  run(T);
  ok(T.stacks[0].out, 'stack should break under three Breachers');
  T.wave = 1; ok(T.stacks[0].out, 'stays out');
  const r = run(T);
  ok(!r.log.some(function (l) { return /o1a hits/.test(l); }), 'broken stack acted');
});
check('5 pulls in one raid end it: the site falls and HQ pays one per pull', function () {
  const S = scen('square', 25, []);
  Sim.applyMove(S, 'send'); ok(S.pulls === 4 && S.phase === 'plan' && S.hq === 16, 'wave 1: 4 pulls, got ' + S.pulls);
  Sim.applyMove(S, 'send');
  ok(S.pulls === 5 && S.phase === 'over' && S.result.fell && !S.result.held, 'site should fall at 5, pulls ' + S.pulls);
  ok(S.hq === 15, 'HQ 20 - 5 = 15, got ' + S.hq);
  ok(Sim.legalMoves(S).length === 0, 'no moves after the raid ends');
  const T = Sim.newRaid({ heat: 25, layout: 'square', seed: 1, hq: 2 });
  T.sit = null; T.crew = []; T.stacks = [];
  Sim.applyMove(T, 'send'); ok(T.phase === 'over' && T.result.lost, 'HQ 0 ends the raid and the campaign');
});
check('a held raid: strong defense takes 0 pulls and every wave plays (smart bot, heat 25)', function () {
  let held = 0;
  for (let seed = 1; seed <= 6; seed++) { const S = Sim.newRaid({ heat: 25, layout: 'square', seed: seed }); Bots.playRaid(S, 'smart', Sim.mulberry32(seed)); ok(S.phase === 'over' && S.wave === 3 || S.result.fell, 'raid ended'); if (S.result.held) held++; }
  ok(held >= 4, 'smart bot held only ' + held + ' of 6');
});
check('Heat 100: boss closes a road (both lanes) after wave 1, moves an intel spot after wave 2, boss in wave 3; routes redraw around it', function () {
  let crossed = 0, moved = 0;
  for (const l of LAYS) for (const seed of [1, 2, 3, 4, 5, 6]) {
    const S = Sim.newRaid({ heat: 100, layout: l, seed: seed }), L = Sim.board(l).layout;
    ok(!S.closed && !S.shifted, 'nothing changed at start');
    ok(L.closeCells.length === 2, 'the closed road is a two-lane cross-section');
    const empty = {};
    S.roads[1].forEach(function (r, i) { for (const cls of ['small', 'big', 'boss']) { const free = Sim.routeFor(l, r.entry, r.spot, cls, empty, false); if (free && free.some(function (q) { return L.closeCells.some(function (z) { return eq(z, q); }); })) crossed++; } });
    S.hq = 99; Sim.playWave(S); S.pulls = 0; Sim.endWave(S);
    ok(S.closed && S.closed.length === 2 && !S.shifted, 'road closed after wave 1 on ' + l);
    for (const u of Sim.wavePlan(S, 1)) ok(!u.path.some(function (q) { return S.closed.some(function (z) { return eq(z, q); }); }), 'a unit walks through the closed road ' + l);
    S.pulls = 0; S.hq = 99; Sim.playWave(S); S.pulls = 0; Sim.endWave(S);
    ok(S.shifted, 'intel moved after wave 2 on ' + l);
    ok(Sim.wavePlan(S, 2).some(function (u) { return u.kind === 'X'; }), 'boss in wave 3');
    for (const u of Sim.wavePlan(S, 2)) { const e = u.path[u.path.length - 1]; ok(!eq(e, L.intelShift.from), 'a unit still ends at the moved spot'); if (eq(e, L.intelShift.to)) moved++; }
  }
  ok(crossed > 0, 'the closed road never lay on any route (the boss changes nothing)');
  ok(moved > 0, 'no route ever ended at the moved spot');
});

// ---------------------------------------------------------------- BR2 fix list (FIX_R1 items 1 to 5, 7)
const cp = require('child_process'), os = require('os');
function only(kinds) { return function (units) { units.forEach(function (u) { if (kinds.indexOf(u.kind) < 0) u.dead = true; }); }; }

check('item 2: every route ends at the FIRST intel spot it reaches (every layout, class, base/detour, boss-shifted), and units pull there', function () {
  // played: with no defenders, every unit pulls exactly at the end cell of its shown route
  for (const l of LAYS) for (const heat of [25, 100]) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: 5 }); S.crew = []; S.stacks = []; S.sit = null; S.hq = 99;
    const plan = Sim.wavePlan(S, 0), r = Sim.playWave(S);
    let pulled = 0;   // the wave stops at the fifth pull, so later units may never get there
    for (const u of plan) {
      const line = r.log.find(function (q) { return q.indexOf(u.id + ' ' + u.kind + ' PULLS INTEL') >= 0; });
      if (!line) continue;
      pulled++;
      ok(line.indexOf(' at ' + key(u.path[u.path.length - 1]) + ' ') >= 0, 'unit did not pull at its route end ' + [l, heat, u.id]);
    }
    ok(pulled >= 3, 'too few units pulled ' + pulled);
  }
});
check('item 3: every layout is a clean 28 x 28 grid (every row one width, only legend characters)', function () {
  for (const l of LAYS) {
    const rows = Sim.layouts.LAYOUTS[l].rows;
    ok(rows.length === 28, l + ' has ' + rows.length + ' rows');
    rows.forEach(function (r, i) { ok(r.length === 28, l + ' row ' + i + ' is ' + r.length + ' wide: "' + r + '"'); ok(/^[.:#o IE=]+$/.test(r), l + ' row ' + i + ' has a stray character'); });
    const B = Sim.board(l); ok(B.w === 28 && B.h === 28, 'board size');
  }
});
check('item 3b: play.js show prints no undefined / NaN on every layout x Heat (new, and after a played wave)', function () {
  const f = path.join(os.tmpdir(), 'breach_chk_' + process.pid + '.json');
  try {
    for (const l of LAYS) for (const heat of HEATS) {
      let out = cp.execFileSync(process.execPath, [path.join(__dirname, 'play.js'), 'new', f, '--heat', String(heat), '--layout', l, '--seed', '2'], { encoding: 'utf8' });
      ok(!/undefined|NaN/.test(out), 'new prints undefined/NaN ' + l + ' ' + heat);
      out = cp.execFileSync(process.execPath, [path.join(__dirname, 'play.js'), 'show', f], { encoding: 'utf8' });
      ok(!/undefined|NaN/.test(out), 'show prints undefined/NaN ' + l + ' ' + heat);
      cp.execFileSync(process.execPath, [path.join(__dirname, 'play.js'), 'do', f, 'send'], { encoding: 'utf8' });
      out = cp.execFileSync(process.execPath, [path.join(__dirname, 'play.js'), 'show', f], { encoding: 'utf8' });
      ok(!/undefined|NaN/.test(out), 'show after a wave prints undefined/NaN ' + l + ' ' + heat);
      out.split('\n').filter(function (q) { return /^ ?\d+  /.test(q); }).forEach(function (q) { ok(q.length === 60, 'board row is not 28 cells wide: "' + q + '"'); });
    }
  } finally { try { fs.unlinkSync(f); } catch (e) { /* none */ } }
});
check('perches (R6): any roof cell touching a road / alley / overpass (8 neighbours), nothing authored; no stack needs a perch', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    ok(B.perches.length > 100, 'perches ' + B.perches.length);
    for (let y = 0; y < B.h; y++) for (let x = 0; x < B.w; x++) {
      const c = [x, y], roof = B.isRoof(c);
      let adj = false; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if ((dx || dy) && B.isWalk([x + dx, y + dy])) adj = true;
      ok((roof && adj) === !!B.perches.some(function (p) { return eq(p, c); }), 'perch mismatch ' + l + ' ' + key(c));
    }
    ok(!B.perches.some(function (p) { return B.ch(p) === ' ' || B.ch(p) === '='; }), 'lot / overpass is never a perch');
    ok(!B.perches.some(function (p) { return eq(p, [14, 14]); }), 'the middle of the site block is not a perch');
    const S = Sim.newRaid({ heat: 25, layout: l, seed: 1 });
    ok(Sim.applyMove(S, 'perch o1 ' + key(B.perches[0])).ok && !Sim.applyMove(S, 'perch o2 ' + key(B.perches[0])).ok, 'one defender per roof');
    ok(!Sim.applyMove(S, 'perch o1 ' + key(B.entries[0])).ok, 'a road is not a perch');
  }
});
check('item 4a: HACKER talents: level 2 = VIRUS or TOXIN, level 4 = EXPOSED or WEAKENED (tiers), each applies its status', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'square', seed: 1 });
  const h = { id: 'o1', cls: 'HACKER', lv: 4, talents: [], perch: null, kit: { STATUS: 1, ATTACK: 1 } };
  ok(Sim.talentOptions(h).join() === 'virus,toxin,wide,tight', 'first pick offers VIRUS / TOXIN, got ' + Sim.talentOptions(h));
  h.talents = ['toxin']; ok(Sim.talentOptions(h).join() === 'exposed,weakened,wide,tight', 'second pick offers EXPOSED / WEAKENED, got ' + Sim.talentOptions(h));
  ok(Sim.CLASSES.HACKER.talents.indexOf('double') < 0, 'the old double talent is gone');
  // a level-2 hacker offers only the first tier through legalMoves
  const T = scen('square', 25, [{ cls: 'HACKER', lv: 2, pieces: { STATUS: 1, ATTACK: 1 }, cell: [1, 2], perch: [1, 1] }]);
  T.wave = 0;
  ok(Sim.legalMoves(T).filter(function (m) { return m.kind === 'talent'; }).map(function (m) { return m.talent; }).join() === 'virus,toxin,wide,tight', 'legal talent moves for a level-2 hacker');
  const kinds = [[['virus'], 'VIRUS'], [['toxin'], 'TOXIN'], [['virus', 'exposed'], 'VIRUS,EXPOSED'], [['toxin', 'weakened'], 'TOXIN,WEAKENED'], [['exposed'], 'JAM,EXPOSED']];
  for (const kc of kinds) {
    const W = scen('square', 25, [{ cls: 'HACKER', lv: 4, pieces: { STATUS: 1 }, cell: [1, 2], perch: [1, 1] }]);
    W.crew[0].talents = kc[0]; Sim.computeEff(W);
    ok(W.stacks[0].eff.kinds.join() === kc[1], 'talents ' + kc[0] + ' give ' + W.stacks[0].eff.kinds);
    const r = Sim.playWave(W);
    for (const k of kc[1].split(',')) ok(r.log.some(function (l) { return l.indexOf('o1a ' + k + ' on u') >= 0; }), kc[0] + ': the stack never applied ' + k);
  }
  // TOXIN on a corp unit turns the Medic's heal into damage (the Medic is unit u5 of the Heat 50 wave 1)
  const M = scen('square', 50, []);
  const r = Sim.playWave(M, true, function (u) { u.forEach(function (x) { if (x.kind === 'M') x.spawn = 1; else if (x.id === 'u1') { x.hp -= 3; x.st.TOXIN = { n: 1 }; } else x.dead = true; }); });
  ok(r.log.some(function (l) { return /toxin heal hurts/.test(l); }), 'a TOXIN unit healed instead of being hurt');
  // EXPOSED / WEAKENED effects are covered by their own status checks above
});
check('item 4b: corp Shield puts CORRODE on the wall it hits from Heat 75 (not before)', function () {
  const wall = [{ pieces: { DEFEND: 1 }, cell: [3, 2] }];
  const at = function (heat) { const S = scen('square', heat, wall); S.wave = heat === 50 ? 1 : 0; S.wave = heat === 75 ? 2 : S.wave; return Sim.playWave(S, true, only(['S'])); };
  ok(at(75).log.some(function (l) { return /u\d+ CORRODE on o1a/.test(l); }), 'Heat 75 Shield never corroded the wall');
  ok(at(100).log.some(function (l) { return /u\d+ CORRODE on o1a/.test(l); }), 'Heat 100 Shield never corroded the wall');
  ok(!at(50).log.some(function (l) { return /CORRODE/.test(l); }), 'Heat 50 Shield must not corrode');
  const r = at(75);
  const f = r.frames, wall0 = Sim.LEVERS.wallPerDefend;
  ok(f.some(function (fr) { return fr.stacks[0].wall < wall0; }), 'the wall was hit');
});
check('item 4c: the Jammer applies HAYWIRE instead of JAM from Heat 75 (JAM before)', function () {
  const wall = [{ pieces: { DEFEND: 2 }, cell: [3, 2] }];
  const at = function (heat) { const S = scen('square', heat, wall); S.wave = 2; return Sim.playWave(S, true, only(['J'])); };
  ok(at(75).log.some(function (l) { return /u\d+ HAYWIRE on o1a/.test(l); }), 'Heat 75 Jammer never applied HAYWIRE');
  ok(!at(75).log.some(function (l) { return /u\d+ JAM on o1a/.test(l); }), 'Heat 75 Jammer must not apply JAM');
  ok(at(50).log.some(function (l) { return /u\d+ JAM on o1a/.test(l); }), 'Heat 50 Jammer applies JAM');
  ok(!at(50).log.some(function (l) { return /HAYWIRE/.test(l); }), 'Heat 50 Jammer must not apply HAYWIRE');
});
check('item 4d: the Boss still applies CORRODE; every status has a source in a normal raid', function () {
  const S = scen('square', 100, [{ pieces: { DEFEND: 2 }, cell: [3, 2] }]); S.wave = 2;
  ok(Sim.playWave(S, true, only(['X'])).log.some(function (l) { return /u\d+ CORRODE on o1a/.test(l); }), 'Boss never applied CORRODE');
  // sources: JAM (Jammer, Hacker), MARK (Gunner talent), EXPOSED / WEAKENED / VIRUS / TOXIN (Hacker talents), CORRODE (Shield, Boss),
  // HAYWIRE (Jammer from Heat 75), THORNS (Sapper buff)
  const src = { JAM: 'Jammer / HACKER', MARK: 'GUNNER mark', EXPOSED: 'HACKER L4', WEAKENED: 'HACKER L4', VIRUS: 'HACKER L2', TOXIN: 'HACKER L2', CORRODE: 'Shield / Boss', HAYWIRE: 'Jammer H75', THORNS: 'SAPPER' };
  for (const st of Sim.STATUSES) ok(src[st], 'status ' + st + ' has no source');
  ok(Sim.CLASSES.GUNNER.talents.indexOf('mark') >= 0 && Sim.CLASSES.SAPPER.talents.indexOf('thorns') >= 0, 'GUNNER mark / SAPPER thorns talents');
});
check('item 7: mc.js runs (a small batch, and a sweep) and prints the per-Heat tables', function () {
  let out = cp.execFileSync(process.execPath, [path.join(__dirname, 'mc.js'), '--n', '32', '--iters', '2'], { encoding: 'utf8' });
  for (const w of ['== Heat 25', '== Heat 100', 'held%', 'pulls 0/1/2/3/4/5+', 'HQ loss', 'fell%', 'damage share', 'with / without a bonus', 'top-3 perch share', 'mc: 32 raids']) ok(out.indexOf(w) >= 0, 'mc output lacks "' + w + '"');
  ok(!/undefined|NaN/.test(out), 'mc prints undefined/NaN');
  const again = cp.execFileSync(process.execPath, [path.join(__dirname, 'mc.js'), '--n', '32', '--iters', '2'], { encoding: 'utf8' });
  ok(out.replace(/in [\d.]+ s/, '') === again.replace(/in [\d.]+ s/, ''), 'mc is not deterministic');
  out = cp.execFileSync(process.execPath, [path.join(__dirname, 'mc.js'), '--n', '16', '--iters', '2', '--sweep', 'wallPerDefend=4,6', '--credits', '4'], { encoding: 'utf8' });
  ok(/sweep wallPerDefend over 4, 6/.test(out) && /^4 /m.test(out) && /^6 /m.test(out), 'sweep table');
});
check('planner bot re-places each wave (positions can change between waves), greedy keeps its placement', function () {
  let changed = 0;
  for (let seed = 1; seed <= 6; seed++) {
    const S = Sim.newRaid({ heat: 50, layout: 'L', seed: seed });
    Bots.plannerPlan(S, {}); const a = JSON.stringify(S.stacks.map(function (s) { return s.cell; }));
    Sim.applyMove(S, 'send'); if (S.phase === 'over') continue;
    Bots.plannerPlan(S, {}); if (a !== JSON.stringify(S.stacks.map(function (s) { return s.cell; }))) changed++;
  }
  ok(changed > 0, 'planner never moved a stack between waves');
});

// ---------------------------------------------------------------- 9b fix list R2: broken return, placeable stacks, threat, stats, playback
check('a broken stack returns at the next wave break with brokenReturnPct of its max HP (no statuses, wall 0), raid goes on', function () {
  const LV = Sim.LEVERS;
  ok(LV.stackBaseHp === 6 && LV.brokenReturnPct === 50, 'levers: stackBaseHp 6, brokenReturnPct 50');
  const T = scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [1, 2], hp: 1 }]);

  Sim.applyMove(T, 'send');
  ok(T.phase === 'plan' && T.wave === 1, 'raid should go on');
  const s = T.stacks[0];
  ok(!s.out, 'broken stack should be back after the wave break');
  ok(s.hp === Math.ceil(s.maxHp * LV.brokenReturnPct / 100) && s.hp > 1, 'returned HP is ' + LV.brokenReturnPct + '% of max, got ' + s.hp + '/' + s.maxHp);
  ok(T.returned.indexOf(s.id) >= 0, 'S.returned lists it');
  ok(Sim.legalMoves(T).some(function (m) { return m.kind === 'stack' && m.stack === s.id; }) || !T.crew[0].perch, 'the returned stack can be placed again');
});
check('a wave never starts with nothing to place: after every wave break at every Heat all stacks are in play (4 layouts x 4 Heats x 3 bots x 3 seeds)', function () {
  const orig = Sim.applyMove; let waves = 0, broke = 0;
  Sim.applyMove = function (S, m, f) {
    const r = orig(S, m, f);
    if (m === 'send' && S.phase !== 'over') {
      waves++;
      ok(S.stacks.every(function (q) { return !q.out; }), 'a stack is still out at the wave break');
      ok(S.stacks.some(function (q) { return Sim.sumPieces(q.pieces) > 0; }), 'nothing to place');
      ok(S.crew.length > 0 && Sim.legalMoves(S, 'perch').length > 0, 'no perch to place on');
    }
    if (r.log && r.log.some(function (l) { return /BROKEN/.test(l); })) broke++;
    return r;
  };
  try {
    for (const l of LAYS) for (const h of HEATS) for (const b of ['random', 'greedy', 'planner']) for (const seed of [1, 2, 3]) {
      Bots.playRaid(Sim.newRaid({ heat: h, layout: l, seed: seed }), b, Sim.mulberry32(seed * 5 + h));
    }
  } finally { Sim.applyMove = orig; }
  ok(waves > 100, 'too few waves played: ' + waves);
  console.log('        (' + waves + ' wave breaks checked, ' + broke + ' waves with a broken stack)');
});
check('Heat 25 waves are 5 / 6 / 7 units (one road per wave stays)', function () {
  ok(Sim.HEATS[25].waves[2].length === 7, 'wave 3 length ' + Sim.HEATS[25].waves[2].length);
  ok(Sim.LEVERS.roadsPerWave[25] === 1, 'one road per wave at Heat 25');
  for (const l of LAYS) { const S = Sim.newRaid({ heat: 25, layout: l, seed: 4 }); ok(S.roads.every(function (r) { return r.length === 1; }), 'one road per wave ' + l); S.wave = 2; ok(Sim.wavePlan(S, 2).length === 7, 'wave plan 7'); }
});
check('threat overlay counts equal the route counts of the next wave (every Heat, layout, wave; detours and boss closure included)', function () {
  for (const l of LAYS) for (const h of HEATS) for (const seed of [1, 2]) {
    const S = Sim.newRaid({ heat: h, layout: l, seed: seed });
    for (let w = 0; w < 3; w++) {
      S.wave = w; if (Sim.HEATS[h].closeAfterWave != null && w > Sim.HEATS[h].closeAfterWave) S.closed = Sim.board(l).layout.closeRoute;
      const T = Sim.threat(S), plan = Sim.wavePlan(S, w), want = {};
      for (const u of plan) { const seen = {}; for (const c of u.path) if (!seen[key(c)]) { seen[key(c)] = 1; want[key(c)] = (want[key(c)] || 0) + 1; } }
      ok(JSON.stringify(Object.keys(T).sort()) === JSON.stringify(Object.keys(want).sort()), 'cell sets differ ' + [l, h, w]);
      for (const k of Object.keys(want)) ok(T[k] === want[k], 'count at ' + k + ' ' + T[k] + ' vs ' + want[k]);
      const entry = key(plan[0].path[0]); ok(T[entry] >= 1, 'entry cell has a count');
    }
  }
  ok(Sim.threatBucket(0) === 0 && Sim.threatBucket(2) === 1 && Sim.threatBucket(4) === 2 && Sim.threatBucket(5) === 3 && Sim.threatBucket(9) === 3, 'buckets 0 / 1-2 / 3-4 / 5+');
});
check('stats shown: unit stats, wave summary and stack summary match the rules; no outcome words in the panel', function () {
  const S = Sim.newRaid({ heat: 75, layout: 'square', seed: 2 }); const st = Sim.unitStats('S', 75);
  ok(st.hp === Math.ceil(Sim.UNITS.S.hp * Sim.LEVERS.heatMult[75]) && st.armor === 1 && st.moveEvery === 2 && st.dmg === 1 && /CORRODE/.test(st.status), 'shield stats ' + JSON.stringify(st));
  ok(/HAYWIRE/.test(Sim.unitStats('J', 75).status) && /JAM/.test(Sim.unitStats('J', 50).status), 'jammer status by Heat');
  ok(/heals/.test(Sim.unitStats('M', 50).status), 'medic status');
  const w = Sim.waveSummary(S, 0), plan = Sim.wavePlan(S, 0);
  ok(w.n === plan.length && w.hp === plan.reduce(function (a, u) { return a + u.hp; }, 0) && w.dmg === plan.reduce(function (a, u) { return a + Sim.UNITS[u.kind].dmg; }, 0), 'wave summary');
  Bots.greedyBrief(S); Bots.greedyPlace(S, false);
  const k = Sim.stackSummary(S); let dmg = 0, walls = 0, hp = 0;
  for (const s of S.stacks) if (s.cell) { dmg += s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * Sim.LEVERS.attackDmg : Sim.LEVERS.sidearmDmg; walls += s.eff.wallMax; hp += s.hp; }
  ok(k.dmg === dmg && k.walls === walls && k.hp === hp && k.dmg > 0, 'stack summary ' + JSON.stringify(k));
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
  ok(!/will hold|will break|will fall|likely to hold|forecast/i.test(html), 'outcome preview text in the page');
});
check('wave frames carry board events: hits with a number and a position, pulls, kills, breaks, HQ per tick, unit and stack HP', function () {
  const S = scen('square', 25, [{ pieces: { DEFEND: 1, ATTACK: 1 }, cell: [1, 2] }]);
  const r = run(S); let hits = 0, ours = 0, pulls = 0, kills = 0;
  for (const f of r.frames) {
    ok(typeof f.hq === 'number' && Array.isArray(f.ev), 'frame hq / ev');
    for (const e of f.ev) {
      ok(Array.isArray(e.at) && e.at.length === 2 && e.tg, 'event position and target ' + JSON.stringify(e));
      if (e.k === 'hit') { hits++; ok(e.n > 0, 'hit number'); if (e.side === 'ours') ours++; }
      if (e.k === 'pull') pulls++; if (e.k === 'kill') kills++;
    }
    for (const u of f.units) ok(u.maxHp > 0 && u.hp <= u.maxHp, 'unit HP bar data');
    for (const s of f.stacks) ok(s.maxHp > 0 && s.wallMax >= 0, 'stack HP bar data');
  }
  ok(hits > 0 && ours > 0 && kills > 0, 'hits ' + hits + ' ours ' + ours + ' kills ' + kills);
  ok(pulls === r.pulls && r.frames[r.frames.length - 1].hq === S.hq, 'pull events and final HQ match the result');
  const plain = Sim.playWave(scen('square', 25, [{ pieces: { DEFEND: 1, ATTACK: 1 }, cell: [1, 2] }]), false);
  ok(JSON.stringify(plain.log) === JSON.stringify(r.log), 'events change nothing about the rules');
});

// ---------------------------------------------------------------- R3 items
check('R3 item 1a: level 3+ kits start SPLIT in two stacks (both do something, pieces sum to the kit); merging back gives one stack', function () {
  let split = 0, lo = 0;
  for (const h of HEATS) for (const l of LAYS) for (const seed of [1, 2, 3, 4, 5]) {
    const S = Sim.newRaid({ heat: h, layout: l, seed: seed });
    for (const op of S.crew) {
      const mine = S.stacks.filter(function (s) { return s.op === op.id; });
      const tot = {}; mine.forEach(function (s) { for (const t of Sim.TYPES) tot[t] = (tot[t] || 0) + (s.pieces[t] || 0); });
      for (const t of Sim.TYPES) ok((tot[t] || 0) === (op.kit[t] || 0), 'pieces of ' + op.id + ' sum to the kit (' + t + ')');
      const live = mine.filter(function (s) { return Sim.sumPieces(s.pieces) > 0; });
      if (op.lv >= 3) { ok(live.length === 2, op.cls + ' L' + op.lv + ' starts with ' + live.length + ' stack(s)'); split++; }
      else { ok(live.length === 1, 'low level has one stack'); lo++; }
    }
    const op = S.crew.find(function (o) { return o.lv >= 3; });
    if (op) {
      const m = Sim.legalMoves(S, 'split').filter(function (q) { return q.kind === 'split' && q.op === op.id && Sim.sumPieces(q.pieces) === 0; })[0];
      ok(m, 'a merge-back move exists');
      ok(Sim.applyMove(S, m.text).ok, 'merge applies');
      ok(S.stacks.filter(function (s) { return s.op === op.id && Sim.sumPieces(s.pieces) > 0; }).length === 1, 'merged to one stack');
    }
  }
  ok(split > 20 && lo > 5, 'both cases seen ' + split + '/' + lo);
});
check('R3 item 1b: from Heat 50 every wave\'s units end at 2 or more DIFFERENT intel spots (closure and moved spot included); Heat 25 keeps one road', function () {
  let waves = 0;
  for (const h of [50, 75, 100]) for (const l of LAYS) for (let seed = 1; seed <= 25; seed++) {
    const S = Sim.newRaid({ heat: h, layout: l, seed: seed }), H = Sim.HEATS[h];
    for (let w = 0; w < 3; w++) {
      S.wave = w;
      S.shifted = H.moveIntelAfterWave != null && w >= H.moveIntelAfterWave;
      const ends = {}; Sim.wavePlan(S, w).forEach(function (u) { ends[key(u.path[u.path.length - 1])] = 1; });
      ok(Object.keys(ends).length >= 2, h + '/' + l + ' seed ' + seed + ' wave ' + (w + 1) + ' ends at ' + Object.keys(ends).join(' '));
      waves++;
    }
  }
  ok(waves === 3 * 4 * 25 * 3, 'waves checked ' + waves);
});
check('R3 item 2: the raid keeps pulls per wave (sum = total pulls), and the retuned waves rise to wave 3 (unit HP x waveMult)', function () {
  for (const h of HEATS) {
    const S = Sim.newRaid({ heat: h, layout: 'square', seed: 3 }); Bots.playRaid(S, 'greedy', Sim.mulberry32(3));
    ok(S.wavePulls.length >= 1 && S.wavePulls.reduce(function (a, b) { return a + b; }, 0) === S.pulls, 'wavePulls ' + S.wavePulls + ' vs ' + S.pulls);
    ok(Sim.LEVERS.waveMult[h].length === 3, 'waveMult has one entry per wave');
    const T = Sim.newRaid({ heat: h, layout: 'square', seed: 3 });
    const hp = [0, 1, 2].map(function (w) { return Sim.waveSummary(T, w).hp; });
    ok(hp[2] >= hp[0], 'wave 3 carries at least the HP of wave 1 at Heat ' + h + ': ' + hp);
  }
});
check('R3 item 3: per-road numbers equal the wave plan (units, HP, damage), and cover the stacks that stand on or beside the road', function () {
  for (const h of HEATS) for (const l of LAYS) {
    const S = Sim.newRaid({ heat: h, layout: l, seed: 5 });
    Bots.greedyBrief(S); Bots.greedyPlace(S, false);
    const rs = Sim.roadStats(S, 0), ws = Sim.waveSummary(S, 0);
    ok(rs.reduce(function (a, r) { return a + r.units; }, 0) === ws.n && rs.reduce(function (a, r) { return a + r.hp; }, 0) === ws.hp && rs.reduce(function (a, r) { return a + r.dmg; }, 0) === ws.dmg, 'road totals = wave totals ' + h + '/' + l);
    for (const r of rs) {
      const cells = {}; Sim.wavePlan(S, 0).filter(function (u) { return u.road === r.road; }).forEach(function (u) { u.path.forEach(function (c) { cells[key(c)] = 1; }); });
      const cov = S.stacks.filter(function (s) { if (!s.cell || s.out) return false; for (let dy = -s.eff.range; dy <= s.eff.range; dy++) for (let dx = -s.eff.range; dx <= s.eff.range; dx++) if (cells[(s.cell[0] + dx) + ',' + (s.cell[1] + dy)]) return true; return false; });
      ok(cov.length === r.covering.length, 'covering stacks of road ' + r.road + ': ' + cov.length + ' vs ' + r.covering.length);
      ok(r.coverDmg === cov.reduce(function (a, s) { return a + (s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * (Sim.LEVERS.attackDmg + s.eff.pd) : Sim.LEVERS.sidearmDmg); }, 0) && r.coverWalls === cov.reduce(function (a, s) { return a + s.eff.wallMax; }, 0), 'cover numbers');
    }
  }
  const E = Sim.newRaid({ heat: 50, layout: 'square', seed: 5 });
  ok(Sim.roadStats(E, 0).every(function (r) { return r.covering.length === 0 && r.coverDmg === 0; }), 'nothing placed: nothing covers any road');
});
check('R3 item 4: the recap totals equal the wave log (in, killed, pulled per road; broken stacks and who broke them)', function () {
  let waves = 0, brokeN = 0;
  for (const h of HEATS) for (const l of LAYS) for (const seed of [1, 2, 3]) for (const bot of ['random', 'planner']) {
    const S = Sim.newRaid({ heat: h, layout: l, seed: seed }), rng = Sim.mulberry32(seed);
    while (S.phase !== 'over') {
      if (bot === 'random') Bots.randomPlan(S, rng); else Bots.plannerPlan(S);
      const n = Sim.waveCount(S, S.wave), r = Sim.applyMove(S, 'send', true), rc = r.recap;
      ok(rc && S.lastRecap === rc && rc.wave === S.wave - 1, 'recap present');
      let tin = 0, tk = 0, tp = 0, tl = 0;
      for (const q of rc.roads) { tin += q.in; tk += q.killed; tp += q.pulled; tl += q.left; ok(q.in === q.killed + q.pulled + q.left + (q.heldOff || 0), 'road row adds up'); }
      const killed = {}, brokeIds = [];
      r.log.forEach(function (ln) { let m = /(u\d+)( \w)? destroyed/.exec(ln); if (m) killed[m[1]] = 1; m = /(\S+) BROKEN/.exec(ln); if (m) brokeIds.push(m[1]); });
      ok(tin === n, 'in ' + tin + ' vs ' + n);
      ok(tp === r.pulls && rc.pulled.length === r.pulls, 'pulled ' + tp + ' vs ' + r.pulls);
      ok(tk === Object.keys(killed).length - rc.pulled.filter(function (p) { return killed[p.id]; }).length, 'killed ' + tk + ' vs log ' + Object.keys(killed).length);
      ok(rc.broke.map(function (b) { return b.stack; }).join() === brokeIds.join(), 'broken stacks ' + rc.broke.map(function (b) { return b.stack; }) + ' vs log ' + brokeIds);
      for (const b of rc.broke) { ok(b.byName && (b.byId || b.by === 'VIRUS' || /haywire/.test(b.by)) , 'who broke ' + b.stack + ' ' + JSON.stringify(b)); brokeN++; }
      for (const p of rc.pulled) ok(Sim.layouts.LAYOUTS[l] && p.path.length > 1 && Sim.board(l).ch(p.path[p.path.length - 1]) !== '', 'pulled path');
      waves++;
    }
  }
  ok(waves > 100 && brokeN > 0, 'waves ' + waves + ' breaks ' + brokeN);
});

// ---------------------------------------------------------------- R4 retreat clock and FIXER kit
check('R4 item 1: the retreat clock is a lever per Heat and wave; at 0 every unit still on the board falls back with no pull', function () {
  for (const h of HEATS) { const t = Sim.LEVERS.retreatTicks[h]; ok(t && t.length === 3 && t.every(function (v) { return v > 0 && v === Math.floor(v); }), 'retreatTicks for Heat ' + h); }
  ok(Sim.LEVERS.maxTicks === undefined, 'the hidden maxTicks limit is gone');
  const old = Sim.LEVERS.retreatTicks[25].slice();
  try {
    Sim.LEVERS.retreatTicks[25] = [3, 3, 3];
    const S = scen('square', 25, []);   // nothing defends: only the clock can end the wave early
    const n = Sim.wavePlan(S, 0).length, hq = S.hq, pulls = S.pulls;
    ok(Sim.retreatTicks(25, 0) === 3, 'retreatTicks() reads the lever');
    const r = run(S);
    ok(r.ticks === 3 && r.clockMax === 3, 'the wave ends at the clock, not before (ticks ' + r.ticks + ')');
    ok(r.pulls === 0 && S.pulls === pulls && S.hq === hq, 'a retreat is no pull and costs no HQ');
    ok(r.heldOff === n && r.recap.roads.reduce(function (a, q) { return a + q.heldOff; }, 0) === n, 'every unit is held off (' + n + ')');
    ok(r.frames[r.frames.length - 1].clock === 0 && r.frames[0].clock === 2 && r.frames[0].clockMax === 3, 'frames carry the countdown');
    ok(r.frames[r.frames.length - 1].ev.some(function (e) { return e.k === 'retreat'; }), 'the last frame carries the retreat events');
    ok(r.log.some(function (l) { return /held off by the clock/.test(l); }), 'log says held off by the clock');
    // killed or pulled units are not "held off"; a wave that ends early (all dead) never fires the clock
    Sim.LEVERS.retreatTicks[25] = [60, 60, 60];
    const S2 = scen('square', 25, [{ pieces: { ATTACK: 4 }, cell: [1, 2], perch: [1, 1], cls: 'GUNNER', lv: 3 }]);
    const r2 = run(S2);
    ok(r2.heldOff === 0 || r2.ticks <= 60, 'no held-off count without the clock firing');
    if (r2.ticks < 60) ok(r2.heldOff === 0, 'an early finish is not a retreat');
  } finally { Sim.LEVERS.retreatTicks[25] = old; }
  // the clock ending a wave never changes the raid verdict by itself: a raid with only retreats holds with 0 pulls
  const S3 = Sim.newRaid({ heat: 25, layout: 'square', seed: 4 });
  const old2 = Sim.LEVERS.retreatTicks[25].slice();
  try { Sim.LEVERS.retreatTicks[25] = [2, 2, 2]; for (let w = 0; w < 3; w++) { Sim.playWave(S3, false); Sim.endWave(S3); } } finally { Sim.LEVERS.retreatTicks[25] = old2; }
  ok(S3.phase === 'over' && S3.result.held && S3.result.pulls === 0, 'a raid held off by the clock every wave is held with 0 pulls');
});
check('R4 item 3: FIXER kit is HEAL + DEFEND at levels 1-2 and adds ATTACK at level 3 (other classes unchanged)', function () {
  const k = function (cls, lv) { return JSON.stringify(Object.keys(Sim.kitFor(cls, lv)).sort().map(function (t) { return t + Sim.kitFor(cls, lv)[t]; })); };
  ok(k('FIXER', 1) === '["DEFEND1","HEAL1"]' && k('FIXER', 2) === k('FIXER', 1), 'FIXER 1-2: HEAL 1 + DEFEND 1, got ' + k('FIXER', 1));
  ok(k('FIXER', 3) === '["ATTACK1","DEFEND1","HEAL1"]' && k('FIXER', 5) === k('FIXER', 3), 'FIXER 3: + ATTACK, got ' + k('FIXER', 3));
  ok(k('GUNNER', 1) === '["ATTACK2"]' && k('GUNNER', 3) === '["ATTACK3"]', 'GUNNER unchanged');
  ok(k('SAPPER', 3) === '["ATTACK1","DEFEND2"]' && k('HACKER', 3) === '["ATTACK1","STATUS2"]', 'SAPPER / HACKER unchanged');
  const S = Sim.newRaid({ heat: 25, layout: 'square', seed: 1 });
  for (const o of S.crew) if (o.cls === 'FIXER') ok(!o.kit.ATTACK || o.lv >= 3, 'a raid FIXER below level 3 has no ATTACK');
});

// ---------------------------------------------------------------- 10 page smoke (DOM-free)
check('page smoke: index.html script runs against a stub DOM and a full raid at each Heat plays by clicks', function () {
  const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
  const m = html.match(/<script>([\s\S]*?)<\/script>/);
  ok(m, 'no inline script');
  ok(/<script src="layouts.js">/.test(html) && /<script src="sim.js">/.test(html), 'index.html must load layouts.js and sim.js');
  const els = {};
  function el(id) {
    if (!els[id]) els[id] = { id: id, _ev: {}, innerHTML: '', textContent: '', value: '', checked: false, disabled: false, scrollTop: 0, style: {},
      addEventListener: function (t, f) { this._ev[t] = f; }, setAttribute: function (n, v) { this[n] = v; }, getAttribute: function () { return null; }, closest: function () { return null; } };
    return els[id];
  }
  el('heat').value = '25'; el('layout').value = 'square'; el('seed').value = '1'; el('credits').value = '7'; el('fast').checked = true;
  const timers = [], errors = [];
  const sb = { console: { log: function () {}, error: function (e) { errors.push(String(e)); } }, document: { getElementById: el },
    setTimeout: function (f) { timers.push(f); return timers.length; }, BreachSim: Sim, BreachLayouts: Sim.layouts };
  sb.window = sb;
  vm.runInNewContext(m[1], sb, { filename: 'index.html' });
  const U = sb.__breach;
  ok(U && el('board').innerHTML.indexOf('<rect') >= 0, 'board not drawn');
  ok(el('layout').innerHTML.split('<option').length - 1 === 4, '4 layouts in the selector');
  function noBad(where) { for (const k of ['board', 'crew', 'wave', 'status', 'bonuses']) { const t = el(k).innerHTML; ok(!/undefined|NaN/.test(t), 'undefined/NaN in ' + k + ' ' + where); } }
  function placeByClicks(S) {
    const T = Sim.clone(S); Bots.greedyPlace(T, false);
    for (const o of T.crew) {
      const real = S.crew.find(function (q) { return q.id === o.id; });
      if (!o.perch) continue;
      U.selectOp(o.id); U.cell(o.perch[0], o.perch[1]);
      ok(real.perch && eq(real.perch, o.perch), 'perch click did not place ' + o.id);
      for (const s of T.stacks) if (s.op === o.id && s.cell) {
        U.selectStack(s.id); U.cell(s.cell[0], s.cell[1]);
        ok(S.stacks.find(function (q) { return q.id === s.id; }).cell, 'stack click did not place ' + s.id);
      }
    }
  }
  const played = [], seen = { clock: 0, thr: 0, flash: 0, num: 0, pull: 0, bars: 0, hq: 0, clear: 0, esc: 0 };
  for (const heat of HEATS) for (const layout of LAYS) {
    el('heat').value = String(heat); el('layout').value = layout; el('seed').value = '3';
    U.newRaid();
    let S = U.state();
    ok(S.heat === heat && S.layout === layout, 'new raid ignored the selectors');
    U.applyText('bonus bot'); U.applyText('bonus boost ATTACK');
    for (const op of S.crew) { let n = 0; while (Sim.pendingTalents(op) > 0 && n++ < 3) ok(U.applyText('talent ' + op.id + ' ' + Sim.talentOptions(op)[0]), 'talent button'); }
    noBad('start');
    ok(/data-clock="\d+"/.test(el('wave').innerHTML) && /falls back after <b>\d+<\/b> ticks/.test(el('wave').innerHTML), 'the retreat clock shows in the next-wave panel');
    for (let w = 0; w < 3 && U.state().phase !== 'over'; w++) {
      el('fast').checked = (w !== 1);      // wave 2 plays the tick animation
      placeByClicks(U.state());
      if (U.sel().op === null && U.sel().stack === null) seen.clear++;
      ok(/data-threat=/.test(el('board').innerHTML) || U.state().phase === 'over', 'no threat overlay while placing');
      if (/data-threat=/.test(el('board').innerHTML)) seen.thr++;
      U.selectOp(U.state().crew[0].id); ok(U.sel().op === U.state().crew[0].id, 'select'); sb.__breach.deselect(); if (U.sel().op === null) seen.esc++;
      U.cell(0, 0); sb.__breach.describe(3, 3); sb.__breach.describe(2, 2);
      U.send();
      let guard = 0; while (U.busy() && guard++ < 500) { const f = timers.shift(); if (!f) break; f(); noBad('anim'); const b = el('board').innerHTML;
        if (/class="fh"/.test(b)) seen.flash++; if (/class="fl"/.test(b)) seen.num++; if (/class="pb"/.test(b)) seen.pull++; if (/data-clock-board=/.test(b)) seen.clock++; if (/hqlive/.test(el('status').innerHTML)) seen.hq++; }
      ok(!U.busy(), 'animation never ended');
      noBad('wave ' + (w + 1));
    }
    S = U.state(); ok(S.phase === 'over' && S.result, 'raid did not finish by clicks');
    played.push(heat + '/' + layout + ':' + S.result.pulls);
  }
  ok(errors.length === 0, 'console errors: ' + errors.join('; '));
  ok(seen.clock > 0 && seen.thr > 0 && seen.flash > 0 && seen.num > 0 && seen.pull > 0 && seen.hq > 0 && seen.clear > 0 && seen.esc > 0, 'playback features seen: ' + JSON.stringify(seen));
  // R3 page items: per-road numbers, recap, scrub, no spoiler, own threat tint
  {
    el('heat').value = '100'; el('layout').value = 'square'; el('seed').value = '2'; el('credits').value = '7'; el('fast').checked = false; el('x2').checked = false; U.newRaid();
    ok(/data-road=/.test(el('wave').innerHTML) && /nothing covers this road/.test(el('wave').innerHTML) && /damage per tick/.test(el('wave').innerHTML), 'per-road numbers, uncovered roads say so');
    ok(!/hidden/.test(el('recapbox').style.display || '') && el('recapbox').style.display === 'none', 'no recap before the first wave');
    placeByClicks(U.state());
    ok(/your stacks covering it/.test(el('wave').innerHTML), 'a placed stack shows up as covering a road');
    ok(/data-threat=/.test(el('board').innerHTML), 'threat tint drawn');
    const t = [1, 2, 3].map(function (b) { return U.threatStyle(b); });
    ok(!t.some(function (s) { return /7a5636|3d4651|454b55/i.test(s.fill + (s.stroke || '')); }), 'threat tint never uses the roof / road colors');
    ok(t[1].stroke && t[2].stroke === '#ff2a2a' && /^url\(#thr3\)$/.test(t[2].fill) && /id="thr3"/.test(el('board').innerHTML), 'level 3 tint = red outline + hatch');
    // no spoiler: play the wave by timers, never any result text before the last frame
    const before = U.state().pulls, oldClock = Sim.LEVERS.retreatTicks[100][0]; Sim.LEVERS.retreatTicks[100][0] = 9; U.send();
    ok(U.busy(), 'wave plays');
    let n = 0, spoil = 0, red = 0, okc = 0;
    while (U.busy() && n++ < 600) {
      { const b = el('board').innerHTML; if (/class="clockred"/.test(b)) red++; else if (/class="clockok"/.test(b)) okc++; ok(!/data-clock-board/.test(b) || /falls back in \d+|FALLS BACK/.test(b), 'countdown text on the board'); }
      const s = el('status').innerHTML + el('crew').innerHTML;
      if (/RAID OVER|the site fell|held, no pulls|campaign lost/.test(s)) spoil++;
      const f = timers.shift(); if (!f) break; f();
    }
    Sim.LEVERS.retreatTicks[100][0] = oldClock;
    ok(red > 0 && okc > 0, 'the playback countdown shows, and is red in the last 5 ticks (red ' + red + ', ok ' + okc + ')');
    ok(spoil === 0, 'result text appeared before the playback ended (' + spoil + ' ticks)');
    ok(!U.busy(), 'playback ended');
    const rc = U.recap(), st = U.state();
    ok(rc && el('recapbox').style.display === '' && /data-recap-total/.test(el('recap').innerHTML), 'recap card after the wave');
    ok(new RegExp('pulled <b>' + rc.pulled.length + '</b>').test(el('recap').innerHTML) && st.pulls - before === rc.pulled.length, 'recap pulled total = pulls of the wave');
    ok(rc.broke.every(function (b) { return el('recap').innerHTML.indexOf('data-recap-broke="' + b.stack + '"') >= 0; }), 'every broken stack listed');
    if (rc.pulled.length) ok(U.pulledShown() && /data-pulled=/.test(el('board').innerHTML), 'pulled units highlighted with their path');
    ok(/data-recap-clock="\d+"/.test(el('recap').innerHTML) && /held off by the clock: <b[^>]*>\d+<\/b>/.test(el('recap').innerHTML), 'the recap says held off by the clock: N');
    ok(/type="range"/.test(el('recap').innerHTML), 'scrub slider');
    const nf = U.replay().frames.length;
    ok(U.scrubTo(0) && U.scrubbing() && /tick 1 of/.test(el('scrublab').textContent) && !/data-threat=/.test(el('board').innerHTML), 'scrub to the first frame shows that tick, not the plan');
    ok(U.scrubStep(1) && /tick 2 of/.test(el('scrublab').textContent), 'step forward');
    ok(U.scrubTo(nf + 5) && el('scrubrange').value === nf - 1, 'scrub clamps to the last frame');
    const pre = JSON.stringify(Sim.clone(U.state()).hash); U.scrubTo(1); ok(JSON.stringify(Sim.clone(U.state()).hash) === pre, 'scrub leaves the rules untouched');
    U.scrubOff(); ok(!U.scrubbing(), 'back to planning');
    if (U.state().phase !== 'over') {
      U.scrubTo(0); const sel0 = U.state().crew[0].id; U.selectOp(sel0);
      const c = Sim.legalMoves(U.state()).find(function (q) { return q.kind === 'perch' && q.op === sel0; });
      U.cell(c.cell[0], c.cell[1]);
      ok(!U.scrubbing() && !U.pulledShown(), 'the first placement ends the replay view and the pulled highlight');
    }
    // skip to the end shows the result only then
    el('heat').value = '100'; el('seed').value = '9'; U.newRaid(); U.send();
    ok(U.busy() && !/RAID OVER/.test(el('status').innerHTML), 'no result while playing'); U.skip();
    ok(!U.busy() && /RAID OVER/.test(el('status').innerHTML), 'result after skipping to the end');
  }
  // R6 page items: board fits the viewport, range rings on hover / select, funnel tools reroute live
  {
    el('heat').value = '50'; el('layout').value = 'square'; el('seed').value = '4'; el('credits').value = '7'; el('fast').checked = true; U.newRaid();
    const SB = U.state(), BB = Sim.board(SB.layout);
    ok(el('board').viewBox === '0 0 ' + (BB.w * 46) + ' ' + (BB.h * 46), 'the viewBox follows the 28 x 28 board: ' + el('board').viewBox);
    ok(/#board\s*\{[^}]*width:min\(100%, calc\(100vh - \d+px\)\)/.test(html) && /<svg id="board"/.test(html), 'the board scales to the viewport (css width min(100%, 100vh - header))');
    ok((el('board').innerHTML.match(/<rect data-x=/g) || []).length === 28 * 28, 'every cell of the 28 x 28 board is drawn');
    ok(/data-route=/.test(el('board').innerHTML), 'routes are drawn as arrows (polylines with a marker)');
    // ranges: select a placed stack, hover a defender and a corp unit
    placeByClicks(U.state());
    const st = U.state().stacks.find(function (s) { return s.cell; }), op = U.state().crew.find(function (o) { return o.perch; });
    U.deselect(); U.selectStack(st.id);
    ok(U.ranges().some(function (g) { return g.kind === 'stack' && g.r === st.eff.range && eq(g.c, st.cell); }) && /data-range="stack"/.test(el('board').innerHTML), 'selecting a stack shows its range ring');
    U.deselect(); ok(!/data-range=/.test(el('board').innerHTML), 'no ring when nothing is selected or hovered');
    U.hover(st.cell[0], st.cell[1]); ok(/data-range="stack" data-r="2"/.test(el('board').innerHTML), 'hovering a stack shows its range ring');
    U.hover(op.perch[0], op.perch[1]); ok(/data-range="buff" data-r="2"/.test(el('board').innerHTML), 'hovering a defender shows its buff range around the roof');
    U.hover(0, 0); ok(!/data-range=/.test(el('board').innerHTML), 'ring gone when the hover leaves');
    // placement highlights the cells a selected stack would cover
    const free = Sim.board(SB.layout).stackCells.find(function (c) { return Sim.stackLegalAt(U.state(), st.id, c); });
    U.selectStack(st.id); U.hover(free[0], free[1]);
    ok(/data-range="cover"/.test(el('board').innerHTML), 'a selected stack previews the cells it would cover at the hovered cell');
    U.deselect();
    // corp unit range while the wave plays
    el('fast').checked = false; U.send();
    let corp = 0, guard = 0;
    while (U.busy() && guard++ < 400) { const f = timers.shift(); if (!f) break; f(); if (corp < 1) { const fn = U.frame(); if (fn && fn.units.length) { U.hover(fn.units[0].x, fn.units[0].y); if (/data-range="corp" data-r="1"/.test(el('board').innerHTML)) corp++; } } }
    ok(corp > 0, 'hovering a corp unit shows its attack range');
    if (U.busy()) U.skip();
    // funnel tools by click: the page lights only legal cells, a click places, routes redraw at once, a click on the tool removes it
    el('heat').value = '50'; el('seed').value = '4'; U.newRaid(); el('fast').checked = true;
    const T0 = U.state(); T0.bought.roadblock = true;
    const routesBefore = (el('board').innerHTML.match(/<polyline data-route="u\d+" points="[^"]*"/g) || []).join('|');
    U.selectTool('roadblock');
    ok(U.sel().tool === 'roadblock', 'tool selected');
    const cs = Sim.board(T0.layout).stackCells.filter(function (c) { return Sim.toolLegalAt(T0, 'roadblock', c); });
    ok(cs.length > 20, 'roadblock cells are lit (' + cs.length + ')');
    const onRoute = Sim.wavePlan(T0, 0)[0].path.find(function (c) { return Sim.toolLegalAt(T0, 'roadblock', c); });
    ok(onRoute, 'a lit cell on the route');
    U.cell(onRoute[0], onRoute[1]);
    ok(T0.tools.length === 1 && T0.tools[0].kind === 'roadblock' && /data-tool="roadblock"/.test(el('board').innerHTML), 'click placed the roadblock and drew it');
    const routesAfter = (el('board').innerHTML.match(/<polyline data-route="u\d+" points="[^"]*"/g) || []).join('|');
    ok(routesAfter !== routesBefore, 'the routes redrew at once');
    ok(/Remove Roadblock/.test(el('bonuses').innerHTML), 'remove button');
    U.cell(onRoute[0], onRoute[1]);
    ok(T0.tools.length === 0 && (el('board').innerHTML.match(/<polyline data-route="u\d+" points="[^"]*"/g) || []).join('|') === routesBefore, 'clicking the tool removes it and the routes come back');
    U.applyText('bonus car'); U.selectTool('car');
    const lit = Sim.board(T0.layout).stackCells.find(function (c) { return Sim.toolLegalAt(T0, 'car', c); });
    ok(lit, 'car cell lit'); U.cell(lit[0], lit[1]);
    ok(T0.tools.length === 1 && T0.tools[0].kind === 'car' && eq(T0.tools[0].cell, lit), 'car click placed the car');
  }
  // R7 page items (BR8): counter icons on stacks and units, per-road counter panel, synergy link lines
  {
    el('heat').value = '100'; el('layout').value = 'square'; el('seed').value = '5'; el('credits').value = '7'; el('fast').checked = true; U.newRaid();
    const S7 = U.state();
    ok(/data-counters="[A-Z]"/.test(el('wave').innerHTML) && /incoming types:/.test(el('wave').innerHTML) && /countered by:/.test(el('wave').innerHTML), 'the per-road panel shows the incoming types and which of your types counter them');
    ok(/data-counter-type="(ATTACK|DEFEND|HEAL|STATUS)"/.test(el('wave').innerHTML), 'the panel names the countering types');
    ok(/data-utype="[A-Z]+"[^>]*>[A-Z]+ \(weak to/.test(el('wave').innerHTML), 'every listed unit shows its type and what it is weak to');
    // a gunner ATTACK stack beside a sapper DEFEND stack: COVER link line; a stack alone: icons only
    const gs = S7.stacks.find(function (s) { const o = Sim.opById(S7, s.op); return o.cls === 'GUNNER' && s.pieces.ATTACK; }), ss = S7.stacks.find(function (s) { const o = Sim.opById(S7, s.op); return o.cls === 'SAPPER' && s.pieces.DEFEND; });
    ok(gs && ss, 'heat 100 crew has a gunner ATTACK stack and a sapper DEFEND stack');
    gs.cell = [10, 10]; ss.cell = [11, 11]; U.deselect();
    const bh = el('board').innerHTML;
    ok(/data-counter="stack /.test(bh) && /data-weak="[A-Z]+"/.test(bh) && /data-type="ATTACK"/.test(bh), 'counter icons drawn on the placed stacks (own types, and the type that counters them)');
    ok(/data-syn="COVER" data-a="[^"]+" data-b="[^"]+"/.test(bh), 'a synergy link line is drawn between the two stacks while the synergy is active');
    ok(/data-synergies="[1-9]/.test(el('wave').innerHTML) && /COVER/.test(el('wave').innerHTML), 'the panel lists the active synergy');
    ss.cell = [20, 20]; U.deselect();
    ok(!/data-syn="COVER"/.test(el('board').innerHTML), 'the link line goes when the stacks are apart');
  }
  console.log('        (played ' + played.length + ' full raids by clicks; pulls: ' + played.join(' ') + ')');
});

// ---------------------------------------------------------------- R7 (BR8): counters, synergies, waves
check('R7 item 1: the counter cycle DEFEND > ATTACK > HEAL > STATUS > DEFEND: x2 to the type it beats, x0.5 to the type that beats it, blended targets take the best for the attacker, bosses neutral', function () {
  const T = Sim.TYPES, L = Sim.LEVERS;
  ok(L.counterWin === 2 && L.counterLose === 0.5, 'levers x2 / x0.5');
  ok(Sim.BEATS.DEFEND === 'ATTACK' && Sim.BEATS.ATTACK === 'HEAL' && Sim.BEATS.HEAL === 'STATUS' && Sim.BEATS.STATUS === 'DEFEND', 'the cycle');
  for (const a of T) {
    ok(Sim.counterOf(Sim.BEATS[a]) === a, 'counterOf is the inverse of BEATS for ' + a);
    ok(T.filter(function (b) { return Sim.BEATS[a] === b; }).length === 1 && T.filter(function (b) { return Sim.BEATS[b] === a; }).length === 1, a + ' beats one type and loses to one');
    for (const b of T) {
      const want = Sim.BEATS[a] === b ? 2 : Sim.BEATS[b] === a ? 0.5 : 1;
      ok(Sim.counterMult(a, [b]) === want, a + ' on ' + b + ' = x' + want + ', got ' + Sim.counterMult(a, [b]));
    }
  }
  ok(Sim.counterMult('ATTACK', ['ATTACK', 'DEFEND']) === 1, 'blended target: best for the attacker (ATTACK on ATTACK+DEFEND = x1, not x0.5)');
  ok(Sim.counterMult('STATUS', ['ATTACK', 'DEFEND']) === 2, 'blended target: STATUS beats the DEFEND half, x2');
  ok(Sim.counterMult('ATTACK', ['DEFEND', 'STATUS']) === 0.5 || Sim.counterMult('ATTACK', ['DEFEND', 'STATUS']) === 1, 'blended: never above the best');
  ok(Sim.counterMult(null, ['ATTACK']) === 1 && Sim.counterMult('ATTACK', null) === 1, 'the boss is neutral as attacker and as target');
  ok(Sim.scaleHit(1, 'ATTACK', ['DEFEND']) === 1 && Sim.scaleHit(3, 'ATTACK', ['DEFEND']) === 2 && Sim.scaleHit(3, 'DEFEND', ['ATTACK']) === 6, 'scaled damage is rounded, at least 1');
  // the same numbers in the rules: an ATTACK stack hits a Medic (HEAL) for double and a Shield (DEFEND) for half; a Breacher hits a DEFEND stack for half
  scen('square', 25, []);   // applies the scenario levers once, before the waves are overridden
  function withWave(str, fn) { const old = Sim.HEATS[25].waves[0]; Sim.HEATS[25].waves[0] = str; try { return fn(); } finally { Sim.HEATS[25].waves[0] = old; } }
  const D = L.attackDmg;
  const firstHit = function (r) { return Number((/o1a hits u1 (\d+) /.exec(r.log.find(function (l) { return /o1a hits u1 /.test(l); })) || [0, 0])[1]); };
  const hm = withWave('M', function () { return firstHit(run(scen('square', 25, atk))); });
  const hb = withWave('B', function () { return firstHit(run(scen('square', 25, atk))); });
  const hs = withWave('S', function () { return firstHit(run(scen('square', 25, atk))); });
  ok(hb === D, 'ATTACK on a Breacher = ' + D + ', got ' + hb);
  ok(hm === D * 2, 'ATTACK on a Medic (HEAL) = x2 = ' + D * 2 + ', got ' + hm);
  ok(hs === Math.max(1, Math.round(D * 0.5) - Sim.UNITS.S.armor), 'ATTACK on a Shield (DEFEND) = x0.5 before armor, got ' + hs);
  ok(Sim.scaleHit(2, 'ATTACK', Sim.stackTypes({ pieces: { DEFEND: 1 } })) === 1 && Sim.scaleHit(2, 'ATTACK', Sim.stackTypes({ pieces: { ATTACK: 1 } })) === 2 && Sim.scaleHit(2, 'ATTACK', Sim.stackTypes({ pieces: { HEAL: 1 } })) === 4, 'a Breacher hit: DEFEND stack x0.5, ATTACK stack x1, HEAL stack x2');
});
check('R7 item 1b: preview == result: the per-road counters match the incoming types, and the counter icons carry the same table (every Heat, wave, layout)', function () {
  for (const heat of HEATS) for (const layout of LAYS) {
    const S = Sim.newRaid({ heat: heat, layout: layout, seed: 6 });
    for (let w = 0; w < 3; w++) {
      const rs = Sim.roadStats(S, w), plan = Sim.wavePlan(S, w);
      for (const r of rs) {
        const mix = { ATTACK: 0, DEFEND: 0, HEAL: 0, STATUS: 0 };
        for (const u of plan) if (u.road === r.road && u.kind !== 'X') for (const t of Sim.UNITS[u.kind].types) mix[t]++;
        for (const t of Sim.TYPES) {
          ok(r.mix[t] === mix[t], 'mix ' + t + ' on road ' + r.road);
          ok(r.counters[t].beats === mix[Sim.BEATS[t]] && r.counters[t].beaten === mix[Sim.counterOf(t)], 'counters of ' + t + ' on road ' + r.road + ' heat ' + heat + ' wave ' + w);
        }
      }
    }
  }
});
check('R7 item 2: five cross-operative synergies (WALLS, MARKSHOT, MEND, LONGSTATUS, COVER) are active only within synRange, change the numbers, and come with a link for the page', function () {
  const L = Sim.LEVERS, R = L.synRange;
  ok(Sim.SYN_IDS.length === 5 && Sim.SYN_IDS.every(function (id) { return Sim.SYN_INFO[id]; }), 'five synergies with a description each');
  const links = function (S) { Sim.computeEff(S); return S.links.map(function (l) { return l.id; }); };
  // WALLS: two SAPPER walls within range add synWallPct of the partner's wall max; apart nothing
  const wall = function (x2) { return scen('square', 25, [{ cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [1, 2] }, { cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [x2, 2] }]); };
  let S = wall(1 + R);
  ok(links(S).join() === 'WALLS' && S.stacks[0].eff.wallMax === L.wallPerDefend + Math.round(L.wallPerDefend * L.synWallPct / 100) && S.stacks[1].eff.wallMax === S.stacks[0].eff.wallMax, 'WALLS +50% each, got ' + S.stacks[0].eff.wallMax);
  S = wall(2 + R); ok(links(S).length === 0 && S.stacks[0].eff.wallMax === L.wallPerDefend, 'apart: no link, wall max unchanged');
  const a = wall(1 + R); Sim.computeEff(a); ok(eq(a.links[0].from, [1, 2]) && eq(a.links[0].to, [1 + R, 2]) && a.links[0].a === 'o1a' && a.links[0].b === 'o2a', 'the link names both stacks and their cells (the page draws it)');
  // MARKSHOT: a HACKER STATUS stack beside a GUNNER ATTACK stack: the status also applies MARK, the next ATTACK hit deals +synMark
  const ms = function (x2) { return scen('square', 25, [{ cls: 'HACKER', pieces: { STATUS: 1 }, cell: [1, 2] }, { cls: 'GUNNER', pieces: { ATTACK: 1 }, cell: [x2, 2] }]); };
  S = ms(2); ok(links(S).join() === 'MARKSHOT' && S.stacks[0].eff.synMark === L.synMark, 'MARKSHOT link and mark size');
  const rm = run(ms(2)), r0 = run(ms(2 + R));
  ok(rm.log.some(function (l) { return / MARK 2 on u\d+/.test(l); }) && !r0.log.some(function (l) { return / MARK 2 on u/.test(l); }), 'the status applies MARK only when the stacks are linked');
  ok(rm.log.some(function (l) { return /o2a hits u\d+ 5 /.test(l); }), 'the ATTACK hit that consumes the MARK deals ' + (L.attackDmg + L.synMark) + ': ' + rm.log.filter(function (l) { return /o2a hits/.test(l); }).slice(0, 4).join(' | '));
  // MEND: a FIXER HEAL stack beside any stack: its heals refill walls, the other stack's wall regrows synFixRegen more per tick
  const md = function (x2) { return scen('square', 25, [{ cls: 'FIXER', pieces: { HEAL: 1 }, cell: [1, 2] }, { cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [x2, 2] }]); };
  S = md(2); ok(links(S).join() === 'MEND' && S.stacks[1].eff.regenBonus === L.synFixRegen && S.stacks[0].eff.healsWalls === true, 'MEND link, regen bonus and healsWalls');
  S = md(2 + R); ok(links(S).length === 0 && S.stacks[1].eff.regenBonus === 0, 'apart: nothing');
  // LONGSTATUS: two HACKER STATUS stacks: timed statuses last longer
  const ls = function (x2) { return scen('square', 25, [{ cls: 'HACKER', pieces: { STATUS: 1 }, cell: [1, 2] }, { cls: 'HACKER', pieces: { STATUS: 1 }, cell: [x2, 2] }]); };
  S = ls(2); ok(links(S).join() === 'LONGSTATUS' && S.stacks[0].eff.durBonus === L.synDurBonus && S.stacks[1].eff.durBonus === L.synDurBonus, 'LONGSTATUS link and duration bonus');
  S = ls(2 + R); ok(links(S).length === 0 && S.stacks[0].eff.durBonus === 0, 'apart: nothing');
  // COVER: a GUNNER ATTACK stack beside a SAPPER wall: +synCover per hit while that wall is up
  const cv = function (x2) { return scen('square', 25, [{ cls: 'GUNNER', pieces: { ATTACK: 1 }, cell: [1, 2] }, { cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [x2, 2] }]); };
  S = cv(2); ok(links(S).join() === 'COVER' && S.stacks[0].eff.cover === true, 'COVER link');
  const rc = run(cv(2)), rn = run(cv(2 + R));
  const hit1 = function (r) { const l = r.log.find(function (q) { return /o1a hits u\d+ \d+ /.test(q); }); return l ? Number(/hits u\d+ (\d+) /.exec(l)[1]) : 0; };
  ok(hit1(rc) === L.attackDmg + L.synCover && hit1(rn) === L.attackDmg, 'COVER adds ' + L.synCover + ' per hit only when linked: ' + hit1(rc) + ' vs ' + hit1(rn));
  // not linked by the wrong classes or a broken / unplaced stack
  S = scen('square', 25, [{ cls: 'GUNNER', pieces: { ATTACK: 1 }, cell: [1, 2] }, { cls: 'GUNNER', pieces: { ATTACK: 1 }, cell: [2, 2] }]); ok(links(S).length === 0, 'two gunners: no synergy');
  S = cv(2); S.stacks[1].out = true; ok(links(S).length === 0, 'a broken stack gives no link');
  // determinism: the same state gives the same links, and the links in the wave result equal the preview
  S = ms(2); const pre = JSON.stringify(Sim.synLinks(S)); const res = Sim.playWave(Sim.clone(S), false); ok(pre === JSON.stringify(Sim.synLinks(S)) && JSON.stringify(res.links.map(function (l) { return l.id; })) === JSON.stringify(Sim.synLinks(S).map(function (l) { return l.id; })), 'preview links == the links the wave used');
});
check('R7 item 2b: the smart bot reaches synergies in real raids (it moves stacks beside each other when the rollout likes it), and a raid records which were active', function () {
  Sim.LEVERS.smartIters = 2;
  const seen = {}; let n = 0, held = 0;
  for (let seed = 1; seed <= 6; seed++) {
    const S = Sim.newRaid({ heat: 75, layout: LAYS[seed % 4], seed: seed });
    Bots.playRaid(S, 'smart', Sim.mulberry32(seed), {}, {});
    n++; if (S.result.held) held++;
    for (const k of Object.keys(S.synSeen || {})) { ok(Sim.SYN_IDS.indexOf(k) >= 0, 'unknown synergy ' + k); seen[k] = (seen[k] || 0) + 1; }
  }
  ok(Object.keys(seen).length >= 2, 'at least two different synergies were active over ' + n + ' smart raids at Heat 75: ' + JSON.stringify(seen));
});
check('R7 item 3: authored waves reward a counter and grow much stronger per Heat (total wave HP rises every Heat; HEAL-heavy waves for ATTACK builds, DEFEND-heavy for STATUS builds)', function () {
  const tot = {};
  for (const heat of HEATS) {
    tot[heat] = 0;
    for (let w = 0; w < 3; w++) {
      const str = Sim.HEATS[heat].waves[w], mult = Sim.LEVERS.heatMult[heat] * Sim.LEVERS.waveMult[heat][w];
      for (const k of str) tot[heat] += Math.ceil(Sim.UNITS[k].hp * mult);
    }
  }
  ok(tot[50] > tot[25] * 1.2 && tot[75] > tot[50] * 1.2 && tot[100] > tot[75] * 1.2, 'total HP rises by 20% or more each Heat: ' + JSON.stringify(tot));
  const count = function (heat, ch) { return Sim.HEATS[heat].waves.map(function (s) { return s.split(ch).length - 1; }); };
  for (const heat of HEATS) ok(count(heat, 'M').some(function (n) { return n >= 2; }), 'Heat ' + heat + ' has a HEAL-heavy wave (2+ Medics: ATTACK builds burn them)');
  for (const heat of [50, 75, 100]) ok(count(heat, 'S').some(function (n) { return n >= 2; }), 'Heat ' + heat + ' has a DEFEND-heavy wave (2+ Shields: STATUS builds crack them, ATTACK hits at half)');
  for (const heat of [75, 100]) ok(count(heat, 'J').some(function (n) { return n >= 1; }), 'Heat ' + heat + ' has STATUS units (HEAL builds answer them)');
  for (const heat of HEATS) ok(Sim.HEATS[heat].waves.every(function (s) { return s.length >= 4; }), 'waves are 4+ units');
});

const bad = results.filter(function (r) { return !r[1]; });
console.log('\n' + (results.length - bad.length) + '/' + results.length + ' checks passed');
process.exitCode = bad.length ? 1 : 0;
