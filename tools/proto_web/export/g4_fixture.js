#!/usr/bin/env node
/* G4 fixture (page v71-1; designer 2026-12-01 rulings 8 and 10): lever implFree2 (a netrun hands out at most two free implants: one from an event or stash, one from the street's
   final boss; the boss that pays a doctrine pick pays no implant; elites and mid-street racks pay cards only; raids pay no implant) and lever assistRaid (see g3_fixture.js for the raid side).
   Checks: the levers and defaults; lever-0 identity against the base page (implFree2 0, assistRaid 1: random-move campaigns, a state hash after every move); 10 random-move campaigns x 300 moves
   and bot campaigns, with every implant that enters the cell classified by the move that gave it: per netrun (one street, or the Corp HQ rooms) no more than 2 free implants, never 2 from
   the same kind of source, none from a raid or any other screen; a final boss at a doctrine tier pays no implant and the doctrine milestone really fires; no reward page is empty and no
   state has no legal move.   Exit 0 = all checks hold.     node tools/proto_web/export/g4_fixture.js [seed]     (base page: env G4_BASE = a file, else `git show HEAD:` of the page) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "bossPaysDoctrine nrLedger freeImpEvent freeImpsFight".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } else console.log("ok  ", m); };
const CL = X.CL;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
ck(CL.implFree2 === 1 && CL.assistRaid === 0, "implFree2 defaults 1, assistRaid defaults 0");

/* ================= lever-0 identity against the base page ================= */
function loadBase() { let file = process.env.G4_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const B = loadBase();
if (!B) console.log("SKIP identity: no base page (git show failed)");
else if (B.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + B.BUILD_ID + "); set G4_BASE to the previous page");
else { const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), of: C.offer ? [C.offer.cards, C.offer.imps, C.offer.imp] : null, st: C.stn ? C.stn.at : null, cm: C.cityMsg, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp]), C.S.hand.map(h => h.k)] : null, R: C.rs ? [C.rs.round, C.rs.front, C.rs.core, C.rs.credits] : null });
  B.FCS.bot = 1; B.CL.corpAllAct = 0; let same = 0, diff = 0, moves = 0, imps = 0; CL.implFree2 = 0; CL.assistRaid = 1; CL.rarity5Rule = 0; CL.weaponC6b = 0; B.CL.weaponC6b = 0; CL.boss1Camp = 0; CL.eventData = 0; B.CL.rarity5Rule = 0; B.CL.eventData = 0;
  for (const sd of [seed, seed + 1, seed + 2, seed + 3]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 400 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; }
      if (!LA.length) break; const imp = LA.filter(m => m.id === "implant" || /^imp:/.test(m.id)); const id = (imp.length && rnd() < 0.5 ? imp[0] : LA[Math.floor(rnd() * LA.length)]).id; X.setCUR(A); const ra = X.doMove0(A, id); B.setCUR(Bc); const rb = B.doMove0(Bc, id); moves++; if (A.imps.length) imps = Math.max(imps, A.imps.length);
      if (ra !== rb || hashOf(A) !== hashOf(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    ok ? same++ : diff++; }
  CL.implFree2 = 1; CL.assistRaid = 0; CL.rarity5Rule = 1; CL.weaponC6b = 1; B.CL.weaponC6b = 1; CL.boss1Camp = 1; CL.eventData = 1;
  ck(diff === 0 && same === 4, "lever 0 (implFree2 0, assistRaid 1): " + moves + " random moves on 4 campaigns (most implants held " + imps + ") hash the same on the base page (" + B.BUILD_ID + ")"); }

/* ================= the free-implant ledger over random and bot campaigns ================= */
const nets = new Map(); let netN = 0; const R = { grown: 0, throws: 0, nolegal: 0, empty: 0, other: [], over: [], dup: [], rewardBoss: 0, docBoss: 0, docBad: [], bossNoImp: [], eliteImp: [], mid: 0, buy: 0, start: 0, raidGrow: 0, nr: 0 };
const docChecks = [];
function pre(C, id) { const cur = C.D && C.D.cur, run = C.run || (C.D && C.D.hq ? C.D : null); const fin = !!(C.run && cur && cur.type === "rack" && cur.layer === C.run.sg.depth);
  return { screen: C.screen, impsN: C.imps.length, runRef: run, node: cur ? { type: cur.type, layer: cur.layer } : null, fin, doc: fin && C.screen === "fight" ? X.bossPaysDoctrine(C) : false, tier: C.D && C.D.site ? C.D.site.tier : 0, ids: C.imps.slice() }; }
function netOf(p) { if (!p.runRef) return null; if (!nets.has(p.runRef)) nets.set(p.runRef, { n: ++netN, stash: 0, boss: 0, elite: 0, free: 0 }); return nets.get(p.runRef); }
function post(C, id, ok, p) { if (!ok || !p) return;
  if (p.screen === "fight" && p.fin && C.screen === "reward" && C.offer && !C.offer.lost) { R.rewardBoss++; const n = C.offer.imps.length;
    if (p.doc) { R.docBoss++; if (n) R.docBad.push("doctrine boss " + id + " paid " + n + " implants"); docChecks.push({ C, tier: p.tier }); } else if (!netOf(p).boss && !n && C.imps.length < 50) R.bossNoImp.push("boss without a doctrine paid no implant offer (" + id + ")"); }
  if (p.screen === "fight" && C.screen === "reward" && C.offer && !p.fin && p.node && (p.node.type === "elite" || p.node.type === "rack") && C.offer.imps.length) R.eliteImp.push("elite / mid rack offered implants " + JSON.stringify(p.node));
  if (C.screen === "reward" && C.offer && !C.offer.lost && !C.offer.supply && !(C.offer.cards.length || C.offer.imps.length || C.offer.uq || C.offer.powerPick)) R.empty++;
  if (C.screen === "event" && C.offer && !C.offer.imp && !C.offer.street === false && false) R.empty++;
  if (C.imps.length > p.impsN) { for (const k of C.imps) { if (p.ids.includes(k)) continue; R.grown++;
      if (/^imp:/.test(id)) { const n = netOf(p); if (!n) { R.other.push("free implant by " + id + " outside a netrun on " + p.screen); continue } if (p.fin) { n.boss++; if (n.boss > 1) R.dup.push("two boss implants in net " + n.n) } else { n.elite++; R.eliteImp.push("an elite / mid rack implant was taken " + id) } n.free++ }
      else if (id === "implant") { const n = netOf(p); if (!n) { R.other.push("event implant outside a netrun"); continue } n.stash++; n.free++; if (n.stash > 1) R.dup.push("two stash / event implants in net " + n.n) }
      else if (/^buyimp:/.test(id)) R.buy++; else if (/^nr:|^take|^nr/.test(id) && p.screen === "nreward") R.nr++; else if (p.screen === "pick" || /^start|^op:/.test(id)) R.start++;
      else R.other.push("an implant came from the move " + id + " on the screen " + p.screen); } }
  for (const n of nets.values()) if (n.free > 2) R.over.push("net " + n.n + " free " + n.free); }
function legalOk(C) { const L = X.legal(C).filter(m => m.id); if (!L.length) { R.nolegal++; return null } return L }
const oldPre = X.DEV.LOG.pre, oldPost = X.DEV.LOG.post; let cur = null;
X.DEV.LOG.pre = (C, id) => pre(C, id); X.DEV.LOG.post = function (C, id, ok, p) { try { post(C, id, ok, p) } catch (e) { R.throws++; console.log("hook throw", e.stack.split("\n").slice(0, 3).join(" | ")) } return oldPost.apply(this, arguments) };
{ let moves = 0, nrDone = 0, eventSeen = 0, bossSeen = 0;
  for (let k = 0; k < 10; k++) { const r = lcg(300 + k); const C = X.newCampaign(300 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove(C, m);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; const L = legalOk(C); if (!L) break; const L2 = L.filter(m => m.id !== "restart" && m.id !== "new"); if (!L2.length) break;
        const pr = L2.filter(m => m.id === "implant" || /^imp:/.test(m.id) || /^go:/.test(m.id) || m.id === "deploy" || /^runner:/.test(m.id)); const m = pr.length && r() < 0.6 ? pr[Math.floor(r() * pr.length)] : L2[Math.floor(r() * L2.length)]; X.doMove(C, m.id); moves++; if (C.screen === "event") eventSeen++ } catch (e) { R.throws++; console.log("THROW random", 300 + k, i, String(e.stack).split("\n").slice(0, 3).join(" | ")); break } } }
  console.log("  random walk: " + moves + " moves, " + eventSeen + " event screens, " + netN + " netruns seen"); }
/* bot campaigns: they reach bosses and doctrine tiers */
{ const t0 = Date.now(); let seeds = 0;
  for (const sd of (process.env.G4_BOTS || "1,2,3").split(",").map(Number)) { const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove(C, m); try { X.CMA_BOT.runOne(sd, { C }) } catch (e) { R.throws++; console.log("THROW bot", sd, String(e.stack).split("\n").slice(0, 3).join(" | ")) } seeds++;
    console.log("   bot " + sd + ": " + C.result + ", " + C.fights.length + " fights, " + C.imps.length + " implants"); if (!C.cell) continue; for (const d of docChecks.filter(d => d.C === C)) if (!C.cell.ms.includes("tier:" + d.tier)) R.docBad.push("a doctrine boss of tier " + d.tier + " did not fire its milestone (" + C.cell.ms.join(",") + ")"); }
  console.log("  bot campaigns: " + seeds + " in " + Math.round((Date.now() - t0) / 1000) + " s"); }
X.DEV.LOG.pre = oldPre; X.DEV.LOG.post = oldPost;
const per = [...nets.values()]; const mx = per.reduce((a, n) => Math.max(a, n.free), 0);
ck(R.throws === 0, "0 throws (" + R.throws + ")"); ck(R.nolegal === 0, "0 no-legal-move states (" + R.nolegal + ")");
ck(per.length > 5 + 0 && R.grown > 0, "the walk reached " + per.length + " netruns and " + R.grown + " implants entered the cell (shops " + R.buy + ", netrun rewards " + R.nr + ", start " + R.start + ")");
ck(R.over.length === 0 && mx <= 2, "no netrun grants more than 2 free implants (most " + mx + " in one netrun; " + per.filter(n => n.free === 2).length + " netruns with 2, " + per.filter(n => n.free === 1).length + " with 1)");
ck(R.dup.length === 0, "never 2 from the same kind of source (stash / event, boss)" + (R.dup.length ? ": " + R.dup[0] : ""));
ck(R.other.length === 0, "no implant from a raid or any other free source" + (R.other.length ? ": " + R.other[0] : ""));
ck(R.eliteImp.length === 0, "elites and mid-street racks never offer an implant" + (R.eliteImp.length ? ": " + R.eliteImp[0] : ""));
ck(R.docBad.length === 0, "a final boss at a doctrine tier pays no implant and its milestone fires (" + R.docBoss + " such bosses seen, " + R.rewardBoss + " final bosses)" + (R.docBad.length ? ": " + R.docBad[0] : ""));
ck(R.bossNoImp.length === 0, "a final boss with no doctrine pick offers its implant pair" + (R.bossNoImp.length ? ": " + R.bossNoImp[0] : ""));
ck(R.empty === 0, "no reward page is empty (" + R.empty + ")");
{ const C = X.newCampaign(5); X.setCUR(C); C.run = { fi: undefined }; const f = X.nrLedger(C); f.s = 0; ck(X.freeImpEvent(C, "K1") === "K1" && X.freeImpEvent(C, "K2") === undefined, "event ledger: the first event / stash implant shows, the second is dropped"); CL.implFree2 = 0; ck(X.freeImpEvent(C, "K3") === "K3", "event ledger: implFree2 0 never drops"); CL.implFree2 = 1; }
console.log(bad ? "g4 fixture: " + bad + " failures" : "g4 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
