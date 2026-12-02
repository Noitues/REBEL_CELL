#!/usr/bin/env node
/* C1 + C3 fixture (page v62-1, master lever gapC1): the 7 cell doctrines act in both modes, one family each.
   Checks: lever 0 = the v53 sticker (text, effects, no opening bonus, no new raid lever); lever 1 = the faces below (preview == result: the fight cfg and the
   raid lever overrides are read from the same C.cell.fx the sticker adds; the opening bonus really lands in the fight); every face is one short line;
   a cracked wedge switches both faces off; the combo adds its own two faces; then 10 random-move campaigns x 300 moves with the doctrine layer on (0 throws).
   Exit 0 = all checks hold.     node tools/proto_web/export/c1_fixture.js [seed] */
"use strict";
const path = require("path");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.CL.aimRepair = 1; X.FCS.bot = 1; X.CL.scope2 = 0; X.CL.implPrice2 = 0;/* G2 (v69-1): this fixture checks the C1 + C3 faces; the scope2 rules are in g2_fixture.js */
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } };
const doc = id => "b_cell_doctrine_" + id;
const fresh = s => { const C = X.newCampaign(s); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(s - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); return C; };
const place = (C, ids) => { C.cell.doc = {}; ids.forEach((id, i) => { C.cell.doc[i] = doc(id); }); C.cell.rootDmg = []; X.cellRefresh(C); };
const cfgOf = C => X.streetCfg(C, { type: "fight", tier: 1, arch: "bunker", pv: "" }, C.crew[0], 10, 10);
const fightOf = (C, cfg) => X.TK.newFight(cfg, 123, C.crew[0].deck.map(c => ({ ...c })));
const corp = S => S.segs.filter(g => g.owner === "corp");
const LV = X.AM.LVDEF;
/* the table the page states: id -> [family, opening tag or null, raid lever, delta] */
const T = {
  hardline: ["GUARD", "BLOCK", "devBarHp", 1], entrench: ["FUSE", "DELAY", "dugDmg", 10], ghost: ["INTEL", null, "flankFrom", 1],
  open_source: ["INTEL", null, "resupplyOffers", 1], discipline: ["RIG", "POWER", null, 0], scorched: ["CORRODE", "VIRUS", "chExposePct", 10],
};
/* 1. lever 0: every sticker is what it was */
{ X.CL.gapC1 = 0; const C = fresh(seed);
  for (const id of Object.keys(T)) { place(C, [id]); const fx = C.cell.fx; ck(!Object.keys(fx).some(k => k.startsWith("open:")), id + " lever 0: no opening bonus");
    ck(X.CELLDOC[doc(id)].text === X.CELLDOC[doc(id)].text_old, id + " lever 0: the v53 text"); ck(cfgOf(C).cellOpen === undefined, id + " lever 0: the fight cfg has no cellOpen"); }
  place(C, ["hardline"]); ck(C.cell.fx["lever:devBarHp"] === 1 && Object.keys(C.cell.fx).length === 1, "HARDLINE lever 0: only the barricade lever");
  place(C, ["scorched"]); ck(C.cell.fx.scorch === 1 && Object.keys(C.cell.fx).length === 1, "SCORCHED EARTH lever 0: scorch only");
  place(C, ["ghost"]); ck(C.cell.fx.first_fight_wedge === 1 && X.wsLv(C).flankFrom === undefined, "GHOST lever 0: no flankFrom lever");
  X.CL.gapC1 = 1; }
/* 2. lever 1: fx totals, fight cfg, raid levers; the kept old effect is still there */
{ const C = fresh(seed);
  place(C, ["hardline"]); ck(C.cell.fx["open:BLOCK"] === 1 && C.cell.fx["lever:devBarHp"] === 1, "HARDLINE: PLATING opening + barricade hp");
  place(C, ["entrench"]); ck(C.cell.fx["open:DELAY"] === 1 && C.cell.fx["lever:dugDmg"] === 10, "ENTRENCH: TIME BOMB opening + dug-in damage");
  place(C, ["ghost"]); ck(C.cell.fx.first_fight_wedge === 1 && C.cell.fx["lever:flankFrom"] === 1, "GHOST: first wedge (kept) + flankers later");
  place(C, ["open_source"]); ck(C.cell.fx.reward_cards === 1 && C.cell.fx["lever:resupplyOffers"] === 1, "OPEN SOURCE: card choice (kept) + resupply offer");
  place(C, ["discipline"]); ck(C.cell.fx.bench_xp_pct === 50 && C.cell.fx["open:POWER"] === 1, "CELL DISCIPLINE: bench XP (kept) + SHROUD opening");
  place(C, ["scorched"]); ck(C.cell.fx["open:VIRUS"] === 1 && C.cell.fx["lever:chExposePct"] === 10 && !C.cell.fx.scorch, "SCORCHED EARTH (proposal): virus opening + exposed +10 %, no scorch bank");
  place(C, ["ghost", "open_source"]); ck(C.cell.combos.length === 1 && C.cell.fx.route_preview === 1 && C.cell.fx["lever:resupplyReroll"] === 1, "LEAK combo: route preview (kept) + resupply reroll");
  /* the raid levers reach the raid exactly as wsLv returns them */
  for (const id of Object.keys(T)) { const [, , lev, d] = T[id]; if (!lev) continue; place(C, [id]); const o = X.wsLv(C); ck(o[lev] === LV[lev] + d, id + ": raid lever " + lev + " = " + LV[lev] + " + " + d + " (" + o[lev] + ")");
    const lvRaid = X.raidCfg ? null : null; void lvRaid; }
  place(C, ["ghost", "open_source"]); ck(X.wsLv(C).resupplyReroll === LV.resupplyReroll + 1, "LEAK: the Resupply may be rerolled (lever 0 -> 1)");
  /* the fight opening bonus lands, once, in a street fight (preview == result: the cfg is the sticker's fx, the state is the bonus's own rule) */
  place(C, []); const S0 = fightOf(C, cfgOf(C));
  place(C, ["hardline"]); const SH = fightOf(C, cfgOf(C)); ck(cfgOf(C).cellOpen.join() === "BLOCK" && (SH.rs.PLATING || 0) === (S0.rs.PLATING || 0) + 1, "HARDLINE: the fight opens with PLATING +1");
  place(C, ["discipline"]); const SD = fightOf(C, cfgOf(C)); ck((SD.rs.SHROUD || 0) === (S0.rs.SHROUD || 0) + 1, "CELL DISCIPLINE: the fight opens with SHROUD +1");
  place(C, ["scorched"]); const SS = fightOf(C, cfgOf(C)); ck(corp(SS).every((g, i) => g.virus === corp(S0)[i].virus + 1), "SCORCHED EARTH: every corp wedge opens with +1 virus");
  place(C, ["entrench"]); const SE = fightOf(C, cfgOf(C)); ck(SE.charges.length === S0.charges.length + 1, "ENTRENCH: a TIME BOMB is set at the start (" + SE.charges.length + " charges)");
  place(C, ["hardline", "discipline"]); ck(cfgOf(C).cellOpen.join() === "BLOCK,POWER", "two stickers: both openings, in tag order");
  /* a cracked wedge switches both faces off */
  place(C, ["hardline"]); C.hqHp = C.hqMax - 1; C.cell.rootDmg = [0]; X.cellRefresh(C); ck(cfgOf(C).cellOpen === undefined && X.wsLv(C).devBarHp === undefined, "a cracked wedge switches both faces off");
  C.hqHp = C.hqMax; C.cell.rootDmg = [];
  /* each text: one short line, US English, names its family */
  for (const id of Object.keys(X.CELLDOC)) { const d = X.CELLDOC[id]; if (!d.c1) continue; ck(d.text.length <= 140 && !/\n/.test(d.text) && d.text.startsWith(d.c1.fam), id + ": one short line starting with the family (" + d.text.length + ")"); }
  ck(Object.keys(X.CELLDOC).filter(id => X.CELLDOC[id].c1).length === 7, "all 7 doctrines carry both faces");
}
/* 3. a doctrine campaign: the layer on, 10 random-move campaigns x 300 moves, 0 throws; faces appear in a bot campaign */
{ let throws = 0, nolegal = 0, rng = 12345; const R = () => { rng = (Math.imul(rng, 1103515245) + 12345) & 0x7fffffff; return rng / 0x7fffffff; };
  for (let k = 0; k < 10; k++) { const C = X.newCampaign(100 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; const L = X.legal(C).filter(m => m.id); if (!L.length) { nolegal++; break; } if (C.cell && !Object.keys(C.cell.doc).length && C.cell.offer.length) { for (const m of L) if (/^doc:pick/.test(m.id)) { X.doMove0(C, m.id); break; } } X.doMove0(C, L[Math.floor(R() * L.length)].id); } catch (e) { throws++; console.log("THROW", k, i, String(e.stack || e).slice(0, 200)); break; } } }
  ck(throws === 0, "random moves: 0 throws (" + throws + ")"); ck(nolegal === 0, "random moves: 0 no-legal-move states (" + nolegal + ")");
  const C = X.newCampaign(seed); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(seed - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove(C, m); X.CMA_BOT.runOne(seed, { C });
  ck(C.cell.ms.length > 0 && Object.keys(C.cell.doc).length > 0, "a bot campaign places stickers (" + Object.values(C.cell.doc).join(",") + ")"); }
console.log(bad ? "c1 fixture: " + bad + " failures" : "c1 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
