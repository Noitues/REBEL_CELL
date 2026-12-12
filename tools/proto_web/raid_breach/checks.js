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
  ok(sq.perches.some(function (p) { return eq(p, [3, 3]); }), 'square corner roof should be a perch');
  ok(!sq.perches.some(function (p) { return eq(p, [5, 5]); }), 'inner roof is not a perch');
  ok(!sq.perches.some(function (p) { return eq(p, [0, 5]); }), 'far facing roof is not a perch');
  const L = Sim.board('L');
  ok(!L.perches.some(function (p) { return eq(p, [7, 4]); }), 'open lot is never a perch');
  ok(Sim.board('alley').perches.some(function (p) { return eq(p, [4, 5]); }), 'roof beside an alley is a perch');
  ok(!Sim.board('overpass').perches.some(function (p) { return eq(p, [0, 4]); }), 'a roof beside only the overpass has no stack cell in reach: not a perch');
  ok(Sim.board('overpass').perches.some(function (p) { return eq(p, [0, 8]); }), 'a roof beside the ramp road is a perch');
});

// ---------------------------------------------------------------- 4 alleys
check('alley rule: single-type corp units may use it, the Tank may not, the boss ignores the rule', function () {
  const B = Sim.board('alley');
  const A = Sim.routePath('alley', 'G', 'small', 'base', false);
  ok(A.some(function (c) { return B.ch(c) === ':'; }), 'small unit route should use the alley');
  for (const r of B.layout.routes) for (const m of ['base', 'detour']) ok(!Sim.routePath('alley', r.id, 'big', m, false).some(function (c) { return B.ch(c) === ':'; }), 'Tank route enters an alley');
  ok(!Sim.stepOk(B, [5, 2], [5, 3], 'big'), 'big unit may not step into the alley');
  ok(Sim.stepOk(B, [5, 2], [5, 3], 'small') && Sim.stepOk(B, [5, 2], [5, 3], 'boss'), 'small and boss may');
  const S = Sim.newRaid({ heat: 75, layout: 'alley', seed: 1 });
  const plan = Sim.wavePlan(S, 2);
  ok(plan.some(function (u) { return u.kind === 'T'; }), 'tank in H75 wave 3');
  for (const u of plan) if (u.kind === 'T') ok(!u.path.some(function (c) { return B.ch(c) === ':'; }), 'tank path in alley');
});
check('alley rule, our side: stacks may stand in alleys; a reroute piece may not', function () {
  const S = Sim.newRaid({ heat: 25, layout: 'alley', seed: 1, credits: 10 });
  const op = S.crew[0];
  Sim.applyMove(S, 'perch o1 4,5');
  ok(S.crew[0].perch && eq(S.crew[0].perch, [4, 5]), 'perch placed');
  ok(Sim.legalMoves(S).some(function (m) { return m.kind === 'stack' && eq(m.cell, [5, 5]); }), 'stack in the alley is legal');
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
  const def = [{ pieces: { DEFEND: 1 }, cell: [1, 2] }];
  const a = run(scen('square', 25, def)), b = run(scen('square', 25, def), function (u, s) { s[0].st.THORNS = { n: 2 }; });
  ok(unitAt(a.frames[1], 'u1').hp === 6 && unitAt(b.frames[1], 'u1').hp === 4, 'thorns damage');
  const sap = scen('square', 25, [{ cls: 'SAPPER', pieces: { DEFEND: 1 }, cell: [1, 2], perch: [3, 3] }]);
  sap.crew[0].perch = [1, 1];
  const c = run(sap);
  ok(unitAt(c.frames[1], 'u1').hp === 5, 'sapper buff gives THORNS 1, hp ' + unitAt(c.frames[1], 'u1').hp);
});

// ---------------------------------------------------------------- 8 stack / class rules
check('class buffs and stack numbers: GUNNER ATTACK +1, level 5 x1.5 rounded up, sit-out help +1, HP 4 + 2 per piece', function () {
  const S = scen('square', 25, [{ cls: 'GUNNER', lv: 1, pieces: { ATTACK: 2 }, cell: [1, 2], perch: [1, 1] }]);
  Sim.computeEff(S);
  ok(S.stacks[0].eff.v.ATTACK === 3 && S.stacks[0].maxHp === 8, 'gunner buff / hp');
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
  S.crew[0].talents = ['wall']; Sim.computeEff(S); ok(S.stacks[0].eff.wallMax === 6 + 3, 'wall talent');
  S.crew[0].talents = ['thorns']; Sim.computeEff(S); ok(S.stacks[0].eff.thorns === 2, 'thorns talent');
  S = scen('square', 25, [{ cls: 'HACKER', lv: 2, pieces: { STATUS: 1 }, cell: [1, 2], perch: [1, 1] }]);
  S.crew[0].talents = ['virus']; Sim.computeEff(S);
  ok(S.stacks[0].eff.kinds.join() === 'VIRUS' && S.stacks[0].eff.interval === 2, 'hacker talents');
  S = scen('square', 25, [{ cls: 'FIXER', lv: 2, pieces: { HEAL: 1 }, cell: [1, 2], perch: [1, 1] }]);
  S.crew[0].talents = ['heal', 'cure']; Sim.computeEff(S);
  ok(S.stacks[0].eff.v.HEAL === 3 && S.stacks[0].eff.cure && S.stacks[0].eff.healsWalls, 'fixer talents');
});
check('DEFEND wall blocks and must be broken; a stack with no DEFEND does not block', function () {
  const w = run(scen('square', 25, [{ pieces: { DEFEND: 1 }, cell: [1, 2] }]));
  const n = run(scen('square', 25, [{ pieces: { ATTACK: 1 }, cell: [1, 2] }]));
  const pos = function (r, t) { const u = unitAt(r.frames[t], 'u1'); return u ? u.x + ',' + u.y : 'gone'; };
  ok(pos(w, 1) === '0,2' && pos(w, 2) === '0,2', 'walled unit should still be at the entry, is at ' + pos(w, 1) + ' ' + pos(w, 2));
  ok(pos(n, 2) !== '0,2', 'ATTACK-only stack must not block');
  ok(w.frames.some(function (f) { const u = unitAt(f, 'u1'); return u && u.x === 1 && u.y === 2; }), 'unit never got through once the wall broke');
});

// ---------------------------------------------------------------- 9 stakes
check('re-place keeps damage; a broken stack is out for the raid', function () {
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
  Sim.applyMove(S, 'send'); ok(S.pulls === 3 && S.phase === 'plan' && S.hq === 17, 'wave 1: 3 pulls, got ' + S.pulls);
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
check('item 3: every layout is a clean 12 x 12 grid (every row one width, only legend characters)', function () {
  for (const l of LAYS) {
    const rows = Sim.layouts.LAYOUTS[l].rows;
    ok(rows.length === 12, l + ' has ' + rows.length + ' rows');
    rows.forEach(function (r, i) { ok(r.length === 12, l + ' row ' + i + ' is ' + r.length + ' wide: "' + r + '"'); ok(/^[.:#o IE=]+$/.test(r), l + ' row ' + i + ' has a stray character'); });
    const B = Sim.board(l); ok(B.w === 12 && B.h === 12, 'board size');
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
      out.split('\n').filter(function (q) { return /^ ?\d+  /.test(q); }).forEach(function (q) { ok(q.length === 28, 'board row is not 12 cells wide: "' + q + '"'); });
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
  const at = function (heat) { const S = scen('square', heat, wall); S.wave = 1; return Sim.playWave(S, true, only(['J'])); };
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
  const played = [];
  for (const heat of HEATS) for (const layout of LAYS) {
    el('heat').value = String(heat); el('layout').value = layout; el('seed').value = '3';
    U.newRaid();
    let S = U.state();
    ok(S.heat === heat && S.layout === layout, 'new raid ignored the selectors');
    U.applyText('bonus bot'); U.applyText('bonus boost ATTACK');
    for (const op of S.crew) { let n = 0; while (Sim.pendingTalents(op) > 0 && n++ < 3) ok(U.applyText('talent ' + op.id + ' ' + Sim.talentOptions(op)[0]), 'talent button'); }
    noBad('start');
    for (let w = 0; w < 3 && U.state().phase !== 'over'; w++) {
      el('fast').checked = (w !== 1);      // wave 2 plays the tick animation
      placeByClicks(U.state());
      U.cell(0, 0); sb.__breach.describe(3, 3); sb.__breach.describe(2, 2);
      U.send();
      let guard = 0; while (U.busy() && guard++ < 500) { const f = timers.shift(); if (!f) break; f(); noBad('anim'); }
      ok(!U.busy(), 'animation never ended');
      noBad('wave ' + (w + 1));
    }
    S = U.state(); ok(S.phase === 'over' && S.result, 'raid did not finish by clicks');
    played.push(heat + '/' + layout + ':' + S.result.pulls);
  }
  ok(errors.length === 0, 'console errors: ' + errors.join('; '));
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
