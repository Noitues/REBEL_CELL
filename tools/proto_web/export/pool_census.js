#!/usr/bin/env node
/* C8 Part 3 (designer K2: "if a run can have 6 reward offers, we should have 30 options in the pool"): pool size vs reward offers per run, per class x rarity x netrun tier. COUNTS ONLY (no win rates).
   A "run" = one netrun (a street of tier 1-3, or the Corp HQ rooms); an "offer" = one card reward page (3 cards). Measured on bot campaigns: the pages per netrun and the cards shown per rarity per netrun, by tier (every class pooled:
   the table does not know the class). Pool = the cards a class can be offered at that rarity (class pool + neutral cards; rich REWIRE / POWER cards included, UNIQUE = the class's tier 3 uniques, tier 3 only, EPIC = the epicRetag list).
   ratio = pool / (cards of that rarity shown per run / 3 cards a page) = options per offer; a cell under 5 is flagged. The 'all' column = pool / pages per run.
   node tools/proto_web/export/pool_census.js [seeds=1,2,3,4,5,6,7,8] [minutes=30] [--out file]   -> data/pool_census.json (default) */
"use strict";
const path = require("path"), fs = require("fs");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
X.FCS.bot = 1;
const TK = X.TK, CL = X.CL;
const args = process.argv.slice(2).filter((a, i, A) => a !== "--out" && A[i - 1] !== "--out" && a !== "--from" && A[i - 1] !== "--from"); const oi = process.argv.indexOf("--out"); const outFile = oi > 0 ? process.argv[oi + 1] : path.join(__dirname, "data", "pool_census.json");
const seeds = (args[0] && /^[\d,]+$/.test(args[0]) ? args[0] : "1,2,3,4,5,6,7,8").split(",").map(Number); const budget = (+args[1] || 30) * 60000, t0 = Date.now();
const RAR = ["common", "uncommon", "rare", "epic", "unique"], TIERS = [1, 2, 3, "HQ"], CLASSES = ["GUNNER", "SAPPER", "HACKER", "FIXER"];
const tierOf = C => C.D && C.D.hq ? "HQ" : Math.max(1, Math.min(3, (C.D && C.D.st) | 0));
const nets = {}, pages = {}, shown = {}; for (const t of TIERS) { nets[t] = 0; pages[t] = 0; shown[t] = {}; for (const r of RAR) shown[t][r] = 0; }
const done = []; let perSeed = [];
const fi = process.argv.indexOf("--from"); const fromJ = fi > 0 ? JSON.parse(fs.readFileSync(process.argv[fi + 1], "utf8")) : null;
if (fromJ) { for (const t of TIERS) { nets[t] = fromJ.netruns[t] || 0; pages[t] = fromJ.pages[t] || 0; for (const r of RAR) shown[t][r] = fromJ.cards_shown[t][r] || 0; } done.push(...fromJ.seeds); perSeed = fromJ.per_seed; }
for (const sd of (fromJ ? [] : seeds)) { if (Date.now() - t0 > budget) { console.log("budget spent before seed " + sd); break; }
  const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove(C, m);
  const seen = new Set(), netSeen = new Set(); const oldPost = X.DEV.LOG.post;
  X.DEV.LOG.post = function (Cc, id, ok, p) { const key = Cc.run || (Cc.D && Cc.D.hq ? Cc.D : null); if (key && !netSeen.has(key)) { netSeen.add(key); nets[tierOf(Cc)]++; }
    const o = Cc.offer; if (Cc.screen === "reward" && o && o.cards && !seen.has(o) && !o.lost && !o.powerPick) { seen.add(o); const t = tierOf(Cc); pages[t]++; for (const k of o.cards) shown[t][TK.rarOf(k)]++; } return oldPost.apply(this, arguments); };
  let err = null; try { X.CMA_BOT.runOne(sd, { C }); } catch (e) { err = String(e.stack).slice(0, 200); } X.DEV.LOG.post = oldPost;
  perSeed.push({ seed: sd, result: C.result, err, fights: C.fights.length }); console.log("seed " + sd + " " + C.result + " " + (err || "") + " (" + Math.round((Date.now() - t0) / 1000) + " s)"); done.push(sd); }
/* pools */
const pool = {}; for (const cls of CLASSES) { pool[cls] = {}; for (const r of RAR) pool[cls][r] = new Set(); for (const k of TK.classOffers(cls)) pool[cls][TK.rarOf(k)] && pool[cls][TK.rarOf(k)].add(k); for (const k of TK.UNIQS) if (TK.CARDS[k].ucls === cls) pool[cls].unique.add(k); }
const cells = []; const flagged = [], flaggedCards = [];
for (const cls of CLASSES) for (const t of TIERS) { const n = nets[t] || 0; const pg = n ? pages[t] / n : 0; const row = { class: cls, tier: t, netruns_measured: n, pages_per_run: +pg.toFixed(2) };
  let tot = 0; for (const r of RAR) { const size = (r === "unique" && t !== 3) ? 0 : pool[cls][r].size; tot += size; const cs = n ? shown[t][r] / n : 0; const offersR = cs / 3;
    const tbl = TK.OFFER_TABLE.rows.filter(x => String(x.tier) === String(t)).map(x => x[r]); const inTable = tbl.some(v => v > 0);
    const cell = { rarity: r, pool: size, cards_shown_per_run: +cs.toFixed(2), offers_per_run: +offersR.toFixed(2), ratio: offersR > 0 ? +(size / offersR).toFixed(1) : null, ratio_cards: cs > 0 ? +(size / cs).toFixed(1) : null, in_table: inTable }; cell.flag = inTable && offersR > 0 && size / offersR < 5; cell.flag_cards = inTable && cs > 0 && size / cs < 5; (row[r] = cell); if (cell.flag) flagged.push(cls + " " + t + " " + r + " pool " + size + " / " + cell.offers_per_run + " offers = " + cell.ratio); if (cell.flag_cards) flaggedCards.push(cls + " " + t + " " + r + " pool " + size + " / " + cell.cards_shown_per_run + " cards = " + cell.ratio_cards); }
  const cpr = n ? (RAR.reduce((a2, r) => a2 + shown[t][r], 0) / n) : 0; row.all = { pool: tot, pages_per_run: row.pages_per_run, ratio: pg > 0 ? +(tot / pg).toFixed(1) : null, ratio_cards: cpr > 0 ? +(tot / cpr).toFixed(1) : null, flag: pg > 0 && tot / pg < 5, flag_cards: cpr > 0 && tot / cpr < 5 }; if (row.all.flag) flagged.push(cls + " " + t + " all pool " + tot + " / " + row.pages_per_run + " pages = " + row.all.ratio); if (row.all.flag_cards) flaggedCards.push(cls + " " + t + " all pool " + tot + " / " + cpr.toFixed(1) + " cards = " + row.all.ratio_cards); cells.push(row); }
const out = { note: "C8 Part 3 (designer K2): pool size vs reward offers per run, counts only. run = one netrun (street of tier 1-3, or the Corp HQ rooms); offer = one card reward page of 3 cards. Measured on bot campaigns (seeds " + done.join(",") + "): pages per netrun and cards shown per rarity per netrun by tier, all classes pooled (the table is class-blind). ratio = pool / offers of that rarity per run (cards shown / 3); flag = in the table and under 5 (the designer's 30 options for 6 offers). No new cards in this drop: the flagged cells are the content order.",
  build: X.BUILD_ID, reading: "offers = card reward pages (flag = under 5 pool cards per page of that rarity); the card-based ratio (pool per card shown) is ratio_cards / flagged_cards: read both", seeds: done, per_seed: perSeed, netruns: nets, pages, cards_shown: shown, table: TK.OFFER_TABLE.rows.map(r => ({ type: r.type, tier: r.tier, common: r.common, uncommon: r.uncommon, rare: r.rare, epic: r.epic, unique: r.unique })), cells, flagged, flagged_cards: flaggedCards };
fs.writeFileSync(outFile, JSON.stringify(out, null, 1) + "\n"); console.log("wrote " + outFile + "; netruns " + JSON.stringify(nets) + "; pages " + JSON.stringify(pages) + "; flagged " + flagged.length + " (cards reading " + flaggedCards.length + ")"); console.log("done in " + Math.round((Date.now() - t0) / 1000) + " s");
