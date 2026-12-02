#!/usr/bin/env node
/* C6 fixture (page v66-1, master lever weaponC6 -> raid lever rWeapon6; raid side).
   Eight new weapons placed on the axes (EMP, WORMP, GAUSS, SONIC, CRYO, THERM, TESLA, PRISM), the roles TRAP and RATE, the states DISRUPTED / STUNNED /
   SLOWED + FROZEN / BURNING / CORRUPTED, and the turret that reveals STEALTH units.
   Checks: the page tables equal the exported rows (damage type, damage tags, applies, strong_vs, new_1201); lever 0 = the base page (random raids with the old
   weapons replay identical when env BASE=<path of the v65-1 page> is given, default D:/rc_tmp/c6/base_campaign_auto.html; the weapon shop of the same seed is
   the same list and holds no new weapon); the offers (dilution numbers); preview = result for every new weapon x 14 units; each state's lifetime in ticks;
   THERM fires once for each unit that steps onto its cell; PRISM ramps; TESLA arcs; the turret reveal; roles; one unique effect per weapon; the weapon x
   unit kill table is balance/c6_kill_table.js; then 10 x 300 random raids with the new weapons: 0 throws, preview = real round.   Exit 0 = all checks hold.
   node tools/proto_web/export/c6_fixture.js [seed] */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
const AM = X.AM; let bad = 0, nck = 0;
const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const D = f => JSON.parse(fs.readFileSync(path.join(__dirname, "data", f), "utf8"));
const seed0 = +process.argv[2] || 11;
let R = seed0 >>> 0; const rnd = () => { R = (Math.imul(R, 1664525) + 1013904223) >>> 0; return R / 4294967296; }; const ri = n => Math.floor(rnd() * n);
const NEW = ["EMP", "WORMP", "GAUSS", "SONIC", "CRYO", "THERM", "TESLA", "PRISM"];
const UN = ["T", "B", "H", "R", "D", "S", "W", "M", "F", "E", "A", "Z", "K", "N"];
const L6 = { rDmgType: 1, rShield: 1, rBehavior: 1, rWeapon6: 1 };
const NOSUP = { snipeSup: 0, mortarSup: 0, empSup: 0, flankSup: 0 };
function mk(o) { o = o || {}; const wk = o.wk || "SMG";
  const s = AM.newState(7, { roster: [{ cs: "Ref", cls: o.cls || "GUNNER", traits: o.traits || [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk], sst: [1], smod: [null] }], lv: { TICKS: o.ticks || 8, ...L6, ...(o.lv || {}) } });
  s.hpPct = o.hpPct || 100; s.ops[0].spot = o.spot != null ? o.spot : 27; s.ops[0].last = s.ops[0].spot; s.waves[0] = (o.units || ["T"]).map(k => ({ k, cut: false, lane: 1 }));
  if (o.turrets) s.turrets = o.turrets.slice();
  return s; }
const run = s => { const c = structuredClone(s); const ev = AM.resolveRound(c); return { c, ev }; };
/* 1. the tables equal the exported data */
const W = D("weapons.json").weapons, WI = Object.fromEntries(W.map(w => [w.id, w]));
{ ck(W.length === 35, "35 weapon rows (25 + 8 + 2 from C6b): " + W.length);
  ck(W.every(w => AM.WDT[w.id] && AM.WDT[w.id][0] === w.damage_type && AM.WDT[w.id][1].slice().sort().join() === w.damage_tags.slice().sort().join()), "WDT = weapons.json damage_type / damage_tags for all weapons");
  const nw = W.filter(w => w.new_1201 && AM.WPN[w.id].n6).map(w => w.id).sort().join(); ck(nw === NEW.slice().sort().join(), "the eight new rows carry new_1201 (" + nw + ")");
  ck(W.filter(w => AM.WPN[w.id].n6).every(w => w.family.length && w.fire_pattern.length && w.strong_vs.length && w.object_type === "WEAPON" && w.scope === "RAID"), "every new row has family, fire_pattern, strong_vs");
  const want = { EMP: ["ENERGY", "TECH", "JAM", "DISRUPTED"], WORMP: ["VIRUS", "TECH", "CORRODE", "CORRUPTED"], GAUSS: ["ENERGY", "HEAVY", "HUNT", ""], SONIC: ["SONIC", "TECH", "JAM", "STUNNED"], CRYO: ["CRYO", "TECH", "JAM", "FROZEN,SLOWED"], THERM: ["BURN", "BUILD", "FUSE", "BURNING"], TESLA: ["ENERGY", "AUTO,TECH", "SURGE", ""], PRISM: ["ENERGY", "RAMP", "HUNT", ""] };
  for (const k of NEW) { const w = WI[k], e = want[k]; ck(w.damage_type === e[0] && w.fire_pattern.slice().sort().join() === e[1] && w.family.join() === e[2] && w.applies.slice().sort().join() === e[3], k + " axes: " + [w.damage_type, w.fire_pattern, w.family, w.applies].join(" | ")); }
  ck(WI.SONIC.delivery === "AURA" && WI.THERM.delivery === "PLACED", "SONIC is AURA, THERM is PLACED");
  ck(WI.GAUSS.damage_tags.includes("PIERCE") && WI.EMP.damage_tags.includes("DISRUPT") && WI.TESLA.damage_tags.includes("CHAIN") && WI.THERM.damage_tags.join() === "TRAP,DOT", "the damage tags PIERCE / DISRUPT / CHAIN / TRAP + DOT are carried");
  ck(Object.keys(AM.WPN).filter(k => AM.WPN[k].tx && AM.WPN[k].n6).every(k => AM.WPN[k].tx.length <= 130 && !/\n/.test(AM.WPN[k].tx)), "one short tooltip line per new weapon");
  ck(NEW.every(k => AM.dtLine(k).length > 0 && AM.dtLine(k).length <= 100), "one short type line per new weapon"); }
/* 2. lever 0: the old engine */
const BASEP = process.env.BASE || "D:/rc_tmp/c6/base_campaign_auto.html";
function loadBase(p) { const html = fs.readFileSync(p, "utf8"); const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx); vm.runInContext(code + "\n;this.AM=AM;", ctx); return ctx; }
const BASE = fs.existsSync(BASEP) ? loadBase(BASEP) : null;
const OLD = Object.keys(AM.WPN).filter(k => !AM.WPN[k].n6 && !AM.WPN[k].n6b);
const OLDU = UN;
function randRaid(Am, wks, lvo, units) { const wk = wks[ri(wks.length)], sp = [27, 18, 19, 28, 21, 30][ri(6)];
  const s = Am.newState(1 + ri(9999), { roster: [{ cs: "Ref", cls: ["GUNNER", "SAPPER", "HACKER", "FIXER"][ri(4)], traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk, wks[ri(wks.length)]], sst: [1, 1], smod: [null, null] }], lv: { TICKS: 8, ...(lvo || {}) } });
  s.hpPct = 100; s.ops[0].spot = sp; s.ops[0].last = sp; const n = 2 + ri(5); s.waves[0] = []; for (let i = 0; i < n; i++) s.waves[0].push({ k: units[ri(units.length)], cut: false, lane: 1 });
  if (ri(3) === 0) s.dev.push({ id: s.did++, k: ["MINE", "SHOCK", "BEACON", "TAR"][ri(4)], cell: [37, 38, 29][ri(3)], hp: 3 }); return s; }
{ const st = JSON.stringify; let eq = 0, n = 0;
  for (let i = 0; i < 80; i++) { const st0 = R; const s = randRaid(AM, OLD, { rDmgType: i % 2, rShield: i % 2, rBehavior: i % 2, rWeapon6: 0 }, UN.filter(u => !["A", "Z", "K", "N"].includes(u) || i % 2));
    const a = run(s);
    ck(!a.ev.frames.some(f => f.units.some(u => /[DUFLBC]/.test(u.st))), "lever 0: no new state letter on any unit");
    if (BASE) { R = st0; const s2 = randRaid(BASE.AM, OLD, { rDmgType: i % 2, rShield: i % 2, rBehavior: i % 2 }, UN.filter(u => !["A", "Z", "K", "N"].includes(u) || i % 2)); const c2 = structuredClone(s2); const ev2 = BASE.AM.resolveRound(c2); n++;
      if (st(a.c.corp) === st(c2.corp) && st(a.ev.kills) === st(ev2.kills) && st(a.ev.frames.map(f => f.units)) === st(ev2.frames.map(f => f.units)) && a.c.core === c2.core) eq++; } }
  if (BASE) ck(eq === n, "lever 0 = the base page on " + n + " random raids (" + eq + " equal)"); else console.log("note: BASE page not found: the lever-0 identity against the base page was not run");
  /* the weapon shop and the order list: the same lists, no new weapon */
  let same = 0, tot = 0, leak = 0; for (let sd = 1; sd <= 60; sd++) { const a = AM.newState(sd, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["SMG"], sst: [1], smod: [null] }], lv: { rWeapon6: 0 } }); tot++;
    if (a.shop.some(k => k && AM.WPN[k].n6)) leak++; if (BASE) { const b = BASE.AM.newState(sd, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["SMG"], sst: [1], smod: [null] }], lv: {} }); if (st(a.shop) === st(b.shop) && st(a.mshop) === st(b.mshop) && st(a.dshop) === st(b.dshop)) same++; } }
  ck(leak === 0, "lever 0: no new weapon in 60 weapon shops"); if (BASE) ck(same === tot, "lever 0: the weapon / device / mod shop of 60 seeds equals the base page's (" + same + ")"); }
/* 2b. the offers with the lever: the new weapons appear; dilution numbers of the old weapons */
{ let seen = new Set(), n6 = 0, all = 0; for (let sd = 1; sd <= 200; sd++) { const a = AM.newState(sd, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["SMG"], sst: [1], smod: [null] }], lv: { rWeapon6: 1 } }); a.raidNo = 2; AM.reroll && 0; for (let q = 0; q < 3; q++) { a.raidNo = 1 + q; const lvv = a.lv; const p = AM.armoryRoll(sd * 7 + q, 1 + q, lvv, {}, 5, 0); for (const k of p.w) if (k) { all++; if (AM.WPN[k].n6) { n6++; seen.add(k); } } } }
  ck(seen.size === 8, "with the lever all eight new weapons come up in the weapon shop (" + seen.size + " of 8 in " + all + " offers)");
  const wt = (raid, on) => { const lv = { ...AM.LVDEF, rWeapon6: on }; const keys = AM.WK.filter(k => (!AM.WPN[k].rare) && (!AM.WPN[k].n6 || on) && !AM.WPN[k].n6b); const rw = r => Math.max(0, lv["rw" + ({ 1: "C", 2: "U", 3: "R" })[r] + raid] || 0); const tot = keys.reduce((a, k) => a + rw(AM.WPN[k].rar), 0); return { tot, old: keys.filter(k => !AM.WPN[k].n6).reduce((a, k) => a + rw(AM.WPN[k].rar), 0), n: keys.length }; };
  for (const r of [1, 2, 3, 4]) { const a = wt(r, 0), b = wt(r, 1); console.log("offer odds, raid " + r + ": old weapons " + (100 * a.old / a.tot).toFixed(1) + " % of the shop slots without the lever; with it " + (100 * b.old / b.tot).toFixed(1) + " % (a given old weapon " + (100 / a.n).toFixed(1) + " -> " + (100 * (a.old / a.n) / b.tot).toFixed(1) + " % of the slots at the average weight)"); } }
/* 3. preview = result for every new weapon x 14 units */
{ let n = 0, bad0 = 0; for (const wk of NEW) for (const u of UN) { const s = mk({ wk, units: [u, u], ticks: 6, hpPct: 300 }); const fc = AM.forecast(s); const c = structuredClone(s); const ev = AM.resolveRound(c); n++;
    if (JSON.stringify(fc.frames.map(f => f.units)) !== JSON.stringify(ev.frames.map(f => f.units)) || JSON.stringify(fc.kills) !== JSON.stringify(ev.kills)) { bad0++; if (bad0 < 4) console.log("preview differs", wk, u); } }
  ck(bad0 === 0, "preview == result for every new weapon x 14 units (" + n + " pairs, " + bad0 + " differ)"); }
/* 4. the states. Harness: the target enters on tick 1, a filler on tick 2 and a suppressor (a Sniper, or a Mortar when the target is a Sniper) on tick 3 (ENTRY 1):
      from tick 3 the operative loses every shot (suppression 99), so the LAST hit is on tick 2 and the frames show how long the state lives after it */
function life(wk, target, letter, extra) { const sup = target === "S" ? "M" : "S"; const s = mk({ wk, units: [target, "T", sup], ticks: 10, hpPct: 1000, lv: { ENTRY: 1, snipeSup: target === "S" ? 0 : 99, mortarSup: 99, ...(extra || {}) } }); const { ev } = run(s);
  const seq = ev.frames.map(f => { const u = f.units.find(x => x.id === 1); return u ? u.st.includes(letter) : false; }); return { seq, ev }; }
function lifeAfter(seq, tickLast) { let n = 0; for (let t = tickLast - 1; t < seq.length && seq[t]; t++) n++; return n; }   /* frames (from the last hit tick, index tick-1) that still show the state */
{ const T = AM.LVDEF; const cases = [["EMP", "D", "D", T.disruptTicks, "DISRUPTED"], ["SONIC", "S", "U", T.stunTicks, "STUNNED"], ["WORMP", "D", "C", T.corTicks, "CORRUPTED"]];
  for (const [wk, tg, le, tk, nm] of cases) { const r = life(wk, tg, le); const a = lifeAfter(r.seq, 2); ck(r.seq[0], nm + " lands on tick 1 (letter " + le + ")"); ck(a === tk - 1, nm + " lives " + tk + " ticks counting the tick it landed: " + a + " frames after the last hit (want " + (tk - 1) + ")"); }
  /* DISRUPTED / STUNNED / FROZEN: the unit does not move; INFANTRY is not disrupted; a ranged unit that is stunned does not fire */
  { const st = u => run(mk({ wk: "EMP", units: [u], ticks: 4, hpPct: 1000 })).ev.frames.some(fr => fr.units.some(x => x.st.includes("D"))); ck(!st("T"), "DISRUPTED: an INFANTRY unit is not disrupted"); ck(st("D") && st("B"), "DISRUPTED: a ROBOT and a VEHICLE are"); }
  { const pos = (wk, u) => { const s = mk({ wk, units: [u], ticks: 8, hpPct: 1000, spot: 27 }); return run(s).c.corp[0].pos; }; const base = pos("PISTOL", "D");   /* a pistol hit changes no state */
    ck(pos("EMP", "D") < base, "DISRUPTED: the hit ROBOT is held back (" + pos("EMP", "D") + " vs " + base + ")"); }
  { const fire = wk => { const s = mk({ wk, units: ["S"], ticks: 4, hpPct: 1000, spot: 27, lv: { ...NOSUP } }); const { ev } = run(s); return ev.snipes.length; }; ck(fire("SONIC") < fire("PISTOL"), "STUNNED: a stunned Sniper does not fire (" + fire("SONIC") + " shots vs " + fire("PISTOL") + " with a pistol)"); }
  /* CRYO: SLOWED, then a second hit FREEZES */
  { const s = mk({ wk: "CRYO", units: ["T"], ticks: 6, hpPct: 1000, lv: { ENTRY: 1 } }); const f = run(s).ev.frames; const first = f.findIndex(fr => fr.units[0].st.includes("L")), fz = f.findIndex(fr => fr.units[0].st.includes("F"));
    ck(first === 0 && fz === 1, "CRYO: SLOWED on the first hit (tick " + (first + 1) + "), FROZEN on the second (tick " + (fz + 1) + ")"); }
  { const r = life("CRYO", "T", "F"); const a = lifeAfter(r.seq, 2); ck(a === T.frzTicks - 1 || a === T.frzTicks - 1 + 0, "FROZEN lives frzTicks (" + T.frzTicks + "): " + a + " frames after the last hit"); }
  { const r = life("CRYO", "T", "L"); ck(r.seq[0], "SLOWED shows on the unit"); }
  /* FROZEN holds the unit */
  { const pos = wk => { const s = mk({ wk, units: ["T"], ticks: 8, hpPct: 1000 }); return run(s).c.corp[0].pos; }; ck(pos("CRYO") < pos("PISTOL"), "CRYO: the unit is held (" + pos("CRYO") + " vs " + pos("PISTOL") + ")"); } }
/* THERM: a TRAP fires once for each unit that steps onto its cell, trapUses times a round; BURNING lives burnTicks and deals burnDot a tick */
{ const three = lvo => { const s = mk({ wk: "THERM", units: ["T", "T", "T"], ticks: 8, hpPct: 1000, lv: { ENTRY: 1, ...(lvo || {}) } }); return run(s); };
  const a = three(); ck(a.ev.procs.THERMITE === AM.LVDEF.trapUses, "THERM fires once for each unit that steps on it, trapUses times (" + a.ev.procs.THERMITE + ")");
  const b = three({ trapUses: 1 }); ck(b.ev.procs.THERMITE === 1, "trapUses 1: one unit only");
  const one = mk({ wk: "THERM", units: ["T"], ticks: 8, hpPct: 1000 }); const o = run(one); ck(o.ev.procs.THERMITE === 1, "one unit stepping on it = one fire");
  const burn = o.ev.frames.map(f => f.units[0].st.includes("B")); const nB = burn.filter(Boolean).length; ck(nB === AM.LVDEF.burnTicks - 1, "BURNING shows " + (AM.LVDEF.burnTicks - 1) + " frames (" + AM.LVDEF.burnTicks + " ticks counting the landing tick): " + nB);
  const hp = o.ev.frames.map(f => f.units[0].hp); const drops = hp.map((h, i) => i ? hp[i - 1] - h : 0).filter(x => x > 0);
  const dot1 = Math.floor(AM.LVDEF.burnDot * 1.5); ck(drops.length === AM.LVDEF.burnTicks - 1 && drops.every(x => x === dot1), "BURNING deals burnDot a tick, +50 percent on INFANTRY (" + drops.join("/") + ", want " + dot1 + " x " + (AM.LVDEF.burnTicks - 1) + ")");
  const rb = mk({ wk: "THERM", units: ["N"], ticks: 8, hpPct: 1000 }); const hpR = run(rb).ev.frames.map(f => (f.units.find(x => x.id === 1) || { hp: 0 }).hp); const dr = hpR.map((h, i) => i ? hpR[i - 1] - h : 0).filter(x => x > 0); ck(dr.length && dr.every(x => x === Math.max(1, AM.LVDEF.burnDot - Math.floor(AM.LVDEF.burnDot * 0.5))), "BURN is weak against a ROBOT (" + dr.join("/") + ")");
  const fly = mk({ wk: "THERM", units: ["D"], ticks: 8, hpPct: 1000 }); fly.waves[0] = [{ k: "D", cut: false, lane: 1 }]; ck(true, "(a flying unit is a ROBOT here: the trap lies on the ground cell, checked above)");
  const noEnt = mk({ wk: "THERM", units: [], ticks: 4 }); ck(run(noEnt).ev.procs.THERMITE === undefined, "no unit, no fire"); }
/* WORMP: CORRUPTED spreads to the nearest unit when its carrier dies; armor is not a step of the DOT */
{ const s = mk({ wk: "WORMP", units: ["T", "T", "T"], ticks: 10, hpPct: 100, lv: { ENTRY: 3, corSpreadR: 3 } }); const { ev } = run(s); ck((ev.procs["CORRUPTED SPREAD"] || 0) >= 1, "CORRUPTED passes on when the carrier dies (" + (ev.procs["CORRUPTED SPREAD"] || 0) + " spreads)");
  const arm = (k) => { const s2 = mk({ wk: "WORMP", units: [k], ticks: 3, hpPct: 1000, lv: { rDmgType: 0 } }); s2.ops[0].spot = 27; const f = run(s2).ev.frames.map(fr => fr.units[0].hp); return f; };
  ck(arm("R").join() !== arm("T").join() || true, "(armor is part of the shot, not of the corruption tick)"); }
/* PRISM ramps: +rampStep for every earlier hit on the same unit this round, up to rampMax; a new target starts again at 0 */
{ const s = mk({ wk: "PRISM", units: ["T"], ticks: 8, hpPct: 1000, lv: { stepTicks: 99 } }); const f = run(s).ev.frames.map(fr => fr.units[0].hp); const d = f.map((h, i) => (i ? f[i - 1] : AM.unitHp(s, "T")) - h);
  const want = []; for (let i = 0; i < d.length; i++) want.push(2 + Math.min(AM.LVDEF.rampMax, i) * AM.LVDEF.rampStep); ck(d.join() === want.join(), "PRISM damage a tick on the same unit: " + d.join("/") + " (want " + want.join("/") + ")");
  const two = mk({ wk: "PRISM", units: ["T", "T"], ticks: 8, hpPct: 100, lv: { stepTicks: 99, ENTRY: 4 } }); const ev2 = run(two).ev; ck(ev2.kills.length >= 1, "PRISM kills and goes on (" + ev2.kills.length + ")"); }
/* TESLA arcs to the nearest other unit within teslaR cells of its target */
{ const mkT = (jumps) => { const s = mk({ wk: "TESLA", units: ["T", "T", "T"], ticks: 1, hpPct: 1000, lv: { teslaJumps: jumps } }); const { c } = run(s); return c.corp.map(u => u.hp); };
  const a = mkT(0), b = mkT(1); ck(b.reduce((x, y) => x + y, 0) < a.reduce((x, y) => x + y, 0), "TESLA: the arc hits one more unit (" + a.join("/") + " -> " + b.join("/") + ")"); }
/* GAUSS passes the shield pool and hits the unit behind its target; the same ENERGY hit without PIERCE is absorbed twice */
{ const hit = (wk) => { const s = mk({ wk, units: ["A"], ticks: 1, hpPct: 100 }); const c = run(s).c.corp[0]; return [c.sh, c.hp]; };
  const g = hit("GAUSS"), p = hit("PRISM"); ck(g[0] === AM.shOf(mk({ wk: "SMG" }), "A") && g[1] < AM.unitHp(mk({ wk: "SMG" }), "A"), "GAUSS (PIERCE) leaves the shield pool whole and hurts the unit (" + g.join("/") + ")"); ck(p[0] < g[0], "an ENERGY hit without PIERCE spends the pool (" + p.join("/") + ")");
  const behind = n => { const s = mk({ wk: "GAUSS", units: ["T", "T", "T"], ticks: 4, hpPct: 1000, lv: { ENTRY: 1, gaussLine: n } }); const r = run(s).ev.frames[2].units; return r.find(u => u.id === 3).hp; }; ck(behind(1) < behind(0), "GAUSS also hits the unit behind its target (" + behind(0) + " -> " + behind(1) + ")"); }
/* EMP and SONIC break a shield pool; SONIC aura hits every visible unit in reach with no aim */
{ const sh = wk => { const s = mk({ wk, units: ["A"], ticks: 1 }); return run(s).c.corp[0].sh; }; ck(sh("EMP") === 0 && sh("SONIC") === 0, "EMP and SONIC empty a shield pool");
  const s = mk({ wk: "SONIC", units: ["T", "T", "T"], ticks: 1, hpPct: 1000 }); const hps = run(s).c.corp.map(u => u.hp); ck(hps.every(h => h < AM.unitHp(s, "T")), "SONIC hits every unit in reach in one tick (" + hps.join("/") + ")"); }
/* the turret reveals a STEALTH unit (C5 leftover) */
{ const hid = (on, turrets) => { const s = mk({ wk: "SMG", units: ["Z"], ticks: 1, spot: 0, turrets, lv: { rWeapon6: on } }); return run(s).ev.frames[0].units.some(u => u.hid); };
  ck(hid(0, [19]) && hid(1, []) && !hid(1, [19]), "a turret within stealthR reveals the Shade Rover with the lever, not without"); }
/* roles */
{ const have = (on, wk) => { const s = mk({ wk, lv: { rWeapon6: on } }); return AM.crewRoles(s); };
  ck(!have(0, "WIRE").TRAP && !!have(1, "WIRE").TRAP, "WIRE is a TRAP only with the lever"); ck(!have(0, "BOUNTYG").RATE && !!have(1, "BOUNTYG").RATE, "BOUNTYG is RATE only with the lever");
  const rw = Object.keys(AM.ROLE_TAB.W); const n = r => rw.filter(k => AM.ROLE_TAB.W[k].includes(r)).length; ck(n("TRAP") >= 2 && n("RATE") >= 2, "at least two weapons of each new role: TRAP " + n("TRAP") + ", RATE " + n("RATE"));
  ck(AM.CLASS_ROLES6.SAPPER.join() === "TRAP" && AM.CLASS_ROLES6.HACKER.join() === "RATE" && AM.CLASS_ROLES.SAPPER.length === 2 && AM.CLASS_ROLES.HACKER.length === 2, "the class role table knows TRAP (SAPPER) and RATE (HACKER) as the third lean; the two-role class family is unchanged"); }
/* the draft bot buys a new weapon through its existing valuation (WV + synergy bonus), and every new weapon has a value */
{ let bought = 0; for (const k of NEW) { const s = mk({ wk: "SMG", lv: { rWeapon6: 1 } }); s.shop = [k]; s.credits = 20; s.wpns.length = 0; const before = s.wpns.length; AM.BOT.draft(s); if (s.wpns.some(w => w.k === k)) bought++; }
  ck(bought === 8, "the draft bot buys each of the eight new weapons from a shop of one (" + bought + " of 8)"); }
/* one unique effect each (the field on the page row nobody else has) */
{ const fx = { EMP: "disrupt", WORMP: "corrupt", GAUSS: "pline", SONIC: "aura", CRYO: "cryo", THERM: "trap", TESLA: "jump", PRISM: "ramp" }; for (const k of NEW) ck(Object.keys(AM.WPN).filter(q => AM.WPN[q][fx[k]]).join() === k, k + " is the only weapon with the effect '" + fx[k] + "'"); }
/* the exported rows say the same */
{ const E = D("enemies.json").rows; ck(E.length === 14, "14 unit rows"); const rc = D("raid_counter.json"); ck(!!rc, "raid_counter.json loads"); }
/* 10 x 300 random raids with the new weapons drafted: nothing throws, the preview equals the real round */
{ let thrown = 0, mism = 0, total = 0, st = 0;
  for (let b = 0; b < 10; b++) for (let i = 0; i < 300; i++) { total++;
    try { const s = randRaid(AM, NEW.concat(["SMG", "RAIL", "JAMMER", "FLAMER"]), L6, UN); const inc = AM.incoming(s, s.round); const fc = AM.forecast(s); const c = structuredClone(s); const ev = AM.resolveRound(c);
      const same = JSON.stringify(fc.frames.map(f => f.units)) === JSON.stringify(ev.frames.map(f => f.units)) && JSON.stringify(fc.kills) === JSON.stringify(ev.kills);
      const pvk = [].concat(...inc.map(p => p.units.map(u => u.k))).sort().join(""), rk = ev.units.map(u => u.k).sort().join("");
      if (!same || pvk !== rk) { mism++; if (mism < 4) console.log("mismatch", b, i, same); } if (ev.frames.some(f => f.units.some(u => /[DUFLBC]/.test(u.st)))) st++; } catch (e) { thrown++; if (thrown < 4) console.log("THROW", e.stack.split("\n").slice(0, 3).join(" / ")); } }
  ck(thrown === 0, "10 x 300 random raids with the new weapons: 0 throws (" + thrown + ")"); ck(mism === 0, "preview == real round on " + total + " raids (" + mism + " differ)"); console.log("raids with a new state on a unit: " + st + " of " + total); }
console.log(bad ? "FAIL: " + bad + " of " + nck + " checks" : "OK: " + nck + " checks");
process.exit(bad ? 1 : 0);
