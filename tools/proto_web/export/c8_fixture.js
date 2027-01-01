#!/usr/bin/env node
/* C8 fixture (page v72-1; designer K6 / K7 / K2, 2026-11-30): lever rarity5Rule (ONE offer table: fight type x netrun tier -> % common / uncommon / rare / epic / unique), lever eventData (events as data).
   Checks: levers and defaults; lever-0 identity against the base page (random-move campaigns, a state hash after every move); table rows sum to 100 and every fight type x tier the page uses has a row; over 20000
   seeded rolls per row the rarity shares match the table within 1.5 points; empty rarity pools fall to the next lower rarity and an offer is never empty; UNIQUE rules (one a campaign, class gate, cost on pick);
   no empty offer in 10 x 300 random campaigns with every reward offer checked against its table row; the events checks (second half of this file).
   Exit 0 = all checks hold.   node tools/proto_web/export/c8_fixture.js [seed]     (base page: env C8_BASE = a file, else `git show HEAD:` of the page)
   node tools/proto_web/export/c8_fixture.js --measure    prints the old page's per-card rarity shares per row (the measured_old numbers of the table) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "offerCtx tierOf EVENTS evRows evEligible evPick evApply evPreview evSeenOf evCheck evWhy evMoves evEnter enterNode enterRoom".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
const TK = X.TK, CL = X.CL;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const seed = +process.argv.find((a, i) => i > 1 && /^\d+$/.test(a)) || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } else console.log("ok  ", m); };
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const CLASSES = ["GUNNER", "SAPPER", "HACKER", "FIXER"];

if (process.argv.includes("--measure")) {/* the old draw (no ctx), 4 class pools x 3000 offers, per rich flag and tier */
  CL.rarity5Rule = 0; CL.weaponC6b = 0;
  for (const rich of [false, true]) for (const st of rich ? [1, 2, 3, 4] : [1]) { const cnt = { common: 0, uncommon: 0, rare: 0, unique: 0 }; let n = 0;
    for (const cls of CLASSES) { const C = X.newCampaign(7); C.D = { st }; for (let i = 0; i < 3000; i++) for (const k of TK.rollOffer(C, [cls], 3, rich, CL.rewardClass)) { cnt[TK.CARDS[k].r]++; n++; } }
    console.log("rich=" + rich + " st=" + st + " " + JSON.stringify(Object.fromEntries(Object.entries(cnt).map(([k, v]) => [k, +(100 * v / n).toFixed(1)])))); }
  process.exit(0); }

ck(CL.rarity5Rule === 1 && CL.eventData === 1 && CL.epicRetag === 0, "rarity5Rule 1, eventData 1, epicRetag 0 by default");

/* ================= lever-0 identity against the base page ================= */
function loadBase() { let file = process.env.C8_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length, o.deck.map(c => c.k + c.up).join()]), of: C.offer ? [C.offer.cards, C.offer.imps, C.offer.imp, C.offer.ups, C.offer.buy] : null, st: C.stn ? C.stn.at : null, cm: C.cityMsg, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp]), C.S.hand.map(h => h.k)] : null, R: C.rs ? [C.rs.round, C.rs.front, C.rs.core, C.rs.credits] : null });
const B = loadBase();
if (!B) console.log("SKIP identity: no base page (git show failed)");
else if (B.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + B.BUILD_ID + "); set C8_BASE to the previous page");
else { B.FCS.bot = 1; B.CL.corpAllAct = 0; let same = 0, diff = 0, moves = 0, offers = 0; CL.rarity5Rule = 0; CL.weaponC6b = 0; CL.eventData = 0; B.CL.rarity5Rule = 0; B.CL.eventData = 0;
  for (const sd of [seed, seed + 1, seed + 2, seed + 3]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 500 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; }
      if (!LA.length) break; const cards = LA.filter(m => /^(card|upgrade|heal|implant|uniq):/.test(m.id) || m.id === "implant" || m.id === "upgrade2"); const id = (cards.length && rnd() < 0.6 ? cards[Math.floor(rnd() * cards.length)] : LA[Math.floor(rnd() * LA.length)]).id;
      X.setCUR(A); const ra = X.doMove0(A, id); B.setCUR(Bc); const rb = B.doMove0(Bc, id); moves++; if (A.offer && A.offer.cards) offers++;
      if (ra !== rb || hashOf(A) !== hashOf(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    ok ? same++ : diff++; }
  CL.rarity5Rule = 1; CL.weaponC6b = 1; CL.eventData = 1;
  ck(diff === 0 && same === 4, "lever 0 (rarity5Rule 0, eventData 0): " + moves + " random moves on 4 campaigns (" + offers + " states with a card offer) hash the same on the base page (" + B.BUILD_ID + ")"); }

/* ================= the offer table ================= */
const T = TK.OFFER_TABLE, RAR = TK.RAR5;
ck(T.rows.length > 0 && RAR.join() === "common,uncommon,rare,epic,unique", "the table has " + T.rows.length + " rows over the five rarities");
ck(T.rows.every(r => RAR.reduce((a, k) => a + r[k], 0) === 100 && RAR.every(k => Number.isInteger(r[k]) && r[k] >= 0)), "every row is five whole percents summing to 100");
ck(T.rows.every(r => r.epic === 0) && T.rows.every(r => r.type === "rack_final" && r.tier === 3 ? r.unique > 0 : r.unique === 0), "EPIC is 0 everywhere; UNIQUE only at the tier 3 final rack");
const uniqRows = new Set(T.rows.map(r => r.type + "@" + r.tier)); ck(uniqRows.size === T.rows.length, "one row per fight type x tier");
{ const need = []; for (const t of [1, 2, 3, "HQ"]) { need.push("normal@" + t, "elite@" + t); } for (const t of [1, 2, 3]) need.push("patrol@" + t, "rack_mid@" + t, "rack_final@" + t, "supply@" + t); ck(need.every(k => uniqRows.has(k)), "every fight type x tier the page rewards has a row (" + need.length + ")"); }
{ let worst = 0, wr = ""; for (const row of T.rows) { const st = { rng: 1234567 + (row.tier === "HQ" ? 4 : row.tier) * 31 + row.type.length }; const cnt = {}; const N = 20000; for (let i = 0; i < N; i++) { const r = TK.rollRarity(row, TK.rnd(st)); cnt[r] = (cnt[r] || 0) + 1; }
    for (const k of RAR) { const d = Math.abs(100 * (cnt[k] || 0) / N - row[k]); if (d > worst) { worst = d; wr = row.type + "@" + row.tier + " " + k; } } }
  ck(worst <= 1.5, "20000 seeded rolls per row: the rarity shares match the table within 1.5 points (worst " + worst.toFixed(2) + " at " + wr + ")"); }

/* ================= offers: draw order, fallback, unique rules ================= */
{ const ctx = { type: "elite", tier: 2 }; const C1 = X.newCampaign(11), C2 = X.newCampaign(11); C1.D = { st: 2 }; C2.D = { st: 2 };
  const a = TK.rollOffer(C1, ["GUNNER"], 3, true, 2, ctx), b = TK.rollOffer(C2, ["GUNNER"], 3, true, 2, ctx);
  ck(JSON.stringify(a) === JSON.stringify(b) && a.length === 3 && new Set(a).size === 3, "an offer is deterministic from the stream state and has 3 distinct cards: " + a.join());
  const C4 = X.newCampaign(11); C4.D = { st: 2 }; const s = { rng: C4.rng }; TK.rollOffer(C4, ["GUNNER"], 3, true, 2, ctx); let used = 0; for (; used < 40 && s.rng !== C4.rng; used++) TK.rnd(s);
  ck(used === 3 * 2 + 2, "stream draws of one 3-card offer: 3 x (rarity draw + card draw) + 2 for the final shuffle = " + used); }
{ /* fallback: ban every rare and unique, a row of 100 % rare falls to the next lower rarity; ban all but 2 cards: 2 cards, never empty */
  const C = X.newCampaign(5); C.D = { st: 3 }; const rareRow = { type: "t", tier: 3, common: 0, uncommon: 0, rare: 100, epic: 0, unique: 0 }; TK.OFFER_TABLE.rows.push(rareRow);
  for (const k of Object.keys(TK.CARDS)) if (TK.CARDS[k].r === "rare" || TK.CARDS[k].r === "unique") C.ban.add(k);
  const o = TK.rollOffer(C, ["HACKER"], 3, true, 2, { type: "t", tier: 3 }); ck(o.length === 3 && o.every(k => TK.CARDS[k].r === "uncommon"), "no rare in the pool: a 100 % rare row falls to UNCOMMON: " + o.map(k => TK.CARDS[k].r).join());
  TK.OFFER_TABLE.rows.pop(); const C2 = X.newCampaign(5); C2.D = { st: 1 }; const keep = new Set(TK.classOffers("HACKER").slice(0, 2)); for (const k of Object.keys(TK.CARDS)) if (!keep.has(k)) C2.ban.add(k);
  const o2 = TK.rollOffer(C2, ["HACKER"], 3, false, 2, { type: "normal", tier: 1 }); ck(o2.every(k => keep.has(k)) && o2.length === 2, "a nearly empty pool gives what is left, no throw: " + o2.join()); }
{ /* UNIQUE: only in rich offers, class gate, one a campaign */
  const C = X.newCampaign(9); C.D = { st: 3 }; let u = 0, wrong = 0, dbl = 0, nonrich = 0;
  for (let i = 0; i < 3000; i++) { const o = TK.rollOffer(C, ["SAPPER"], 3, true, 2, { type: "rack_final", tier: 3 }); const q = o.filter(k => TK.CARDS[k].uq); u += q.length; if (q.length > 1) dbl++; if (q.some(k => TK.CARDS[k].ucls !== "SAPPER")) wrong++; if (TK.rollOffer(C, ["SAPPER"], 3, false, 2, { type: "normal", tier: 3 }).some(k => TK.CARDS[k].uq)) nonrich++; }
  ck(u > 0 && dbl === 0 && wrong === 0 && nonrich === 0, "UNIQUE: shown " + u + " times in 3000 final-rack offers (never two in one offer, always the runner's class, never in a plain offer)");
  C.uq.found = { k: "U_PLAGUE" }; let after = 0; for (let i = 0; i < 2000; i++) after += TK.rollOffer(C, ["SAPPER"], 3, true, 2, { type: "rack_final", tier: 3 }).filter(k => TK.CARDS[k].uq).length; ck(after === 0, "UNIQUE: none once one is found (uniquePerCampaign " + CL.uniquePerCampaign + ")"); }
{ /* taking a UNIQUE through the table: the cost applies (junk), the campaign has found it */
  const C = X.newCampaign(4); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[0])) X.doMove0(C, m); const op = C.crew[0]; C.offer = { cards: ["U_PLAGUE"], cardTaken: false, forOp: op.id, forCs: op.cs, forCls: op.cls, imps: [], impTaken: true, rich: true, rerolls: 0, uq: null }; C.screen = "reward";
  const n0 = op.deck.length; X.doMove0(C, "card:U_PLAGUE"); const glitch = op.deck.filter(c => c.k === "GLITCH").length; ck(op.deck.length === n0 + 2 && glitch >= 1 && C.uq.found && C.uq.found.k === "U_PLAGUE", "taking a unique card from a table offer adds its junk cost and marks the campaign's unique as found"); }

/* ================= random campaigns: no empty offer, every offer has its row ================= */
{ let offers = 0, empty = 0, thr = 0, fightOffers = 0, uqSeen = 0; const byType = {};
  for (let sd = 1; sd <= 10; sd++) { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); const rnd = lcg(sd * 7);
    for (let i = 0; i < 300 && C.screen !== "end"; i++) { let L; try { L = X.legal(C).filter(m => m.id && m.id !== "restart" && m.id !== "new"); } catch (e) { thr++; break; } if (!L.length) break;
      const pick = L.filter(m => /^card:/.test(m.id) && m.id !== "card:skip"); const m = pick.length && rnd() < 0.7 ? pick[0] : L[Math.floor(rnd() * L.length)];
      try { X.setCUR(C); X.doMove0(C, m.id); } catch (e) { thr++; console.log("throw", sd, i, m.id, String(e).slice(0, 100)); break; }
      if (C.screen === "reward" && C.offer && !C.offer.lost && !C.offer.cardTaken && !C.offer.powerPick && C.offer.cards) { offers++; if (!C.offer.cards.length) empty++; if (C.offer.tbl) { fightOffers++; byType[C.offer.tbl.type + "@" + C.offer.tbl.tier] = 1; if (C.offer.cards.some(k => TK.CARDS[k].uq)) uqSeen++; if (!T.rows.some(r => r.type === C.offer.tbl.type && String(r.tier) === String(C.offer.tbl.tier))) { empty++; console.log("no row for", JSON.stringify(C.offer.tbl)); } } } } }
  ck(thr === 0 && empty === 0 && offers > 0 && fightOffers > 0, "10 x 300 random-move campaigns: " + offers + " card offers (" + fightOffers + " through the table, " + Object.keys(byType).length + " distinct rows, " + uqSeen + " with a unique), none empty, every one has its row, no throw"); }

/* ================= one bot campaign: every reward offer seen, none empty, a row for each ================= */
{ const seen = new Set(); let offers = 0, empty = 0, uq = 0, t0 = Date.now(); const rowsSeen = new Set();
  const oldPost = X.DEV.LOG.post; X.DEV.LOG.post = function (Cc, id, ok, p) { const o = Cc.offer; if (Cc.screen === "reward" && o && o.cards && !seen.has(o) && !o.lost) { seen.add(o); if (!o.powerPick) { offers++; if (!o.cards.length) empty++; if (o.tbl) rowsSeen.add(o.tbl.type + "@" + o.tbl.tier); if (o.cards.some(k => TK.CARDS[k].uq)) uq++; } } return oldPost.apply(this, arguments); };
  const sd = 3; const C = X.newCampaign(sd); X.setCUR(C); X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6]).forEach(m => X.doMove(C, m)); let err = null; try { X.CMA_BOT.runOne(sd, { C }); } catch (e) { err = String(e.stack).slice(0, 200); } X.DEV.LOG.post = oldPost;
  ck(!err && offers > 20 && empty === 0, "bot campaign (seed " + sd + ", " + C.result + "): " + offers + " card offers, none empty, " + rowsSeen.size + " distinct table rows used, " + uq + " offers with a unique" + (err ? " ERR " + err : "") + " (" + Math.round((Date.now() - t0) / 1000) + " s)"); }

/* ================= events as data (lever eventData) ================= */
{ const E = X.EVENTS; const tiers = [1, 2, 3, "HQ"];
  ck(Array.isArray(E) && E.length === 4, "the EVENTS table has " + (E && E.length) + " rows: " + E.map(e => e.id + (e.new_1201 ? "*" : "")).join(", ") + " (* = new_1201)");
  const el = X.evEligible; const C0 = X.newCampaign(5); const cnt = {}; for (const t of tiers) cnt[t] = { all: el(C0, t).length, old: E.filter(e => e.tiers.includes(t) && !e.new_1201).length }; CL.eventNew = 1;
  ck(tiers.every(t => cnt[t].all >= 4), "every tier has at least 4 eligible events: " + tiers.map(t => t + ": " + cnt[t].old + " today + " + (cnt[t].all - cnt[t].old) + " new").join(", "));
  /* schema closed */
  let threw = 0; for (const bad of [{ cost: { verb: "TELEPORT" } }, { loss: [{ verb: "HP_LOSS", n: 3 }] }, { gain: [{ verb: "MINT", n: 1 }] }]) { const row = JSON.parse(JSON.stringify(E[0])); Object.assign(row.options[0], bad); row.id = "X_BAD"; try { X.evCheck([row]); } catch (e) { threw++; } }
  ck(threw === 3, "schema is closed: an unknown cost / loss / gain verb fails the check (3 of 3)"); { const row = JSON.parse(JSON.stringify(E[0])); let t2 = 0; try { X.evCheck([row, row]); } catch (e) { t2++; } row.weight = 0; try { X.evCheck([row]); } catch (e) { t2++; } ck(t2 === 2, "schema: a duplicate id and a zero weight fail"); }
  ck(JSON.stringify([...new Set(X.EVENTS.flatMap(e => e.options.flatMap(o => (o.loss || []).map(l => l.verb))))]) === '["HEAT_UP"]', "no event loses health: the only loss verb in use is HEAT_UP, and every loss sits inside a chosen option");
  /* the pick: weights, gates */
  { const C = X.newCampaign(8); const tot = E.filter(e => e.tiers.includes(1)).reduce((a, e) => a + e.weight, 0); const got = {}; for (let i = 0; i < 6000; i++) { C.evSeen = []; const e = X.evPick(C); got[e.id] = (got[e.id] || 0) + 1; }
    const dev = E.filter(e => e.tiers.includes(1)).map(e => Math.abs(100 * got[e.id] / 6000 - 100 * e.weight / tot)); ck(Math.max(...dev) < 2.5, "6000 picks at tier 1 follow the weights within 2.5 points (worst " + Math.max(...dev).toFixed(2) + ")");
    CL.eventNew = 0; const C1 = X.newCampaign(8); const s0 = C1.rng; const e1 = X.evPick(C1); ck(e1.id === "EV_STASH" && C1.rng === s0, "eventNew 0: only EV_STASH is eligible and the pick makes NO draw"); CL.eventNew = 1; }
  { const mk = (o) => Object.assign({ label: "t", tiers: [1], weight: 1000000, pick: "FIXED", kind: "DECISION", requires: {}, once: false, options: [{ id: "leave", label: "x", cost: { verb: "NONE" }, loss: [], gain: [], needs: [] }] }, o); const C = X.newCampaign(9);
    const T = mk({ id: "T_TIER3", tiers: [3] }), O = mk({ id: "T_ONCE", once: true }), S = mk({ id: "T_SEEN", requires: { seen: ["EV_STASH"] } }), H = mk({ id: "T_HELD", requires: { held: ["K1"] } }), K = mk({ id: "T_CLASS", requires: { class: ["NOBODY"] } });
    X.EVENTS.push(T, O, S, H, K); C.evSeen = []; C.imps = []; const ids = t => X.evEligible(C, t).map(e => e.id);
    ck(!ids(1).includes("T_TIER3") && ids(3).includes("T_TIER3"), "tier gate: a tier-3 row is not eligible at tier 1, is at tier 3");
    ck(ids(1).includes("T_ONCE") && (C.evSeen.push("T_ONCE"), !ids(1).includes("T_ONCE")), "once: eligible until seen, then never again this campaign");
    C.evSeen = []; const a = ids(1).includes("T_SEEN"); C.evSeen.push("EV_STASH"); const b = ids(1).includes("T_SEEN"); ck(!a && b, "requires seen: not eligible until EV_STASH was seen, then eligible");
    const h0 = ids(1).includes("T_HELD"); C.imps = ["K1"]; const h1 = ids(1).includes("T_HELD"); ck(!h0 && h1, "requires held: not eligible without the item, eligible with it");
    const k0 = ids(1).includes("T_CLASS"); C.crew = [{ cls: "NOBODY", deck: [] }]; const k1 = ids(1).includes("T_CLASS"); ck(!k0 && k1, "requires class: not eligible without the class in the crew, eligible with it");
    for (let i = 0; i < 5; i++) X.EVENTS.pop(); }
  const stateAt = (sd) => { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); const rnd = lcg(sd * 3);
    for (let i = 0; i < 500 && !C.run && C.screen !== "end"; i++) { const L = X.legal(C).filter(m => m.id && m.id !== "restart" && m.id !== "new"); if (!L.length) break; const g = L.filter(m => /^(go|site|step):/.test(m.id)); X.doMove0(C, (g.length && rnd() < 0.5 ? g[0] : L[Math.floor(rnd() * L.length)]).id); } return C; };
  /* A/B: eventData 1 + eventNew 0 + rarity5Rule 0 reproduces today's events: the same state on clones, then every event move */
  { const evNode = { id: 999, type: "event", layer: 2, links: [] }; let abN = 0, bad1 = 0, found = 0, ab = 0;
    for (const sd of [1, 2, 3, 4, 5, 6, 7, 8]) { const C = stateAt(sd); if (!C.run) continue; found++;
      for (let v = 0; v < 6; v++) { const base = structuredClone(C); const r = lcg(sd * 10 + v); base.run.hp = Math.max(1, Math.floor(r() * base.run.maxHp)); if (v === 5) base.run.fi = { s: 1, b: 0 };
        const A = structuredClone(base), B = structuredClone(base); CL.eventData = 0; CL.rarity5Rule = 0; CL.weaponC6b = 0; X.setCUR(A); X.enterNode(A, evNode); const sa = JSON.stringify([A.offer, A.screen, A.rng, A.imps]); const LA = X.legal(A).map(m => m.id);
        CL.eventData = 1; CL.eventNew = 0; X.setCUR(B); X.enterNode(B, evNode); const sb = JSON.stringify([B.offer ? Object.assign({}, B.offer, { ev: undefined }) : null, B.screen, B.rng, B.imps]); const LB = X.legal(B).map(m => m.id);
        CL.eventNew = 1; CL.rarity5Rule = 1; CL.weaponC6b = 1; ab++; if (sa !== sb || JSON.stringify(LA) !== JSON.stringify(LB)) { bad1++; console.log("A/B differs", sd, v); continue; }
        for (const id of LA.filter(x => !/^(restart|new)$/.test(x))) { abN++; const A2 = structuredClone(A), B2 = structuredClone(B); CL.eventData = 0; CL.rarity5Rule = 0; CL.weaponC6b = 0; X.setCUR(A2); const ra = X.doMove0(A2, id); CL.eventData = 1; CL.eventNew = 0; X.setCUR(B2); const rb = X.doMove0(B2, id); CL.eventNew = 1; CL.rarity5Rule = 1; CL.weaponC6b = 1;
          if (ra !== rb || hashOf(A2) !== hashOf(B2) || A2.rng !== B2.rng || A2.heat !== B2.heat) { bad1++; console.log("A/B move differs", sd, v, id); } } } }
    CL.eventData = 1; CL.eventNew = 1; CL.rarity5Rule = 1; CL.weaponC6b = 1;
    ck(found >= 4 && bad1 === 0 && ab >= 20, "A/B: " + ab + " street event nodes (hurt and not, the implant ledger spent and not) and " + abN + " event moves: eventData 1 + eventNew 0 gives the same offer, legal list, state and stream as eventData 0 (" + found + " campaigns reached a street)"); }
  /* preview = result for every option of every new row, on a street and in a Corp HQ room */
  { const snap = C => ({ cr: (C.credits + (C.run ? C.run.unb.credits : 0)), heat: C.heat, hp: C.run ? C.run.hp : null, imps: C.imps.length, cards: C.crew.reduce((a, o) => a + o.deck.length, 0), screen: C.screen });
    let checked = 0, badp = 0; const ctxN = { street: 0, hq: 0 }; const verbsSeen = new Set();
    const mkCtx = (C, hq) => { if (!hq) return C; const H = structuredClone(C); H.run = null; H.D = { hq: true, st: 4, name: "Corp HQ", seed: 0, floor: 0, nodes: [[{ id: 7, type: "event" }]], path: [], fights: [], cur: null, patrol: false }; H.screen = "netrun"; H.runner = H.crew[0].id; return H; };
    for (const sd of [2, 3, 4, 5]) { const C0 = stateAt(sd); if (!C0.run) continue;
      for (const hq of [false, true]) for (const hurt of [false, true]) for (const evId of E.filter(e => e.new_1201).map(e => e.id)) { const Cx = mkCtx(structuredClone(C0), hq); if (!hq && hurt) Cx.run.hp = Math.max(1, Cx.run.maxHp - 4); Cx.heat = hurt ? 45 : 3; Cx.credits = hurt ? 40 : 4; if (Cx.run) Cx.run.unb.credits = hurt ? 12 : 0; ctxN[hq ? "hq" : "street"]++;
        const ev = E.find(e => e.id === evId); X.setCUR(Cx); X.evEnter(Cx, ev); const L = X.legal(Cx).filter(m => /^ev:/.test(m.id));
        for (const m of L) { const q = m.id.slice(3).split(":"); const o = ev.options.find(x => x.id === q[0]); const pv = X.evPreview(Cx, ev, o); const C2 = structuredClone(Cx); const s0 = snap(C2); const n0 = C2.evLog ? C2.evLog.length : 0; X.setCUR(C2); const ok = X.doMove0(C2, m.id); const s1 = snap(C2); const lg = C2.evLog ? C2.evLog.slice(n0) : []; checked++;
          if (!ok) { badp++; console.log("move refused", evId, m.id); continue; } if (o.id === "leave") { if (s0.cr !== s1.cr || s0.heat !== s1.heat || s0.hp !== s1.hp || s0.cards !== s1.cards || s0.imps !== s1.imps) { badp++; console.log("leave changed state", evId); } continue; }
          const res = lg[0] && lg[0].res; if (!res) { badp++; console.log("no result", evId, m.id); continue; }
          const outs = pv.outcomes ? pv.outcomes.map(q2 => q2.gain).concat([pv.fallback]) : [pv.gain]; const gv = res.gain.map(g => g.verb).join(); const match = outs.some(g => g.map(x => x.verb).join() === gv || (x => x)(false));
          let dcr = -(pv.cost.verb === "CREDITS" ? pv.cost.n : 0); for (const g of res.gain) { verbsSeen.add(g.verb); if (g.verb === "CREDITS") dcr += g.n; }
          const okCr = s1.cr - s0.cr === dcr; const dHeat = res.gain.filter(g => g.verb === "HEAT_DOWN").reduce((a, g) => a - g.n, 0) + res.loss.reduce((a, l) => a + l.n, 0); const okHeat = s1.heat - s0.heat === dHeat;
          const okLoss = pv.loss.every((l, i) => res.loss[i] && res.loss[i].n <= l.n); const okCard = pv.cost.verb === "LOSE_CARD" ? s1.cards - s0.cards === -1 : true; const okHp = s1.hp === s0.hp;
          const fixedEq = pv.outcomes ? true : pv.gain.every((g, i) => res.gain[i] && res.gain[i].verb === g.verb && (g.verb === "HEAT_DOWN" ? res.gain[i].n <= g.n : res.gain[i].n === g.n));
          if (!match || !okCr || !okHeat || !okLoss || !okCard || !okHp || !fixedEq) { badp++; console.log("preview != result", evId, m.id, JSON.stringify(pv), JSON.stringify(res), JSON.stringify(s0), JSON.stringify(s1)); } } } }
    ck(checked > 40 && badp === 0, "preview = result: " + checked + " options on " + ctxN.street + " street and " + ctxN.hq + " Corp HQ room states (cost, heat, credits, card counts, no health change; verbs seen " + [...verbsSeen].sort().join(" ") + ")"); }
  /* the implant ledger applies to an event's implant gain; an outcome that cannot apply gives the fallback */
  { const C = stateAt(6);
    if (!C.run) ck(false, "ledger check: no street reached"); else { const ev = { id: "T_IMP", options: [] }; const o = { id: "t", cost: { verb: "NONE" }, loss: [], outcomes: [{ w: 1, gain: [{ verb: "IMPLANT", n: 1 }] }], fallback: [{ verb: "CREDITS", n: 9 }], needs: [] };
      CL.implFree2 = 1; C.run.fi = { s: 0, b: 0 }; const n0 = C.imps.length; const r1 = X.evApply(C, ev, o); const r2 = X.evApply(C, ev, o); ck(r1.gain[0].verb === "IMPLANT" && r2.gain[0].verb === "CREDITS" && C.imps.length === n0 + 1, "an event's implant respects the free-implant ledger (the first shows, the second becomes the fallback credits)"); } }
  /* random campaigns: events reached, no throw, no state without a legal move, health only moves by a heal */
  { let evs = 0, thr = 0, nolegal = 0, hpBad = 0; const byEv = {};
    for (let sd = 11; sd <= 20; sd++) { const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove0(C, m); const rnd = lcg(sd * 5);
      for (let i = 0; i < 300 && C.screen !== "end"; i++) { let L; try { L = X.legal(C).filter(m => m.id && m.id !== "restart" && m.id !== "new"); } catch (e) { thr++; break; } if (!L.length) { nolegal++; break; } const ev = L.filter(m => /^ev:|^heal$|^implant$|^upgrade/.test(m.id)); const goes = L.filter(m => /^go:/.test(m.id)); const m = ev.length ? ev[Math.floor(rnd() * ev.length)] : (goes.length && rnd() < 0.6 ? goes[Math.floor(rnd() * goes.length)] : L[Math.floor(rnd() * L.length)]);
        const hp0 = C.run ? C.run.hp : null, isEv = C.screen === "event"; if (isEv) { evs++; byEv[C.offer.ev || "EV_STASH"] = (byEv[C.offer.ev || "EV_STASH"] || 0) + 1; } try { X.setCUR(C); X.doMove0(C, m.id); } catch (e) { thr++; console.log("throw", sd, i, m.id, String(e).slice(0, 120)); break; } if (isEv && C.run && hp0 != null && C.run.hp < hp0) hpBad++; } }
    ck(thr === 0 && nolegal === 0 && hpBad === 0 && evs > 0, "10 x 300 random-move campaigns: " + evs + " event screens " + JSON.stringify(byEv) + ", no throw, none without a legal move, no health lost at an event"); }
}


/* ================= EPIC (lever epicRetag, data only) ================= */
{ const ret = TK.EPIC_RETAG; ck(ret.length >= 5 && ret.every(k => TK.CARDS[k] && TK.CARDS[k].r === "rare"), "EPIC proposal: " + ret.length + " existing rare cards (" + ret.join(" ") + ")");
  TK.OFFER_TABLE.rows.push({ type: "t_epic", tier: 3, common: 0, uncommon: 0, rare: 0, epic: 100, unique: 0 }); const C = X.newCampaign(5); C.D = { st: 3 };
  CL.epicRetag = 0; const o0 = TK.rollOffer(C, ["FIXER"], 3, true, 2, { type: "t_epic", tier: 3 }); CL.epicRetag = 1; let all = 0, n = 0; for (let i = 0; i < 300; i++) for (const k of TK.rollOffer(C, ["FIXER"], 3, true, 2, { type: "t_epic", tier: 3 })) { n++; if (ret.includes(k)) all++; }
  CL.epicRetag = 0; TK.OFFER_TABLE.rows.pop(); ck(!o0.some(k => TK.rarOf(k) === "epic") && all === n, "epicRetag 0: no card is EPIC (a 100 % EPIC row falls down); epicRetag 1: the retagged cards are the EPIC pool (" + all + " of " + n + " shown)"); }

console.log(bad ? "c8 fixture: " + bad + " failures" : "c8 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
