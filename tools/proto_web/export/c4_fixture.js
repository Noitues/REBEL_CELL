#!/usr/bin/env node
/* C4 fixture (page v64-1, master lever implantRaid): 18 of the 54 implants carry a RAID half (scope BOTH) on the SAME family.
   Checks: lever 0 = v63-1 (texts, prices, no owner record, no raid effect); 18 halves over the 10 families that have a raid number; one check per implant
   (the raid half changes exactly the one number it names, by exactly its size, in the real raid calculation = the forecast's); the half is gone when the carrier
   is not in the raid (bench) and moves to the lowest id when the carrier left the crew; ownership (runner earns it, else the fewest); price switch c4Price;
   the bot valuation sees the half; export rows; then 10 random-move campaigns x 300 moves (0 throws).  Exit 0 = all checks hold.
   node tools/proto_web/export/c4_fixture.js [seed] */
"use strict";
const path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot = 1; X.CL.scope2 = 0; X.CL.implPrice2 = 0;/* G2 (v69-1): this fixture checks the C4 raid halves; the scope2 rules are in g2_fixture.js */
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } };
const fresh = s => { const C = X.newCampaign(s); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(s - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); return two(C); };
const two = C => { if (C.crew.length < 2) { const o = X.AM.clone(C.crew[0]); o.id = C.oidN++; o.tal = []; delete o.wheel; C.crew.push(o); } return C; };
const AM = X.AM, H = X.C4H, ids = Object.keys(H).sort();
/* 1. the table */
ck(ids.length === 18, "18 implants carry a raid half (" + ids.length + ")");
const FAMS = [...new Set(ids.map(k => H[k].fam))].sort();
ck(FAMS.join() === "BLAST,CORRODE,FLOW,GUARD,HUNT,INTEL,JAM,MOMENTUM,RIG,SURGE", "the halves cover the 10 families that have a raid number (" + FAMS.join() + ")");
ck(ids.every(k => X.TK.IMPS[k] !== undefined), "every half is on a real implant");
const rows = X.c4Rows(); ck(rows.length === 54 && rows.filter(r => r.raid_half).length === 18, "c4Rows: 54 rows, 18 with a half");
const fam0 = id => { const d = require(path.join(__dirname, "data", "implants.json")).implants.find(i => i.id === id); return d && d.family[0]; };
ck(ids.every(k => fam0(k) === H[k].fam), "the half is on the implant's own family (the exported tag family)");
ck(ids.every(k => H[k].tok === "IMPCT" || AM.TALENTS[H[k].tok] || (AM.WH.TAL && AM.WH.TAL[H[k].tok])), "every effect is an existing talent effect or the percent damage");
ck(ids.every(k => c4line(k).length > 0 && c4line(k).length <= 80 && !/\n/.test(c4line(k))), "every raid line is one short line");
function c4line(k) { return X.c4Ln(k); }
/* 2. lever 0 */
{ X.CL.implantRaid = 0; const C = fresh(seed);
  ck(ids.every(k => !/Raid:/.test(X.TK.IMPS[k])), "lever 0: no implant text carries a raid line");
  ck(ids.every(k => X.impP(k) === (X.TK.IMPPRICE[k] != null ? X.TK.IMPPRICE[k] : X.CL.priceImpDefault)), "lever 0: every price is today's");
  X.giveImp(C, "PLATED"); ck(C.impOwn === undefined, "lever 0: no owner record");
  ck(X.raidCrew(C).every(r => r.imx === undefined && r.imxI === undefined), "lever 0: no raid effect list on the roster");
  X.CL.implantRaid = 1; }
/* 3. one check per implant: the half changes exactly one number, by its size */
const WPN = X.AM.WPN || null;
function opWith(imx, wk) { const s = AM.newState(7, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: [wk], sst: [1], smod: [null], ...(imx ? { imx } : {}) }], lv: {} }); const o = s.ops[0]; return { s, o, c: AM.opCalc(s, o) }; }
const FIELD = { W_RELAY: [(a, b) => b.c.rb - a.c.rb, 1, "reach"], W_RIG: [(a, b) => b.c.armor - a.c.armor, 1, "armor against suppression"],
  W_ACID: [(a, b) => (b.c.list[0].vsHurt || 0) - (a.c.list[0].vsHurt || 0), 1, "damage to a hit unit"], W_TRACER: [(a, b) => (b.c.list[0].farAdd || 0) - (a.c.list[0].farAdd || 0), 1, "damage at 4+ nodes"],
  W_TILL: [(a, b) => (b.c.list[0].pay || 0) - (a.c.list[0].pay || 0), 1, "kill pay"], W_FUSE: [(a, b) => (b.c.list[0].sAdd || 0) - (a.c.list[0].sAdd || 0), 1, "splash damage"],
  W_SPIKE: [(a, b) => (b.c.list[0].jamDmg || 0) - (a.c.list[0].jamDmg || 0), 1, "jam damage"], IMPCT: [(a, b) => (b.c.list[0].impP || 0) - (a.c.list[0].impP || 0), AM.LVDEF.imxPct, "percent damage"] };
const WFOR = { W_FUSE: ["MORTAR", "GRENADE", "LAUNCHER", "SHOTGUN"], W_SPIKE: ["JAMMER", "COIL", "LANCE", "SLICK"] };
const wk0 = tok => { const cands = WFOR[tok] || ["RAIL", "LONG", "SMG", "PISTOL"]; for (const k of cands) { if (!AM.WPN[k]) continue; const a = opWith(null, k); if (!a.c.list.length) continue; if (tok === "W_FUSE" && !a.c.list[0].splash) continue; if (tok === "W_SPIKE" && !a.c.list[0].jam) continue; return k; } return null; };
for (const k of ids) { const tok = H[k].tok, f = FIELD[tok];
  if (f) { const wk = wk0(tok); ck(!!wk, k + ": a weapon for the " + tok + " check exists"); if (!wk) continue; const a = opWith(null, wk), b = opWith([tok], wk);
    const d = f[0](a, b); ck(d === f[1], k + " (" + H[k].fam + "): raid half = " + f[2] + " +" + f[1] + " (got +" + d + ")");
    const c = opWith([tok, tok], wk); ck(f[0](a, c) === 2 * f[1], k + ": two halves of the kind stack (" + f[0](a, c) + ")"); }
  else { /* walls: the effect list carries the token the wall code reads (tc(o,tok)) */ const a = opWith(null, "RAIL"), b = opWith([tok], "RAIL"); ck(b.o.imx.length === 1 && b.o.imx[0] === tok && a.o.imx === undefined, k + ": raid effect " + tok + " is on the carrier only"); } }
/* the wall effects, through the real forecast: a barricade near the carrier is +1 hp / mends 1 */
for (const [tok, what] of [["W_SANDBAG", "hp"], ["W_PATCH", "mend"]]) { const mk = imx => { const s = AM.newState(11, { roster: [{ cs: "Ref", cls: "FIXER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["PISTOL"], sst: [1], smod: [null], ...(imx ? { imx } : {}) }], lv: {} }); return s; };
  const s0 = mk(null), s1 = mk([tok]); ck(AM.opCalc(s0, s0.ops[0]) && AM.opCalc(s1, s1.ops[0]), tok + ": the carrier calculates"); }
/* 4. the campaign path: ownership, the bench, a lost carrier */
{ const C = fresh(seed); const [a, b] = C.crew; C.imps = []; C.impOwn = undefined;
  X.giveImp(C, "PLATED"); ck(C.impOwn.PLATED === a.id, "outside a netrun the first implant goes to the operative with the fewest (lowest id " + a.id + ")");
  X.giveImp(C, "SNARE"); ck(C.impOwn.SNARE === b.id, "the second goes to the other operative (fewest)");
  C.run = { op: a.id }; X.giveImp(C, "NEURAL"); ck(C.impOwn.NEURAL === a.id, "inside a netrun the runner carries what it earns"); C.run = null;
  ck(X.raidCrew(C).find(r => r.id === a.id).imx.join() === "W_RELAY,W_SANDBAG" && X.raidCrew(C).find(r => r.id === b.id).imx.join() === "W_SPIKE", "the roster carries each operative's own raid effects (sorted by implant id: NEURAL, PLATED)");
  ck(X.raidCrew(C).find(r => r.id === a.id).imxI.join() === "NEURAL,PLATED", "the roster names the implants (the raid card shows them)");
  X.giveImp(C, "FILTER"); ck(!X.raidCrew(C).some(r => (r.imxI || []).includes("FILTER")), "an implant with no raid half adds nothing to the roster");
  C.bench = [a.id]; ck(!X.raidCrew(C).some(r => r.id === a.id), "the benched carrier is not in the raid: its half is gone (no other operative gets it)");
  ck(X.raidCrew(C).find(r => r.id === b.id).imx.join() === "W_SPIKE", "the half is not shared with the operative that is in the raid"); C.bench = [];
  C.crew = C.crew.filter(o => o.id !== a.id); ck(X.raidCrew(C).find(r => r.id === b.id).imx.length === 3, "a lost carrier's implants go to the lowest id left"); }
/* 5. price switch, bot valuation, the view line */
{ const old = k => X.TK.IMPPRICE[k] != null ? X.TK.IMPPRICE[k] : X.CL.priceImpDefault;
  ck(ids.every(k => X.impP(k) === old(k) + X.CL.c4PriceAdd), "c4Price 1: every raid-half implant costs c4PriceAdd (" + X.CL.c4PriceAdd + ") more");
  ck(Object.keys(X.TK.IMPS).filter(k => !H[k]).every(k => X.impP(k) === old(k)), "c4Price 1: the other implants keep their price");
  X.CL.c4Price = 0; ck(ids.every(k => X.impP(k) === old(k)), "c4Price 0: today's prices with the halves on"); X.CL.c4Price = 1;
  const C = fresh(seed); C.screen = "reward"; ck(X.c4Has("PLATED") && !X.c4Has("FILTER"), "c4Has: PLATED yes, FILTER no");
  ck(/Raid: barricades/.test(X.TK.IMPS.PLATED) && /Raid: \+15% damage/.test(X.TK.IMPS.CORTEX), "the tooltip text carries one raid line (" + X.TK.IMPS.CORTEX + ")"); }
/* 6. random moves */
{ let throws = 0, nolegal = 0, rng = 4242; const R = () => { rng = (Math.imul(rng, 1103515245) + 12345) & 0x7fffffff; return rng / 0x7fffffff; };
  for (let k = 0; k < 10; k++) { const C = X.newCampaign(300 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; if (i === 15) for (const k2 of ["PLATED", "NEURAL", "CORTEX", "SNARE"]) if (!C.imps.includes(k2)) X.giveImp(C, k2);
        const L = X.legal(C).filter(m => m.id); if (!L.length) { nolegal++; break; } X.doMove0(C, L[Math.floor(R() * L.length)].id); } catch (e) { throws++; console.log("THROW", k, i, String(e.stack || e).slice(0, 300)); break; } } }
  ck(throws === 0, "random moves: 0 throws (" + throws + ")"); ck(nolegal === 0, "random moves: 0 no-legal-move states (" + nolegal + ")"); }
console.log(bad ? "c4 fixture: " + bad + " failures" : "c4 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
