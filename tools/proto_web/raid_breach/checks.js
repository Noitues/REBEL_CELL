#!/usr/bin/env node
// Breach raid: rule checks. Exit 0 = all pass.   node checks.js
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const Sim = require('./sim.js');
const Bots = require('./bots.js');
const key = Sim.key, cheb = Sim.cheb;
const results = [];
function check(name, fn) {
  try { fn(); results.push([name, true, '']); console.log('PASS  ' + name); }
  catch (e) { results.push([name, false, e.message]); console.log('FAIL  ' + name + '\n        ' + e.message); }
}
function ok(c, msg) { if (!c) throw new Error(msg || 'assertion failed'); }
function eq(a, b) { return a && b && a[0] === b[0] && a[1] === b[1]; }
const LAYS = Sim.layouts.ORDER, HEATS = [25, 50, 75, 100];

// ---------------------------------------------------------------- scenario helpers
function scen(layout, heat, stacksSpec) {
  const S = Sim.newRaid({ heat: heat || 25, layout: layout || 'square', seed: 1 });
  S.sit = null; S.crew = []; S.stacks = []; S.roads = [['A'], ['A'], ['A']];   // scenarios pin road A (entry 0,2 on square/L/alley)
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
    Sim.applyMove = function (S, m, f) { rec.push(m); return orig(S, m, f); };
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

// ---------------------------------------------------------------- 2 routes
check('every route is legal on every layout (base, detour, small/big/boss, boss-shifted intel)', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    for (const r of B.layout.routes) for (const cls of ['small', 'big', 'boss']) for (const m of ['base', 'detour']) for (const sh of [false, true]) {
      const p = Sim.routePath(l, r.id, cls, m, sh);
      ok(p, 'no path ' + [l, r.id, cls, m, sh]);
      ok(Sim.routeLegal(l, p, cls), 'illegal route ' + [l, r.id, cls, m, sh]);
      ok(B.ch(p[0]) === 'E' || B.ch(p[0]) === '=', 'route does not start at an entry ' + [l, r.id]);
    }
    for (const heat of HEATS) {
      const S = Sim.newRaid({ heat: heat, layout: l, seed: 1 });
      for (let w = 0; w < 3; w++) for (const u of Sim.wavePlan(S, w)) ok(Sim.routeLegal(l, u.path, u.cls), 'wave route illegal ' + [l, heat, w, u.id]);
      S.closed = B.layout.closeRoute; S.shifted = true;
      for (let w = 0; w < 3; w++) for (const u of Sim.wavePlan(S, w)) ok(Sim.routeLegal(l, u.path, u.cls), 'boss-changed route illegal ' + [l, heat, w, u.id]);
    }
  }
});
check('shown routes are what the units walk (every frame position is the next cell of the unit\'s shown route)', function () {
  for (const l of LAYS) {
    const S = Sim.newRaid({ heat: 75, layout: l, seed: 4 });
    const plan = Sim.wavePlan(S, 0);
    const r = Sim.playWave(S, true);
    for (const u of plan) {
      let idx = 0;
      for (const f of r.frames) { const fu = unitAt(f, u.id); if (!fu) continue; const j = u.path.findIndex(function (c) { return c[0] === fu.x && c[1] === fu.y; }); ok(j >= idx && j <= idx + 1, 'unit left its route ' + u.id); idx = j; }
    }
  }
});

// ---------------------------------------------------------------- 3 perches
check('perch derivation: roof cells 8-adjacent to a road/alley/overpass cell, nothing authored', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    for (let y = 0; y < B.h; y++) for (let x = 0; x < B.w; x++) {
      const c = [x, y]; let want = false;
      if (B.isRoof(c)) for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if ((dx || dy) && B.isWalk([x + dx, y + dy])) want = true;
      // item 5: only if at least one legal stack cell is within reach
      if (want && !B.stackCells.some(function (s) { return cheb(s, c) <= Sim.LEVERS.perchReach; })) want = false;
      const got = B.perches.some(function (p) { return eq(p, c); });
      ok(want === got, 'perch mismatch ' + l + ' ' + key(c));
    }
  }
  const sq = Sim.board('square');
  ok(sq.perches.some(function (p) { return eq(p, [4, 4]); }), 'square corner roof should be a perch');
  ok(!sq.perches.some(function (p) { return eq(p, [5, 5]); }), 'inner roof is not a perch');
  ok(!sq.perches.some(function (p) { return eq(p, [0, 5]); }), 'far facing roof is not a perch');
  const L = Sim.board('L');
  ok(!L.perches.some(function (p) { return eq(p, [7, 4]); }), 'open lot is never a perch');
  ok(Sim.board('alley').perches.some(function (p) { return eq(p, [5, 5]); }), 'roof beside an alley is a perch');
  ok(Sim.board('overpass').perches.some(function (p) { return eq(p, [4, 4]); }), 'a roof beside the road next to the overpass is a perch');
  ok(Sim.board('overpass').perches.every(function (p) { return Sim.board('overpass').ch(p) !== '='; }), 'the overpass itself is never a perch');
});

// ---------------------------------------------------------------- 4 alleys
check('alley rule: single-type corp units may use it, the Tank may not, the boss ignores the rule', function () {
  const B = Sim.board('alley');
  const A = Sim.routePath('alley', 'G', 'small', 'base', false);
  ok(A.some(function (c) { return B.ch(c) === ':'; }), 'small unit route should use the alley');
  for (const r of B.layout.routes) for (const m of ['base', 'detour']) ok(!Sim.routePath('alley', r.id, 'big', m, false).some(function (c) { return B.ch(c) === ':'; }), 'Tank route enters an alley');
  ok(!Sim.stepOk(B, [6, 3], [6, 4], 'big'), 'big unit may not step into the alley');
  ok(Sim.stepOk(B, [6, 3], [6, 4], 'small') && Sim.stepOk(B, [6, 3], [6, 4], 'boss'), 'small and boss may');
  const S = Sim.newRaid({ heat: 75, layout: 'alley', seed: 1 });
  const plan = Sim.wavePlan(S, 2);
  ok(plan.some(function (u) { return u.kind === 'T'; }), 'tank in H75 wave 3');
  for (const u of plan) if (u.kind === 'T') ok(!u.path.some(function (c) { return B.ch(c) === ':'; }), 'tank path in alley');
});
check('alley rule, our side: stacks may stand in alleys; a reroute piece may not', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'alley', seed: 1, credits: 10 });
  const op = S.crew[0];
  Sim.applyMove(S, 'perch o1 5,5');
  ok(S.crew[0].perch && eq(S.crew[0].perch, [5, 5]), 'perch placed');
  ok(Sim.legalMoves(S).some(function (m) { return m.kind === 'stack' && eq(m.cell, [6, 5]); }), 'stack in the alley is legal');
  Sim.applyMove(S, 'bonus car');
  ok(!Sim.legalMoves(S).some(function (m) { return m.kind === 'car' && Sim.board('alley').ch(m.cell) === ':'; }), 'car lit in an alley');
});

// ---------------------------------------------------------------- 5 reroute
check('reroute legality: the Burning Car lights only where every unit keeps a legal route; routes switch to the authored detour', function () {
  for (const l of LAYS) for (const heat of HEATS) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: 1, credits: 10 });
    Sim.applyMove(S, 'bonus car');
    const B = Sim.board(l);
    const lit = Sim.legalMoves(S).filter(function (m) { return m.kind === 'car' && m.cell; });
    ok(lit.length > 0, 'car lights somewhere ' + l + ' ' + heat);
    const litKeys = {}; lit.forEach(function (m) { litKeys[key(m.cell)] = 1; });
    for (const c of B.stackCells) {
      const k = B.ch(c); if (k === ':') { ok(!litKeys[key(c)], 'lit in alley'); continue; }
      const T = Sim.clone(S); T.car = c;
      const plan = Sim.wavePlan(T, 0), base = Sim.wavePlan(S, 0);
      let affected = 0, legal = true;
      plan.forEach(function (u, i) {
        if (base[i].path.some(function (q) { return eq(q, c); })) {
          affected++;
          const det = Sim.routePath(l, u.road, u.cls, 'detour', false);
          if (!det || det.some(function (q) { return eq(q, c); })) legal = false;
        }
      });
      const want = affected > 0 && legal;
      ok(want === !!litKeys[key(c)], 'car lit mismatch ' + [l, heat, key(c)] + ' want ' + want);
      if (want) {
        plan.forEach(function (u, i) {
          if (base[i].path.some(function (q) { return eq(q, c); })) ok(u.detoured && !u.path.some(function (q) { return eq(q, c); }) && Sim.routeLegal(l, u.path, u.cls), 'route did not switch to a legal detour');
        });
      }
    }
  }
});

// ---------------------------------------------------------------- 6 overpass
check('overpass rule: units stay on it until its end; no stack on it; roofs beside it are perches; ground stacks reach its units', function () {
  const B = Sim.board('overpass');
  for (const r of B.layout.routes) for (const cls of ['small', 'big', 'boss']) for (const m of ['base', 'detour']) {
    const p = Sim.routePath('overpass', r.id, cls, m, false);
    let on = false, left = false;
    for (let i = 0; i < p.length; i++) {
      const c = p[i], e = B.ch(c) === '=';
      if (e && left) throw new Error('re-entered the overpass');
      if (on && !e && !left) { left = true; ok(eq(B.overpassExit(p[i - 1]), c), 'left the overpass away from its end'); }
      if (e) on = true;
    }
  }
  const S = Sim.newRaid({ heat: 25, layout: 'overpass', seed: 1 });
  Sim.applyMove(S, 'perch o1 3,3');
  ok(!Sim.legalMoves(S).some(function (m) { return m.kind === 'stack' && B.ch(m.cell) === '='; }), 'a stack was offered on the overpass');
  ok(B.stackCells.every(function (c) { return B.ch(c) !== '='; }), 'stack cells include overpass');
  const T = scen('overpass', 25, [{ pieces: { ATTACK: 1 }, cell: [2, 4], perch: [3, 4] }]);
  const r = run(T);
  ok(r.log.some(function (l) { return /o1a hits u1/.test(l); }), 'ground stack did not hit a unit on the overpass');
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
  Sim.computeEff(S); ok(S.stacks[0].cell && Sim.opReach(S.crew[0]) === 1, 'base reach');
  S.crew[0].talents = ['reach']; ok(Sim.opReach(S.crew[0]) === 2, 'reach talent');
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
    for (const r of B.layout.routes) for (const cls of ['small', 'big']) for (const m of ['base', 'detour']) {
      const p = Sim.routePath(l, r.id, cls, m, false);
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
check('Heat 100: boss closes a road after wave 1, moves an intel spot after wave 2, boss in wave 3', function () {
  for (const l of LAYS) {
    const S = scen(l, 100, []); S.crew = []; S.stacks = []; S.roads = Sim.waveRoads(l, 100, 1);
    ok(!S.closed && !S.shifted, 'nothing changed at start');
    const before = Sim.wavePlan(S, 1).map(function (u) { return JSON.stringify(u.path); }).join('|');
    S.hq = 99; Sim.playWave(S); S.pulls = 0; Sim.endWave(S);
    ok(S.closed, 'road closed after wave 1 on ' + l);
    ok(before !== Sim.wavePlan(S, 1).map(function (u) { return JSON.stringify(u.path); }).join('|'), 'routes redrawn');
    ok(!S.shifted, 'intel not yet moved');
    S.pulls = 0; S.hq = 99; Sim.playWave(S); S.pulls = 0; Sim.endWave(S);
    ok(S.shifted, 'intel moved after wave 2 on ' + l);
    ok(Sim.wavePlan(S, 2).some(function (u) { return u.kind === 'X'; }), 'boss in wave 3');
  }
});

// ---------------------------------------------------------------- BR2 fix list (FIX_R1 items 1 to 5, 7)
const cp = require('child_process'), os = require('os');
const POOLS = {}; for (const l of LAYS) POOLS[l] = Sim.layouts.LAYOUTS[l].routes.map(function (r) { return r.id; });
function only(kinds) { return function (units) { units.forEach(function (u) { if (kinds.indexOf(u.kind) < 0) u.dead = true; }); }; }

check('item 1: waves change roads: 1 road at Heat 25, 1 or 2 later, each wave differs from the previous, seeded, from the layout pool', function () {
  const seenFirst = {};
  for (const l of LAYS) for (const heat of HEATS) for (let seed = 1; seed <= 40; seed++) {
    const S = Sim.newRaid({ heat: heat, layout: l, seed: seed });
    ok(S.roads.length === 3, 'a road set per wave');
    S.roads.forEach(function (rs, w) {
      ok(rs.length >= 1 && rs.length <= 2, 'roads per wave 1 or 2: ' + rs);
      if (heat === 25) ok(rs.length === 1, 'Heat 25 uses one road');
      ok(new Set(rs).size === rs.length && rs.every(function (r) { return POOLS[l].indexOf(r) >= 0; }), 'roads from the pool ' + rs);
      if (w > 0) ok(rs.slice().sort().join() !== S.roads[w - 1].slice().sort().join(), 'wave ' + (w + 1) + ' uses the same roads as wave ' + w + ' ' + [l, heat, seed]);
    });
    if (heat === 100) ok(S.roads[1].indexOf(Sim.layouts.LAYOUTS[l].closeRoute) >= 0, 'the road the boss closes is used in wave 2');
    const again = Sim.newRaid({ heat: heat, layout: l, seed: seed });
    ok(JSON.stringify(again.roads) === JSON.stringify(S.roads) && JSON.stringify(Sim.waveRoads(l, heat, seed)) === JSON.stringify(S.roads), 'roads are deterministic from the seed');
    seenFirst[l + heat + S.roads[0].join()] = 1;
    // the shown routes of wave w are on exactly those roads
    for (let w = 0; w < 3; w++) ok(Sim.wavePlan(S, w).every(function (u) { return S.roads[w].indexOf(u.road) >= 0; }), 'unit road not from the wave roads');
  }
  ok(Object.keys(seenFirst).length > LAYS.length * HEATS.length * 2, 'different seeds draw different roads');
  // the L / Heat 50 / seed 2 listing of the fix list: re-placing now matters (consecutive waves differ in intel spot sets)
  const S = Sim.newRaid({ heat: 50, layout: 'L', seed: 2 });
  const spotsOf = function (w) { return Sim.wavePlan(S, w).map(function (u) { return key(u.path[u.path.length - 1]); }).sort().filter(function (v, i, a) { return a.indexOf(v) === i; }).join('|'); };
  ok(spotsOf(0) !== spotsOf(1) || S.roads[0].join() !== S.roads[1].join(), 'consecutive waves differ');
});
check('item 2: every route ends at the FIRST intel spot it reaches (every layout, class, base/detour, boss-shifted), and units pull there', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    for (const r of B.layout.routes) for (const cls of ['small', 'big', 'boss']) for (const m of ['base', 'detour']) for (const sh of [false, true]) {
      const p = Sim.routePath(l, r.id, cls, m, sh);
      ok(Sim.endsAtFirstSpot(l, p, sh), 'route crosses an intel spot before its end ' + [l, r.id, cls, m, sh] + ' ' + p.map(key).join(' '));
    }
  }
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
check('item 3: every layout is a clean 14 x 14 grid (every row one width, only legend characters)', function () {
  for (const l of LAYS) {
    const rows = Sim.layouts.LAYOUTS[l].rows;
    ok(rows.length === 14, l + ' has ' + rows.length + ' rows');
    rows.forEach(function (r, i) { ok(r.length === 14, l + ' row ' + i + ' is ' + r.length + ' wide: "' + r + '"'); ok(/^[.:#o IE=]+$/.test(r), l + ' row ' + i + ' has a stray character'); });
    const B = Sim.board(l); ok(B.w === 14 && B.h === 14, 'board size');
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
      out.split('\n').filter(function (q) { return /^ ?\d+  /.test(q); }).forEach(function (q) { ok(q.length === 32, 'board row is not 14 cells wide: "' + q + '"'); });
    }
  } finally { try { fs.unlinkSync(f); } catch (e) { /* none */ } }
});
check('item 5: a roof is a perch only if a legal stack cell is within its reach (no trap perches)', function () {
  for (const l of LAYS) {
    const B = Sim.board(l);
    for (const p of B.perches) {
      ok(B.stackCells.some(function (c) { return cheb(c, p) <= Sim.LEVERS.perchReach; }), 'perch without a stack cell in reach ' + l + ' ' + key(p));
      const S = Sim.newRaid({ heat: 25, layout: l, seed: 1 });
      ok(Sim.applyMove(S, 'perch o1 ' + key(p)).ok, 'perch not placeable');
      ok(Sim.legalMoves(S).some(function (m) { return m.kind === 'stack' && m.stack === 'o1a'; }), 'no stack cell offered from perch ' + l + ' ' + key(p));
    }
  }
  const O = Sim.board('overpass');
  for (let y = 0; y < 8; y++) ok(!O.perches.some(function (p) { return eq(p, [0, y]); }), 'overpass-only roof (0,' + y + ') must not be a perch');
});
check('item 4a: HACKER talents: level 2 = VIRUS or TOXIN, level 4 = EXPOSED or WEAKENED (tiers), each applies its status', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'square', seed: 1 });
  const h = { id: 'o1', cls: 'HACKER', lv: 4, talents: [], perch: null, kit: { STATUS: 1, ATTACK: 1 } };
  ok(Sim.talentOptions(h).join() === 'virus,toxin', 'first pick offers VIRUS / TOXIN, got ' + Sim.talentOptions(h));
  h.talents = ['toxin']; ok(Sim.talentOptions(h).join() === 'exposed,weakened', 'second pick offers EXPOSED / WEAKENED, got ' + Sim.talentOptions(h));
  ok(Sim.CLASSES.HACKER.talents.indexOf('double') < 0, 'the old double talent is gone');
  // a level-2 hacker offers only the first tier through legalMoves
  const T = scen('square', 25, [{ cls: 'HACKER', lv: 2, pieces: { STATUS: 1, ATTACK: 1 }, cell: [1, 2], perch: [1, 1] }]);
  T.wave = 0;
  ok(Sim.legalMoves(T).filter(function (m) { return m.kind === 'talent'; }).map(function (m) { return m.talent; }).join() === 'virus,toxin', 'legal talent moves for a level-2 hacker');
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
  T.roads = [['A'], ['A'], ['A']];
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
check('Heat 25 waves are 4 / 5 / 6 units (one road per wave stays)', function () {
  ok(Sim.HEATS[25].waves[2].length === 6, 'wave 3 length ' + Sim.HEATS[25].waves[2].length);
  ok(Sim.LEVERS.roadsPerWave[25] === 1, 'one road per wave at Heat 25');
  for (const l of LAYS) { const S = Sim.newRaid({ heat: 25, layout: l, seed: 4 }); ok(S.roads.every(function (r) { return r.length === 1; }), 'one road per wave ' + l); S.wave = 2; ok(Sim.wavePlan(S, 2).length === 6, 'wave plan 6'); }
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
      S.closed = H.closeAfterWave != null && w >= H.closeAfterWave ? Sim.board(l).layout.closeRoute : null;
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
      const cov = S.stacks.filter(function (s) { if (!s.cell || s.out) return false; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (cells[(s.cell[0] + dx) + ',' + (s.cell[1] + dy)]) return true; return false; });
      ok(cov.length === r.covering.length, 'covering stacks of road ' + r.road + ': ' + cov.length + ' vs ' + r.covering.length);
      ok(r.coverDmg === cov.reduce(function (a, s) { return a + (s.eff.v.ATTACK > 0 ? s.eff.v.ATTACK * Sim.LEVERS.attackDmg : Sim.LEVERS.sidearmDmg); }, 0) && r.coverWalls === cov.reduce(function (a, s) { return a + s.eff.wallMax; }, 0), 'cover numbers');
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
      addEventListener: function (t, f) { this._ev[t] = f; }, getAttribute: function () { return null; }, closest: function () { return null; } };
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
  // car placement path by click
  el('heat').value = '25'; el('layout').value = 'square'; el('credits').value = '7'; U.newRaid();
  U.applyText('bonus car'); sb.document.getElementById('bonuses').innerHTML;
  const lit = Sim.legalMoves(U.state()).find(function (q) { return q.kind === 'car' && q.cell; });
  ok(lit, 'car cell lit'); U.sel().car = true; U.cell(lit.cell[0], lit.cell[1]);
  ok(U.state().car && eq(U.state().car, lit.cell), 'car click placed the car');
  console.log('        (played ' + played.length + ' full raids by clicks; pulls: ' + played.join(' ') + ')');
});

const bad = results.filter(function (r) { return !r[1]; });
console.log('\n' + (results.length - bad.length) + '/' + results.length + ' checks passed');
process.exitCode = bad.length ? 1 : 0;
