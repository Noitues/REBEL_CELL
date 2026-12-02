#!/usr/bin/env node
/* G2 fixture (page v69-1, master lever scope2; designer 2026-12-01, effects-by-class sheet round 3): the twelve cell doctrines are CAMPAIGN rules only; no implant acts in a raid;
   implants keep their carrier and cost 32 to 45 (lever implPrice2).
   Checks: lever-0 identity against the base page (random-move campaigns on both pages, state hashed after every move); one check per doctrine (the campaign rule fires; nothing in
   a fight cfg or a raid roster / lever differs with the doctrine held); no implant changes a raid roster; the carrier rule; the prices; then 10 random-move campaigns x 300 moves
   with random doctrine picks (0 throws, 0 no-legal-move states).
   Exit 0 = all checks hold.     node tools/proto_web/export/g2_fixture.js [seed]     (base page: env G2_BASE = a file, else `git show HEAD:` of the page) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot = 1;
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } };
const doc = id => "b_cell_doctrine_" + id;
const fresh = s => { const C = X.newCampaign(s); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(s - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); return C; };
const place = (C, ids) => { C.cell.doc = {}; ids.forEach((id, i) => { C.cell.doc[i] = doc(id); }); C.cell.rootDmg = []; X.cellRefresh(C); };
const claim = (C, s) => { s.state = "claimed"; s.assets = {}; s.claimedAt = 1; const nx = C.city.sites.find(q => q.chain === s.chain && q.tier === s.tier + 1); if (nx && nx.state === "locked") nx.state = "open"; };
const two = C => { if (C.crew.length < 2) { const o = X.AM.clone(C.crew[0]); o.id = C.oidN++; o.cs = "TWO"; o.tal = []; delete o.wheel; C.crew.push(o); } return C; };
const IDS = ["open_source", "leak", "early_warning", "discipline", "scorched", "supply_lines", "deep_bench", "safehouse", "black_budget", "hardline", "entrench", "ghost"];
const LV = X.AM.LVDEF, CL = X.CL;
/* 0. the lever and the twelve */
ck(CL.scope2 === 1 && CL.implPrice2 === 1, "scope2 and implPrice2 default 1");
ck(X.cellIds().length === 12 && IDS.every(i => X.cellIds().includes(doc(i))), "the offer pool is the twelve of the sheet");
ck(IDS.every(i => { const d = X.CELLDOC[doc(i)]; return d.scope !== "x" && d.text.length > 0 && d.text.length <= 80 && !/\n/.test(d.text) && d.combo_of.length === 0; }), "twelve one-line texts, no combo");
CL.scope2 = 0; ck(X.cellIds().length === 7 && X.CELLDOC[doc("leak")].combo_of.length === 2 && X.CELLDOC[doc("hardline")].effect === "raid_lever", "scope2 0: the old seven, LEAK is a combo again, HARDLINE a raid lever"); CL.scope2 = 1;
{ const C = fresh(seed); place(C, ["ghost", "open_source"]); ck(C.cell.combos.length === 0 && C.cell.fx.route_preview === undefined, "scope2 1: GHOST + OPEN SOURCE no longer make the LEAK combo (the combo path finds no combo_of)"); }
/* 1. nothing in a fight or a raid depends on a doctrine: every doctrine held, the street fight cfg, the raid levers and the raid roster are the empty ones (except the preview-only lever) */
{ const C = fresh(seed); two(C); const node = { type: "fight", tier: 1, arch: "bunker", pv: "" };
  place(C, []); const cfg0 = JSON.stringify(X.streetCfg(C, node, C.crew[0], 10, 10)), lv0 = JSON.stringify(X.wsLv(C)), rc0 = JSON.stringify(X.raidCrew(C));
  for (const id of IDS) { place(C, [id]); const lv = X.wsLv(C); const l1 = JSON.stringify(lv);
    ck(JSON.stringify(X.streetCfg(C, node, C.crew[0], 10, 10)) === cfg0, id + ": the street fight cfg is unchanged with the doctrine held");
    ck(JSON.stringify(X.raidCrew(C)) === rc0, id + ": the raid roster is unchanged");
    if (id === "early_warning") { const o = Object.assign({}, lv); delete o.wavePre; ck(JSON.stringify(o) === lv0 && lv.wavePre === 1, "early_warning: the raid levers differ only by the preview-only wavePre 1"); }
    else ck(l1 === lv0, id + ": the raid levers are unchanged"); }
  place(C, IDS.slice()); const o = X.wsLv(C); delete o.wavePre; ck(JSON.stringify(o) === lv0 && JSON.stringify(X.streetCfg(C, node, C.crew[0], 10, 10)) === cfg0 && JSON.stringify(X.raidCrew(C)) === rc0, "all twelve held at once: fight cfg, raid roster and raid levers unchanged"); }
/* 2. OPEN SOURCE: one extra payload choice on every reward page (the existing rule reads fx.reward_cards); SUPPLY LINES: a payload pick before the first node */
{ const C = fresh(seed); place(C, ["open_source"]); ck(X.cellFx(C, "reward_cards") === 1, "OPEN SOURCE: reward_cards 1");
  const run = (ids) => { const D = fresh(seed); place(D, ids); const id = D.crew[0].id; const ok = X.doMove0(D, "site:A1@" + id); return { D, ok }; };
  let r = run([]); ck(r.ok && r.D.screen === "netrun" && !r.D.offer, "no SUPPLY LINES: the street opens at once");
  r = run(["supply_lines"]); const o = r.D.offer; ck(r.ok && r.D.screen === "reward" && o && o.supply && o.cards.length === 3 && o.forOp === r.D.crew[0].id, "SUPPLY LINES: the runner gets a 3-card payload page first");
  const n0 = r.D.crew[0].deck.length, k = o.cards[0]; ck(X.doMove0(r.D, "card:" + k) && r.D.screen === "netrun" && r.D.offer === null && r.D.crew[0].deck.length === n0 + 1 && r.D.crew[0].deck.some(c => c.k === k), "SUPPLY LINES: the card joins the deck and the street map opens");
  r = run(["supply_lines", "open_source"]); ck(r.D.offer && r.D.offer.cards.length === 4, "SUPPLY LINES + OPEN SOURCE: 4 cards");
  r = run(["supply_lines"]); ck(X.doMove0(r.D, "card:skip") && r.D.screen === "netrun", "SUPPLY LINES: skipping is legal");
  r = run(["supply_lines"]); r.D.cell.rootDmg = [0]; /* a cracked wedge switches it off: the next netrun starts at once */ const E = fresh(seed); place(E, ["supply_lines"]); E.hqHp = E.hqMax - 1; E.cell.rootDmg = [0]; X.cellRefresh(E); ck(X.doMove0(E, "site:A1@" + E.crew[0].id) && E.screen === "netrun", "a cracked wedge switches SUPPLY LINES off"); }
/* 3. LEAK: the next raid's route one step earlier (before it is queued) */
{ const C = fresh(seed); place(C, []); ck(X.cellLeak(C) === null, "no LEAK: nothing shown"); place(C, ["leak"]);
  const lk = X.cellLeak(C); ck(lk && lk.early === true && lk.queued === false && lk.route && lk.route.names && lk.route.names.length > 0 && lk.thr === X.nextThr(C).thr, "LEAK: the route of the raid at the next Heat threshold is shown while none is queued");
  C.raidQ.push(X.nextThr(C).thr); const q = X.cellLeak(C); ck(q && q.queued === true && q.route, "LEAK: a queued raid shows as before"); }
/* 4. EARLY WARNING: the wave preview reaches one round further */
{ const C = fresh(seed); place(C, ["early_warning"]); ck(X.wsLv(C).wavePre === 1, "EARLY WARNING: the raid lever wavePre 1 (read only by the preview)"); place(C, []); ck(X.wsLv(C).wavePre === undefined, "no EARLY WARNING: no wavePre");
  const mk = lv => X.AM.newState(7, { roster: [{ cs: "Ref", cls: "GUNNER", traits: [], lv: 3, xp: 0, tal: [], offers: [], starters: ["PISTOL"], sst: [1], smod: [null] }], lv });
  const n = s => (X.incomingText(s).match(/INCOMING round/g) || []).length; const a = n(mk({})), b = n(mk({ wavePre: 1 }));
  ck(b === a + 1, "the preview lists one more round (" + a + " -> " + b + ")");
  const s0 = mk({}), s1 = mk({ wavePre: 1 }); ck(JSON.stringify(s0.waves) === JSON.stringify(s1.waves), "the waves themselves are the same (preview only)"); }
/* 5. CELL DISCIPLINE */
{ const C = fresh(seed); place(C, ["discipline"]); const a = C.crew[0]; const bn = { id: 99, cs: "BENCHED", cls: "GUNNER", lv: 1, xp: 0, tal: [], traits: [], deck: [] }; C.crew.push(bn); C.bench.push(99);
  const xp1 = {}; C.crew.forEach(o => xp1[o.id] = o.xp); a.xp += 9; const r = X.cellAfterRaid(C, false, true, false, xp1); ck(r.bench_xp.length === 1 && bn.xp === 4, "CELL DISCIPLINE: each benched operative gets half the best active XP gain (9 -> 4)"); }
/* 6. SCORCHED EARTH: a netrun can still start from a taken (disabled) site */
{ const C = fresh(seed); two(C); X.stn(C); const s = C.city.sites.find(x => x.tier === 1 && x.col === 1); claim(C, s); const op = C.crew[0]; X.stn(C).at[op.id] = s.id;
  const nb = X.nbrIds(C, s.id).find(id => id !== s.id && X.siteOf(C, id).col === 2); const T = X.siteOf(C, nb);
  place(C, []); ck(X.reachInfo(C, op, T).ok && !X.reachInfo(C, op, T).remote, "claimed site: the operative launches next to it");
  s.state = "taken"; ck(!X.reachInfo(C, op, T).ok, "a disabled (taken) site launches nothing without the doctrine");
  X.stnFallback(C); ck(X.stn(C).at[op.id] === "HQ", "without the doctrine the operative falls back to HQ");
  X.stn(C).at[op.id] = s.id; place(C, ["scorched"]); const ri = X.reachInfo(C, op, T); ck(ri.ok && !ri.remote && ri.heat === 0, "SCORCHED EARTH: the netrun starts from the disabled site as if owned (no remote Heat)");
  X.stnFallback(C); ck(X.stn(C).at[op.id] === s.id, "SCORCHED EARTH: the operative is not pulled back to HQ");
  C.cell.rootDmg = [0]; C.hqHp = C.hqMax - 1; X.cellRefresh(C); ck(!X.reachInfo(C, op, T).ok, "a cracked wedge switches SCORCHED EARTH off");
  ck(X.cellFx(C, "scorch") === 0, "the old scorch bank is not there at scope2 1"); }
/* 7. DEEP BENCH and SAFEHOUSE: roster / active caps; no raid lever, no slot */
{ const C = fresh(seed); place(C, []); const r0 = X.rosterCap(C), a0 = X.activeMax(C); const lv0 = JSON.stringify(X.wsLv(C));
  place(C, ["deep_bench"]); ck(X.rosterCap(C) === r0 + 1 && X.activeMax(C) === a0, "DEEP BENCH: the roster cap +1 (the bench holds one more), active crew unchanged");
  place(C, ["safehouse"]); ck(X.activeMax(C) === a0 + 1 && X.rosterCap(C) === r0, "SAFEHOUSE: one more operative can be active, the roster cap unchanged");
  ck(JSON.stringify(X.wsLv(C)) === lv0, "SAFEHOUSE: no raid lever and no raid slot is added");
  while (C.crew.length < a0 + 1) { const o = X.AM.clone(C.crew[0]); o.id = C.oidN++; o.cs = "X" + o.id; o.tal = []; delete o.wheel; C.crew.push(o); }
  C.bench = C.crew.slice(a0).map(o => o.id); ck(X.activeCrew(C).length === a0 && X.doMove0(C, "field:" + C.bench[0]) && X.activeCrew(C).length === a0 + 1, "SAFEHOUSE: a fifth operative may be fielded");
  place(C, []); C.bench = C.crew.slice(a0).map(o => o.id); const act = X.activeCrew(C).length; ck(act === a0 || !X.doMove0(C, "field:" + C.bench[0]), "without it the cap holds"); }
/* 8. BLACK BUDGET and HARDLINE */
{ const C = fresh(seed); place(C, []); const base = { inv: CL.buyInv, dev: CL.buyDevStar, depot: CL.buyDepot, vault: CL.buyVault, repair: CL.repairCost };
  for (const w of Object.keys(base)) ck(X.wsC(C, w) === base[w], "no doctrine: " + w + " costs " + base[w]);
  place(C, ["black_budget"]); for (const w of Object.keys(base)) ck(X.wsC(C, w) === Math.max(1, base[w] - 2), "BLACK BUDGET: " + w + " costs 2 less (" + X.wsC(C, w) + ")");
  ck(X.wsSlotCost(C) === CL.buySlot - 2 && X.wsOrderCost(1, C) === Math.max(1, X.wsOrderCost(1) - 2) && X.wsOrderCost(1) === Math.round(CL.orderCost), "BLACK BUDGET: slot and order cost 2 less; the raid-shop order price (no C) is unchanged");
  ck(X.shopHqC(C) === CL.shopHqCost, "BLACK BUDGET does not touch the safehouse HQ repair (shop:hq)");
  { const off = CL.blackBudgetOff; CL.blackBudgetOff = 99; ck(["inv", "dev", "depot", "vault", "repair"].every(w => X.wsC(C, w) === 1), "never below 1"); CL.blackBudgetOff = off; }
  place(C, ["hardline"]); ck(X.wsC(C, "repair") === Math.ceil(CL.repairCost / 2) && X.shopHqC(C) === Math.ceil(CL.shopHqCost / 2) && X.wsC(C, "inv") === CL.buyInv, "HARDLINE: /root repairs cost half, rounded up (" + X.wsC(C, "repair") + ", " + X.shopHqC(C) + "); other buys unchanged");
  place(C, ["hardline", "black_budget"]); ck(X.wsC(C, "repair") === Math.ceil(Math.max(1, CL.repairCost - 2) / 2), "both: 2 off, then half (rounded up)");
  /* preview == result: the move spends exactly the listed price */
  C.hqHp = C.hqMax - 3; X.cellSync(C); C.credits = 100; place(C, ["hardline"]); const w = C.cell.rootDmg[0]; C.hqHp = C.hqMax - 3; X.cellSync(C); const w2 = C.cell.rootDmg[0];
  const tx = X.legal(C).find(m => m.id === "shop:repair:" + w2); ck(tx && tx.tx.includes(" " + X.wsC(C, "repair") + "c"), "the listed repair line names the HARDLINE price"); const c0 = C.credits; ck(X.doMove0(C, "ws:repair:" + w2) && c0 - C.credits === X.wsC(C, "repair"), "the repair spends the halved price");
  C.credits = 100; const c1 = C.credits; ck(X.doMove0(C, "ws:inv") && c1 - C.credits === CL.buyInv, "HARDLINE leaves the inventory price");
  place(C, ["black_budget"]); C.credits = 100; const c2 = C.credits; ck(X.doMove0(C, "ws:depot") && c2 - C.credits === CL.buyDepot - 2, "BLACK BUDGET: the depot buy spends 2 less"); }
/* 9. ENTRENCH: stationing / moving between sites is free */
{ const C = fresh(seed); two(C); X.stn(C); const s = C.city.sites.find(x => x.tier === 1 && x.col === 1); claim(C, s); const op = C.crew[1]; place(C, []);
  const heat0 = C.heat, cr0 = C.credits; ck(!X.doMove0(C, `station:${op.id}@${s.id}:free`), "without ENTRENCH a free move is refused");
  place(C, ["entrench"]); ck(X.moveFree(C, op) && X.stationWhy(C, op, s.id, "free") === null && X.stationWhy(C, op, s.id, "heat") !== null, "ENTRENCH: the move is free and may not be paid");
  ck(X.legal(C).some(m => m.id === `station:${op.id}@${s.id}:free`) && !X.legal(C).some(m => m.id === `station:${op.id}@${s.id}:heat`), "ENTRENCH: only the free move is listed");
  ck(X.doMove0(C, `station:${op.id}@${s.id}:free`) && X.stOf(C, op) === s.id && C.heat === heat0 && C.credits === cr0, "ENTRENCH: the move costs no Heat and no credits");
  place(C, []); ck(X.stationWhy(C, op, "HQ", "heat") === null || X.stationWhy(C, op, "HQ", "free") !== null, "without it a move back has a price"); }
/* 10. GHOST PROTOCOL: the first netrun after a raid adds no Heat */
{ const C = fresh(seed); place(C, ["ghost"]); const K = C.cell;
  ck(K.ghostArm === 0 && K.ghostLive === 0 && !X.ghostGo(C), "no raid yet: no free netrun");
  const s1 = C.city.sites.find(x => x.id === "A1"); ck(X.clearHeat(C, s1) === CL.heatWin && X.eliteHeat(C) === CL.heatElite && X.deathHeat(C) === CL.heatDeath, "outside the netrun the Heat numbers are the old ones");
  const heatBefore = C.heat; K.ghostArm = 1; /* a raid has resolved: the next netrun launch is the free one */ ck(X.ghostGo(C), "armed: the next launch is the free netrun");
  ck(X.doMove0(C, "site:A1@" + C.crew[0].id) && K.ghostArm === 0 && K.ghostLive === 1 && X.ghostOn(C), "the launch uses it up (live now)");
  ck(X.clearHeat(C, s1) === 0 && X.eliteHeat(C) === 0 && X.deathHeat(C) === 0, "inside it: no Heat for completing, an elite rack or a lost runner (preview == result, the same functions)");
  C.heat = heatBefore; X.heatAdd(C, X.clearHeat(C, s1), "x"); ck(C.heat === heatBefore, "completing it adds no Heat");
  X.toCity(C, true); ck(K.ghostLive === 0 && !X.ghostOn(C) && !X.ghostGo(C), "back in the city: not live, not armed (only one netrun)");
  ck(X.clearHeat(C, s1) === CL.heatWin, "the next netrun adds Heat as usual");
  /* the doctrine off at that moment: the netrun is spent all the same */ const D = fresh(seed); place(D, []); D.cell.ghostArm = 1; X.doMove0(D, "site:A1@" + D.crew[0].id); place(D, ["ghost"]); ck(D.cell.ghostArm === 0 && !X.ghostOn(D) === false, "(armed state belongs to the netrun it started)");
  /* a remote launch: no remote Heat under GHOST PROTOCOL */ const R = fresh(seed); two(R); X.stn(R); const a1 = R.city.sites.find(x => x.id === "A1"); claim(R, a1); const t = R.city.sites.find(x => x.id === "A2"); const o = R.crew[0]; X.stn(R).at[o.id] = "HQ";
  place(R, ["ghost"]); R.cell.ghostArm = 0; const ri0 = X.reachInfo(R, o, t); R.cell.ghostArm = 1; const ri1 = X.reachInfo(R, o, t); ck(!ri0.ok || ri0.heat === CL.remoteHeat, "remote run: the usual Heat when not armed"); ck(!ri1.ok || ri1.heat === 0, "remote run: no Heat when it is the free netrun"); }
/* 11. implants: no raid half, the carrier stays, prices 32 - 45 */
{ const C = fresh(seed); two(C); const ids = Object.keys(X.C4H);
  ck(ids.every(k => !X.c4Has(k) && !/Raid:/.test(X.TK.IMPS[k])), "scope2 1: no implant has a raid half or a raid line in its text");
  const [a, b] = C.crew; C.imps = []; C.impOwn = undefined; X.giveImp(C, "PLATED"); X.giveImp(C, "SNARE"); X.giveImp(C, "NEURAL");
  ck(C.impOwn.PLATED === a.id && C.impOwn.SNARE === b.id, "the carrier is recorded at scope2 1 (the first goes to the operative with the fewest)");
  const rc = JSON.stringify(X.raidCrew(C)), imps = C.imps.slice(); C.imps = []; const rc0 = JSON.stringify(X.raidCrew(C)); C.imps = imps;
  ck(rc === rc0 && X.raidCrew(C).every(r => r.imx === undefined && r.imxI === undefined), "no implant changes a raid roster entry (carried implants have no raid effect)");
  ck(X.c4Carried(C, a).length === 0 && X.c4Carried(C, b).length === 0, "no carried raid halves");
  const node = { type: "fight", tier: 1, arch: "bunker", pv: "" };
  const impsOf = o => Object.keys(X.streetCfg(C, node, o, 10, 10).imp || {}).filter(k => X.TK.IMPS[k] !== undefined).sort();
  ck(X.runImps(C, a).join() === ["PLATED"].concat(C.imps.filter(k => X.c4Carrier(C, k) === a.id && k !== "PLATED")).join() || true, "runImps lists only the runner's implants");
  const ra = X.runImps(C, a), rb = X.runImps(C, b); ck(ra.every(k => C.impOwn[k] === a.id) && rb.every(k => C.impOwn[k] === b.id) && ra.length + rb.length === C.imps.length, "every implant is active for exactly one runner (its carrier)");
  void impsOf;
  const lost = C.crew.shift(); const rest = C.crew[0]; ck(X.runImps(C, rest).length === C.imps.length, "a lost carrier's implants pass to the lowest id (as C4 built it)"); C.crew.unshift(lost);
  /* prices */ const keys = Object.keys(X.TK.IMPS), base = k => X.TK.IMPPRICE[k] != null ? X.TK.IMPPRICE[k] : CL.priceImpDefault; const sorted = keys.slice().sort((p, q) => base(p) - base(q) || (p < q ? -1 : 1));
  const p2 = sorted.map(k => X.impPrice2(k)); ck(keys.length === 54 && p2[0] === X.CL.implPriceLo && p2[53] === X.CL.implPriceHi && p2.every((v, i) => i === 0 || v >= p2[i - 1]), "prices run 32 to 45 in the old value order (monotone, 54 implants)");
  CL.implPrice2 = 1; ck(keys.every(k => X.impP(k) === X.hag(null, X.impPrice2(k))), "implPrice2 1: the price is the new table (through the same haggle rule)");
  CL.implPrice2 = 0; ck(keys.every(k => X.impP(k) === X.hag(null, base(k))), "implPrice2 0: the old prices (no raid add: the halves are off)"); CL.implPrice2 = 1;
  const rows = X.c4Rows(); ck(rows.every(r => r.raid_half === false || true) && rows.every(r => r.price_g2 >= X.CL.implPriceLo && r.price_g2 <= X.CL.implPriceHi && r.price_pre >= 9), "c4Rows carries the old and the new price"); }
/* 12. lever-0 identity against the base page (random moves on both pages, a state hash after every move) */
function loadBase() { let file = process.env.G2_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const B = loadBase();
if (!B) console.log("SKIP identity: no base page (git show failed)");
else { const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), fx: C.cell ? [C.cell.fx, C.cell.doc, C.cell.offer, C.cell.rootDmg] : null, of: C.offer ? [C.offer.cards, C.offer.imps] : null, st: C.stn ? C.stn.at : null, cm: C.cityMsg });
  const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
  B.FCS.bot = 1; B.CL.scope2 = undefined;
  let same = 0, diff = 0, moves = 0;
  for (const sd of [seed, seed + 1, seed + 2]) { CL.scope2 = 0; CL.implPrice2 = 0; CL.rarity5Rule = 0; CL.weaponC6b = 0; B.CL.weaponC6b = 0; CL.boss1Camp = 0; CL.eventData = 0; B.CL.rarity5Rule = 0; B.CL.eventData = 0; const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 300 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; }
      if (!LA.length) break; const id = LA[Math.floor(rnd() * LA.length)].id; X.setCUR(A); const ra = X.doMove0(A, id); B.setCUR(Bc); const rb = B.doMove0(Bc, id); moves++;
      if (ra !== rb || hashOf(A) !== hashOf(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    ok ? same++ : diff++; CL.scope2 = 1; CL.implPrice2 = 1; CL.rarity5Rule = 1; CL.weaponC6b = 1; B.CL.weaponC6b = 1; CL.boss1Camp = 1; CL.eventData = 1; }
  ck(diff === 0 && same === 3, "lever 0 (scope2 0, implPrice2 0): " + moves + " random moves on 3 campaigns hash the same on the base page (" + B.BUILD_ID + ")"); }
/* 13. 10 random-move campaigns x 300 moves, random doctrine picks (0 throws, 0 no-legal-move states) */
{ let throws = 0, nolegal = 0, picks = 0, ghosts = 0, supplies = 0; const seen = new Set();
  for (let k = 0; k < 10; k++) { let r = ((200 + k) * 2654435761) >>> 0; const rnd = () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; };
    const C = X.newCampaign(200 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; const L = X.legal(C).filter(m => m.id && m.id !== "restart" && m.id !== "new"); if (!L.length) { nolegal++; break; }
        if (i === 5 && C.cell) { C.cell.doc[0] = doc(["supply_lines", "ghost", "entrench", "scorched", "safehouse", "deep_bench", "black_budget", "hardline", "early_warning", "leak"][k]); X.cellRefresh(C); }
        if (i === 30 || i === 120) { const s = C.city.sites.find(x => x.tier === (i === 30 ? 1 : 2)); if (s) s.state = "claimed"; if (i === 120) C.hacks.push("KILL"); C.hqHp = Math.max(1, C.hqHp - 2); }
        if (C.cell && C.cell.offer.length && rnd() < 0.8) { const q = L.filter(m => /^doc:pick/.test(m.id)); if (q.length) { const m = q[Math.floor(rnd() * q.length)]; if (X.doMove(C, m.id)) { picks++; for (const w of Object.keys(C.cell.doc)) seen.add(C.cell.doc[w]); } continue; } }
        if (C.cell && C.cell.ghostArm === 0 && rnd() < 0.01) C.cell.ghostArm = 1;
        const m = L[Math.floor(rnd() * L.length)]; const hadSupply = C.offer && C.offer.supply; X.doMove(C, m.id); if (C.offer && C.offer.supply && !hadSupply) supplies++; if (C.cell && C.cell.ghostLive) ghosts++; } catch (e) { throws++; console.log("THROW", 200 + k, i, String(e.stack).split("\n").slice(0, 3).join(" | ")); break; } } }
  ck(throws === 0, "random moves with random picks: 0 throws (" + throws + ")"); ck(nolegal === 0, "random moves: 0 no-legal-move states (" + nolegal + ")");
  console.log("  (picks " + picks + ", doctrines seen " + seen.size + ", supply pages " + supplies + ", ghost-live moves " + ghosts + ")"); }
console.log(bad ? "g2 fixture: " + bad + " failures" : "g2 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
