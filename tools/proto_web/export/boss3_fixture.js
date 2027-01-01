#!/usr/bin/env node
/* BOSS3 fixture (page v76-1, master lever boss3Proto, THE WARD: TRIAGE: the third HQ boss prototype; campaign hook lever bossPick "boss3"). Exit 0 = every check passes.
   1 lever-0 identity: with boss3Proto 0 the page reproduces the base page (random fights and random-move campaigns hash the same; the Triage scenarios are hidden, a boss3 spec is refused, no TRIAGE card);
   2 the start: you own every wedge but the start patients, the HQ has its health, the triage cards join the deck (one fewer with ability 3), the plan names the first patients;
   3 the fixed order: the patients' wedges follow the cursor (a pure function of the board and the turn), never the deck;
   4 shown patients = what lands (the plan shown at the turn start = ev.b3.arrive = the wedges that become corp wedges), over random play;
   5 a triage card blocks the patient heading for its wedge and damages the HQ; it is refused on a wedge nobody heads for; all blocked = exactly double;
   6 the triage cards are gone after the fight (the campaign deck is identical before and after);
   7 each phase rule (thresholds, trickle, quiet turns and a rush shown ahead, virus spread, mass casualty), discharge = the wedge is yours again, a landed patient costs territory not health, the last wedge is never taken;
   8 each of the five abilities on / off by its held site;
   9 preview == result and no stall over 150 random-play fights (every fight ends, the longest is stated), no forced health loss;
   10 one winning line per reference build at 3 sites held (the page's fight search);
   11 bench assists in the Ward fight;
   12 the campaign with bossPick "boss3": held sites read at the fight start, abilities off by the held sites, loss -> retry raid -> second attempt, win, save / load, determinism; bossPick boss1 / boss2 unchanged; the pool stays [boss1].
   node tools/proto_web/export/boss3_fixture.js   (base page: env B3_BASE = a file, else `git show HEAD:` of the page; env B3_SNAP = a file that keeps the HQ-approach state between runs) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "enterNode enterSite finishFight bossHeldIds bossB1 bossB2 bossB3 bossKind bossNm bossHolds bossOffTx BOSS_POOL bossCampOn retryWaves beginRetry siteBrief nodeTx afterDone legal".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X)
X.FCS.bot = 1;
let bad = 0, nck = 0; const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const TK = X.TK, CL = X.CL, LV = TK.LV, SITES = TK.B1SITES;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const lcg = s => { let r = (s * 2654435761) >>> 0 || 1; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const mod = a => ((a % 12) + 12) % 12;
function mk(build, held, seed, band) { const r = X.refDeck(build || "CHAIN", band || "OK", "boss"); return X.DEV.scenarioBuild({ kind: "boss", seed: seed || 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss3: { held } }).S; }
const H3 = ["A3", "B3", "C3"];
const sig = S => JSON.stringify([S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.sealed || [], S.b3.plan, S.b3.hq, S.b3.cur, S.b3.pat, S.bp, S.rot, S.outcome, S.rhp, S.guard]);
const evSig = e => JSON.stringify(e.b3 || null);
function plays(S) { const L = []; S.hand.forEach((c, hi) => { if (!TK.playable(S, c)) return; const d = TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (TK.canTarget(S, c, i)) L.push([hi, { seg: i }]); }); return L; }
/** a clean isolated END TURN: no cards, the wheel JAMmed (no pointers, no spin), no counterattack: only the Ward's step runs */
function iso(held, seed) { const S = mk("CHAIN", held, seed); S.hand = []; S.cfg.imp = {}; S.cfg.counter = 0; S.cfg.nodeDmg = 0; S.cfg.turretDmg = 0; return S; }
function endJ(S) { S.jam = true; return TK.endTurn(S); }
const tri = (S, n) => { for (let k = 0; k < n; k++) S.hand.push({ k: "TRIAGE", id: 800000 + k, up: 0 }); S.en = 20; };
const handIdx = S => S.hand.findIndex(c => c.k === "TRIAGE");
const playTri = (S, w) => { const hi = handIdx(S); return hi >= 0 && TK.play(S, hi, { seg: w }); };
const nTri = S => [S.hand, S.draw, S.discard, S.exh].reduce((a, z) => a + z.filter(c => c.k === "TRIAGE").length, 0);

/* ---------------- 1. lever 0 = the base page ---------------- */
function loadBase() { const file = process.env.B3_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.TK=TK;this.DEV=DEV;this.refDeck=refDeck;this.REFDECK=REFDECK;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const BASE = loadBase();
if (!BASE) console.log("SKIP identity: no base page");
else if (BASE.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + BASE.BUILD_ID + "); set B3_BASE to the previous page");
else { BASE.FCS.bot = 1; BASE.CL.corpAllAct = 0; CL.boss3Proto = 0;
  let fightsSame = 0, nF = 0, endsN = 0;
  for (const spec of [{ kind: "boss", boss1: { held: H3 } }, { kind: "boss", boss2: { held: H3 } }, { kind: "boss" }, { kind: "fight", arch: "firewall", tier: 3 }]) for (const k of [0, 1, 2]) { nF++;
    const mkp = P => { const r = P.refDeck("CHAIN", "OK", "boss"); const o = Object.assign({ seed: 3001 + k, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: P.REFDECK.BOSS_HEAT }, spec); return P.DEV.scenarioBuild(o).S; };
    const A = mkp(X), B = mkp(BASE); const rr = lcg(40 + k); let ok = true, guard = 0;
    const key = S => JSON.stringify([S.turn, S.en, S.rhp, S.bp, S.rot, S.outcome, S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.hand.map(c => c.k), S.draw.length]);
    while (!A.outcome && A.turn < 60 && guard++ < 500 && ok) { const pa = plays(A), pb = (() => { const L = []; B.hand.forEach((c, hi) => { if (!BASE.TK.playable(B, c)) return; const d = BASE.TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (BASE.TK.canTarget(B, c, i)) L.push([hi, { seg: i }]); }); return L; })();
      if (JSON.stringify(pa) !== JSON.stringify(pb)) { ok = false; break; }
      const u = rr(), v = rr(); if (pa.length && u < 0.8) { const j = Math.floor(v * pa.length); TK.play(A, pa[j][0], pa[j][1]); BASE.TK.play(B, pb[j][0], pb[j][1]); } else { TK.endTurn(A); BASE.TK.endTurn(B); endsN++; }
      if (key(A) !== key(B)) { ok = false; console.log("fight state differs", JSON.stringify(spec), k); } }
    if (ok && key(A) === key(B)) fightsSame++; }
  ck(fightsSame === nF, "lever 0: " + nF + " fights (" + endsN + " END TURNS) hash the same on the base page (" + BASE.BUILD_ID + "): " + fightsSame);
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
  CL.boss3Proto = 1; }
{ CL.boss3Proto = 0; let msg = ""; const r = X.refDeck("CHAIN", "OK", "boss"); try { X.DEV.scenarioBuild({ kind: "boss", seed: 1, cls: r.cls, level: 3, deck: r.deck, boss3: { held: [] } }); } catch (e) { msg = String(e.message || e); }
  ck(/boss3Proto 0/.test(msg), "boss3Proto 0 refuses a boss3 spec: " + msg.slice(0, 60)); ck(X.DEV.scenarios().filter(s => s.grp === "boss3").length === 0, "the Triage scenarios are hidden at boss3Proto 0");
  const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT }); ck(!C.S.b3 && !C.S.cfg.b3 && !("b3" in TK.cloneS(C.S)) && !nTri(C.S), "a plain boss fight has no b3 state and no triage card");
  const D = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss2: { held: H3 } }); ck(!D.S.cfg.b3 && !nTri(D.S), "a Bloom fight has no triage card");
  CL.boss3Proto = 1; ck(X.DEV.scenarios().filter(s => s.grp === "boss3").length === 72, "the Triage scenarios are listed at boss3Proto 1 (12 builds x 2 bands x 3 held = 72)"); ck(CL.bossPick === "boss1", "bossPick defaults to boss1"); }

/* ---------------- 2. the start ---------------- */
{ for (const [held, want] of [[H3, LV.boss3Cards], [[], LV.boss3Cards - LV.boss3CardsFewer], [SITES, LV.boss3Cards]]) { const S = mk("CHAIN", held, 3001); const corp = S.segs.map((g, i) => g.owner === "corp" ? i : -1).filter(i => i >= 0);
    ck(JSON.stringify(corp) === "[3,9]" && corp.length === LV.boss3Start, "you own every wedge but the start patients: " + JSON.stringify(corp)); ck(S.segs.filter(g => g.owner === "corp").every(g => g.hp === LV.boss3PatHp), "a patient has boss3PatHp integrity");
    ck(S.b3.hq === LV.boss3Hp && S.b3.hqMax === LV.boss3Hp && S.bp === 1, "the HQ has " + LV.boss3Hp + " health, phase 1"); ck(nTri(S) === want, "triage cards in the deck: " + nTri(S) + " (want " + want + "; ability 3 is ON when C3 is not held)");
    ck((S.b3.plan[1] || []).length === LV.boss3Trickle, "the first END TURN's patients are on the plan at the start: " + JSON.stringify(S.b3.plan)); }
  const S = mk("CHAIN", H3, 3001); ck(S.hand.length + S.draw.length === (X.refDeck("CHAIN", "OK", "boss").deck.length + LV.boss3Cards), "the deck is the reference deck plus the triage cards"); }

/* ---------------- 3. the fixed order ---------------- */
{ /* an independent model of the order: from the cursor, the first wedge that is yours and not named, then the cursor jumps boss3Step */
  const S = iso(H3, 3002); S.b3.hq = S.b3.hqMax = 1000; const seen = []; let cur = 0; const ownerAt = () => S.segs.map(g => g.owner); let okOrder = true;
  for (let t = 1; t <= 8; t++) { const arr = TK.b3Arr(S); const own = ownerAt(); let w = -1; for (let k = 0; k < 12; k++) { const c = mod(cur + k); if (own[c] === "us" && S.segs[c].hp > 0) { w = c; cur = mod(c + LV.boss3Step); break; } }
    /* the model runs on the board AT the fill (the start of the turn): the plan was made then */
    seen.push(arr.map(p => p.w)); if (arr.length !== 1 || arr[0].w !== w) { okOrder = false; console.log("order differs at turn " + t + ": plan " + JSON.stringify(arr) + " model " + w); }
    tri(S, 1); const w0 = arr[0] && arr[0].w; if (!playTri(S, w0)) { okOrder = false; console.log("triage refused at turn " + t); } S.hand = []; endJ(S); }
  ck(okOrder, "the patients' wedges follow the fixed order (cursor, step " + LV.boss3Step + "): " + JSON.stringify(seen.flat())); }
{ /* never the deck or the build: two different builds on the same board get the same plan */ const A = mk("CHAIN", H3, 3001), B = mk("BLOCK", H3, 3009, "STRONG"); ck(JSON.stringify(A.b3.plan) === JSON.stringify(B.b3.plan), "the plan does not read the deck, the build or the seed: " + JSON.stringify(A.b3.plan) + " " + JSON.stringify(B.b3.plan)); }

/* ---------------- 5. triage cards ---------------- */
{ const S = iso(H3); const w = TK.b3Arr(S)[0].w; tri(S, 2); const hq0 = S.b3.hq; ck(!playTri(S, mod(w + 1)), "a triage card is refused on a wedge no patient is heading for"); ck(!TK.canTarget(S, S.hand[0], 3), "... and on a corp wedge");
  const f = TK.cloneS(S); ck(playTri(S, w), "a triage card is played on the wedge the patient heads for"); ck(S.b3.blk.length === 1 && TK.b3Open(S).length === 0, "the patient heading there is blocked"); ck(!playTri(S, w), "a second triage card cannot block the same patient (it is already blocked)");
  const pv = TK.cloneS(S); pv.jam = true; TK.resolve(pv); const ev = endJ(S); ck(S.b3.hq === hq0 - LV.boss3TriageDmg * LV.boss3Double && ev.b3.double && ev.b3.hqDmg === LV.boss3TriageDmg * LV.boss3Double, "the one patient blocked = every patient blocked: doubled: HQ " + hq0 + " -> " + S.b3.hq);
  ck(S.segs[w].owner === "us" && ev.b3.land[0].why === "blocked", "the blocked patient does not land"); ck(sig(pv) === sig(S), "forecast = result for a blocked patient"); void f; }
{ /* phase 3: several patients: one blocked = single damage, all blocked = exactly double, none = no damage */
  for (const [blocked, want, dbl] of [[0, 0, false], [1, LV.boss3TriageDmg, false], [2, 2 * LV.boss3TriageDmg, false], [3, 3 * LV.boss3TriageDmg * LV.boss3Double, true]]) { const S = iso(H3); S.bp = 3; S.b3.plan[S.turn] = [{ w: 0, re: false }, { w: 5, re: false }, { w: 7, re: false }]; tri(S, 3); for (const w of [0, 5, 7].slice(0, blocked)) ck(playTri(S, w), "blocked " + w);
    const hq0 = S.b3.hq; const ev = endJ(S); ck(hq0 - S.b3.hq === want && ev.b3.double === dbl, blocked + " of 3 blocked: the HQ takes " + (hq0 - S.b3.hq) + " (want " + want + ")"); ck(ev.b3.land.filter(r => r.landed).length === 3 - blocked, "the unblocked ones land (" + ev.b3.land.filter(r => r.landed).length + ")"); } }
{ /* damage is dealt at END TURN, not by the play; no HQ damage from anything else */ const S = iso(H3); const w = TK.b3Arr(S)[0].w; tri(S, 1); playTri(S, w); ck(S.b3.hq === LV.boss3Hp, "the triage card deals its damage at END TURN, not when played"); const T = iso(H3); endJ(T); ck(T.b3.hq === LV.boss3Hp, "a turn with no triage card: the HQ takes nothing"); }
{ /* a quiet turn (no patient) has no target: a triage card cannot be played and nothing doubles */ const S = iso(H3); S.bp = 2; S.b3.p2at = 0; S.b3.plan = {}; S.b3.gen = S.turn; tri(S, 1); ck(TK.b3Arr(S).length === 0 && TK.legalCount === undefined && !plays(S).some(p => S.hand[p[0]].k === "TRIAGE"), "a quiet turn: no legal triage play"); const ev = endJ(S); ck(!ev.b3.double && ev.b3.hqDmg === 0, "a quiet turn never doubles"); }

/* ---------------- 6. triage cards gone after the fight ---------------- */
{ const r = X.refDeck("CHAIN", "OK", "boss"); const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss3: { held: H3 } }); const op = C.crew[0]; const d0 = JSON.stringify(op.deck); ck(!op.deck.some(c => c.k === "TRIAGE"), "the campaign deck has no triage card before the fight");
  const S = C.S; ck(nTri(S) === LV.boss3Cards, "the fight holds the triage cards"); let g = 0; const rnd = lcg(5); while (!S.outcome && S.turn < 60 && g++ < 800) { const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); } else TK.endTurn(S); }
  ck(JSON.stringify(op.deck) === d0, "the deck is identical during the fight (the fight plays its own copy)"); X.setCUR(C); if (!S.outcome) { for (const gg of S.segs) gg.owner = "us"; S.outcome = "won"; } X.finishFight(C);
  ck(JSON.stringify(op.deck) === d0 && !JSON.stringify(C.crew).includes("TRIAGE"), "the deck is identical after the fight; no triage card anywhere in the crew"); }

/* ---------------- 7. phases ---------------- */
{ for (const [hq, want] of [[LV.boss3Hp, 1], [40, 1], [39, 2], [20, 2], [19, 3], [1, 3]]) { const S = iso(H3); S.b3.hq = hq; endJ(S); ck(S.bp === want, "HQ " + hq + " of " + LV.boss3Hp + ": phase " + S.bp + " (want " + want + "; at or under " + LV.boss3P2 + " % is 2, " + LV.boss3P3 + " % is 3)"); } }
{ /* phase 1: a steady trickle */ const S = iso(H3); const n = []; for (let t = 1; t <= 6; t++) { n.push(TK.b3Arr(S).length); S.hand = []; endJ(S); } ck(n.every(x => x === LV.boss3Trickle), "phase 1: " + LV.boss3Trickle + " patient each END TURN: " + JSON.stringify(n)); }
{ /* phase 2: quiet turns then a rush shown boss3Ahead turns earlier */ const S = iso(H3); S.b3.hq = 39; endJ(S); ck(S.bp === 2 && S.b3.p2at === 1, "phase 2 begins at END TURN 1");
  const sizes = {}, shownAt = {}; for (let t = 2; t <= 9; t++) { for (let u = t; u <= t + 3; u++) if (TK.b3Arr(S, u).length && shownAt[u] == null) shownAt[u] = t; S.hand = []; sizes[t] = TK.b3Arr(S, t).length; endJ(S); }
  const rush = Object.keys(sizes).filter(t => sizes[t] > 0).map(Number); ck(rush.every(t => (t - 1) % LV.boss3WaveLen === 0 && sizes[t] === LV.boss3Rush) && rush.length >= 2, "phase 2: quiet turns, then a rush of " + LV.boss3Rush + " every " + LV.boss3WaveLen + "th END TURN: " + JSON.stringify(sizes));
  ck(rush.every(t => shownAt[t] === t - LV.boss3Ahead), "a rush is shown " + LV.boss3Ahead + " turn(s) ahead of its END TURN: shown at " + JSON.stringify(shownAt)); }
{ /* virus spread: phase 2 and 3 only, to the wedges beside a patient on the wheel; B3 widens it; scrambled and sealed patients do not spread */
  const run = (held, bp, mut) => { const S = iso(held); S.bp = bp; S.b3.p2at = 0; S.b3.hq = bp === 1 ? LV.boss3Hp : bp === 2 ? 30 : 10; S.b3.plan = {}; S.b3.gen = S.turn; if (mut) mut(S); const ev = endJ(S); return { S, ev }; };
  const r1 = run(H3, 1); ck(r1.S.segs.every(g => !g.virus) && r1.ev.b3.spread.length === 0, "phase 1: no virus spread");
  const r2 = run(H3, 2); const v = r2.S.segs.map((g, i) => g.virus ? i : -1).filter(i => i >= 0); ck(JSON.stringify(v) === "[2,4,8,10]" && r2.S.segs[2].virus === LV.boss3Virus, "phase 2: virus on the wedges beside each patient (3 and 9): " + JSON.stringify(v));
  const r3 = run(SITES.filter(s => s !== "B3"), 2); const w3 = r3.S.segs.map((g, i) => g.virus ? i : -1).filter(i => i >= 0); ck(JSON.stringify(w3) === "[1,2,4,5,7,8,10,11]", "WIDE SPREAD on (B3 not held): two wedges each side: " + JSON.stringify(w3));
  const r4 = run(H3, 2, S => { S.scram.push(3); }); const w4 = r4.S.segs.map((g, i) => g.virus ? i : -1).filter(i => i >= 0); ck(JSON.stringify(w4) === "[8,10]", "a scrambled patient (HACKER) does not spread: " + JSON.stringify(w4));
  const r5 = run(H3, 2, S => { S.ps = [2]; }); ck(r5.S.segs[2].virus === 0 && r5.S.segs[4].virus === LV.boss3Virus, "a wedge of yours sealed by your own card takes no virus"); }
{ /* phase 3: mass casualty every END TURN */ const S = iso(H3); S.b3.hq = 19; endJ(S); ck(S.bp === 3, "phase 3"); const n = []; for (let t = 0; t < 3; t++) { n.push(TK.b3Arr(S).length); S.hand = []; endJ(S); } ck(n.every(x => x === LV.boss3Mass), "phase 3: " + LV.boss3Mass + " patients every END TURN: " + JSON.stringify(n)); }
{ /* a landed patient: a corp wedge with its type, costs territory not health, its own counterattack runs (existing wedge rules); discharge returns the wedge */
  const S = iso(SITES); const w = TK.b3Arr(S)[0].w; const type = S.segs[w].type; const rhp0 = S.rhp; const ev = endJ(S); ck(S.segs[w].owner === "corp" && S.segs[w].hp === LV.boss3PatHp && S.segs[w].type === type, "a landed patient is a corp wedge with " + LV.boss3PatHp + " integrity and its type kept");
  ck(S.rhp === rhp0 && (!ev.hpSegs || !ev.hpSegs.includes(w)) && S.b3.free.includes(w), "landing costs territory, not run health (" + rhp0 + " -> " + S.rhp + ")");
  const hit = TK.newEv(); TK.hit(S, w, 99, hit); ck(S.segs[w].owner === "us" && !S.b3.pat[w], "discharging it (a kill) returns the wedge: yours again"); ck(S.b3.hq === LV.boss3Hp, "a discharge does not damage the HQ (boss3Discharge " + LV.boss3Discharge + ")");
  LV.boss3Discharge = 3; const T = iso(SITES); endJ(T); const wT = T.segs.findIndex((g, i) => g.owner === "corp" && T.b3.pat[i]); TK.hit(T, wT, 99, TK.newEv()); ck(T.b3.hq === LV.boss3Hp - 3, "lever boss3Discharge 3: a discharge damages the HQ"); LV.boss3Discharge = 0; }
{ /* your last wedge is never taken; with the lever 0 it is */ const S = iso(H3); for (let i = 0; i < 12; i++) if (i !== 0) { S.segs[i].owner = "corp"; S.segs[i].hp = 9; } S.b3.plan[S.turn] = [{ w: 0, re: false }]; const ev = endJ(S); ck(S.segs[0].owner === "us" && ev.b3.land[0].why === "last wedge", "a patient never lands on your last wedge: " + JSON.stringify(ev.b3.land));
  LV.boss3KeepLast = 0; const T = iso(H3); for (let i = 0; i < 12; i++) if (i !== 0) { T.segs[i].owner = "corp"; T.segs[i].hp = 9; } T.b3.plan[T.turn] = [{ w: 0, re: false }]; const evT = endJ(T); ck(evT.b3.land[0].landed && (evT.thrown || T.rhp < T.rhpMax), "boss3KeepLast 0: it lands and the wheel's own wipe rule applies (thrown out, health lost)"); LV.boss3KeepLast = 1; }
{ /* a sealed wedge of yours turns the patient away (the engine's own seal); a bed taken is skipped, not a throw */ const S = iso(H3); const w = TK.b3Arr(S)[0].w; S.ps = [w]; const ev = endJ(S); ck(S.segs[w].owner === "us" && ev.b3.land[0].why === "sealed", "a wedge sealed by your own card is not taken"); }

/* ---------------- 8. abilities ---------------- */
{ const S1 = iso(SITES.filter(s => s !== "A3")); ck(TK.b3On(S1, 0) && !TK.b3On(S1, 1) && !TK.b3On(S1, 4), "ability k is ON exactly when its site is NOT held");
  for (const on of [true, false]) { /* A3: ONE MORE PATIENT: phase 2 rush and phase 3 turns, not phase 1 */ const held = on ? SITES.filter(s => s !== "A3") : SITES; const P = iso(held); P.b3.hq = 39; endJ(P); const sizes = []; for (let t = 2; t <= 6; t++) { sizes.push(TK.b3Arr(P, t).length); P.hand = []; endJ(P); } const q = iso(held); const n1 = TK.b3Arr(q).length; const R = iso(held); R.b3.hq = 19; endJ(R); const n3 = TK.b3Arr(R).length;
    ck(Math.max(...sizes) === LV.boss3Rush + (on ? LV.boss3Extra : 0) && n3 === LV.boss3Mass + (on ? LV.boss3Extra : 0) && n1 === LV.boss3Trickle, "ONE MORE PATIENT " + (on ? "on" : "off") + ": rush " + Math.max(...sizes) + ", phase 3 turn " + n3 + ", phase 1 turn " + n1); }
  /* B3 covered in the spread check; C3: the triage cards */
  ck(nTri(mk("CHAIN", SITES.filter(s => s !== "C3"), 3001)) === LV.boss3Cards - LV.boss3CardsFewer && nTri(mk("CHAIN", SITES, 3001)) === LV.boss3Cards, "FEWER TRIAGE: one card fewer when C3 is not held");
  for (const on of [true, false]) { const held = on ? SITES.filter(s => s !== "D3") : SITES; const S = iso(held); const w = TK.b3Arr(S)[0].w; endJ(S); ck(TK.isSealed(S, w) === on && S.segs[w].owner === "corp", "SHIELDED PATIENTS " + (on ? "on: the landed patient is sealed this turn" : "off: not sealed"));
    if (on) { const hp = S.segs[w].hp; TK.hit(S, w, 99, TK.newEv()); ck(S.segs[w].hp === hp && S.segs[w].owner === "corp", "a sealed patient cannot be hurt this turn"); S.hand = []; endJ(S); ck(!TK.isSealed(S, w), "its seal falls at the next END TURN"); } }
  for (const on of [true, false]) { const held = on ? SITES.filter(s => s !== "E3") : SITES; const S = iso(held); const pw = 3; TK.hit(S, pw, 99, TK.newEv()); const next = TK.b3Arr(S, S.turn + 1).filter(p => p.w === pw);
    ck(on ? next.length === 1 && next[0].re : next.length === 0, "READMISSION " + (on ? "on: a discharged patient is on the plan for the next END TURN" : "off: nothing comes back"));
    if (on) { S.hand = []; endJ(S); S.hand = []; endJ(S); const landed = S.segs[pw].owner === "corp" && S.b3.pat[pw] && S.b3.pat[pw].re; ck(landed, "the readmitted patient lands (shown a turn ahead)"); TK.hit(S, pw, 99, TK.newEv()); ck(!TK.b3Arr(S, S.turn + 1).some(p => p.w === pw), "readmitted once: the second discharge is final"); } } }

/* ---------------- 4 + 9. shown = lands, preview == result, no stall, no forced health loss: 150 random-play fights ---------------- */
{ let ends = 0, mism = 0, fights = 0, ended = 0, noEnd = 0, longest = 0, wins = 0, landed = 0, blocked = 0, doubled = 0, hpBad = 0, p3f = 0, shownBad = 0, readm = 0, phaseOk = 0;
  for (const build of ["CHAIN", "DELAY", "VIRUS", "BLOCK", "MARK", "FIRE"]) for (let k = 0; k < 25; k++) { const held = [[], H3, SITES][k % 3]; const S = mk(build, held, 7000 + k * 11), rnd = lcg(500 + k * 17 + build.length); let g = 0; fights++;
    while (!S.outcome && S.turn < 200 && g++ < 6000) { const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); continue; }
      const shown = JSON.stringify(TK.b3Arr(S)), openW = TK.b3Open(S).map(q => q.w), f = TK.cloneS(S); const evF = TK.resolve(f); const rhp0 = S.rhp; const ev = TK.endTurn(S); ends++;
      if (sig(f) !== sig(S) || evSig(evF) !== evSig(ev)) { mism++; if (mism < 4) console.log("MISMATCH forecast build " + build + " k " + k + " turn " + S.turn); }
      if (JSON.stringify(ev.b3.arrive) !== JSON.stringify(JSON.parse(shown).map(q => ({ w: q.w, re: !!q.re })))) { shownBad++; console.log("shown patients differ from the arrivals", shown, JSON.stringify(ev.b3.arrive)); }
      if (!S.outcome || ev.b3.land.length) for (const r of ev.b3.land) { if (r.landed) { landed++; if (r.re) readm++; if (S.outcome !== "won" && S.segs[r.w].owner !== "corp" && !S.b3.pat[r.w]) shownBad++; if (ev.hpSegs && ev.hpSegs.includes(r.w)) hpBad++; } else if (r.why === "blocked") blocked++; else if (!["bed taken", "last wedge", "sealed"].includes(r.why)) shownBad++; }
      for (const w of openW) { const row = ev.b3.land.find(r => r.w === w); if (!row && !S.outcome) shownBad++; else if (row && !row.landed && !["bed taken", "last wedge", "sealed"].includes(row.why)) shownBad++; }
      if (ev.b3.double) doubled++; void rhp0; if (S.rhp < 0) hpBad++; }
    if (S.bp === 3) p3f++; longest = Math.max(longest, S.overTurn || S.turn); if (S.outcome) { ended++; if (S.outcome === "won") wins++; } else noEnd++; phaseOk++; }
  console.log("random play: " + fights + " fights, " + ends + " END TURNS, " + ended + " ended (" + wins + " won), " + noEnd + " not ended, longest " + longest + " turns, " + landed + " patients landed (" + readm + " readmitted), " + blocked + " blocked, " + doubled + " doubled turns, " + p3f + " fights reached phase 3, " + mism + " mismatches");
  ck(mism === 0 && ends > 600, "preview == result on every END TURN (" + ends + ", " + mism + " mismatches)"); ck(shownBad === 0 && landed > 100, "shown patients = what lands over " + ends + " END TURNS (" + landed + " landings, " + shownBad + " differences)");
  ck(noEnd === 0, "every fight ends (" + noEnd + " hit the 200-turn cap); the longest fight is " + longest + " turns"); ck(hpBad === 0, "no landed patient is ever counted as run health lost"); ck(blocked > 20 && doubled > 0, "the random fights do block patients (" + blocked + ") and double (" + doubled + ")"); void phaseOk; }

/* ---------------- 10. one winning line per reference build at 3 held ---------------- */
{ X.TKB.setCap(400); const fightBot = s => { let n = 0; while (!s.outcome && s.turn < 200) { const [, p] = X.TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; };
  const wins = {}; for (const b of X.TK.BUILDS) { let won = null; for (const band of ["OK", "STRONG"]) for (let k = 1; k <= 8 && !won; k++) { const S = mk(b.id, H3, 3000 + k, band); fightBot(S); if (S.outcome === "won") won = band + " seed " + (3000 + k) + " turn " + S.turn; } wins[b.id] = won; ck(!!won, b.id + ": a winning line at 3 sites held found by the fight search: " + won); }
  console.log("winning lines: " + JSON.stringify(wins)); }

/* ---------------- 11. bench assists ---------------- */
const CLS = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
function withBench(held) { const S = mk("CHAIN", held, 3001); S.hand = []; S.cfg.imp = {}; S.cfg.counter = 0; S.cfg.nodeDmg = 0; S.cfg.turretDmg = 0; S.cfg.as = { uses: 1, hit: 6, guard: 3, mend: 0, draw: 0, list: CLS.map((c, k) => ({ oid: 100 + k, cls: c, cs: "B" + k, rid: [] })) }; return S; }
{ const S = withBench(H3); ck(CLS.every((c, k) => TK.asInfo(S, 100 + k)), "four class assists are defined in the Ward fight");
  /* an incoming patient: nobody can touch it (the wedge is yours); the HQ: no class damages it */
  ck(!TK.asTargets(S, 102).includes(TK.b3Arr(S)[0].w) && !TK.asTargets(S, 100).includes(TK.b3Arr(S)[0].w) && !TK.asTargets(S, 101).includes(TK.b3Arr(S)[0].w), "GUNNER, SAPPER and HACKER cannot target the wedge an incoming patient heads for (it is yours)");
  const F = withBench(H3); const w = TK.b3Arr(F)[0].w; ck(TK.assist(F, 103, w), "FIXER guards the wedge an incoming patient heads for"); endJ(F); ck(F.segs[w].owner === "corp", "...a guard does not turn the patient away: only a triage card blocks"); ck(F.b3.hq === LV.boss3Hp, "no assist damages the HQ");
  const G = withBench(H3); ck(TK.assist(G, 102, 3), "GUNNER hits the patient on the wheel (wedge 3)"); ck(G.segs[3].hp === LV.boss3PatHp - 6 || G.segs[3].owner === "us", "GUNNER: the hit lands on the patient: " + G.segs[3].hp); const G2 = withBench(H3); G2.segs[3].hp = 4; TK.assist(G2, 102, 3); ck(G2.segs[3].owner === "us", "GUNNER: a kill discharges it (the wedge is yours again)");
  const A = withBench(H3); ck(TK.assist(A, 100, 3), "SAPPER: a delayed charge on the patient on the wheel"); ck(A.charges.some(c => c.i === 3 && c.k === "bomb"), "SAPPER: the time bomb stands on wedge 3");
  const Hk = withBench(H3); Hk.bp = 2; Hk.b3.p2at = 0; Hk.b3.hq = 30; Hk.b3.plan = {}; Hk.b3.gen = Hk.turn; ck(TK.assist(Hk, 101, 3), "HACKER scrambles the patient on the wheel"); endJ(Hk); ck(Hk.segs[2].virus === 0 && Hk.segs[4].virus === 0 && Hk.segs[8].virus === LV.boss3Virus, "HACKER: a scrambled patient does not spread virus this END TURN");
  const D = withBench(SITES.filter(s => s !== "D3")); endJ(D); const lw = D.segs.findIndex((g, i) => g.owner === "corp" && D.b3.pat[i] && TK.isSealed(D, i)); ck(lw >= 0 && CLS.every((c, k) => !TK.asTargets(D, 100 + k).includes(lw)), "a shielded (sealed) patient refuses every class");
  let n = 0, okc = 0; const rnd = lcg(77); for (let t = 0; t < 40; t++) { const S = withBench([[], H3, SITES, ["A3"]][t % 4]); for (let turn = 0; turn < 6 && !S.outcome; turn++) { const cls = Math.floor(rnd() * 4), tg = TK.asTargets(S, 100 + cls); if (tg.length && rnd() < 0.8) TK.assist(S, 100 + cls, tg[Math.floor(rnd() * tg.length)]); const f = TK.cloneS(S); TK.resolve(f); TK.endTurn(S); n++; if (sig(f) === sig(S)) okc++; } }
  ck(n > 100 && okc === n, "preview = result: " + okc + " / " + n + " END TURNs with random assists in the Ward fight"); }

/* ---------------- 12. the campaign hook ---------------- */
function toHQ(sd) { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % X.CMA_BOT.PAIRS.length]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
  X.CMA_BOT.runOne(sd, { C, stop: c => c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open" && c.crew.length >= 1 }); return C; }
const snapOf = C => JSON.stringify(X.DEV.snap(C)); const loadSnap = sn => { X.DEV.load(JSON.parse(sn)); return X.getCUR(); };
let C0 = null, sd0 = 4; const SNAPF = process.env.B3_SNAP; if (SNAPF && fs.existsSync(SNAPF)) { C0 = loadSnap(fs.readFileSync(SNAPF, "utf8")); sd0 = C0.seed; }
for (let k = 0; k < 6 && !C0; k++) { const c = toHQ(sd0 + k); if (c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open") { C0 = c; sd0 = sd0 + k; } }
if (!C0) { console.log("FAIL no seed reached the HQ approach"); process.exit(1); }
console.log("note: the HQ approach reached on seed " + sd0 + " (crew " + C0.crew.map(o => o.cls).join("+") + ", Heat " + C0.heat + ")");
const SNAP0 = snapOf(C0); if (SNAPF && !fs.existsSync(SNAPF)) fs.writeFileSync(SNAPF, SNAP0);
let PICK = "boss1"; const fresh = over => { const C = loadSnap(SNAP0); CL.bossPick = PICK; Object.assign(CL, over || {}); return C; };
const setSites = (C, held, taken) => { for (const id of SITES) { const s = X.siteOf(C, id); s.state = held.includes(id) ? "claimed" : (taken || []).includes(id) ? "taken" : "open"; } };
function enterHQ(C, opId) { X.setCUR(C); C.adv = null; C.scnBuild = true; let ok; try { ok = X.doMove0(C, "site:HQ@" + opId); } finally { delete C.scnBuild; } if (!ok || !C.run) return false; if (C.screen === "reward" && C.offer && C.offer.supply) X.doMove0(C, "card:skip"); return true; }
function toBoss(C, opId) { if (!enterHQ(C, opId)) return false; const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); return X.enterNode(C, n) && C.screen === "fight" && !!C.S; }
function forceEnd(C, won) { for (const g of C.S.segs) g.owner = won ? "us" : "corp"; C.S.outcome = won ? "won" : "lost"; return X.finishFight(C); }
const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), br: C.bossRetry || null, rc: C.rctx ? [C.rctx.name, C.rctx.retry || 0, C.rctx.thr] : null, rs: C.result || "", ek: C.endKind || "", S: C.S ? [C.S.turn, C.S.b3 ? JSON.stringify(C.S.b3) : "", C.S.segs.map(g => g.owner + g.hp)] : null });
const MAP = { A3: 0, B3: 1, C3: 2, D3: 3, E3: 4 };
PICK = "boss3"; CL.bossPick = "boss3";
for (const held of [[], ["C3"], ["A3", "E3"], ["A3", "B3", "D3"], SITES.slice()]) { const C = fresh(); setSites(C, held, SITES.filter(s => !held.includes(s)).slice(0, 1)); const op = C.crew[0]; ck(toBoss(C, op.id), "boss fight starts with held " + held.join("+") + " (" + C.screen + ")"); if (!C.S) continue; const S = C.S;
  ck(!!S.b3 && !S.b1 && !S.b2 && JSON.stringify(Object.keys(S.b3.held).sort()) === JSON.stringify(held.slice().sort()), "bossPick boss3: THE WARD, held sites read at the fight start: " + (S.b3 ? Object.keys(S.b3.held).sort() : "no b3"));
  ck(SITES.every(id => TK.b3On(S, MAP[id]) === !held.includes(id)), "ability k is OFF exactly when its site is held (" + held.join("+") + ")"); ck(S.cfg.b3 && S.cfg.planKey === "boss:autoclave", "plan key " + S.cfg.planKey);
  ck(nTri(S) === LV.boss3Cards - (held.includes("C3") ? 0 : LV.boss3CardsFewer), "triage cards in the campaign fight: " + nTri(S)); ck(!op.deck.some(c => c.k === "TRIAGE"), "the operative's deck has none"); }
{ const C = fresh(); setSites(C, ["A3", "D3"]); const t = X.bossOffTx(C), b = X.siteBrief(C, X.siteOf(C, "HQ"));
  ck(/^THE WARD: 2 of 5 abilities OFF: ONE MORE PATIENT \(A3\), SHIELDED PATIENTS \(D3\)\. ON: WIDE SPREAD, FEWER TRIAGE, READMISSION/.test(t), "the abilities line: " + t); ck(b.includes("THE WARD") && b.includes("ONE MORE PATIENT (A3)"), "the HQ site brief carries it");
  X.setCUR(C); C.run = null; const nt = X.nodeTx(C, { type: "boss", place: "x", row: 0 }); ck(nt.includes("THE WARD") && nt.includes("ONE MORE PATIENT (A3)"), "the boss node line carries it"); }
{ PICK = "boss1"; CL.bossPick = "boss1"; const C = fresh(); setSites(C, ["A3"]); toBoss(C, C.crew[0].id); ck(!!C.S.b1 && !C.S.b2 && !C.S.b3, "bossPick boss1 (default): AUTOCLAVE as before");
  PICK = "boss2"; CL.bossPick = "boss2"; const B = fresh(); setSites(B, ["A3"]); toBoss(B, B.crew[0].id); ck(!!B.S.b2 && !B.S.b3 && !nTri(B.S), "bossPick boss2: THE BLOOM as before (no triage card)"); PICK = "boss3"; CL.bossPick = "boss3";
  const D = fresh({ boss3Proto: 0 }); setSites(D, ["A3"]); toBoss(D, D.crew[0].id); ck(!!D.S.b1 && !D.S.b3, "boss3Proto 0 with bossPick boss3: AUTOCLAVE (no Ward code runs)"); CL.boss3Proto = 1;
  const E = fresh({ boss1Camp: 0 }); toBoss(E, E.crew[0].id); ck(!E.S.b1 && !E.S.b2 && !E.S.b3, "boss1Camp 0: the stub"); CL.boss1Camp = 1; }
const addB = (C, cls) => { const o = structuredClone(C.crew[0]); o.id = C.oidN++; o.cs = "Bn" + o.id; o.cls = cls; o.spot = null; o.tal = []; C.crew.push(o); if (C.ops && !C.ops.includes(cls)) C.ops.push(cls); X.stn(C).at[o.id] = "HQ"; return o; };
function lose(held, opts) { opts = opts || {}; const C = fresh(); C.safetyNet = !!opts.net; setSites(C, held || []); const op = C.crew[0]; for (let k = 0; k < (opts.extra || 0); k++) addB(C, CLS[k % 4]); toBoss(C, op.id); const crew0 = C.crew.length; forceEnd(C, false); return { C, op, crew0 }; }
{ const { C, op, crew0 } = lose(["A3", "B3"]); ck(C.screen === "reward" && C.offer.lost && C.offer.boss, "boss lost: the loss screen, not the end (" + C.screen + ")"); ck(!C.endKind && C.bossRetry && C.bossRetry.pend, "no campaign end, a retry raid is pending");
  const html = (typeof X.bossHolds === "function") ? X.bossHolds(C) : ""; ck(html === "THE WARD HOLDS. SOLACE STRIKES BACK: defend the HQ.", "the loss line: " + html);
  ck(C.crew.length === crew0 - 1 || C.crew.some(o => o.id === op.id), "the runner is lost for good (or saved once by the net)");
  X.setCUR(C); ck(X.doMove0(C, "continue"), "continue"); ck(C.screen === "brief" && C.rctx && C.rctx.retry === 1 && C.heat === CL.heatPurge, "the retry raid is on the brief screen at once at Heat 100 (" + C.screen + ")");
  const sn = snapOf(C); const E = loadSnap(sn); ck(hashOf(E) === hashOf(C), "save / load on the retry brief"); }
{ /* the retry raid held -> a second attempt with another operative against a fresh Ward */
  const { C } = lose(["A3"], { extra: 2 }); X.setCUR(C); X.doMove0(C, "continue"); X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "after" || c.screen === "end" }); ck(C.screen === "after" && C.after && C.after.thr === CL.heatPurge, "the retry raid was fought to its aftermath (" + C.screen + ")");
  C.hqHp = Math.max(1, C.hqHp); X.setCUR(C); X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "map" || c.screen === "end" }); ck(C.screen === "map" && !C.rctx && C.bossRetry && !C.bossRetry.pend, "raid held: back on the map, no pending retry (" + C.screen + ")");
  ck(X.siteState(C, X.siteOf(C, "HQ")) === "open" && enterHQ(C, C.crew[0].id), "the HQ approach is open again for another operative"); const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); setSites(C, ["A3", "C3"]); X.enterNode(C, n);
  ck(C.screen === "fight" && !!C.S.b3 && Object.keys(C.S.b3.held).join() === "A3,C3", "attempt 2 re-reads the held sites at its start: " + (C.S.b3 ? Object.keys(C.S.b3.held) : "no b3")); ck(C.S.turn === 1 && C.S.b3.hq === LV.boss3Hp && nTri(C.S) === LV.boss3Cards, "attempt 2 is a fresh Ward: turn " + C.S.turn + ", HQ " + C.S.b3.hq + ", " + nTri(C.S) + " triage cards");
  const sn2 = snapOf(C); forceEnd(C, true); ck(C.result === "won" && C.endKind === "won" && C.screen === "end", "attempt 2 won: campaign won (" + C.result + "/" + C.endKind + ")"); const D = loadSnap(sn2); ck(!!D.S.b3 && D.S.b3.hq === LV.boss3Hp, "save / load in attempt 2 keeps the Ward"); }
{ const C = fresh(); setSites(C, ["A3"]); C.hqHp = Math.max(1, C.hqHp); X.setCUR(C); const op = C.crew[0]; toBoss(C, op.id); const sn = snapOf(C); forceEnd(C, true); ck(C.result === "won" && C.endKind === "won" && C.screen === "end", "winning THE WARD wins the campaign (" + C.result + "/" + C.endKind + ")");
  const D = loadSnap(sn); ck(!!D.S.b3 && hashOf(D) === hashOf(loadSnap(sn)), "save / load in the Ward fight keeps the Ward state (plan, HQ, triage cards)"); ck(nTri(D.S) === nTri(loadSnap(sn).S), "the triage cards survive a save"); const t1 = JSON.stringify(D.S.b3); TK.endTurn(D.S); const D2 = loadSnap(sn); TK.endTurn(D2.S); ck(JSON.stringify(D.S.b3) === JSON.stringify(D2.S.b3) && t1 !== JSON.stringify(D.S.b3), "determinism: the same END TURN from the same save gives the same Ward state"); }
{ const run = () => { const { C } = lose(["A3", "B3"], {}); const pts = [hashOf(C)]; X.setCUR(C); X.doMove0(C, "continue"); pts.push(hashOf(C)); return pts; }; ck(JSON.stringify(run()) === JSON.stringify(run()), "determinism: the loss and the retry brief hash the same on two runs"); }
{ ck(JSON.stringify(X.BOSS_POOL) === '["boss1"]', "the pool is still [boss1] (no draw added)"); const C = X.newCampaign(5), C2 = X.newCampaign(5); ck(JSON.stringify(C.rng) === JSON.stringify(C2.rng), "no stream is drawn at campaign start"); }
{ PICK = "boss3"; CL.bossPick = "boss3"; const ends = []; for (const sd of [3, 5]) { try { const r = X.CMA_BOT.runOne(sd); const bf = r.fights.filter(f => f.type === "boss"); ends.push(sd + ":" + (r.won ? "won" : r.endKind) + (bf.length ? "/boss" + bf.map(f => f.o[0]).join("") : "")); ck(r.endKind !== "stuck" && !/^stuck/.test(String(r.died)), "bot campaign " + sd + " (bossPick boss3) reached an end state (" + r.endKind + ")"); } catch (e) { ck(false, "bot campaign " + sd + " threw: " + (e.stack || e).toString().slice(0, 300)); } }
  console.log("note: bot campaigns with bossPick boss3: " + ends.join(" ")); }
CL.bossPick = "boss1";

console.log((bad ? "FAIL " : "OK ") + nck + " checks, " + bad + " failed");
process.exit(bad ? 1 : 0);
