#!/usr/bin/env node
/* C2 fixture (page v63-1, master lever talentBoth): every talent acts in both modes, one family each, a netrun face, a raid face, a bench face.
   Checks: lever 0 = v62-1 (texts, no talOpen, no bench lever, no points); one check per face family (the opening bonus of each of the 12 families lands
   in the fight, the cfg is the talents' own stacks: preview == result); SIGNATURE gives 2 stacks, MAJOR 1, a wheel MINOR counts once per touched MAJOR,
   CHAIN RUNNER keeps its energy face and opens nothing; bench face = benchTalentPct percent of the active value in both modes (netrun points, raid tenths);
   the K5 table (48 rows) is consistent with the page's tables; every netrun line is one short line; talentBand moves values to the band edge;
   then 10 random-move campaigns x 300 moves with benched talents (0 throws).  Exit 0 = all checks hold.   node tools/proto_web/export/c2_fixture.js [seed] */
"use strict";
const path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot=1;X.CL.wheel2=0;
const TD = require("vm").runInContext("TAGDATA", X);
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } };
const fresh = s => { const C = X.newCampaign(s); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(s - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); return two(C); };
/* a second operative (a clone of the first with a new id) so one can sit on the bench */
const two = C => { if (C.crew.length < 2) { const o = X.AM.clone(C.crew[0]); o.id = C.oidN++; o.tal = []; delete o.wheel; C.crew.push(o); } return C; };
const cfgOf = C => X.streetCfg(C, { type: "fight", tier: 1, arch: "bunker", pv: "" }, C.crew[0], 10, 10);
const fightOf = (C, cfg) => X.TK.newFight(cfg, 123, C.crew[0].deck.map(c => ({ ...c })));
const setTal = (o, ids) => { delete o.wheel; o.tal = ids.slice(); };
const T = TD.c2_talent;
ck(!!T, "TAGDATA.c2_talent reachable");
const ids = Object.keys(T || {});
ck(ids.length === 48, "48 talents carry a family and a grown number (" + ids.length + ")");
const FAMS = ["GUARD", "JAM", "CORRODE", "BLAST", "HUNT", "FUSE", "STEER", "FLOW", "INTEL", "SURGE", "MOMENTUM", "RIG"];
ck(ids.every(id => FAMS.includes(T[id].fam)), "every family is one of the 12");
ck(ids.every(id => X.AM.TALENTS[id]), "every id is a talent of the page");
/* 1. lever 0 */
{ X.CL.talentBoth = 0; const C = fresh(seed); setTal(C.crew[0], ["DMG", "REACH", "SHRAPNEL"]);
  ck(ids.every(id => X.AM.TALENTS[id].tx === X.AM.TALENTS[id].tx_old), "lever 0: every talent text is the v62 text");
  ck(cfgOf(C).talOpen === undefined, "lever 0: no talOpen in the fight cfg");
  C.bench = [C.crew[1].id]; setTal(C.crew[1], ["DMG", "SHRAPNEL"]); ck(X.wsLv(C).talBenchTenths === undefined, "lever 0: no bench lever in the raid");
  ck(C.c2pts === undefined, "lever 0: no bench points");
  X.CL.talentBoth = 1; }
/* 2. lever 1: one check per face family; preview == result */
const OPENED = { GUARD: S => S.rs.PLATING || 0, RIG: S => S.rs.SHROUD || 0, SURGE: S => S.rs.THORNS || 0, MOMENTUM: S => S.rs.FOCUS || 0, STEER: S => S.rs.TEMPO || 0,
  CORRODE: S => S.segs.reduce((a, g) => a + g.virus, 0), FLOW: S => S.en, FUSE: S => S.charges.length };
{ const C = fresh(seed); const o = C.crew[0]; C.bench = []; const S0 = fightOf(C, cfgOf(C));
  const repr = { GUARD: "FORT", JAM: "SIGNAL", CORRODE: "AP", BLAST: "PIERCE", HUNT: "SCOPE", FUSE: null, STEER: null, FLOW: "HEAD", INTEL: "REACH", SURGE: "DMG", MOMENTUM: "SWARMTAC", RIG: "LEARN" };
  for (const fam of FAMS) { const id = repr[fam]; if (!id) { ck(!ids.some(i => T[i].fam === fam), fam + ": no talent of this family exists (netrun face is its opening bonus, ready)"); continue; }
    setTal(o, [id]); const cfg = cfgOf(C); const k = TD.c2_open[fam].k; ck(cfg.talOpen && cfg.talOpen[0] === k, id + " (" + fam + "): cfg.talOpen starts with " + k + " (" + (cfg.talOpen || []) + ")");
    const w = X.AM.WH.tierOf(id) === "SIGNATURE" ? 2 : 1; ck(cfg.talOpen.join() === Array(w).fill(k).join(), id + ": " + w + " stack(s) of " + k);
    const S1 = fightOf(C, cfg); ck(JSON.stringify(S1) !== JSON.stringify(S0), id + ": the fight opens differently (" + k + ")");
    const per = fam === "CORRODE" ? S0.segs.filter(g => g.owner === "corp").length : 1;
    if (OPENED[fam]) ck(OPENED[fam](S1) === OPENED[fam](S0) + w * per, id + ": " + k + " opening lands exactly once (" + OPENED[fam](S0) + " -> " + OPENED[fam](S1) + ")");
    ck(fightOf(C, cfg).en === S1.en, id + ": the same cfg gives the same fight (preview == result)"); }
  /* tiers: SIGNATURE 2 stacks, MAJOR 1, a MINOR once per touched MAJOR */
  setTal(o, ["SHRAPNEL"]); ck(cfgOf(C).talOpen.join() === "SPLASH,SPLASH", "SIGNATURE SHRAPNEL: 2 stacks");
  setTal(o, ["PIERCE"]); ck(cfgOf(C).talOpen.join() === "SPLASH", "MAJOR PIERCE: 1 stack");
  setTal(o, ["FORT"]); ck(OPENED.GUARD(fightOf(C, cfgOf(C))) === OPENED.GUARD(S0) + 1, "FORT: PLATING +1");
  setTal(o, ["FORT", "AP", "SCOPE", "DMG", "SHOT", "QUICK"]); ck(cfgOf(C).talOpen.filter(k => k === "FIRE").length === 3, "stacks of one family are capped at c2StackMax (3)");
  o.tal = ["DMG"]; o.wheel = { core: "", seg: ["DMG", "W_EDGE", "", "", "", "", "", "", ""] }; const fx = X.AM.WH.fx(o.wheel);
  ck(fx.filter(i => i === "W_EDGE").length >= 1 && cfgOf(C).talOpen.filter(k => k === "FIRE").length === Math.min(3, fx.filter(i => T[i] && T[i].fam === "SURGE").length), "wheel: a MINOR counts once per MAJOR it touches (" + fx.join() + ")");
  setTal(o, ["COMBO"]); ck(cfgOf(C).talOpen === undefined && cfgOf(C).chainEnergy === X.TK.LV.chainEnergy + X.TK.LV.chainTalent, "CHAIN RUNNER keeps its energy face and opens nothing");
  C.c2Net = X.CL.c2Net; X.CL.c2Net = 0; setTal(o, ["DMG"]); ck(cfgOf(C).talOpen === undefined, "c2Net 0: no netrun face"); X.CL.c2Net = 1;
  /* every text: one short line */
  for (const id of ids) { const t = X.AM.TALENTS[id]; const add = t.tx.slice(t.tx_old.length).trim(); if (id === "COMBO") { ck(add === "", "COMBO text unchanged (its netrun face is the old one)"); continue; }
    ck(/^Netrun: fights open with .{3,70}\.$/.test(add) && !/\n/.test(add), id + ": one short netrun line (" + add + ")"); }
}
/* 3. bench face: a percent of the active value, in both modes */
{ const C = fresh(seed); C.bench = [C.crew[1].id]; setTal(C.crew[0], []); const b = C.crew[1];
  X.CL.benchTalentPct = 10;
  for (const id of ["DMG", "SHRAPNEL", "FORT", "SCOPE"]) { setTal(b, [id]); const r = T[id], base = TD.c2_base[r.g[2]];
    const want = Math.round(10 * 10 * r.g[1] / base); ck(X.wsLv(C).talBenchTenths === want, id + ": raid bench = 10 % of the active damage-equivalent (" + want + " tenths of a percent, got " + X.wsLv(C).talBenchTenths + ")");
    ck(Math.abs(want / 10 - 0.10 * 100 * r.g[1] / base) < 0.06, id + ": that is 10 % of " + Math.round(100 * r.g[1] / base) + " % active");
    const w = X.AM.WH.tierOf(id) === "SIGNATURE" ? 2 : 1; C.c2pts = {}; let stacks = 0, fights = 0; const k = TD.c2_open[r.fam].k;
    while (fights < 40 && stacks < 1) { fights++; stacks += X.c2BenchTake(C)[k] || 0; }
    ck(fights === Math.ceil(100 / (10 * w)) && stacks === 1, id + ": 10 % of " + w + " stack(s): the first stack lands at fight " + fights + " (want " + Math.ceil(100 / (10 * w)) + ")"); }
  setTal(b, ["DMG"]); C.c2pts = {}; X.CL.benchTalentPct = 5; ck(X.wsLv(C).talBenchTenths === Math.round(10 * 5 * 1 / 2), "benchTalentPct 5: half the raid bench"); let f5 = 0, s5 = 0; while (f5 < 60 && s5 < 1) { f5++; s5 += X.c2BenchTake(C).FIRE || 0; } ck(f5 === 20, "benchTalentPct 5: a stack every 20 fights (" + f5 + ")");
  X.CL.benchTalentPct = 10;
  /* an ACTIVE operative's talent is never counted as bench, a bench talent never opens by itself */
  setTal(C.crew[0], ["DMG"]); C.bench = []; ck(X.c2BenchTake(C) && Object.keys(X.c2BenchTake(C)).length === 0 && X.wsLv(C).talBenchTenths === undefined, "no bench: no points, no raid lever");
  C.bench = [C.crew[1].id]; setTal(b, ["DMG"]); C.c2pts = {}; const cfgB = cfgOf(C); ck(cfgB.talOpen && cfgB.talOpen.join() === "FIRE", "active DMG opens THORNS; the bench never adds to the pure cfg (cfg.talOpen = " + cfgB.talOpen + ")");
  X.CL.c2Raid = 0; ck(X.wsLv(C).talBenchTenths === undefined, "c2Raid 0: no raid bench face"); X.CL.c2Raid = 1;
  /* a raid resolves the bench damage through the carry (the same frac as DUG IN) */
  const lv = X.wsLv(C); ck(lv.talBenchTenths === 50, "DMG on the bench: 5 tenths of a percent x 10 = 5.0 % (" + lv.talBenchTenths + ")");
}
/* 4. K5 table */
{ const R = X.c2Rows(); ck(R.length === 48, "c2Rows: 48 rows");
  for (const r of R) { ck(r.raid_pct === Math.round(100 * r.raid_value / r.raid_base), r.id + ": raid pct = value / base"); ck(r.bench_raid_pct === Math.round(10 * r.raid_value * 100 / r.raid_base) / 100 || Math.abs(r.bench_raid_pct - 0.1 * r.raid_pct) < 0.6, r.id + ": bench raid = 10 % of active"); }
  const sig = R.filter(r => r.tier === "SIGNATURE"); const per = {}; for (const r of sig) { const c = X.AM.TALENTS[r.id].c || X.AM.WH.TAL[r.id] && X.AM.WH.TAL[r.id].c || "?"; per[c] = (per[c] || 0) + 1; }
  ck(Object.values(per).every(n => n >= 2 && n <= 3) && Object.keys(per).length === 4, "2-3 SIGNATURE talents per class (" + JSON.stringify(per) + ")");
  X.CL.talentBand = 1; const R1 = X.c2Rows(); void R1; const C = fresh(seed); ck(X.wsLv(C).longShotDmg === 2 && X.wsLv(C).swarmTacMax === 2 && X.wsLv(C).trainerXp === 2, "talentBand 1: SCOPE 3 -> 2, SWARMTAC 3 -> 2, TRAINER 1 -> 2 (raid levers)");
  setTal(C.crew[0], ["HEAD"]); ck(cfgOf(C).talOpen.length === 2 && cfgOf(C).talOpen.every(k => k === "ENERGY"), "talentBand 1: a FLOW MAJOR opens 2 energy (50 % of 3 or more)"); X.CL.talentBand = 0; }
/* 5. random moves with benched talents */
{ let throws = 0, nolegal = 0, rng = 777; const R = () => { rng = (Math.imul(rng, 1103515245) + 12345) & 0x7fffffff; return rng / 0x7fffffff; };
  for (let k = 0; k < 10; k++) { const C = X.newCampaign(200 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; if (i === 20 && C.crew.length > 1) { C.bench = [C.crew[C.crew.length - 1].id]; for (const o of C.crew) if (!o.wheel) o.tal = ["DMG", "SHRAPNEL", "FORT"]; }
        const L = X.legal(C).filter(m => m.id); if (!L.length) { nolegal++; break; } X.doMove0(C, L[Math.floor(R() * L.length)].id); } catch (e) { throws++; console.log("THROW", k, i, String(e.stack || e).slice(0, 300)); break; } } }
  ck(throws === 0, "random moves: 0 throws (" + throws + ")"); ck(nolegal === 0, "random moves: 0 no-legal-move states (" + nolegal + ")"); }
console.log(bad ? "c2 fixture: " + bad + " failures" : "c2 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
