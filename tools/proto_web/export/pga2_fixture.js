#!/usr/bin/env node
/* PGA2 fixture (page v77-1; designer 2026-12-02, audit v2 answers Q3 A, Q5 A, Q7 A).
   Part A (Q7): the talentBoth / gapC1 / implantRaid scaffolding is gone (grep proof), and nothing else moved.
   Part B (Q5): the nine name reads are tag reads (old set = new set per object), and the three tables agree (page CARDTAGS, ops/cards.ops.json tags).
   Part C (Q3, lever implTrig2): CORTEX, PLATED, EMITTER, THORNCOAT, DEEPWELL, DOSSIERCHIP are one trigger each: no status at the start of a fight, the trigger fires exactly when its line
   says and not otherwise, preview == result, only while the carrier is the runner, a save / load between the trigger and the payoff, determinism.
   Identity: with implTrig2 0 the page equals the base page (env PGA2_BASE = a file, else `git show HEAD:` of the page) on 60 seeded fights and 2 bot campaigns of random moves.
   Exit 0 = all checks hold.     node tools/proto_web/export/pga2_fixture.js */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "trigSkip startStreetFight runImps runOp IMPTRIG giveImp".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } else if (process.env.PGA2_V) console.log("ok  ", m); };
const TK = X.TK, CL = X.CL, LV = TK.LV;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const EXP = __dirname, PROTO = path.join(__dirname, "..");

/* ---------- 0. the lever and its numbers ---------- */
ck(CL.implTrig2 === 1 && CL.trigSkipEn === 2, "implTrig2 default 1, trigSkipEn 2");
ck(LV.trigPlating === 1 && LV.trigFocus === 1 && LV.trigShroud === 1 && LV.trigThorns === 1 && LV.trigThornsMax === 3 && LV.trigMark === 1, "trigger numbers: PLATING 1, FOCUS 1, SHROUD 1, THORNS 1 (max 3), MARK 1");
ck(LV.implStartPlating === 1 && LV.implStartFocus === 1 && LV.implStartShroud === 2 && LV.implStartThorns === 1 && LV.dossierMarks === 2 && LV.deepWell === 1, "the old bonuses are levers beside the new numbers (1 / 1 / 2 / 1 / 2 marks / deep well 1)");

/* ---------- 1. grep proof: the three lever names are gone from the page and the export ---------- */
{ const NAMES = /talentBoth|gapC1|implantRaid/; const hits = [];
  const scan = (f) => { if (NAMES.test(fs.readFileSync(f, "utf8"))) hits.push(path.relative(PROTO, f)); };
  scan(path.join(PROTO, "campaign_auto.html"));
  const walk = d => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) { if (e.name !== "city_grids") walk(p); } else if (/\.(js|json)$/.test(e.name) && e.name !== "pga2_fixture.js") scan(p); } };
  walk(EXP);
  ck(hits.length === 0, "talentBoth / gapC1 / implantRaid appear nowhere in the page or the export (js, json, goldens): " + hits.slice(0, 4).join(", "));
  const envHits = ["README.md", "golden_port/README.md"].filter(f => /(talentBoth|gapC1|implantRaid):/.test(fs.readFileSync(path.join(EXP, f), "utf8")));
  ck(envHits.length === 0, "no replay env line carries the three names: " + envHits.join(", "));
  const lv = JSON.parse(fs.readFileSync(path.join(EXP, "data", "levers.json"), "utf8")).levers.map(r => r.id);
  ck(["c1Net", "c1Raid", "c2Net", "c2Raid", "c2StackMax", "talentBand", "benchTalentPct", "c4Price", "c4PriceAdd", "c4Val", "talBenchTenths", "imxPct"].every(k => !lv.includes(k) && !(k in CL) && !(k in LV) && !(k in X.AM.LVDEF)), "the levers of the three scaffolds are gone"); }

/* ---------- 2. Part B: the nine name reads are tag reads ---------- */
const OLD = { disabler: ["SCRAMBLE", "DISARM", "SPOOF", "LOCKDOWN", "STALL", "SIGNALLOSS", "FLATLINE"], aoe: ["OVERLOAD", "SALVO", "DETONATE", "SHRAPNEL", "BARRAGE", "FIRESTORM", "ORBITAL", "SCATTER", "SHOCKWAVE", "FALLOUT", "DOMINO", "BROADCAST", "GUNLINE"], breach: ["BREACH"], splice: ["SPLICE"], nudge: ["NUDGE"], spin: ["NUDGE", "CALIBRATE"] };
{ const tagSet = t => Object.keys(TK.CARDTAGS).filter(k => TK.CARDTAGS[k].includes(t)).sort(); const eq = (a, b) => JSON.stringify([...a].sort()) === JSON.stringify([...b].sort());
  const adj = Object.keys(TK.CARDS).filter(k => TK.CARDS[k].t === "adj");
  for (const [obj, tag, old] of [["TWIN", "breach", OLD.breach], ["U_KEY", "splice", OLD.splice], ["BACKDOOR", "backdoor_ok", adj], ["GYROSTAB", "nudge", OLD.nudge], ["LONGNUDGE", "spin", OLD.spin], ["SNAPNUDGE", "spin", OLD.spin], ["ROOTACCESS", "disabler", OLD.disabler], ["SNARE", "disabler", OLD.disabler], ["SHAPED", "aoe", OLD.aoe], ["CLUSTERPACK", "aoe", OLD.aoe]])
    ck(eq(tagSet(tag), old), obj + ": old set = new set (tag " + tag + ", " + old.length + " cards)");
  const ops = JSON.parse(fs.readFileSync(path.join(EXP, "ops", "cards.ops.json"), "utf8")); const opsRows = ops.cards || ops;
  for (const tag of ["aoe", "disabler", "nudge", "spin", "breach", "splice", "backdoor_ok"]) { const o = Object.keys(opsRows).filter(k => (opsRows[k].tags || []).includes(tag)); ck(eq(o, tagSet(tag)), "ops/cards.ops.json tags = the page table for " + tag); }
  const src = fs.readFileSync(path.join(PROTO, "campaign_auto.html"), "utf8");
  ck(!/\bAOE_CARDS\b|\bDISABLERS\b/.test(src), "no AOE_CARDS / DISABLERS name list left in the page"); }

/* ---------- 3. identity with the base page (implTrig2 0) ---------- */
function loadBase() { let html; const f = process.env.PGA2_BASE; if (f) html = fs.readFileSync(f, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA=CMA;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const B = process.env.PGA2_SKIP_ID ? null : loadBase();
if (!B) console.log("SKIP identity: no base page (or PGA2_SKIP_ID)");
else {
  B.FCS.bot = 1; if (!process.env.PGA2_UNPINNED) for (const k of ["gapC1", "talentBoth", "implantRaid"]) B.CL[k] = 0;   /* the three rejected levers are 0 everywhere (the goldens pin them) */
  CL.implTrig2 = 0;
  const strip = S => S ? JSON.stringify({ t: S.turn, r: S.rot, e: S.en, ph: S.ph, o: S.outcome, h: S.rhp, sg: S.segs, hand: S.hand.map(c => c.k + c.up), dr: S.draw.length, rs: S.rs, cs: S.cs, mk: S.marks, g: S.guard, ch: S.charges, pw: S.powers }) : "";
  const fightSpecs = fs.readdirSync(path.join(EXP, "data", "golden", "fights")).sort().map(f => JSON.parse(fs.readFileSync(path.join(EXP, "data", "golden", "fights", f), "utf8"))).filter(g => g.kind === "fight" && g.spec && !g.spec.boss1 && !g.spec.boss2 && !g.spec.boss3);
  let fights = 0, fbad = 0, steps = 0;
  for (let k = 0; fights < 60; k++) { const g = fightSpecs[k % fightSpecs.length]; const spec = JSON.parse(JSON.stringify(g.spec)); spec.seed = (spec.seed || 1) + 17 * Math.floor(k / fightSpecs.length) + 1;
    const scn = g.scenario || spec; let ra, rb; try { ra = X.CMA.scenario(scn); rb = B.CMA.scenario(scn); } catch (e) { continue; } if ((ra && ra.ok === false) || (rb && rb.ok === false)) continue; fights++;
    const rnd = lcg(spec.seed * 31 + k); let ok = true;
    for (let i = 0; i < 60; i++) { const SA = X.CMA.C.S, SB = B.CMA.C.S; if (strip(SA) !== strip(SB)) { ok = false; break; } if (!SA || SA.outcome) break;
      const mv = st => st.moves.map(m => typeof m === "string" ? m.split(" — ")[0].trim().split(/\s+/)[0] : m.id).filter(Boolean); const LA = mv(X.CMA.state()).map(id => ({ id })), LB = mv(B.CMA.state()).map(id => ({ id })); if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; break; } if (!LA.length) break;
      const id = LA[Math.floor(rnd() * LA.length)].id; const a = X.CMA.move(id), b = B.CMA.move(id); steps++; if ((a && a.ok) !== (b && b.ok)) { ok = false; break; } }
    if (!ok) { fbad++; console.log("fight differs", g.id, spec.seed); } }
  ck(fights === 60 && fbad === 0, "implTrig2 0: 60 seeded fights (" + steps + " random moves) equal the base page (" + B.BUILD_ID + "), differing " + fbad);
  const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), of: C.offer ? [C.offer.cards, C.offer.imps] : null, st: C.stn ? C.stn.at : null, cm: C.cityMsg, S: strip(C.S) });
  let same = 0, diff = 0, moves = 0;
  for (const sd of [2, 3]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 600 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; } if (!LA.length) break;
      const id = LA[Math.floor(rnd() * LA.length)].id; X.setCUR(A); const ra = X.doMove0(A, id); B.setCUR(Bc); const rb = B.doMove0(Bc, id); moves++;
      if (ra !== rb || hashOf(A) !== hashOf(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    ok ? same++ : diff++; }
  ck(diff === 0 && same === 2, "implTrig2 0: " + moves + " random moves on 2 bot campaigns hash the same on the base page");
  /* the real campaign bot, start to finish, on both pages: the result record (won, ops, counts) is identical */
  { const rec = r => { const o = JSON.parse(JSON.stringify(r)); delete o.ms; return JSON.stringify(o); }; let eq = 0, n = 0; for (const sd of (process.env.PGA2_FAST ? [] : [2, 3])) { n++; X.setCUR(null); const ra = rec(X.CMA_BOT.runOne(sd)), rb = rec(B.CMA_BOT.runOne(sd)); if (ra === rb) eq++; else console.log("bot campaign differs", sd, ra.slice(0, 160), rb.slice(0, 160)); }
    ck(eq === n, "implTrig2 0: " + n + " full bot campaigns (CMA_BOT.runOne) give the same result record on the base page"); }
  CL.implTrig2 = 1; }

/* ---------- 4. Part C: the six triggers (campaign street cfg: cfg.trig2 = CL.implTrig2) ---------- */
const C0 = X.newCampaign(7); X.setCUR(C0); for (const m of X.CMA_BOT.startMoves(C0, X.CMA_BOT.PAIRS[0])) X.doMove0(C0, m);
const op0 = C0.crew[0], node = { type: "fight", tier: 1, arch: "bunker", pv: "" };
const ASL = (...cls) => cls.map((c, i) => ({ oid: 50 + i, cs: "B" + i, cls: c, rid: [] }));
const ASC = list => ({ list, uses: 2, hit: CL.assistHit, guard: CL.assistGuard, mend: CL.assistMend, draw: CL.assistDraw });
/** a fight on the page's own cfg path (streetCfg); imps = the runner's implants; o.on = implTrig2 for this fight */
function fight(imps, o) {
  o = o || {}; const save = { imps: C0.imps, own: C0.impOwn, t2: CL.implTrig2 }; C0.imps = imps; C0.impOwn = null; CL.implTrig2 = o.on === undefined ? 1 : o.on;
  const op = { ...op0 }; delete op.wheel; op.tal = []; const cfg = X.streetCfg(C0, node, op, 20, 20); delete cfg.as; if (o.as) cfg.as = o.as; if (o.cfg) Object.assign(cfg, o.cfg);
  C0.imps = save.imps; C0.impOwn = save.own; CL.implTrig2 = save.t2;
  const S = TK.newFight(cfg, o.seed || 3, op.deck.map(c => ({ ...c })));
  S.cs = {}; S.hand = (o.hand || []).map((k, i) => ({ k, id: 900 + i, up: 0 })); S.draw = ["BREACH", "BREACH", "BREACH", "BREACH"].map((k, i) => ({ k, id: 950 + i, up: 0 })); S.discard = [];
  for (let i = 0; i < S.segs.length; i++) { const sp = (o.segs && o.segs[i]) || (i === 0 ? { owner: "us", hp: 3 } : { owner: "corp", hp: 20, type: "NODE" }); S.segs[i] = { owner: sp.owner, type: sp.type || S.segs[i].type, hp: sp.hp, virus: 0, st: {} } }
  if (o.en !== undefined) S.en = o.en; if (o.mod) o.mod(S); return S; }
const none = S => !S.rs.PLATING && !S.rs.FOCUS && !S.rs.SHROUD && !S.rs.THORNS;
{ /* no status at the start of a fight; the old bonus at implTrig2 0 */
  for (const [k, st, n] of [["PLATED", "PLATING", 1], ["CORTEX", "FOCUS", 1], ["EMITTER", "SHROUD", 2], ["THORNCOAT", "THORNS", 1]]) { const a = fight([k]), b = fight([k], { on: 0 }); ck(none(a), k + " (implTrig2 1): no status at the start of a fight"); ck(b.rs[st] === n, k + " (implTrig2 0): " + st + " " + n + " at the start of a fight (the base bonus)"); }
  const e0 = fight([]).en, a = fight(["DEEPWELL"]), b = fight(["DEEPWELL"], { on: 0 }); ck(a.en === e0 && b.en === e0 + 1, "DEEPWELL: no energy at the start of a fight (implTrig2 1); +1 at implTrig2 0");
  const d1 = fight(["DOSSIERCHIP"]), d0 = fight(["DOSSIERCHIP"], { on: 0 }); ck(Object.keys(d1.marks).length === 0 && Object.keys(d0.marks).length === 2, "DOSSIERCHIP: no segment starts MARKED (implTrig2 1); 2 at implTrig2 0"); }

{ /* PLATED: a bench assist is used */
  const asc = ASC(ASL("GUNNER", "FIXER")); const S = fight(["PLATED"], { as: asc }); const P0 = S.rs.PLATING || 0;
  ck(TK.play !== undefined && P0 === 0, "PLATED: none before an assist");
  const R = fight(["PLATED"], { as: asc, hand: ["BREACH"] }); TK.play(R, 0, { seg: 5 }); ck(!R.rs.PLATING, "PLATED: playing a card gives no PLATING");
  const ok = TK.assist(S, 50, 5); ck(ok && S.rs.PLATING === 1, "PLATED: the assist gives PLATING 1 (" + S.rs.PLATING + ")");
  ck(TK.assist(S, 51, 0) && S.rs.PLATING === 2, "PLATED: a second assist (another bench operative) adds PLATING 1 (" + S.rs.PLATING + ")");
  const N = fight([], { as: asc }); TK.assist(N, 50, 5); ck(!N.rs.PLATING, "PLATED: no implant, no PLATING");
  const Z = fight(["PLATED"], { as: asc, on: 0 }); TK.assist(Z, 50, 5); ck(Z.rs.PLATING === 1 && Z.rs.PLATING === 1, "PLATED (implTrig2 0): the start bonus only (PLATING 1), the assist adds none (" + Z.rs.PLATING + ")");
  /* preview == result: the same assist on a clone gives what the real one gives */
  const P1 = fight(["PLATED"], { as: asc }), Pc = TK.cloneS(P1); TK.assist(Pc, 50, 5); TK.assist(P1, 50, 5); ck(JSON.stringify(Pc.rs) === JSON.stringify(P1.rs) && Pc.rs.PLATING === 1, "PLATED: preview (a clone) == result"); }

{ /* EMITTER: the corp takes one of your segments */
  const take = S => { const ev = TK.newEv(); TK.hit(S, 0, 99, ev, "the corp"); return ev; };
  const mk = (imps, o) => fight(imps, { ...(o || {}), segs: { 0: { owner: "us", hp: 3 }, 1: { owner: "us", hp: 3 } } });
  const S = mk(["EMITTER"]); take(S); ck(S.segs[0].owner === "corp" && S.rs.SHROUD === 1, "EMITTER: the corp taking a wedge of yours gives SHROUD 1 (" + S.segs[0].owner + " " + S.rs.SHROUD + ")");
  const S2 = mk(["EMITTER"]); TK.hit(S2, 5, 99, TK.newEv()); ck(!S2.rs.SHROUD, "EMITTER: you taking a corp wedge gives none");
  const N = mk([]); take(N); ck(!N.rs.SHROUD, "EMITTER: no implant, no SHROUD");
  const Z = mk(["EMITTER"], { on: 0 }); take(Z); ck(Z.rs.SHROUD === 2, "EMITTER (implTrig2 0): SHROUD 2 from the start only (" + Z.rs.SHROUD + ")");
  const T = mk(["EMITTER"]); take(T); T.segs[1].hp = 99; ck(T.rs.SHROUD === 1, "EMITTER: one take, one SHROUD"); }

{ /* THORNCOAT: a GUARD blocks a hit */
  const blk = (S, i) => { const ev = TK.newEv(); return TK.hit(S, i, 2, ev, "pro"); };
  const S = fight(["THORNCOAT"], { segs: { 0: { owner: "us", hp: 9 }, 1: { owner: "us", hp: 9 } }, mod: S => { S.guard[0] = 5; } });
  ck(!S.rs.THORNS && blk(S, 1) > 0 && !S.rs.THORNS, "THORNCOAT: an unguarded hit gives no THORNS");
  blk(S, 0); ck(S.rs.THORNS === 1 && S.guard[0] === 4, "THORNCOAT: a GUARD blocking a hit gives THORNS 1 (" + S.rs.THORNS + ")"); blk(S, 0); blk(S, 0); blk(S, 0); ck(S.rs.THORNS === 3, "THORNCOAT: capped at trigThornsMax 3 (" + S.rs.THORNS + ")");
  const Z = fight(["THORNCOAT"], { on: 0, segs: { 0: { owner: "us", hp: 9 } }, mod: S => { S.guard[0] = 5; } }); blk(Z, 0); ck(Z.rs.THORNS === 1, "THORNCOAT (implTrig2 0): THORNS 1 from the start only, a block adds none (" + Z.rs.THORNS + ")");
  const N = fight([], { segs: { 0: { owner: "us", hp: 9 } }, mod: S => { S.guard[0] = 5; } }); blk(N, 0); ck(!N.rs.THORNS, "THORNCOAT: no implant, no THORNS"); }

{ /* CORTEX: one of your segments fires twice in one turn, once a fight */
  const mk = imps => fight(imps, { segs: { 0: { owner: "us", hp: 5, type: "TURRET" }, 1: { owner: "us", hp: 5, type: "TURRET" } } });
  const S = mk(["CORTEX"]); const fire = i => TK.fire(S, i, TK.newEv());
  fire(0); ck(!S.rs.FOCUS, "CORTEX: one fire gives nothing"); fire(1); ck(!S.rs.FOCUS, "CORTEX: two different wedges firing once each gives nothing"); fire(0); ck(S.rs.FOCUS === 1, "CORTEX: the same wedge firing twice in one turn gives FOCUS 1 (" + S.rs.FOCUS + ")");
  fire(0); fire(0); ck(S.rs.FOCUS === 1, "CORTEX: once a fight");
  const T = mk(["CORTEX"]); T.turn = 2; const f2 = i => TK.fire(T, i, TK.newEv()); f2(0); T.turn = 3; f2(0); ck(!T.rs.FOCUS, "CORTEX: a fire on one turn and a fire on the next is not twice in one turn");
  const Z = mk(["CORTEX"]), Zc = TK.cloneS(Z); TK.fire(Zc, 0, TK.newEv()); TK.fire(Z, 0, TK.newEv()); ck(!Z.rs.FOCUS && !Zc.rs.FOCUS, "CORTEX: a clone's fire is not counted on the real fight (the preview does not leak)");
  TK.fire(Zc, 0, TK.newEv()); const Zr = TK.cloneS(Z); TK.fire(Zr, 0, TK.newEv()); TK.fire(Z, 0, TK.newEv()); ck(Zr.rs.FOCUS === 1 && Z.rs.FOCUS === 1, "CORTEX: preview (a clone) == result");
  const N = mk([]); TK.fire(N, 0, TK.newEv()); TK.fire(N, 0, TK.newEv()); ck(!N.rs.FOCUS, "CORTEX: no implant, no FOCUS");
  const Y = fight(["CORTEX"], { on: 0, segs: { 0: { owner: "us", hp: 5, type: "TURRET" } } }); TK.fire(Y, 0, TK.newEv()); TK.fire(Y, 0, TK.newEv()); ck(Y.rs.FOCUS === 1, "CORTEX (implTrig2 0): FOCUS 1 from the start only (" + Y.rs.FOCUS + ")"); }

{ /* DOSSIERCHIP: the first corp segment a pointer lands on in each fight */
  const S = fight(["DOSSIERCHIP"]), own0 = S.segs.map(g => g.owner), post = TK.cloneS(S), fc = TK.resolve(TK.cloneS(S));
  const ev = TK.endTurn(S), first = ev.ptr.find(i => own0[i] === "corp"), marked = Object.keys(S.marks).map(Number), N = fight([]); TK.endTurn(N);
  ck(first !== undefined, "DOSSIERCHIP: a pointer lands on a corp wedge in this setup (" + ev.ptr.join(",") + ")");
  ck(marked.length === 1 && marked[0] === first, "DOSSIERCHIP: exactly the first corp wedge a pointer landed on is MARKED (" + marked.join(",") + " vs " + first + ")");
  ck(Object.keys(N.marks).length === 0, "DOSSIERCHIP: no implant, no MARK");
  ck(S.dossierDone === true, "DOSSIERCHIP: once a fight (state flag)");
  const R = TK.cloneS(post), evR = TK.resolve(R); ck(JSON.stringify(R.marks) === JSON.stringify(S.marks) && JSON.stringify(evR.ptr) === JSON.stringify(ev.ptr), "DOSSIERCHIP: preview (resolve on a clone) == result");
  const Q = fight(["DOSSIERCHIP"]); TK.endTurn(Q); const m1 = Object.keys(Q.marks).length; TK.endTurn(Q); ck(m1 === 1 && Q.dossierDone === true, "DOSSIERCHIP: the second turn marks no new wedge through the trigger");
  const Z = fight(["DOSSIERCHIP"], { on: 0 }); TK.endTurn(Z); ck(!Z.dossierDone, "DOSSIERCHIP (implTrig2 0): the start bonus only, the pointer marks nothing new"); }

/* DEEPWELL: skipping a payload reward gives the next fight of the street +2 energy */
function street(seed) { const C = X.newCampaign(seed); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[0])) X.doMove0(C, m); const id = C.crew[0].id; X.doMove0(C, "site:A1@" + id); return C; }
const reward = (C, extra) => { C.screen = "reward"; C.offer = { cards: ["BREACH", "SHOCK", "TAG"], imps: [], forOp: C.run.op, forCls: C.crew.find(o => o.id === C.run.op).cls, cardTaken: false, impTaken: true, packN: 0, ...(extra || {}) }; };
const sNode = { type: "fight", tier: 1, arch: "bunker", pv: "", layer: 1, place: "here", id: 1 };
{ const run = (imps, mv, on) => { CL.implTrig2 = on === undefined ? 1 : on; const C = street(2); C.imps = imps.slice(); C.impOwn = null; reward(C); const r = X.doMove0(C, mv); const sk = C.run && C.run.skipEn; X.startStreetFight(C, sNode); const en1 = C.S.en; const left = C.run && C.run.skipEn; X.startStreetFight(C, sNode); const en2 = C.S.en; CL.implTrig2 = 1; return { C, r, sk, en1, left, en2 }; };
  const base = run([], "card:skip"), d = run(["DEEPWELL"], "card:skip"), t = run(["DEEPWELL"], "card:BREACH"), z = run(["DEEPWELL"], "card:skip", 0);
  ck(d.sk === 2 && d.en1 === base.en1 + 2 && d.left === 0 && d.en2 === base.en2, "DEEPWELL: a skipped payload reward gives the next fight +2 energy (" + d.en1 + " vs " + base.en1 + "), spent once (the one after: " + d.en2 + " vs " + base.en2 + ")");
  ck(!t.sk && t.en1 === base.en1, "DEEPWELL: a TAKEN reward gives nothing");
  ck(!base.sk && base.en1 === base.en2, "DEEPWELL: no implant, no energy after a skip");
  ck(!z.sk && z.en1 === base.en1 + 1, "DEEPWELL (implTrig2 0): +1 energy at the start of every fight (the base bonus), a skip adds none (" + z.en1 + " vs " + base.en1 + ")");
  /* only while its carrier is the runner (G2 rule): DEEP WELL carried by another operative gives nothing */
  { CL.implTrig2 = 1; const C = street(2); const o2 = X.AM.clone(C.crew[0]); o2.id = C.oidN++; o2.cs = "TWO"; o2.tal = []; delete o2.wheel; C.crew.push(o2); C.imps = ["DEEPWELL"]; C.impOwn = { DEEPWELL: o2.id }; reward(C); X.doMove0(C, "card:skip"); X.startStreetFight(C, sNode); ck(!C.run.skipEn && C.S.en === base.en1, "DEEPWELL: carried by the bench, the runner's skip gives nothing (G2 rule)");
    for (const k of ["PLATED", "CORTEX", "EMITTER", "THORNCOAT", "DOSSIERCHIP"]) { const D = street(2); const o3 = X.AM.clone(D.crew[0]); o3.id = D.oidN++; o3.cs = "TWO"; o3.tal = []; delete o3.wheel; D.crew.push(o3); D.imps = [k]; D.impOwn = { [k]: o3.id }; X.startStreetFight(D, sNode); ck(!D.S.cfg.imp[k], k + ": carried by the bench, absent from the runner's fight cfg (G2 rule)"); } }
  /* save / load between the trigger and the payoff */
  { CL.implTrig2 = 1; const C = street(2); C.imps = ["DEEPWELL"]; C.impOwn = null; reward(C); X.doMove0(C, "card:skip"); X.setCUR(C); const sn = X.CMA.saveText(); const sk = C.run.skipEn;
    X.CMA.load(sn); const L = X.getCUR(); ck(sk === 2 && L.run && L.run.skipEn === 2, "DEEPWELL: the banked energy survives a save / load (" + (L.run && L.run.skipEn) + ")"); X.startStreetFight(L, sNode); ck(L.S.en === base.en1 + 2, "DEEPWELL: the payoff after the load (" + L.S.en + " vs " + base.en1 + "+2)"); }
  /* determinism */
  const d2 = run(["DEEPWELL"], "card:skip"); ck(d2.en1 === d.en1 && d2.sk === d.sk, "DEEPWELL: the same run twice pays the same"); }

/* determinism of the fight triggers: the same scripted fight twice */
{ const play = () => { const S = fight(["PLATED", "EMITTER", "THORNCOAT", "CORTEX", "DOSSIERCHIP"], { as: ASC(ASL("GUNNER")), hand: ["BREACH", "BREACH"], segs: { 0: { owner: "us", hp: 4, type: "TURRET" }, 1: { owner: "us", hp: 2 } }, mod: S => { S.guard[1] = 2; } }); TK.assist(S, 50, 5); TK.fire(S, 0, TK.newEv()); TK.fire(S, 0, TK.newEv()); TK.endTurn(S); TK.endTurn(S); return JSON.stringify({ rs: S.rs, m: S.marks, e: S.en, sg: S.segs.map(g => [g.owner, g.hp]), g: S.guard }); };
  ck(play() === play(), "the six triggers are deterministic (same scripted fight twice, same end state)"); }

console.log(bad ? "pga2_fixture: " + bad + " failure(s)" : "pga2_fixture: all checks hold");
process.exit(bad ? 1 : 0);
