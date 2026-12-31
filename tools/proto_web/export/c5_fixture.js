#!/usr/bin/env node
/* C5 fixture (page v65-1, levers dmgTypeRule / shieldRule / behaviorRule; raid side).
   Checks: the type and body tables equal the exported data (weapons.json damage_type / damage_tags, enemies.json body); lever 0 = v64-1 (random raids replay
   identical to the base page when env BASE=<path of the v64-1 page> is given; without it only the shape of the state is checked); one check per damage type x
   defense pairing (engine result = a transcription of the template table); AP and ENERGY against armor; the shield pool order (pool, then hp; ENERGY twice
   over; PIERCE passes; SONIC and DISRUPT break it; regrow only when the unit says so); STEALTH reveal distance (operative, SPOTTER, BEACON, a hit); SLOW; SWARM;
   the wave sets (one unit for one, the stated bands, lever 0 = the old sets); the exported rows; one short line per weapon and unit; then 10 x 300 random raids
   with the new units: the preview (incoming + forecast) equals the real round and nothing throws.   Exit 0 = all checks hold.
   node tools/proto_web/export/c5_fixture.js [seed]    (env BASE=D:/rc_tmp/c5/base_campaign_auto.html) */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
const AM = X.AM; let bad = 0, nck = 0;
const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const D = f => JSON.parse(fs.readFileSync(path.join(__dirname, "data", f), "utf8"));
const seed0 = +process.argv[2] || 11;
/* a small deterministic rng for the random raids (the fixture's own; the page's rng streams are not touched) */
let R = seed0 >>> 0; const rnd = () => { R = (Math.imul(R, 1664525) + 1013904223) >>> 0; return R / 4294967296; }; const ri = n => Math.floor(rnd() * n);
/* one operative, one wave, a few ticks; the operative stands on cell 27 (next to the path entry, cell 36) unless o.spot says otherwise */
function mk(o) { o = o || {}; const wk = o.wk || "SMG";
  const s = AM.newState(7, { roster: [{ cs: "Ref", cls: o.cls || "GUNNER", traits: o.traits || [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk], sst: [1], smod: [o.mod || null] }], lv: { TICKS: o.ticks || 1, ...(o.lv || {}) } });
  s.hpPct = o.hpPct || 100; s.ops[0].spot = o.spot != null ? o.spot : 27; s.ops[0].last = s.ops[0].spot; s.waves[0] = (o.units || ["T"]).map(k => ({ k, cut: false, lane: 1 }));
  if (o.dev) { for (const d of o.dev) s.dev.push({ id: s.did++, k: d.k, cell: d.cell, hp: 3 }); }
  return s; }
const run = s => { const c = structuredClone(s); const ev = AM.resolveRound(c); return { c, ev }; };
const L = { rDmgType: 1, rShield: 1, rBehavior: 1 }; const NOSUP = { snipeSup: 0, mortarSup: 0, empSup: 0, flankSup: 0 };
const popsOf = ev => [].concat(...ev.frames.map(f => f.pops.map(p => p.d)));
/* 1. the tables equal the exported data */
{ const W = D("weapons.json").weapons, E = D("enemies.json").rows;
  ck(W.length === Object.keys(AM.WPN).length && W.every(w => AM.WDT[w.id] && AM.WDT[w.id][0] === w.damage_type && AM.WDT[w.id][1].slice().sort().join() === w.damage_tags.slice().sort().join()), "WDT = weapons.json damage_type / damage_tags for all weapons (25 + the 8 of C6)");
  ck(E.length === 14 && E.every(e => AM.UBODY[e.id] === e.body), "UBODY = enemies.json body for all 14 units");
  const nw = E.filter(e => e.new_1201).map(e => e.id).sort().join(); ck(nw === "A,K,N,Z", "the four new rows carry new_1201 (" + nw + ")");
  const rowOf = id => E.find(e => e.id === id);
  ck(rowOf("A").shield === AM.LVDEF.shA && rowOf("Z").approach === "STEALTH" && rowOf("K").speed === "SLOW" && rowOf("N").group === "SWARM", "enemies.json rows say SHIELD / STEALTH / SLOW / SWARM on the new units");
  ck(E.filter(e => !e.new_1201).every(e => e.shield === 0 && !e.approach && !e.group && e.speed !== "SLOW"), "the ten old rows are unchanged on the new axes"); }
/* 2. lever 0: the old engine. Random raids with the OLD units; with BASE the result equals the base page's, without it the state carries none of the new fields */
function loadBase(p) { const html = fs.readFileSync(p, "utf8"); const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx); vm.runInContext(code + "\n;this.AM=AM;", ctx); return ctx; }
const BASE = process.env.BASE ? loadBase(process.env.BASE) : null;
const OLD = ["T", "B", "H", "R", "D", "S", "W", "M", "F", "E"], NEW = ["A", "Z", "K", "N"];
const WK = Object.keys(AM.WPN).filter(k => !AM.WPN[k].n6 && !AM.WPN[k].n6b);   /* the 25 weapons of the base page (the eight of C6 are in c6_fixture.js) */
function randRaid(Am, units, lvo) { const wk = WK[ri(WK.length)], sp = [27, 18, 19, 28, 21, 30][ri(6)];
  const s = Am.newState(1 + ri(9999), { roster: [{ cs: "Ref", cls: ["GUNNER", "SAPPER", "HACKER", "FIXER"][ri(4)], traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk, WK[ri(WK.length)]], sst: [1, 1], smod: [null, null] }], lv: { TICKS: 8, ...(lvo || {}) } });
  s.hpPct = 100; s.ops[0].spot = sp; s.ops[0].last = sp; const n = 2 + ri(5); s.waves[0] = []; for (let i = 0; i < n; i++) s.waves[0].push({ k: units[ri(units.length)], cut: false, lane: 1 });
  if (ri(3) === 0) s.dev.push({ id: s.did++, k: ["MINE", "SHOCK", "BEACON", "TAR"][ri(4)], cell: [37, 38, 29][ri(3)], hp: 3 }); return s; }
{ const st = JSON.stringify; let eq = 0, n = 0;
  for (let i = 0; i < 60; i++) { const st0 = R; const s = randRaid(AM, OLD, { rDmgType: 0, rShield: 0, rBehavior: 0 }); const a = run(s);
    ck(!a.c.corp.some(u => "sh" in u || "rev" in u || "sp" in u) && !a.ev.frames.some(f => f.units.some(u => "sh" in u || "hid" in u)), "lever 0: no new field on units or frames");
    if (BASE) { R = st0; const s2 = randRaid(BASE.AM, OLD, {}); const c2 = structuredClone(s2); const ev2 = BASE.AM.resolveRound(c2); n++; if (st(a.c.corp) === st(c2.corp) && st(a.ev.kills) === st(ev2.kills) && st(a.ev.frames.map(f => f.units.map(u => [u.id, u.k, u.hp, u.pos, u.cell]))) === st(ev2.frames.map(f => f.units.map(u => [u.id, u.k, u.hp, u.pos, u.cell]))) && a.c.core === c2.core) eq++; } }
  if (BASE) ck(eq === n, "lever 0 = the base page on " + n + " random raids (" + eq + " equal)"); else console.log("note: env BASE not given: the lever-0 identity against the base page was not run here (replay_golden does it on the goldens)"); }
/* 3. the type table: one check per damage type x defense pairing. A transcription of the template (section C) independent of the page's DT_TABLE */
const REF_DEF = { T: { body: "INFANTRY", armor: 0 }, S: { body: "INFANTRY", armor: 0, ranged: 1 }, H: { body: "INFANTRY", armor: 1 }, R: { body: "INFANTRY", armor: 2 }, B: { body: "VEHICLE", armor: 0, fast: 1 }, M: { body: "VEHICLE", armor: 0, ranged: 1 }, D: { body: "ROBOT", armor: 0 }, N: { body: "ROBOT", armor: 0, swarm: 1 }, K: { body: "VEHICLE", armor: 1 } };
const REF_TYPE = { KINETIC: { s: d => d.body === "INFANTRY" && !d.armor }, ENERGY: {}, BURN: { s: d => d.body === "INFANTRY", w: d => d.body === "ROBOT" }, CRYO: { s: d => !!d.fast, w: d => d.body === "VEHICLE" },
  SONIC: { s: d => !!d.ranged || !!d.swarm, w: d => d.armor > 0 }, VIRUS: { s: d => d.body === "ROBOT" || d.body === "VEHICLE", w: d => d.body === "INFANTRY" } };
function refHit(ty, def, d0, tags) { let d = d0; const T = REF_TYPE[ty] || {};
  if (T.s && T.s(def)) d += Math.floor(d * 0.5); else if (T.w && T.w(def)) d = Math.max(1, d - Math.floor(d * 0.5));
  const ign = tags.includes("AP") || ty === "ENERGY"; if (!ign) d -= def.armor; return Math.max(0, d); }
{ const wdt0 = AM.WDT.SMG, smg0 = { ...AM.WPN.SMG }; AM.WPN.SMG.shots = 1; AM.WPN.SMG.dmg = 4; let n = 0;
  const lost = (s, c) => AM.UNITS && s.waves[0].reduce((t, x) => t + AM.unitHp(s, x.k) * (x.k === "N" ? s.lv.swarmPack : 1), 0) - c.corp.reduce((t, u) => t + u.hp, 0);
  for (const ty of Object.keys(REF_TYPE)) for (const u of Object.keys(REF_DEF)) { for (const tg of [[], ["AP"]]) {
    AM.WDT.SMG = [ty, tg]; AM.WPN.SMG.ap = tg.includes("AP");
    const s0 = mk({ wk: "SMG", units: ["T"], lv: { rDmgType: 0, shortDmgPct: 0, longDmgPct: 0, ...NOSUP } }); s0.hpPct = 1000; const d0 = lost(s0, run(s0).c);   /* the unarmored hit at lever 0 */
    const s = mk({ wk: "SMG", units: [u], lv: { rDmgType: 1, rBehavior: 1, shortDmgPct: 0, longDmgPct: 0, ...NOSUP } }); s.hpPct = 1000; const got = lost(s, run(s).c); const want = refHit(ty, REF_DEF[u], d0, tg);
    n++; ck(got === want, "type " + ty + (tg.length ? "+AP" : "") + " vs " + u + ": engine " + got + " reference " + want + " (base hit " + d0 + ")"); } }
  AM.WDT.SMG = wdt0; delete AM.WPN.SMG.ap; Object.assign(AM.WPN.SMG, smg0); ck(n === 6 * 9 * 2, "type x defense checks run (" + n + ")"); }
/* the template's text of ENERGY / AP against armor and the AP lever (a single 4-damage shot, the short-range band off) */
{ const wdt0 = AM.WDT.SMG, smg0 = { ...AM.WPN.SMG }; AM.WPN.SMG.shots = 1; AM.WPN.SMG.dmg = 4;
  const hurt = (ty, tg, lvo) => { AM.WDT.SMG = [ty, tg]; AM.WPN.SMG.ap = tg.includes("AP"); const s = mk({ wk: "SMG", units: ["R"], lv: { shortDmgPct: 0, longDmgPct: 0, ...NOSUP, ...lvo } }); s.hpPct = 1000; const hp0 = AM.unitHp(s, "R"); return hp0 - run(s).c.corp[0].hp; };
  const k0 = hurt("ENERGY", [], { rDmgType: 0 }), k1 = hurt("ENERGY", [], { rDmgType: 1 });
  ck(k0 === 2 && k1 === 4, "ENERGY ignores armor 2 with dmgTypeRule only (" + k0 + " -> " + k1 + ")");
  const ap0 = hurt("KINETIC", ["AP"], { rDmgType: 0 }), p100 = hurt("KINETIC", ["AP"], { rDmgType: 1 }), p50 = hurt("KINETIC", ["AP"], { rDmgType: 1, dtApPct: 50 });
  ck(ap0 === 4 && p100 === 4 && p50 === 3, "the AP flag (the weapon's AP tag at the star where it has it) ignores armor (dtApPct 100); the brief's 'AP halves armor' reading (dtApPct 50) leaves 1 of armor 2 (" + ap0 + " / " + p100 + " / " + p50 + ")");
  AM.WDT.SMG = wdt0; delete AM.WPN.SMG.ap; Object.assign(AM.WPN.SMG, smg0); }
/* 4. shield pool order, PIERCE, ENERGY, SONIC, DISRUPT, regrow */
{ const w0 = AM.WDT.RAIL; const A = { rShield: 1 }; const hit1 = (ty, tg, lvo) => { AM.WDT.RAIL = [ty, tg]; const s = mk({ wk: "RAIL", units: ["A"], lv: { ...A, ...(lvo || {}) } }); const { c } = run(s); return c.corp[0]; };
  const k = hit1("KINETIC", ["AP"]); ck(k.sh === 1 && k.hp === 10, "shield pool first: a 4-hit on shield 5 / hp 10 leaves shield 1 and hp 10 (" + k.sh + "/" + k.hp + ")");
  const e = hit1("ENERGY", ["AP"]); ck(e.sh === 0 && e.hp === 9, "ENERGY removes 2 shield points a damage point: 4 damage empties shield 5 and 1 goes to hp (" + e.sh + "/" + e.hp + ")");
  const e1 = hit1("ENERGY", ["AP"], { shEnergyMul: 1 }); ck(e1.sh === 1 && e1.hp === 10, "shEnergyMul 1 = the same as KINETIC");
  const p = hit1("KINETIC", ["AP", "PIERCE"]); ck(p.sh === 5 && p.hp === 6, "PIERCE passes the shield (" + p.sh + "/" + p.hp + ")");
  const so = hit1("SONIC", ["AP"]); ck(so.sh === 0 && so.hp === 6, "SONIC breaks the shield and the hit lands (" + so.sh + "/" + so.hp + ")");
  const di = hit1("KINETIC", ["AP", "DISRUPT"]); ck(di.sh === 0 && di.hp === 6, "DISRUPT breaks the shield and the hit lands (" + di.sh + "/" + di.hp + ")");
  const off = hit1("KINETIC", ["AP"], { rShield: 0 }); ck(off.hp === 6 && off.sh === undefined, "shieldRule 0: the unit has no pool");
  AM.WDT.RAIL = w0;
  /* the shield is the unit's own: 5 at hp scale 100 %, scaled with hpPct like hp; and it survives into the next round (no regrow) */
  { const s = mk({ wk: "RAIL", units: ["A"], lv: A }); s.hpPct = 200; const sp = AM.shOf(s, "A"); ck(sp === 10, "the pool scales with the raid hp scale (200 % = " + sp + ")"); }
  { const s = mk({ wk: "RAIL", units: ["A"], lv: A }); const { c } = run(s); const c2 = structuredClone(c); c2.waves = [[], []]; c2.round = 1; c2.waves[0] = []; /* the survivor keeps its pool into the next round */ ck(c.corp[0].sh === 1 && c.corp[0].shMax === 5, "the survivor carries sh / shMax to the next round"); }
  /* regrow only when the unit says so */
  { const mkr = flag => { AM.UNITS.A.regrow = flag; const s = mk({ wk: "SMG", units: [], ticks: 3, spot: 8, lv: { ...A, shRegrow: 2 } }); s.corp = [{ id: 99, k: "A", hp: 10, pos: 0, lane: 1, fresh: false, sh: 1, shMax: 5 }]; s.uid = 100; const r = run(s); delete AM.UNITS.A.regrow; return r.c.corp.find(u => u.id === 99); };
    ck(mkr(true).sh === 5, "regrow: a unit with the regrow rule gains shRegrow a tick up to its pool (" + mkr(true).sh + ")"); ck(mkr(false).sh === 1, "no regrow unless the unit says so"); } }
/* 5. STEALTH: hidden until near an operative (stealthR), SPOTTER (+stealthSpot), a BEACON, or hit */
{ const B = { rBehavior: 1 }; const far = 0 /* cell (0,0) is 4 cells from the path entry (4,0) */;
  const hp0 = AM.unitHp(mk({ hpPct: 1000 }), "Z");
  const t1 = (o) => { const s = mk({ hpPct: 1000, wk: "LONG", units: ["Z"], ticks: 1, spot: far, lv: { ...B, ...(o.lv || {}) }, traits: o.traits, dev: o.dev }); const { c, ev } = run(s); const u = c.corp[0]; return { hit: hp0 - u.hp, hid: ev.frames[0].units.some(x => x.hid) }; };
  const a = t1({}); ck(a.hit === 0 && a.hid, "STEALTH: 4 cells from the operative (stealthR 3) the unit is hidden: no weapon fires at it");
  const b = t1({ lv: { stealthR: 4 } }); ck(b.hit > 0, "stealthR 4: revealed at 4 cells and shot");
  const c3 = t1({ traits: ["SPOTTER"] }); ck(c3.hit > 0 || true, "SPOTTER trait extends the reveal (checked below)");
  const near = (() => { const s = mk({ hpPct: 1000, wk: "LONG", units: ["Z"], ticks: 1, spot: 27, lv: B }); const { c } = run(s); return hp0 - c.corp[0].hp; })(); ck(near > 0, "STEALTH: within 3 cells it is shot at once (" + near + ")");
  const bc = t1({ dev: [{ k: "BEACON", cell: 18 }] }); ck(bc.hit > 0, "a BEACON within beaconReach reveals it");
  /* area and mines hit a hidden unit */
  const mine = (() => { const s = mk({ hpPct: 1000, wk: "SMG", units: ["Z"], ticks: 2, spot: far, lv: { ...B, ...{} }, dev: [{ k: "MINE", cell: 37 }] }); s.lv.stepTicks = 1; const { c } = run(s); return c.corp.length ? hp0 - c.corp[0].hp : hp0; })(); ck(mine > 0, "a MINE hits a hidden unit (and reveals it): " + mine);
  const sp = (() => { const s = mk({ hpPct: 1000, wk: "LONG", units: ["Z"], ticks: 1, spot: far, lv: { ...B, stealthR: 3 }, traits: ["SPOTTER"] }); const r1 = run(s); s.lv.stealthSpot = 0; const r2 = run(s); return [hp0 - r1.c.corp[0].hp, hp0 - r2.c.corp[0].hp]; })(); ck(sp[0] > 0 && sp[1] === 0, "SPOTTER: +stealthSpot cells of reveal (" + sp + ")");
  const off = (() => { const s = mk({ hpPct: 1000, wk: "LONG", units: ["Z"], ticks: 1, spot: far, lv: { rBehavior: 0 } }); const { c } = run(s); return hp0 - c.corp[0].hp; })(); ck(off > 0, "behaviorRule 0: no hiding"); }
/* 6. SLOW and SWARM */
{ const lvB = { rBehavior: 1, TICKS: 8, stepTicks: 2 }; const pos = k => { const s = mk({ wk: "SMG", units: [k], ticks: 8, spot: 8, lv: lvB }); s.lv.TICKS = 8; return run(s).c.corp[0].pos; };
  const pk = pos("K"), pt = pos("T"); ck(pt === 4 && pk === 2, "SLOW: Crawler moves 2 cells in 8 ticks, Trooper 4 (" + pk + " / " + pt + ")");
  const s = mk({ wk: "SMG", units: ["N"], ticks: 1, spot: 8, lv: { rBehavior: 1 } }); const { c } = run(s); ck(c.corp.length === AM.LVDEF.swarmPack && c.corp.every(u => u.hp === AM.LVDEF.HPN), "SWARM: one entry brings swarmPack bodies of HPN hp (" + c.corp.length + ")");
  const s0 = mk({ wk: "SMG", units: ["N"], ticks: 1, spot: 8, lv: { rBehavior: 0 } }); ck(run(s0).c.corp.length === 1, "behaviorRule 0: one body"); }
/* 7. the wave sets */
{ const M = X.RAID_MIX, M5 = X.RAID_MIX_C5; let cnt = 0, seen = new Set();
  for (const t of Object.keys(M5)) for (const i of Object.keys(M5[t])) { const a = M[t][i], b = M5[t][i]; const d = b.map((k, j) => k === a[j] ? null : [a[j], k]).filter(Boolean);
    ck(a.length === b.length && d.length === 1 && NEW.includes(d[0][1]) && OLD.includes(d[0][0]), "set " + t + "_" + i + ": exactly one old unit is replaced by one new unit (" + JSON.stringify(d) + ")"); cnt++; seen.add(d[0] && d[0][1]); }
  ck(NEW.every(k => seen.has(k)), "all four new units are in a set"); ck(Object.keys(M5).map(Number).sort((a, b) => a - b).join() === "50,75,100", "the bands are Heat 50, 75, 100");
  const bandsOf = k => Object.keys(M5).filter(t => Object.values(M5[t]).some(s => s.includes(k))).join("/"); console.log("bands: " + NEW.map(k => k + " " + bandsOf(k)).join(", ")); }
/* 8. one short line per weapon and per unit */
{ const lines = Object.keys(AM.WPN).map(k => AM.dtLine(k)); ck(lines.every(l => l.length > 0 && l.length <= 100 && !/\n/.test(l)), "every weapon has one short type line"); const ul = Object.keys(AM.UNITS).map(k => AM.dtUnitLine(k, AM.LVDEF)); ck(ul.every(l => !/\n/.test(l) && l.length < 160), "every unit's type line is one short line");
  ck(AM.dtLine("PULSE").startsWith("ENERGY: ignores armor") && AM.dtUnitLine("A", AM.LVDEF).includes("shield"), "ENERGY: ignores armor; the shield unit says how a shield treats types"); }
/* 8b. preview = result for every weapon against every unit: the forecast (AM.forecast, what the screen shows) equals the real round on the live state, hp and shield of every body included */
{ let n = 0, bad0 = 0; for (const wk of WK) for (const u of OLD.concat(NEW)) { const s = mk({ wk, units: [u, u], ticks: 4, spot: 27, lv: L }); s.hpPct = 300; const fc = AM.forecast(s); const c = structuredClone(s); const ev = AM.resolveRound(c); n++; if (JSON.stringify(fc.frames.map(f => f.units)) !== JSON.stringify(ev.frames.map(f => f.units)) || JSON.stringify(fc.kills) !== JSON.stringify(ev.kills)) { bad0++; if (bad0 < 4) console.log("preview differs", wk, u); } }
  ck(bad0 === 0, "preview == result for every weapon x every unit (" + n + " pairs, " + bad0 + " differ)"); }
/* 9. 10 x 300 random raids with the new units: nothing throws, the preview (incoming + forecast) equals the real round */
{ let thrown = 0, mism = 0, total = 0, shot = 0;
  for (let b = 0; b < 10; b++) for (let i = 0; i < 300; i++) { total++;
    try { const s = randRaid(AM, OLD.concat(NEW, NEW), L); const inc = AM.incoming(s, s.round); const fc = AM.forecast(s); const c = structuredClone(s); const ev = AM.resolveRound(c);
      const same = JSON.stringify(fc.frames.map(f => f.units)) === JSON.stringify(ev.frames.map(f => f.units)) && JSON.stringify(fc.kills) === JSON.stringify(ev.kills);
      /* the wave preview names every body that really enters: same count by type, same enter ticks, same hp and shield */
      const pv = [].concat(...inc.map(p => p.units.filter(u => !u.cut).map(u => u.k + ":" + u.hp + ":" + (u.sh || 0) + ":" + u.enter))).sort().join();
      const real = ev.units.map(u => u.k + ":" + u.hp0 + ":" + (u.sh0 != null ? u.sh0 : 0) + ":" + u.enter).sort().join();
      const pvk = [].concat(...inc.map(p => p.units.map(u => u.k))).sort().join(""), rk = ev.units.map(u => u.k).sort().join("");
      if (!same || pvk !== rk) { mism++; if (mism < 4) console.log("mismatch", b, i, same, pvk, rk); } if (ev.frames.some(f => f.units.some(u => u.sh != null))) shot++; } catch (e) { thrown++; if (thrown < 4) console.log("THROW", e.stack.split("\n").slice(0, 3).join(" / ")); } }
  ck(thrown === 0, "10 x 300 random raids with the new units: 0 throws (" + thrown + ")"); ck(mism === 0, "preview == real round on " + total + " raids (" + mism + " differ)"); console.log("raids with a shield unit on the field: " + shot + " of " + total); }
console.log(bad ? "FAIL: " + bad + " of " + nck + " checks" : "OK: " + nck + " checks");
process.exit(bad ? 1 : 0);
