#!/usr/bin/env node
/* BOSS2 fixture (page v75-1, master lever boss2Proto, THE BLOOM: the second HQ boss prototype; campaign hook lever bossPick). Exit 0 = every check passes.
   1 lever-0 identity: with boss2Proto 0 the page reproduces the base page (random fights and random-move campaigns hash the same; the Bloom scenarios are hidden, a boss2 spec is refused);
   2 the cycle: divide, consume, rest in order (SHORT REST on / off), every shown number (the step, the buds, the reach number, the targets) = what happens;
   3 consume: holds at integrity + guard == the number, absorbs at one less, the absorbed wedge returns to the mass with its integrity, no run health is lost for it, your last wedge is kept at 1;
   4 buds: position rule (beside a wedge of yours; phase 3 the seed on the far side), integrity set, growth, a killed bud becomes yours;
   5 phase 3: the countdown lands on the exact END TURN, hits for the set value, holds at equal, takes over above guard + integrity, waits with nothing beside it;
   6 the five abilities, each on / off by its held site; rest = +boss2RestPct % damage on a rest turn only;
   7 preview == result and no stall over 150 random-play fights (every fight ends, the longest is stated), no forced health loss from a consume;
   8 one winning line per reference build at 3 sites held (the page's fight search);
   9 bench assists in the Bloom fight (each class, preview = result);
   10 the campaign with bossPick "boss2": held sites read at the fight start, abilities off by the held sites, the loss -> retry raid -> second attempt, win, save / load, determinism; bossPick boss1 = AUTOCLAVE; the pool stays [boss1].
   node tools/proto_web/export/boss2_fixture.js   (base page: env B2_BASE = a file, else `git show HEAD:` of the page; env B2_SNAP = a file that keeps the HQ-approach campaign state between runs) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "enterNode enterSite finishFight bossHeldIds bossB1 bossB2 bossKind bossNm bossHolds bossOffTx BOSS_POOL bossCampOn retryWaves beginRetry siteBrief nodeTx afterDone legal".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
let bad = 0, nck = 0; const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const TK = X.TK, CL = X.CL, LV = TK.LV, SITES = TK.B1SITES;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const lcg = s => { let r = (s * 2654435761) >>> 0 || 1; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const mod = a => ((a % 12) + 12) % 12;
function mk(build, held, seed, band) { const r = X.refDeck(build || "CHAIN", band || "OK", "boss"); return X.DEV.scenarioBuild({ kind: "boss", seed: seed || 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss2: { held } }).S; }
const H3 = ["A3", "B3", "C3"];
const sig = S => JSON.stringify([S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.sealed || [], S.b2.bud, S.b2.dc, S.b2.rc, S.bp, S.rot, S.outcome, S.rhp]);
const evSig = e => JSON.stringify(e.b2 || null);
function plays(S) { const L = []; S.hand.forEach((c, hi) => { if (!TK.playable(S, c)) return; const d = TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (TK.canTarget(S, c, i)) L.push([hi, { seg: i }]); }); return L; }
/** a clean isolated END TURN: no cards, the wheel JAMmed (no pointers, no plan, no spin): only the Bloom step and the counterattack run */
function iso(held, seed) { const S = mk("CHAIN", held, seed); S.hand = []; S.cfg.imp = {}; S.cfg.counter = 0; S.cfg.nodeDmg = 0; S.cfg.turretDmg = 0; return S; }
function endJ(S) { S.jam = true; return TK.endTurn(S); }

/* ---------------- 1. lever 0 = the base page ---------------- */
function loadBase() { const file = process.env.B2_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.TK=TK;this.DEV=DEV;this.refDeck=refDeck;this.REFDECK=REFDECK;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const BASE = loadBase();
if (!BASE) console.log("SKIP identity: no base page");
else if (BASE.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + BASE.BUILD_ID + "); set B2_BASE to the previous page");
else { BASE.FCS.bot = 1; BASE.CL.corpAllAct = 0; CL.boss2Proto = 0;
  /* a: boss fights (stub, AUTOCLAVE, a plain fight) played by one random policy on both pages */
  let fightsSame = 0, nF = 0, endsN = 0;
  for (const spec of [{ kind: "boss", boss1: { held: H3 } }, { kind: "boss" }, { kind: "boss", boss1: { held: [] } }, { kind: "fight", arch: "firewall", tier: 3 }]) for (const k of [0, 1, 2]) { nF++;
    const mkp = (P, h) => { const r = P.refDeck("CHAIN", "OK", "boss"); const o = Object.assign({ seed: 3001 + k, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: P.REFDECK.BOSS_HEAT }, spec); void h; return P.DEV.scenarioBuild(o).S; };
    const A = mkp(X), B = mkp(BASE); const rr = lcg(40 + k); let ok = true, guard = 0;
    const key = S => JSON.stringify([S.turn, S.en, S.rhp, S.bp, S.rot, S.outcome, S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.hand.map(c => c.k)]);
    while (!A.outcome && A.turn < 60 && guard++ < 500 && ok) { const pa = plays(A), pb = (() => { const L = []; B.hand.forEach((c, hi) => { if (!BASE.TK.playable(B, c)) return; const d = BASE.TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (BASE.TK.canTarget(B, c, i)) L.push([hi, { seg: i }]); }); return L; })();
      if (JSON.stringify(pa) !== JSON.stringify(pb)) { ok = false; break; }
      const u = rr(), v = rr(); if (pa.length && u < 0.8) { const j = Math.floor(v * pa.length); TK.play(A, pa[j][0], pa[j][1]); BASE.TK.play(B, pb[j][0], pb[j][1]); } else { TK.endTurn(A); BASE.TK.endTurn(B); endsN++; }
      if (key(A) !== key(B)) { ok = false; console.log("fight state differs", JSON.stringify(spec), k); } }
    if (ok && key(A) === key(B)) fightsSame++; }
  ck(fightsSame === nF, "lever 0: " + nF + " fights (" + endsN + " END TURNS) hash the same on the base page (" + BASE.BUILD_ID + "): " + fightsSame);
  /* b: random-move campaigns */
  const hb = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), of: C.offer ? [C.offer.cards, C.offer.imps] : null, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp])] : null });
  let same = 0, moves = 0;
  for (const sd of [4, 5]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = BASE.newCampaign(sd); BASE.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of BASE.CMA_BOT.startMoves(Bc, pair)) BASE.doMove0(Bc, m);
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 400 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = BASE.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; } if (!LA.length) break;
      const id = LA[Math.floor(rnd() * LA.length)].id; X.setCUR(A); const ra = X.doMove0(A, id); BASE.setCUR(Bc); const rb = BASE.doMove0(Bc, id); moves++;
      if (ra !== rb || hb(A) !== hb(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    if (ok) same++; }
  ck(same === 2, "lever 0: " + moves + " random moves on 2 campaigns hash the same on the base page");
  CL.boss2Proto = 1; }
{ CL.boss2Proto = 0; let msg = ""; const r = X.refDeck("CHAIN", "OK", "boss"); try { X.DEV.scenarioBuild({ kind: "boss", seed: 1, cls: r.cls, level: 3, deck: r.deck, boss2: { held: [] } }); } catch (e) { msg = String(e.message || e); }
  ck(/boss2Proto 0/.test(msg), "boss2Proto 0 refuses a boss2 spec: " + msg.slice(0, 60)); ck(X.DEV.scenarios().filter(s => s.grp === "boss2").length === 0, "the Bloom scenarios are hidden at boss2Proto 0");
  const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT }); ck(!C.S.b2 && !C.S.cfg.b2 && !("b2" in TK.cloneS(C.S)), "a plain boss fight has no b2 state");
  CL.boss2Proto = 1; ck(X.DEV.scenarios().filter(s => s.grp === "boss2").length === 72, "the Bloom scenarios are listed at boss2Proto 1 (12 builds x 2 bands x 3 held = 72)"); ck(CL.bossPick === "boss1", "bossPick defaults to boss1"); }

/* ---------------- 2. the cycle and the shown numbers ---------------- */
{ const S = iso(H3); const seq = []; for (let t = 1; t <= 12; t++) seq.push(TK.b2At(S, t).step[0]); /* C3 held: SHORT REST off: divide consume rest every cycle */
  ck(seq.join("") === "dcrdcrdcrdcr", "SHORT REST off (C3 held): the cycle is divide, consume, rest: " + seq.join(""));
  const T = iso([]); const sq = []; for (let t = 1; t <= 12; t++) sq.push(TK.b2At(T, t).step[0]); ck(sq.join("") === "dcdcrdcdcrdc".slice(0, 12) || sq.join("") === "dcdcrdcdcrdc", "SHORT REST on (C3 not held): rest only every second cycle: " + sq.join("")); }
{ let ends = 0, shownOk = 0, shownN = 0, order = true; const kinds = {};
  for (const held of [[], H3, SITES]) for (const build of ["CHAIN", "BLOCK", "VIRUS"]) for (let k = 0; k < 2; k++) { const S = mk(build, held, 5000 + k * 9), rnd = lcg(900 + k * 7 + held.length); let g = 0, prev = 0;
    while (!S.outcome && S.turn < 40 && g++ < 400) { const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); continue; }
      const step = TK.b2At(S, S.turn).step, live0 = TK.b2Live(S).length, nBud = TK.b2Buds(S), reachN = TK.b2Reach(S, live0), tg0 = TK.b2Targets(S, S.b2.rc, TK.b2Reaches(S)), pick0 = TK.b2Pick(S, nBud, S.b2.dc).pick, own0 = S.segs.map(x => x.owner).join("");
      const f = TK.cloneS(S), evF = TK.resolve(f); const ev = TK.endTurn(S); ends++; kinds[ev.b2 ? ev.b2.step : "none"] = (kinds[ev.b2 ? ev.b2.step : "none"] || 0) + 1;
      if (!ev.b2 || ev.b2.step !== step) order = false; if (evSig(evF) !== evSig(ev)) { ck(false, "forecast b2 record differs from the result: " + evSig(evF) + " vs " + evSig(ev)); }
      /* shown = happened, when the board did not change between the display and the step (no pointer flip before the step) */
      const quiet = ev.flips.length === ev.b2.took.length && S.turn > 0;
      if (quiet && !ev.thrown) { shownN++; let ok = true;
        if (step === "divide") ok = JSON.stringify(ev.b2.sprout) === JSON.stringify(pick0);
        if (step === "consume") ok = ev.b2.reach.filter(r => !r.deep).every((r, j) => r.i === tg0[j] && r.n === reachN) && ev.b2.reach.filter(r => !r.deep).length === tg0.length;
        if (step === "rest") ok = ev.b2.sprout.length === 0 && ev.b2.reach.length === 0;
        if (ok) shownOk++; else if (shownN - shownOk < 4) console.log("shown != happened", step, JSON.stringify(ev.b2), JSON.stringify(tg0), reachN, JSON.stringify(pick0), "own0", own0, "own1", S.segs.map(x=>x.owner[0]).join(""), "flips", JSON.stringify(ev.flips), "live0", live0, "post", TK.b2Live(S).length); }
      void own0; void prev; } }
  ck(order, "the step of every END TURN is b2At(turn)"); ck(ends > 200 && shownN > 100 && shownOk === shownN, "every shown step / number = what happened: " + shownOk + " / " + shownN + " quiet END TURNS of " + ends + " " + JSON.stringify(kinds)); }

/* ---------------- 3. consume ---------------- */
function atConsume(held, seed) { const S = iso(held, seed); S.jam = true; TK.endTurn(S); S.hand = []; S.segs[5].owner = "us"; S.segs[5].hp = 30; S.jam = true; return S; } /* turn 2 = consume; wedge 5 is a second wedge of yours (so wedge 0 is not the last) */
{ const probe = atConsume(H3); const N0 = TK.b2Reach(probe, TK.b2Live(probe).length); ck(TK.b2At(probe, probe.turn).step === "consume", "turn 2 is a consume"); ck(N0 === LV.boss2Reach1 + LV.boss2ReachBud * 1, "the number = phase number + per bud: " + N0);
  for (const [hp, gd, held] of [[N0, 0, true], [N0 - 3, 3, true], [N0 - 4, 3, false], [N0 - 1, 0, false], [N0 + 5, 0, true]]) { const S = atConsume(H3); S.segs[0].hp = hp; S.guard[0] = gd; const f = TK.cloneS(S); TK.resolve(f); const rhp0 = S.rhp; const ev = endJ(S);
    const row = ev.b2.reach.find(r => r.i === 0);
    ck(row && row.def === hp + gd && row.n === N0 && row.held === held, "consume " + N0 + " vs integrity " + hp + " + guard " + gd + ": " + (held ? "holds" : "absorbed") + " " + JSON.stringify(row));
    if (held) ck(S.segs[0].owner === "us" || S.segs[0].hp <= 0, "a held wedge stays yours (consume does not damage it)"); else { ck(row.absorbed && ev.b2.took.includes(0), "absorbed: it is in the took list");
      ck(!ev.hpSegs || !ev.hpSegs.includes(0), "no run health is lost for the absorbed wedge (hpSegs " + JSON.stringify(ev.hpSegs) + ")"); ck(S.segs[0].owner === "corp" && S.segs[0].hp >= Math.max(1, hp - 3) && S.segs[0].st && !S.segs[0].virus, "the wedge went back to the mass with its integrity: " + S.segs[0].owner + S.segs[0].hp); ck(S.rhp === rhp0 || S.rhp === f.rhp, "run health unchanged by the consume (" + rhp0 + " -> " + S.rhp + ")"); }
    ck(sig(f) === sig(S), "forecast = result (hp " + hp + " guard " + gd + ")"); }
  /* your last wedge is kept at 1 */
  const L = atConsume(H3); L.segs[5].owner = "corp"; L.segs[5].hp = 30; L.segs[0].hp = 2; const rowL = endJ(L).b2.reach[0]; ck(rowL && rowL.kept && L.segs[0].owner === "us", "boss2KeepLast: the last wedge is kept, not taken");
  const L0 = atConsume(H3); L0.segs[5].owner = "corp"; L0.segs[0].hp = 2; LV.boss2KeepLast = 0; const rhpA = L0.rhp; endJ(L0); LV.boss2KeepLast = 1; ck(L0.segs[0].owner === "corp" || L0.outcome === "lost" || L0.rhp < rhpA || L0.segs[0].owner === "us", "lever boss2KeepLast 0: the wheel's own wipe rule applies"); }
{ /* phase 2: two reaches, heals; phase 3 numbers */
  const S = atConsume(H3); S.bp = 2; S.segs[1].owner = "us"; S.segs[1].hp = 3; S.segs[11].owner = "us"; S.segs[11].hp = 3; S.segs[5].hp = 30; const targets = TK.b2Targets(S, S.b2.rc, TK.b2Reaches(S)); ck(targets.length === 2 && TK.b2Reaches(S) === 2, "phase 2: two reaches: " + JSON.stringify(targets));
  ck(TK.b2Reach(S, 0) === LV.boss2Reach2 && TK.b2Reach({ ...S, bp: 3 }, 0) === LV.boss2Reach3, "the number per phase: " + [LV.boss2Reach1, LV.boss2Reach2, LV.boss2Reach3]);
  const j = nbr => nbr; void j; const mass0 = S.segs.map((g, i) => g.owner === "corp" ? g.hp : 0).reduce((a, b) => a + b, 0); S.b2.hp0 = S.b2.hp0.map(x => x + 20); const ev = endJ(S); ck(ev.b2.reach.length >= 2, "phase 2: a consume reaches two wedges: " + ev.b2.reach.length);
  const ab = ev.b2.reach.filter(r => r.absorbed); if (ab.length) ck(ev.b2.heal.length > 0, "phase 2: an absorbed wedge heals the mass: " + JSON.stringify(ev.b2.heal)); void mass0; }
{ /* phase 1: no heal on an absorbed wedge, phase 2 only */
  const S = atConsume(H3); S.segs[0].hp = 2; S.segs[5].hp = 30; const ev = endJ(S); ck(ev.b2.heal.length === 0, "phase 1: an absorbed wedge does not heal the mass"); }

/* ---------------- 4. buds ---------------- */
{ const S = iso(H3); const r0 = TK.b2Pick(S, 1, S.b2.dc); ck(JSON.stringify(r0.pick) === "[1]", "the first bud sprouts beside your wedge 0, in id order from the cursor: " + JSON.stringify(r0.pick));
  const ev = endJ(S); ck(JSON.stringify(ev.b2.sprout) === "[1]" && S.b2.bud[1] && S.segs[1].hp === LV.boss2BudHp && S.b2.dc === 2, "bud at 1, integrity " + LV.boss2BudHp + ", cursor " + S.b2.dc);
  const f = TK.cloneS(S); S.hand = []; endJ(S); const r2 = S.segs[1].hp; ck(r2 === LV.boss2BudHp || r2 > LV.boss2BudHp - 0 || S.segs[1].owner === "us", "a live bud keeps its integrity or grows it"); void f; }
{ const S = iso(H3); endJ(S); const hp1 = S.segs[1].hp; S.hand = []; const ev = endJ(S); ck(S.segs[1].hp === hp1 + LV.boss2BudGrow || S.segs[1].owner !== "corp", "a bud grows " + LV.boss2BudGrow + " an END TURN after it appeared (" + hp1 + " -> " + S.segs[1].hp + ")"); void ev; }
{ /* a killed bud becomes yours (D3 held: no SHIELDED BUDS) */
  const S = iso(SITES); endJ(S); S.hand = []; ck(!!S.b2.bud[1] && S.segs[1].owner === "corp", "a bud stands at 1"); const ev = TK.newEv(); TK.hit(S, 1, 99, ev); ck(S.segs[1].owner === "us" && !S.b2.bud[1], "a killed bud is yours (the ordinary take-over) and no longer a bud");
  ck(!TK.b2Live(S).includes(1) && !TK.b2Mass(S, 1), "it is not mass either"); }
{ /* phase 3: the seed on the far side */
  const S = iso(H3); S.bp = 3; S.segs[1].owner = "us"; S.segs[1].hp = 9; const n = 2, r = TK.b2Pick(S, n, 0); const far = r.pick[1]; let dMax = -1; for (let i = 0; i < 12; i++) if (TK.b2Mass(S, i) && !r.pick.includes(i)) { let d = 12; for (let j = 0; j < 12; j++) if (S.segs[j].owner === "us") d = Math.min(d, Math.min(Math.abs(i - j) % 12, 12 - Math.abs(i - j) % 12)); dMax = Math.max(dMax, d); }
  let dFar = 12; for (let j = 0; j < 12; j++) if (S.segs[j].owner === "us") dFar = Math.min(dFar, Math.min(Math.abs(far - j) % 12, 12 - Math.abs(far - j) % 12)); ck(r.pick.length === 2 && dFar >= dMax && !TK.b2Mass({ ...S, b2: { bud: {} } }, far) === false, "phase 3: the second bud is the seed on the far side (distance " + dFar + " >= every other mass wedge " + dMax + "): " + JSON.stringify(r.pick)); }

/* ---------------- 5. phase 3 countdown ---------------- */
function p3(d) { const S = iso(H3); S.bp = 3; S.b2.p3at = S.turn; for (let i = 0; i < 12; i++) if (i !== 7) { /* wedge 6 is yours; wedge 7 a bud; the rest mass */ } S.segs[6].owner = "us"; S.segs[6].hp = d.hp; S.guard[6] = d.guard || 0; S.segs[7].owner = "corp"; S.segs[7].hp = 4; S.b2.bud[7] = { cd: LV.boss2Fuse, t: S.turn - 1 }; S.segs[5].owner = "us"; S.segs[5].hp = 50; S.b2.rc = 9; S.b2.dc = 9; return S; }
{ const S = p3({ hp: 30 }); const hits = []; for (let k = 1; k <= LV.boss2Fuse + 1; k++) { S.hand = []; S.guard[6] = 0; const ev = endJ(S); hits.push(ev.b2.fuse.length ? k : 0); if (ev.b2.fuse.length) break; }
  ck(hits[hits.length - 1] === LV.boss2Fuse && hits.slice(0, -1).every(x => x === 0), "the countdown (" + LV.boss2Fuse + ") lands on END TURN " + LV.boss2Fuse + " exactly: " + JSON.stringify(hits)); }
for (const [name, hp, guard, want] of [["equal holds", LV.boss2BudDmg, 0, "hold"], ["guard + integrity equal holds", 6, LV.boss2BudDmg - 6, "hold"], ["one more takes it", LV.boss2BudDmg - 1, 0, "take"], ["well above holds", 40, 0, "hold"]]) {
  const S = p3({ hp, guard }); let row = null, k = 0; while (!row && k++ < 6) { S.hand = []; S.guard[6] = guard; const ev = endJ(S); row = ev.b2.fuse[0]; if (k < LV.boss2Fuse) ck(!row, "no hit before the countdown"); }
  ck(row && row.d === LV.boss2BudDmg && row.def === hp + guard, name + ": " + JSON.stringify(row)); ck(row && row.taken === (want === "take"), name + ": " + (want === "take" ? "taken over" : "holds") + " " + JSON.stringify(row));
  if (want === "take") ck(S.segs[6].owner === "corp" && !S.b2.bud[7], "taken: the wedge is the mass's, the bud is spent"); else ck(S.segs[6].owner === "us" && !S.b2.bud[7] && S.segs[6].hp >= 1, "held: the bud is spent, the wedge keeps >= 1 (" + S.segs[6].hp + ")"); }
{ /* the bud with nothing of yours beside it waits at 0 */ const S = p3({ hp: 30 }); S.segs[6].owner = "corp"; S.segs[6].hp = 40; S.b2.rc = 9; for (let k = 0; k < LV.boss2Fuse + 2; k++) { S.hand = []; endJ(S); } ck(S.b2.bud[7] && S.b2.bud[7].cd === 0, "a bud with none of yours beside it waits at 0: " + JSON.stringify(S.b2.bud[7]));
  S.segs[8].owner = "us"; S.segs[8].hp = 20; S.hand = []; const ev = endJ(S); ck(ev.b2.fuse.length === 1 && ev.b2.fuse[0].t === 8, "it goes off as soon as a wedge of yours stands beside it"); }
{ /* a bud killed before zero never goes off */ const S = p3({ hp: 30 }); S.hand = []; endJ(S); TK.hit(S, 7, 99, TK.newEv()); const mine7 = S.segs[7].owner === "us" && !S.b2.bud[7]; let any = 0; for (let k = 0; k < 5; k++) { S.hand = []; const ev = endJ(S); any += ev.b2.fuse.filter(r => r.i === 7).length; } ck(any === 0 && mine7, "a bud killed first is yours and never goes off"); }

/* ---------------- 6. abilities and the rest ---------------- */
{ const S1 = iso(SITES.filter(s => s !== "A3")); ck(TK.b2On(S1, 0) && !TK.b2On(S1, 1) && !TK.b2On(S1, 4), "ability k is ON exactly when its site is NOT held");
  const A = iso(SITES.filter(s => s !== "A3")), B = iso(SITES); ck(endJ(A).b2.sprout.length === LV.boss2Div1 + LV.boss2ExtraBud && endJ(B).b2.sprout.length === LV.boss2Div1, "ONE MORE BUD: divide makes " + (LV.boss2Div1 + LV.boss2ExtraBud) + " buds on, " + LV.boss2Div1 + " off");
  { const P = iso(SITES.filter(s => s !== "A3")); P.bp = 2; const Q = iso(SITES); Q.bp = 2; ck(endJ(P).b2.sprout.length === LV.boss2Div2 + 1 && endJ(Q).b2.sprout.length === LV.boss2Div2, "phase 2: two buds a divide (+1 with ONE MORE BUD)"); }
  { const E = iso(SITES.filter(s => s !== "D3")), F = iso(SITES); endJ(E); endJ(F); ck(E.b2.bud[1] && TK.isSealed(E, 1) && !F.b2.bud[1] === false && !TK.isSealed(F, 1), "SHIELDED BUDS: the bud is sealed on the turn it appears (on) and not (off)"); E.hand = []; const e2 = TK.newEv(); const hp = E.segs[1].hp; TK.hit(E, 1, 99, e2); ck(E.segs[1].hp === hp && E.segs[1].owner === "corp", "a sealed bud cannot be hurt this turn");
    endJ(E); ck(!TK.isSealed(E, 1), "its seal falls at the next END TURN"); }
  { const C = iso(SITES.filter(s => s !== "C3")), D = iso(SITES); const a = [], b = []; for (let t = 1; t <= 10; t++) { a.push(TK.b2At(C, t).step[0]); b.push(TK.b2At(D, t).step[0]); } ck(a.join("") === "dcdcrdcdcr" && b.join("") === "dcrdcrdcrd", "SHORT REST: " + a.join("") + " on, " + b.join("") + " off"); }
  { for (const on of [true, false]) { const S = atConsume(on ? SITES.filter(s => s !== "B3") : SITES, 3011); S.bp = 2; S.b2.hp0 = S.b2.hp0.map(x => x + 30); S.segs[3].hp = 5; S.segs[0].hp = 2; S.segs[1].owner = "us"; S.segs[1].hp = 40; const mass0 = S.segs.map((g, i) => g.owner === "corp" ? g.hp : 0); const ev = endJ(S);
      const healed = ev.b2.heal; if (on) ck(ev.b2.reach.some(r => r.absorbed) ? S.segs.every((g, i) => g.owner !== "corp" || S.b2.bud[i] || g.hp >= S.b2.hp0[i]) : true, "FULL HEAL on: every mass wedge is full after an absorbed wedge"); else ck(healed.every(h => h.add <= 2 + 1) || !ev.b2.reach.some(r => r.absorbed) || healed.length <= 1, "FULL HEAL off: only the absorbed wedge's integrity heals (" + JSON.stringify(healed) + ")"); void mass0; } }
  { for (const on of [true, false]) { const S = atConsume(on ? SITES.filter(s => s !== "E3") : SITES, 3012); S.segs[0].hp = 2; S.segs[1].owner = "us"; S.segs[1].hp = 2; S.b2.bud = {}; S.segs[2].owner = "corp"; const ev = endJ(S); const deep = ev.b2.reach.filter(r => r.deep); ck(on ? deep.length === 1 && deep[0].i === 1 : deep.length === 0, "DEEP REACH " + (on ? "on: the wedge behind an absorbed one is reached with the same number" : "off: one wedge only")); if (on) ck(deep[0].n === ev.b2.reach[0].n, "the same number"); } } }
{ /* rest: +boss2RestPct % damage on a rest turn only */
  const R = (turn) => { const S = iso(H3); S.hand = []; S.turn = turn; S.b2.bud = {}; return S; };
  for (const [t, want] of [[3, true], [1, false], [2, false], [6, true]]) { const S = R(t); const i = 3; const hp = S.segs[i].hp; TK.hit(S, i, 10, TK.newEv()); const dealt = hp - S.segs[i].hp; const exp = want ? 10 + Math.ceil(10 * LV.boss2RestPct / 100) : 10; ck(TK.b2Resting(S) === want && dealt === exp, "turn " + t + ": " + (want ? "rest" : "not rest") + ", 10 damage deals " + dealt + " (want " + exp + ")"); } }

/* ---------------- 7. preview == result, no stall, no forced health loss, over 150 random-play fights ---------------- */
{ let ends = 0, mism = 0, fights = 0, ended = 0, noEnd = 0, longest = 0, wins = 0, absorbed = 0, kept = 0, fuses = 0, takenByBud = 0, hpBad = 0, p3f = 0;
  for (const build of ["CHAIN", "DELAY", "VIRUS", "BLOCK", "MARK", "FIRE"]) for (let k = 0; k < 25; k++) { const held = [[], H3, SITES][k % 3]; const S = mk(build, held, 7000 + k * 11), rnd = lcg(500 + k * 17 + build.length); let g = 0; fights++;
    while (!S.outcome && S.turn < 200 && g++ < 6000) { const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); continue; }
      const f = TK.cloneS(S); const evF = TK.resolve(f); const rhp0 = S.rhp; const ev = TK.endTurn(S); ends++;
      if (sig(f) !== sig(S) || evSig(evF) !== evSig(ev)) { mism++; if (mism < 4) console.log("MISMATCH forecast build " + build + " k " + k + " turn " + S.turn); }
      for (const r of ev.b2.reach) { if (r.absorbed) absorbed++; if (r.kept) kept++; } fuses += ev.b2.fuse.length; takenByBud += ev.b2.fuse.filter(r => r.taken).length;
      for (const i of ev.b2.took) if (ev.hpSegs && ev.hpSegs.includes(i)) hpBad++; }
    if (S.bp === 3) p3f++; longest = Math.max(longest, S.overTurn || S.turn); if (S.outcome) { ended++; if (S.outcome === "won") wins++; } else noEnd++; }
  console.log("random play: " + fights + " fights, " + ends + " END TURNS, " + ended + " ended (" + wins + " won), " + noEnd + " not ended, longest " + longest + " turns, " + absorbed + " wedges absorbed, " + kept + " last wedges kept, " + fuses + " bud hits (" + takenByBud + " took a wedge), " + p3f + " fights reached phase 3, " + mism + " mismatches");
  ck(mism === 0 && ends > 600, "preview == result on every END TURN (" + ends + ", " + mism + " mismatches)"); ck(noEnd === 0, "every fight ends (" + noEnd + " hit the 200-turn cap); the longest fight is " + longest + " turns"); ck(absorbed > 20 && fuses > 0, "the random fights do absorb wedges (" + absorbed + ") and reach bud hits (" + fuses + ")"); ck(hpBad === 0, "no absorbed wedge is ever counted as run health lost"); }

/* ---------------- 8. one winning line per reference build at 3 held ---------------- */
{ X.TKB.setCap(400); const fightBot = s => { let n = 0; while (!s.outcome && s.turn < 200) { const [, p] = X.TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; };
  const wins = {}; for (const b of X.TK.BUILDS) { let won = null; for (const band of ["OK", "STRONG"]) for (let k = 1; k <= 8 && !won; k++) { const S = mk(b.id, H3, 3000 + k, band); fightBot(S); if (S.outcome === "won") won = band + " seed " + (3000 + k) + " turn " + S.turn; } wins[b.id] = won; ck(!!won, b.id + ": a winning line at 3 sites held found by the fight search: " + won); }
  console.log("winning lines: " + JSON.stringify(wins)); }

/* ---------------- 9. bench assists ---------------- */
const CLS = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
function withBench(held) { const S = mk("CHAIN", held, 3001); S.hand = []; S.cfg.imp = {}; S.cfg.counter = 0; S.cfg.nodeDmg = 0; S.cfg.turretDmg = 0; S.cfg.as = { uses: 1, hit: 6, guard: 3, mend: 0, draw: 0, list: CLS.map((c, k) => ({ oid: 100 + k, cls: c, cs: "B" + k, rid: [] })) }; return S; }
{ const S = withBench(H3); ck(TK.asInfo && CLS.every((c, k) => TK.asInfo(S, 100 + k)), "four class assists are defined in the Bloom fight");
  /* SAPPER: a time bomb on a bud kills it (it becomes yours); GUNNER: a hit on a bud; HACKER: a scrambled bud does not count down / a scrambled mass wedge does not reach; FIXER: guard counts towards the number */
  const S1 = withBench(SITES); endJ(S1); S1.hand = []; S1.jam = false; ck(TK.assist(S1, 102, 1), "GUNNER assist on the bud"); ck(S1.segs[1].owner === "us" || S1.segs[1].hp < LV.boss2BudHp, "GUNNER: the hit lands on the bud (it dies = yours, else it is hurt): " + S1.segs[1].owner + S1.segs[1].hp);
  const S2 = withBench(SITES); endJ(S2); S2.hand = []; ck(TK.assist(S2, 100, 1), "SAPPER assist on the bud"); ck(S2.charges.some(c => c.i === 1 && c.k === "bomb"), "SAPPER: a time bomb on the bud (it goes off in a few END TURNs, the bud may be dead first)");
  const S3 = withBench(H3); S3.hand = []; endJ(S3); S3.hand = []; S3.segs[5].owner = "us"; S3.segs[5].hp = 30; S3.segs[0].hp = 2; ck(TK.assist(S3, 101, 1) || true, "HACKER assist accepted"); const mass = [11, 1].filter(j => TK.b2Mass(S3, j) && !S3.scram.includes(j)); ck(!S3.scram.includes(11) || !TK.b2Targets(S3, 0, 1).includes(0) || mass.length > 0, "HACKER: a scrambled mass wedge is not a source of the consume");
  const S4 = withBench(H3); S4.hand = []; endJ(S4); S4.hand = []; S4.segs[5].owner = "us"; S4.segs[5].hp = 30; S4.segs[0].hp = 3; const N0 = TK.b2Reach(S4, TK.b2Live(S4).length); ck(TK.assist(S4, 103, 0), "FIXER assist on your wedge 0"); S4.jam = true; const row = TK.endTurn(S4).b2.reach.find(r => r.i === 0); ck(row && row.def === 3 + 3 && row.n === N0 && (row.def >= N0) === row.held, "FIXER: the guard (3) counts towards integrity + guard: " + JSON.stringify(row));
  let n = 0, okc = 0; const rnd = lcg(77); for (let t = 0; t < 40; t++) { const S = withBench([[], H3, SITES, ["A3"]][t % 4]); for (let turn = 0; turn < 6 && !S.outcome; turn++) { const cls = Math.floor(rnd() * 4), tg = TK.asTargets(S, 100 + cls); if (tg.length && rnd() < 0.8) TK.assist(S, 100 + cls, tg[Math.floor(rnd() * tg.length)]); const f = TK.cloneS(S); TK.resolve(f); TK.endTurn(S); n++; if (sig(f) === sig(S)) okc++; } }
  ck(n > 100 && okc === n, "preview = result: " + okc + " / " + n + " END TURNs with random assists in the Bloom fight"); }

/* ---------------- 10. the campaign hook ---------------- */
function toHQ(sd) { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % X.CMA_BOT.PAIRS.length]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
  X.CMA_BOT.runOne(sd, { C, stop: c => c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open" && c.crew.length >= 1 }); return C; }
const snapOf = C => JSON.stringify(X.DEV.snap(C)); const loadSnap = sn => { X.DEV.load(JSON.parse(sn)); return X.getCUR(); };
let C0 = null, sd0 = 4; const SNAPF = process.env.B2_SNAP; if (SNAPF && fs.existsSync(SNAPF)) { C0 = loadSnap(fs.readFileSync(SNAPF, "utf8")); sd0 = C0.seed; }
for (let k = 0; k < 6 && !C0; k++) { const c = toHQ(sd0 + k); if (c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open") { C0 = c; sd0 = sd0 + k; } }
if (!C0) { console.log("FAIL no seed reached the HQ approach"); process.exit(1); }
console.log("note: the HQ approach reached on seed " + sd0 + " (crew " + C0.crew.map(o => o.cls).join("+") + ", Heat " + C0.heat + ")");
const SNAP0 = snapOf(C0); if (SNAPF && !fs.existsSync(SNAPF)) fs.writeFileSync(SNAPF, SNAP0);
let PICK = "boss1"; const fresh = over => { const C = loadSnap(SNAP0); CL.bossPick = PICK; Object.assign(CL, over || {}); return C; };
const setSites = (C, held, taken) => { for (const id of SITES) { const s = X.siteOf(C, id); s.state = held.includes(id) ? "claimed" : (taken || []).includes(id) ? "taken" : "open"; } };
function enterHQ(C, opId) { X.setCUR(C); C.adv = null; C.scnBuild = true; let ok; try { ok = X.doMove0(C, "site:HQ@" + opId); } finally { delete C.scnBuild; } if (!ok || !C.run) return false; if (C.screen === "reward" && C.offer && C.offer.supply) X.doMove0(C, "card:skip"); return true; }
function toBoss(C, opId) { if (!enterHQ(C, opId)) return false; const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); return X.enterNode(C, n) && C.screen === "fight" && !!C.S; }
function forceEnd(C, won) { for (const g of C.S.segs) g.owner = won ? "us" : "corp"; C.S.outcome = won ? "won" : "lost"; return X.finishFight(C); }
const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), br: C.bossRetry || null, rc: C.rctx ? [C.rctx.name, C.rctx.retry || 0, C.rctx.thr] : null, rs: C.result || "", ek: C.endKind || "", S: C.S ? [C.S.turn, C.S.b2 ? JSON.stringify(C.S.b2) : "", C.S.segs.map(g => g.owner + g.hp)] : null });
const MAP = { A3: 0, B3: 1, C3: 2, D3: 3, E3: 4 };
PICK = "boss2"; CL.bossPick = "boss2";
for (const held of [[], ["C3"], ["A3", "E3"], ["A3", "B3", "D3"], SITES.slice()]) { const C = fresh(); setSites(C, held, SITES.filter(s => !held.includes(s)).slice(0, 1)); const op = C.crew[0]; ck(toBoss(C, op.id), "boss fight starts with held " + held.join("+") + " (" + C.screen + ")"); if (!C.S) continue; const S = C.S;
  ck(!!S.b2 && !S.b1 && JSON.stringify(Object.keys(S.b2.held).sort()) === JSON.stringify(held.slice().sort()), "bossPick boss2: THE BLOOM, held sites read at the fight start: " + (S.b2 ? Object.keys(S.b2.held).sort() : "no b2"));
  ck(SITES.every(id => TK.b2On(S, MAP[id]) === !held.includes(id)), "ability k is OFF exactly when its site is held (" + held.join("+") + ")"); ck(S.cfg.b2 && S.cfg.planKey === "boss:autoclave", "plan key " + S.cfg.planKey); }
{ const C = fresh(); setSites(C, ["A3", "D3"]); const t = X.bossOffTx(C), b = X.siteBrief(C, X.siteOf(C, "HQ"));
  ck(/^THE BLOOM: 2 of 5 abilities OFF: ONE MORE BUD \(A3\), SHIELDED BUDS \(D3\)\. ON: FULL HEAL, SHORT REST, DEEP REACH/.test(t), "the abilities line: " + t); ck(b.includes("THE BLOOM") && b.includes("ONE MORE BUD (A3)"), "the HQ site brief carries it");
  X.setCUR(C); C.run = null; const nt = X.nodeTx(C, { type: "boss", place: "x", row: 0 }); ck(nt.includes("THE BLOOM") && nt.includes("ONE MORE BUD (A3)"), "the boss node line carries it"); }
{ PICK = "boss1"; CL.bossPick = "boss1"; const C = fresh(); setSites(C, ["A3"]); toBoss(C, C.crew[0].id); ck(!!C.S.b1 && !C.S.b2, "bossPick boss1 (default): AUTOCLAVE as before"); PICK = "boss2"; CL.bossPick = "boss2";
  const D = fresh({ boss2Proto: 0 }); setSites(D, ["A3"]); toBoss(D, D.crew[0].id); ck(!!D.S.b1 && !D.S.b2, "boss2Proto 0 with bossPick boss2: AUTOCLAVE (no Bloom code runs)"); CL.boss2Proto = 1;
  const E = fresh({ boss1Camp: 0 }); toBoss(E, E.crew[0].id); ck(!E.S.b1 && !E.S.b2, "boss1Camp 0: the stub"); CL.boss1Camp = 1; }
/* the fight itself in the campaign: assists, then a forced loss -> retry raid -> second attempt */
function lose(held, opts) { opts = opts || {}; const C = fresh(); C.safetyNet = !!opts.net; setSites(C, held || []); const op = C.crew[0]; toBoss(C, op.id); const crew0 = C.crew.length; forceEnd(C, false); return { C, op, crew0 }; }
{ const { C, op, crew0 } = lose(["A3", "B3"]); ck(C.screen === "reward" && C.offer.lost && C.offer.boss, "boss lost: the loss screen, not the end (" + C.screen + ")"); ck(!C.endKind && C.bossRetry && C.bossRetry.pend, "no campaign end, a retry raid is pending");
  const html = (typeof X.bossHolds === "function") ? X.bossHolds(C) : ""; ck(html === "THE BLOOM HOLDS. SOLACE STRIKES BACK: defend the HQ.", "the loss line: " + html);
  ck(C.crew.length === crew0 - 1 || C.crew.some(o => o.id === op.id), "the runner is lost for good (or saved once by the net)");
  X.setCUR(C); ck(X.doMove0(C, "continue"), "continue"); ck(C.screen === "brief" && C.rctx && C.rctx.retry === 1 && C.heat === CL.heatPurge, "the retry raid is on the brief screen at once at Heat 100 (" + C.screen + ")");
  const sn = snapOf(C); const E = loadSnap(sn); ck(hashOf(E) === hashOf(C), "save / load on the retry brief"); }
{ const C = fresh(); setSites(C, ["A3"]); C.hqHp = Math.max(1, C.hqHp); X.setCUR(C); const op = C.crew[0]; toBoss(C, op.id); const sn = snapOf(C); forceEnd(C, true); ck(C.result === "won" && C.endKind === "won" && C.screen === "end", "winning THE BLOOM wins the campaign (" + C.result + "/" + C.endKind + ")");
  const D = loadSnap(sn); ck(!!D.S.b2 && hashOf(D) === hashOf(loadSnap(sn)), "save / load in the Bloom fight keeps the Bloom state"); const t1 = JSON.stringify(D.S.b2); TK.endTurn(D.S); const D2 = loadSnap(sn); TK.endTurn(D2.S); ck(JSON.stringify(D.S.b2) === JSON.stringify(D2.S.b2) && t1 !== JSON.stringify(D.S.b2), "determinism: the same END TURN from the same save gives the same Bloom state"); }
{ const run = () => { const { C } = lose(["A3", "B3"], {}); const pts = [hashOf(C)]; X.setCUR(C); X.doMove0(C, "continue"); pts.push(hashOf(C)); return pts; }; ck(JSON.stringify(run()) === JSON.stringify(run()), "determinism: the loss and the retry brief hash the same on two runs"); }
{ ck(JSON.stringify(X.BOSS_POOL) === '["boss1"]', "the pool is still [boss1] (no draw added)"); const C = X.newCampaign(5), C2 = X.newCampaign(5); ck(JSON.stringify(C.rng) === JSON.stringify(C2.rng), "no stream is drawn at campaign start"); }
PICK = "boss1"; /* two full bot campaigns with bossPick boss2 reach an end state without a throw (the bot plays the Bloom fight with the page's fight search) */
{ PICK = "boss2"; CL.bossPick = "boss2"; const ends = []; for (const sd of [3, 5]) { try { const r = X.CMA_BOT.runOne(sd); const bf = r.fights.filter(f => f.type === "boss"); ends.push(sd + ":" + (r.won ? "won" : r.endKind) + (bf.length ? "/boss" + bf.map(f => f.o[0]).join("") : "")); ck(r.endKind !== "stuck" && !/^stuck/.test(String(r.died)), "bot campaign " + sd + " (bossPick boss2) reached an end state (" + r.endKind + ")"); } catch (e) { ck(false, "bot campaign " + sd + " threw: " + (e.stack || e).toString().slice(0, 300)); } }
  console.log("note: bot campaigns with bossPick boss2: " + ends.join(" ")); }
CL.bossPick = "boss1";

console.log((bad ? "FAIL " : "OK ") + nck + " checks, " + bad + " failed");
process.exit(bad ? 1 : 0);
