#!/usr/bin/env node
/* C6b fixture (page v73-1, master lever weaponC6b -> raid lever rWeapon6b; raid side).
   The two raid weapons C6 left out: the Micro-Missile Pod (POD, SPLIT) and the Strike Marker (ORBIT, DELAYED).
   Checks: the page tables equal the exported rows (after the export); lever 0 = the base page (random raids with the old weapons replay identical when env
   BASE=<path of the v72-1 page> is given, default D:/rc_tmp/c6b/base_campaign_auto.html; the weapon shop of the same seed is the same list and holds neither
   weapon); SPLIT never puts two missiles of one salvo on one unit, picks the nearest units first, loses a spare missile, and the pod is strong vs a flying unit;
   DELAYED lands on the marked cell exactly beaconDelay ticks after the mark, hits a unit that walked in and misses one that walked out, never retargets, holds
   one charge at a time, picks the cell the scout says holds the most corp hp (ties: lowest cell id); the charge survives a round end, a save / load and the
   loss of its carrier; the forecast equals the real round on 200 seeded raids (single rounds and a second round with a charge pending); determinism.
   Exit 0 = all checks hold.   node tools/proto_web/export/c6b_fixture.js [seed] */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
const AM = X.AM; let bad = 0, nck = 0;
const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const D = f => JSON.parse(fs.readFileSync(path.join(__dirname, "data", f), "utf8"));
const seed0 = +process.argv[2] || 11;
let R = seed0 >>> 0; const rnd = () => { R = (Math.imul(R, 1664525) + 1013904223) >>> 0; return R / 4294967296; }; const ri = n => Math.floor(rnd() * n);
const NEW = ["POD", "ORBIT"];
const UN = ["T", "B", "H", "R", "D", "S", "W", "M", "F", "E", "A", "Z", "K", "N"];
const L6B = { rDmgType: 1, rShield: 1, rBehavior: 1, rWeapon6: 1, rWeapon6b: 1 };
const UNARM = ["T", "S", "D"];
const NOSUP = { snipeSup: 0, mortarSup: 0, empSup: 0, flankSup: 0 };
const st = JSON.stringify;
function mk(o) { o = o || {}; const wk = o.wk || "SMG";
  const s = AM.newState(o.seed || 7, { roster: [{ cs: "Ref", cls: o.cls || "GUNNER", traits: o.traits || [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk], sst: [o.st || 1], smod: [null] }], lv: { TICKS: o.ticks || 8, ...L6B, ...NOSUP, ...(o.lv || {}) } });
  s.hpPct = o.hpPct || 100; s.ops[0].spot = o.spot != null ? o.spot : 27; s.ops[0].last = s.ops[0].spot; s.waves[0] = (o.units || ["T"]).map(k => ({ k, cut: false, lane: 1 }));
  return s; }
const run = s => { const c = structuredClone(s); const ev = AM.resolveRound(c); return { c, ev }; };
const W = D("weapons.json").weapons, WI = Object.fromEntries(W.map(w => [w.id, w]));
/* 1. the tables equal the exported data (needs the export of this build; skipped with a note before it) */
if (WI.POD && WI.ORBIT) {
  ck(W.length === 35, "35 weapon rows (25 + 8 + 2): " + W.length);
  ck(W.every(w => AM.WDT[w.id] && AM.WDT[w.id][0] === w.damage_type && AM.WDT[w.id][1].slice().sort().join() === w.damage_tags.slice().sort().join()), "WDT = weapons.json damage_type / damage_tags for all weapons");
  ck(W.filter(w => AM.WPN[w.id].n6b).map(w => w.id).sort().join() === "ORBIT,POD" && NEW.every(k => WI[k].new_1201 === true), "the two new rows carry new_1201");
  ck(WI.POD.damage_tags.includes("SPLIT") && WI.POD.damage_tags.includes("EXPLOSIVE") && WI.ORBIT.damage_tags.includes("DELAYED") && WI.ORBIT.damage_tags.includes("EXPLOSIVE"), "damage tags: POD EXPLOSIVE + SPLIT, ORBIT EXPLOSIVE + DELAYED");
  ck(WI.POD.strong_vs.includes("FLYING") && WI.POD.strong_vs.includes("FAST"), "POD strong_vs FLYING (through the existing skeet bonus): " + WI.POD.strong_vs);
  ck(NEW.every(k => WI[k].family.join() === "BLAST" && WI[k].object_type === "WEAPON" && WI[k].scope === "RAID" && WI[k].damage_type === "KINETIC"), "every new row has family BLAST (as the Mortar Tube), KINETIC type");
} else console.log("note: weapons.json has no POD / ORBIT yet (the export of v73-1 was not run): the table checks were skipped");
ck(NEW.every(k => AM.WPN[k].n6b && AM.WPN[k].new_1201 && AM.WPN[k].tx.length <= 300 && !/\n/.test(AM.WPN[k].tx)), "both rows are n6b + new_1201 with a one-line tooltip");
ck(Object.keys(AM.WPN).filter(q => AM.WPN[q].split).join() === "POD" && Object.keys(AM.WPN).filter(q => AM.WPN[q].orbit).join() === "ORBIT", "one weapon each for the effects SPLIT and DELAYED");
ck(AM.ROLE_TAB.W.POD.join() === "BOMBARD" && AM.ROLE_TAB.W.ORBIT.join() === "BOMBARD", "roles: both BOMBARD (no new role)");
ck(AM.LVDEF.rWeapon6b === 0 && AM.LVDEF.podMissiles === 3 && AM.LVDEF.beaconDelay === 3 && AM.LVDEF.beaconRadius === 1, "raid levers rWeapon6b 0, podMissiles 3, beaconDelay 3, beaconRadius 1");
{ const lv = D("levers.json"); const rows = lv.levers || lv.rows || lv; const has = id => JSON.stringify(rows).includes('"' + id + '"'); if (has("weaponC6b")) ck(["podMissiles", "beaconDelay", "beaconRadius", "rWeapon6b"].every(has), "levers.json holds the four raid levers"); else console.log("note: levers.json has no weaponC6b yet (before the export)"); }
/* 2. lever 0 = the base page */
const BASEP = process.env.BASE || "D:/rc_tmp/c6b/base_campaign_auto.html";
function loadBase(p) { const html = fs.readFileSync(p, "utf8"); const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx); vm.runInContext(code + "\n;this.AM=AM;this.CL=CL;", ctx); return ctx; }
const BASE = fs.existsSync(BASEP) ? loadBase(BASEP) : null;
const OLD = Object.keys(AM.WPN).filter(k => !AM.WPN[k].n6b);
function randRaid(Am, wks, lvo, units) { const wk = wks[ri(wks.length)], sp = [27, 18, 19, 28, 21, 30][ri(6)];
  const s = Am.newState(1 + ri(9999), { roster: [{ cs: "Ref", cls: ["GUNNER", "SAPPER", "HACKER", "FIXER"][ri(4)], traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk, wks[ri(wks.length)]], sst: [1, 1], smod: [null, null] }], lv: { TICKS: 8, ...(lvo || {}) } });
  s.hpPct = 100; s.ops[0].spot = sp; s.ops[0].last = sp; const n = 2 + ri(5); s.waves[0] = []; for (let i = 0; i < n; i++) s.waves[0].push({ k: units[ri(units.length)], cut: false, lane: 1 });
  if (ri(3) === 0) s.dev.push({ id: s.did++, k: ["MINE", "SHOCK", "BEACON", "TAR"][ri(4)], cell: [37, 38, 29][ri(3)], hp: 3 }); return s; }
{ let eq = 0, n = 0;
  for (let i = 0; i < 60; i++) { const st0 = R; const lo = { rDmgType: i % 2, rShield: i % 2, rBehavior: i % 2, rWeapon6: i % 3 ? 1 : 0, rWeapon6b: 0 }; const s = randRaid(AM, OLD, lo, UN.filter(u => !["A", "Z", "K", "N"].includes(u) || i % 2));
    const a = run(s);
    ck(a.c.orb === undefined && a.ev.strikes === undefined && !a.ev.frames.some(f => f.orb), "lever 0, old weapons: no charge state anywhere");
    if (BASE) { R = st0; const lo2 = { rDmgType: i % 2, rShield: i % 2, rBehavior: i % 2, rWeapon6: i % 3 ? 1 : 0 }; const s2 = randRaid(BASE.AM, OLD, lo2, UN.filter(u => !["A", "Z", "K", "N"].includes(u) || i % 2)); const c2 = structuredClone(s2); const ev2 = BASE.AM.resolveRound(c2); n++;
      if (st(a.c.corp) === st(c2.corp) && st(a.ev.kills) === st(ev2.kills) && st(a.ev.frames.map(f => f.units)) === st(ev2.frames.map(f => f.units)) && a.c.core === c2.core) eq++; } }
  if (BASE) ck(eq === n, "lever 0 = the base page on " + n + " random raids (" + eq + " equal)"); else console.log("note: BASE page not found: the lever-0 identity against the base page was not run");
  let same = 0, tot = 0, leak = 0; for (let sd = 1; sd <= 60; sd++) { const ro = { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["SMG"], sst: [1], smod: [null] }], lv: { rWeapon6: 1 } }; const a = AM.newState(sd, ro); tot++;
    if (a.shop.some(k => k && AM.WPN[k].n6b)) leak++; if (BASE) { const b = BASE.AM.newState(sd, ro); if (st(a.shop) === st(b.shop) && st(a.mshop) === st(b.mshop) && st(a.dshop) === st(b.dshop)) same++; } }
  ck(leak === 0, "lever 0: no new weapon in any of 60 raid shops"); if (BASE) ck(same === tot, "lever 0: the raid shop of the same seed is the same list (" + same + " of " + tot + ")");
  /* the campaign side: the lever only reaches the raid through wsLv; the weapon pools hold neither weapon at 0 */
  { const CL = X.CL; const sv = CL.weaponC6b; CL.weaponC6b = 0; const o0 = X.wsLv ? X.wsLv({ crew: [], kit: {}, cell: { fx: {} } }) : null; CL.weaponC6b = sv; if (o0) ck(!o0.rWeapon6b, "wsLv at weaponC6b 0 sets no rWeapon6b"); } }
/* 3. SPLIT: the pod */
{ ck(AM.WPN.POD.shots === 1 && AM.opCalc(mk({ wk: "POD" }), mk({ wk: "POD" }).ops[0]).list[0].split === 3, "the pod fires one salvo of podMissiles (3) missiles a tick");
  let salvos = 0, dup = 0, near = 0, nearBad = 0, spare = 0, spareBad = 0;
  for (let i = 0; i < 60; i++) { const n = 1 + ri(7); const units = []; for (let q = 0; q < n; q++) units.push((i % 2 ? UNARM : ["T", "T", "H", "R", "D", "S", "B"])[ri(i % 2 ? 3 : 7)]);
    const s = mk({ wk: "POD", units, spot: [27, 18, 19, 28, 21, 30][ri(6)], seed: 1 + ri(999), st: 1 + ri(3), lv: { podMissiles: 1 + ri(4) } }); const g = AM.GR(s); const o = s.ops[0]; const ac = AM.opCalc(s, o).list[0];
    const { ev } = run(s);
    ev.frames.forEach((f, ix) => { const ids = f.pops.map(p => p.id); if (!ids.length) return; salvos++; if (new Set(ids).size !== ids.length) dup++;
      if (i % 2 && ix >= 1 && ev.frames[ix].queued === ev.frames[ix - 1].queued) { const prev = ev.frames[ix - 1].units.filter(u => !u.hid && AM.inShape(g, ac.cell, u.cell, ac.rng, ac.shape || null)).sort((a, b) => g.cheb(ac.cell, a.cell) - g.cheb(ac.cell, b.cell) || a.id - b.id);
        const want = prev.slice(0, s.lv.podMissiles).map(u => u.id).sort((a, b) => a - b), got = ids.slice().sort((a, b) => a - b); near++;
        /* a unit that died in the same tick of an earlier missile is not a problem: each hit is on its own unit; hits are on the nearest ones */
        if (st(want) !== st(got)) nearBad++;
        if (prev.length < s.lv.podMissiles) { spare++; if (ids.length > prev.length) spareBad++; } } }); }
  ck(salvos > 100 && dup === 0, "SPLIT: no unit takes two missiles of one salvo (" + salvos + " salvos, " + dup + " doubled)");
  ck(near > 60 && nearBad === 0, "SPLIT: the missiles go to the nearest units first, ties by unit id; a missile on an armored unit may do 0 (armor cuts it) so this runs on unarmored units (" + near + " salvos, " + nearBad + " off)");
  ck(spare > 0 && spareBad === 0, "SPLIT: with fewer targets than missiles the spare ones are lost (" + spare + " salvos, " + spareBad + " stacked)");
  /* strong vs FLYING: the existing skeet bonus, +2 a missile on a Drone (air) and a Bike (fast); none on a Turret-like infantry */
  const dm = (u, wk, lvx) => { const s = mk({ wk, units: [u], ticks: 3, lv: { ...(lvx || {}) } }); const { ev } = run(s); const p = ev.frames.flatMap(f => f.pops)[0]; return p ? p.d : 0; };
  const dDrone = dm("D", "POD"), dDroneNo = dm("D", "SMG", {}), dT = dm("T", "POD");
  ck(dDrone === 1 + 2, "the pod hits a Drone for dmg 1 + the existing skeet +2 = 3 (got " + dDrone + ")"); ck(dT === 1 && dDroneNo === 1, "no bonus on infantry (" + dT + "), none for a gun (" + dDroneNo + ")"); }
/* 4. DELAYED: the strike marker */
const orbOf = s => { const o = s.ops[0]; return AM.opCalc(s, o).list[0]; };
function scoutCell(s, delay, t) { const c = structuredClone(s); c.noOrb = 1; const sc = AM.resolveRound(c); const fr = sc.frames[Math.max(1, Math.min(t + delay - 1, s.lv.TICKS)) - 1]; const a = orbOf(s), g = AM.GR(s); const hp = {};
  for (const u of fr.units) if (AM.inShape(g, a.cell, u.cell, a.rng, a.shape || null)) hp[u.cell] = (hp[u.cell] || 0) + u.hp; let bc = null; for (const c2 of Object.keys(hp).map(Number).sort((x, y) => x - y)) if (bc === null || hp[c2] > hp[bc]) bc = c2; return bc; }
{ let marks = 0, tgtBad = 0, timeBad = 0, hitBad = 0, walkIn = 0, walkOut = 0, retBad = 0, oneBad = 0, lands = 0, countBad = 0;
  for (let i = 0; i < 80; i++) { const n = 2 + ri(6); const units = []; for (let q = 0; q < n; q++) units.push(["T", "T", "H", "R", "D", "S", "B", "M"][ri(8)]);
    const delay = 1 + ri(4), rad = ri(3); const s = mk({ wk: "ORBIT", units, spot: [27, 18, 19, 28, 21, 30][ri(6)], seed: 1 + ri(999), st: 1 + ri(2), lv: { beaconDelay: delay, beaconRadius: rad } }); const g = AM.GR(s);
    const { ev } = run(s); const F = ev.frames; const a = orbOf(s); const dmg = a.dmg;
    /* the marks, from the frames: a charge is new when its (cell, left) shows left == delay */
    let mark = null; const orbAt = t => (F[t - 1] && F[t - 1].orb) || [];
    for (let t = 1; t <= F.length; t++) { const o = orbAt(t); if (o.length > 1) oneBad++; for (const c of o) { if (c.left === delay) { /* a mark of tick t */
          marks++; const want = scoutCell(s, delay, t); if (t === 1 && want !== c.cell) tgtBad++;
          /* never retargets: the same cell at left delay-1 ... 1 on the following frames; it lands at t + delay */
          for (let k = 1; k < delay; k++) { const q = orbAt(t + k).find(x => x.cell === c.cell && x.left === delay - k); if (t + k <= F.length && !q && !(ev.strikes || []).some(x => x.t === t + k)) retBad++; }
          const land = (ev.strikes || []).find(x => x.t === t + delay && x.cell === c.cell);
          if (t + delay <= F.length) { if (!land) timeBad++; else { lands++;
              /* the units at the cell and its neighbours at the strike (the frame before the tick) are the ones hit; the strike hits whoever stands there NOW */
              const prev = F[t + delay - 2] ? F[t + delay - 2].units : F[0].units; const at = u => g.cheb(c.cell, u.cell) <= rad;
              const inNow = prev.filter(at).map(u => u.id); const hitIds = F[t + delay - 1].pops.map(p => p.id);
              if (inNow.some(id => !hitIds.includes(id) && UNARM.includes(prev.find(u => u.id === id).k))) hitBad++;
              const atMark = (F[t - 1].units).filter(at).map(u => u.id); if (atMark.some(id => !inNow.includes(id) && prev.some(u => u.id === id) )) walkOut++; if (inNow.some(id => !atMark.includes(id))) walkIn++; } } } } } }
  ck(marks > 150 && lands > 100, "DELAYED: marks and strikes happen (" + marks + " marks, " + lands + " landed)");
  ck(timeBad === 0, "DELAYED: every charge lands exactly beaconDelay ticks after its mark, on the marked cell (" + timeBad + " off)");
  ck(retBad === 0, "DELAYED: a charge never retargets (" + retBad + " moved)");
  ck(oneBad === 0, "DELAYED: one charge at a time per beacon (" + oneBad + " frames with two)");
  ck(tgtBad === 0, "DELAYED: the first mark is the cell the scout says holds the most corp hp at the strike (ties: lowest cell id) (" + tgtBad + " off)");
  ck(hitBad === 0, "DELAYED: every unit standing in the cell or its neighbors at the strike is hit (" + hitBad + " missed)");
  ck(walkIn > 0 && walkOut > 0, "DELAYED: units that walked in were hit and units that walked out were missed in this set (" + walkIn + " in, " + walkOut + " out)"); }
/* the strike hits a unit that walked in and misses one that walked out: one crafted raid, the numbers read from the frames */
{ const s = mk({ wk: "ORBIT", units: ["T", "T", "T"], lv: { beaconDelay: 3, beaconRadius: 0 } }); const { ev } = run(s); const F = ev.frames;
  const m = F.findIndex(f => f.orb && f.orb.length) + 1; const c = F[m - 1].orb[0].cell; const land = ev.strikes[0];
  ck(land.t === m + 3 && land.cell === c, "crafted: the first charge lands " + 3 + " ticks after its mark (mark tick " + m + ", strike " + land.t + ")");
  const prev = F[land.t - 2].units; const there = prev.filter(u => u.cell === c).map(u => u.id), away = prev.filter(u => u.cell !== c).map(u => u.id); const hitIds = F[land.t - 1].pops.map(p => p.id);
  ck(there.length && there.every(id => hitIds.includes(id)) && away.every(id => !hitIds.includes(id)), "crafted: radius 0 hits exactly the units on the cell at the strike (" + there + " hit, " + away + " untouched)"); }
/* ties: two cells with the same hp: the lower cell id is marked (a unit group split over two cells at equal hp) */
{ let tie = 0, tieBad = 0; for (let i = 0; i < 120; i++) { const units = []; const n = 2 + ri(4); for (let q = 0; q < n; q++) units.push("T"); const s = mk({ wk: "ORBIT", units, spot: [27, 18, 19, 28, 21, 30][ri(6)], seed: 1 + ri(999), lv: { beaconDelay: 1 + ri(3), beaconRadius: 0 } });
    const c = structuredClone(s); c.noOrb = 1; const sc = AM.resolveRound(c); const a = orbOf(s), g = AM.GR(s); const d = s.lv.beaconDelay; const fr = sc.frames[Math.max(1, Math.min(1 + d - 1, s.lv.TICKS)) - 1]; const hp = {};
    for (const u of fr.units) if (AM.inShape(g, a.cell, u.cell, a.rng, a.shape || null)) hp[u.cell] = (hp[u.cell] || 0) + u.hp; const mx = Math.max(0, ...Object.values(hp)); const cells = Object.keys(hp).map(Number).filter(q => hp[q] === mx).sort((x, y) => x - y);
    if (cells.length > 1) { tie++; const { ev } = run(s); const f1 = ev.frames[0].orb; if (!f1 || f1[0].cell !== cells[0]) tieBad++; } }
  ck(tieBad === 0, "ties go to the lowest cell id (" + tie + " tied cases, " + tieBad + " off)"); }
/* a charge across a round end, a save / load and the loss of its carrier */
{ let carried = 0, carBad = 0, saveBad = 0, goneBad = 0, fcBad = 0, preBad = 0;
  for (let i = 0; i < 40; i++) { const n = 3 + ri(4); const units = []; for (let q = 0; q < n; q++) units.push(["T", "T", "H", "R", "S"][ri(5)]);
    const s = mk({ wk: "ORBIT", units, spot: [27, 18, 19, 28][ri(4)], seed: 1 + ri(999), ticks: 2, lv: { beaconDelay: 3, beaconRadius: 1 } }); s.waves[1] = units.map(k => ({ k, cut: false, lane: 1 }));
    const f1 = AM.forecast(s); const r1 = structuredClone(s); const ev1 = AM.resolveRound(r1); if (st(f1.frames) !== st(ev1.frames)) preBad++;
    if (!r1.orb || r1.orb.length !== 1 || r1.orb[0].left !== 2) { carBad++; continue; } carried++;
    const pend = r1.orb[0]; if (r1.phase !== "plan" || r1.result) continue;
    /* save / load: the state through JSON */
    const loaded = JSON.parse(st(r1)); ck(st(loaded.orb) === st(r1.orb), "the pending charge is plain data: it survives JSON");
    const fa = AM.forecast(r1), fb = AM.forecast(loaded); if (st(fa.frames) !== st(fb.frames) || st(fa.kills) !== st(fb.kills)) saveBad++;
    const ra = structuredClone(r1), rb = JSON.parse(st(r1)); const eva = AM.resolveRound(ra), evb = AM.resolveRound(rb); if (st(eva.frames) !== st(evb.frames) || st(ra.corp) !== st(rb.corp)) saveBad++;
    if (st(fa.frames) !== st(eva.frames)) fcBad++;
    /* the carrier is gone: the strike still lands, on the marked cell, at tick 2 of round 2 */
    const rc = structuredClone(r1); rc.ops[0].spot = null; const evc = AM.resolveRound(rc); const sk = (evc.strikes || [])[0]; if (!sk || sk.t !== 2 || sk.cell !== pend.cell) goneBad++;
    const fc = AM.forecast(Object.assign(structuredClone(r1), {})); if (!fc.strikes || fc.strikes[0].t !== 2) fcBad++; }
  ck(carried > 25, "a charge marked on the last tick of a round is carried into the next (" + carried + " of 40, " + carBad + " not)");
  ck(preBad === 0, "round 1 with a charge being laid: forecast = real round (" + preBad + " off)");
  ck(saveBad === 0, "a save / load with a charge pending changes nothing (" + saveBad + " off)");
  ck(goneBad === 0, "the carrier is gone before the strike: the strike still lands on the marked cell at the exact tick (" + goneBad + " off)");
  ck(fcBad === 0, "round 2 with a charge pending: forecast = real round and shows the strike (" + fcBad + " off)"); }
/* 5. forecast = result on 200 seeded raids with each weapon equipped, determinism, no throw */
{ let thrown = 0, eq = 0, n = 0, detBad = 0, withState = 0;
  for (const wk of NEW) for (let i = 0; i < 100; i++) { const st0 = R; const s = randRaid(AM, [wk, "SMG", "GL", "TESLA", "EMP"], { ...L6B }, UN);
    try { const f = AM.forecast(s); const a = run(s); n++; if (st(f.frames) === st(a.ev.frames) && st(f.kills) === st(a.ev.kills) && f.coreTo === a.ev.coreTo) eq++; if (wk === "ORBIT" ? (a.ev.strikes || a.ev.frames.some(f => f.orb)) : a.ev.frames.some(f => f.pops.length)) withState++;
      const b = run(s); if (st(a.ev) !== st(b.ev) || st(a.c) !== st(b.c)) detBad++; } catch (e) { thrown++; console.log("throw", wk, e.message.slice(0, 100)); } }
  ck(thrown === 0, "no throw on 200 raids with a new weapon in the crew"); ck(eq === n && n === 200, "forecast = real round on " + n + " seeded raids with a new weapon (" + eq + " equal)"); ck(detBad === 0, "determinism: the same state resolves to the same stream twice (" + detBad + " differ)"); ck(withState > 60, "the weapons act in the random raids (" + withState + " of 200)"); }
console.log(nck + " checks, " + bad + " failed");
process.exit(bad ? 1 : 0);
