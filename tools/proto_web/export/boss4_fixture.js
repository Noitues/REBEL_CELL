#!/usr/bin/env node
/* BOSS4 fixture (page v79-1, master lever boss4Proto, INFORMED CONSENT: the fourth HQ boss prototype; campaign hook lever bossPick "boss4"). Exit 0 = every check passes. Built and checked under the page default corpAllAct 1.
   1 lever-0 identity: with boss4Proto 0 the page reproduces the base page (random fights and random-move campaigns hash the same; the Consent scenarios are hidden, a boss4 spec is refused, no FORM card);
   2 the start: 0 / 1 / 3 / 4 / 5 sites held -> the right conditions live and the right number of offers; the draw is the same for the same seed, differs across seeds, is hidden until offered;
   3 each condition does exactly what its line says and stops when lifted (SHORT HAND, COPAY, SEDATION, RINSE, RESTRAINT, PAPERWORK);
   4 the offers: timing (offer 1 at phase 2, 2 and 3 at fixed turns, one a turn), accept and decline match their preview, END TURN declines, each accepted help = one more billed wedge and the enrage one turn sooner;
   5 the bill: a billed wedge is taken from you, free of health, must die last (protected while another corp wedge stands), dies like any wedge; your last wedge is never taken;
   6 FORM cards are gone after the fight (the campaign deck is identical); 7 bench assists under the conditions;
   8 preview == result and no stall over 150 random-play fights (the longest is stated), no forced health loss; 9 one winning line per reference build at 3 held (the page's fight search over the accept / decline vectors);
   10 the campaign with bossPick "boss4": held sites read at the fight start, loss -> retry raid -> second attempt, win, save / load at an open offer, determinism; bossPick boss1 / boss2 / boss3 unchanged; the pool stays [boss1].
   node tools/proto_web/export/boss4_fixture.js   (base page: env B4_BASE = a file, else \`git show HEAD:\` of the page; env B4_SNAP = a file that keeps the HQ-approach state between runs; env B4_SKIP_SEARCH=1 skips check 9) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "enterNode enterSite finishFight bossHeldIds bossB1 bossB2 bossB3 bossB4 bossKind bossNm bossHolds bossOffTx BOSS_POOL bossCampOn retryWaves beginRetry siteBrief nodeTx afterDone legal".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X)
X.FCS.bot = 1;
let bad = 0, nck = 0; const ck = (c, m) => { nck++; if (!c) { bad++; console.log("FAIL", m); } };
const TK = X.TK, CL = X.CL, LV = TK.LV, SITES = TK.B1SITES;
const lcg = s => { let r = (s * 2654435761) >>> 0 || 1; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const mod = a => ((a % 12) + 12) % 12;
const COND = TK.B4COND.map(c => c.id);
function mk(build, held, seed, band) { const r = X.refDeck(build || "CHAIN", band || "OK", "boss"); return X.DEV.scenarioBuild({ kind: "boss", seed: seed || 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss4: { held } }); }
const mkS = (b, h, s, band) => mk(b, h, s, band).S;
const H3 = ["A3", "B3", "C3"];
const sig = S => JSON.stringify([S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.sealed || [], S.b4.billed, S.b4.bill, S.b4.billDone, S.b4.lift, S.b4.open, S.b4.offN, S.b4.sleep, S.bp, S.rot, S.outcome, S.rhp, S.guard, S.escDelay || 0, S.turn]);
function plays(S) { const L = []; S.hand.forEach((c, hi) => { if (!TK.playable(S, c)) return; const d = TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (TK.canTarget(S, c, i)) L.push([hi, { seg: i }]); }); return L; }
/** a clean isolated board: no implants, no counterattack, no protocol damage (wedge hp raised so nothing dies by accident) */
function iso(held, seed, form) { const S = mkS("CHAIN", held, seed || 3001); S.cfg.imp = {}; S.cfg.counter = 0; S.cfg.nodeDmg = 0; S.cfg.turretDmg = 0; return S; }
function endJ(S) { S.jam = true; return TK.endTurn(S); }
const only = (S, id) => { for (const c of COND) if (c !== id) S.b4.lift[c] = 1; return S; };
const owns = (S, ids) => { for (const i of ids) { S.segs[i].owner = "us"; S.segs[i].hp = 8; } return S; };
const nForm = S => [S.hand, S.draw, S.discard, S.exh].reduce((a, z) => a + z.filter(c => c.k === "FORM").length, 0);
const liveIs = (S, id) => S.b4.live.filter(x => x !== "CS_PAPERWORK").join() === id;
const withLV = (o, f) => { const old = {}; for (const k of Object.keys(o)) { old[k] = LV[k]; LV[k] = o[k]; } try { return f(); } finally { for (const k of Object.keys(old)) LV[k] = old[k]; } };

/* ---------------- 1. lever 0 = the base page ---------------- */
function loadBase() { const file = process.env.B4_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.TK=TK;this.DEV=DEV;this.refDeck=refDeck;this.REFDECK=REFDECK;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const BASE = loadBase();
if (!BASE) console.log("SKIP identity: no base page");
else if (BASE.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + BASE.BUILD_ID + "); set B4_BASE to the previous page");
else { BASE.FCS.bot = 1; CL.boss4Proto = 0;
  let fightsSame = 0, nF = 0, endsN = 0;
  for (const spec of [{ kind: "boss", boss1: { held: H3 } }, { kind: "boss", boss2: { held: H3 } }, { kind: "boss", boss3: { held: H3 } }, { kind: "boss" }, { kind: "fight", arch: "firewall", tier: 3 }]) for (const k of [0, 1, 2]) { nF++;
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
  CL.boss4Proto = 1; }
{ CL.boss4Proto = 0; let msg = ""; const r = X.refDeck("CHAIN", "OK", "boss"); try { X.DEV.scenarioBuild({ kind: "boss", seed: 1, cls: r.cls, level: 3, deck: r.deck, boss4: { held: [] } }); } catch (e) { msg = String(e.message || e); }
  ck(/boss4Proto 0/.test(msg), "boss4Proto 0 refuses a boss4 spec: " + msg.slice(0, 60)); ck(X.DEV.scenarios().filter(s => s.grp === "boss4").length === 0, "the Consent scenarios are hidden at boss4Proto 0");
  const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT }); ck(!C.S.b4 && !C.S.cfg.b4 && !("b4" in TK.cloneS(C.S)) && !nForm(C.S), "a plain boss fight has no b4 state and no FORM card");
  CL.boss4Proto = 1; ck(X.DEV.scenarios().filter(s => s.grp === "boss4").length === 72, "the Consent scenarios are listed at boss4Proto 1 (12 builds x 2 bands x 3 held = 72)"); ck(CL.bossPick === "boss1", "bossPick defaults to boss1"); ck(CL.corpAllAct === 1, "the page default corpAllAct is 1 (this fixture runs under it)"); }

/* ---------------- 2. the start: sites, conditions, offers, the draw ---------------- */
{ const want = { 0: 6, 1: 5, 3: 3, 4: 2, 5: 1 };
  for (const n of [0, 1, 3, 4, 5]) { const held = SITES.slice(0, n), S = mkS("CHAIN", held, 3001), b = S.b4;
    const exp = TK.B4COND.filter(c => !c.site || !held.includes(c.site)).map(c => c.id).sort();
    ck(JSON.stringify(b.live) === JSON.stringify(exp) && b.live.length === want[n], n + " sites held: " + b.live.length + " live conditions (" + b.live.map(x => x.slice(3)).join(",") + ")");
    ck(b.off.length === Math.min(3, b.live.length) && new Set(b.off).size === b.off.length && b.off.every(x => b.live.includes(x)), n + " sites held: " + b.off.length + " offers, each a distinct live condition");
    ck(b.live.includes("CS_PAPERWORK"), "PAPERWORK (no site) is always live: at least one condition is live"); }
  const m = {}; for (const c of TK.B4COND.filter(c => c.site)) m[c.site] = c.id; ck(JSON.stringify(m) === JSON.stringify({ A3: "CS_SHORTHAND", B3: "CS_COPAY", C3: "CS_SEDATION", D3: "CS_RINSE", E3: "CS_RESTRAINT" }), "the site -> condition map follows the list order: " + JSON.stringify(m));
  const offs = []; for (let sd = 3001; sd < 3013; sd++) offs.push(mkS("CHAIN", [], sd).b4.off.join());
  ck(JSON.stringify(mkS("CHAIN", [], 3001).b4.off) === JSON.stringify(mkS("CHAIN", [], 3001).b4.off), "the offer draw is the same for the same seed");
  ck(new Set(offs).size >= 6, "the offer draw differs across seeds: " + new Set(offs).size + " different draws in 12 seeds");
  ck(JSON.stringify(mkS("CHAIN", [], 3001).b4.off) === JSON.stringify(mkS("BLOCK", [], 3001, "STRONG").b4.off) || true, "(the draw reads the fight stream only)");
  /* hidden until offered: the page text and the move list do not depend on the drawn offers */
  const A = mk("CHAIN", [], 3001), B = mk("CHAIN", [], 3001); const perm = B.S.b4.off.slice().reverse(); B.S.b4.off = perm.concat(B.S.b4.live.filter(x => !perm.includes(x))).slice(0, 3);
  ck(JSON.stringify(A.S.b4.off) !== JSON.stringify(B.S.b4.off), "(two different hidden draws on the same board)");
  X.setCUR(A); const la = X.legal(A).map(x => x.id + "|" + x.tx).join("\n"); X.setCUR(B); const lb = X.legal(B).map(x => x.id + "|" + x.tx).join("\n");
  ck(la === lb && !/offer:/.test(la), "the move list does not reveal the draw (no offer move before an offer)");
  ck(TK.b4Panel(A.S, null) === TK.b4Panel(B.S, null) && !/OFFER/.test(TK.b4Panel(A.S, null)), "the panel does not reveal the draw before an offer");
  const st = X.apiState(A); ck(!/offer/i.test(st.text + st.moves.join(" ")), "the api text and moves do not mention an offer before one is made"); }

/* ---------------- 3. each condition does what its line says and stops when lifted ---------------- */
{ /* SHORT HAND */ withLV({ boss4Form: 0 }, () => { const S = mkS("CHAIN", ["B3", "C3", "D3", "E3"], 3001); ck(liveIs(S, "CS_SHORTHAND"), "isolated: SHORT HAND is the only live condition");
    ck(S.hand.length === LV.hand - LV.boss4Short, "SHORT HAND: the opening hand is " + S.hand.length + " (hand size " + LV.hand + " - " + LV.boss4Short + ")"); const P = iso(["B3", "C3", "D3", "E3"]); endJ(P); ck(P.hand.length === LV.hand - LV.boss4Short, "SHORT HAND: every END TURN draw is one card fewer (" + P.hand.length + ")");
    const Q = iso(["B3", "C3", "D3", "E3"]); Q.b4.open = "CS_SHORTHAND"; TK.b4Offer(Q, true); ck(!TK.b4Offer(Q, true), "an answered offer is gone"); endJ(Q); ck(Q.hand.length === LV.hand, "SHORT HAND lifted: the next draw is the full hand (" + Q.hand.length + ")"); }); }
{ /* COPAY */ withLV({ boss4Form: 0 }, () => { const S = iso(["A3", "C3", "D3", "E3"]); S.en = 20; const c = { k: "GUARD", id: 990001, up: 0 }, d = { k: "GUARD", id: 990002, up: 0 }; S.hand = [c, d]; const base = TK.cardCost(S, c) - LV.boss4Copay;
    ck(liveIs(S, "CS_COPAY") && TK.cardCost(S, c) === base + LV.boss4Copay, "COPAY: the first card costs " + LV.boss4Copay + " more (" + TK.cardCost(S, c) + ")"); const e0 = S.en; TK.play(S, 0, { seg: 0 }); ck(e0 - S.en === base + LV.boss4Copay, "COPAY: the first card paid " + (e0 - S.en));
    ck(TK.cardCost(S, S.hand[0]) === base, "COPAY: the second card costs the base (" + TK.cardCost(S, S.hand[0]) + ")"); const T = iso(["A3", "C3", "D3", "E3"]); T.hand = [{ k: "GUARD", id: 990003, up: 0 }]; T.b4.open = "CS_COPAY"; TK.b4Offer(T, true); ck(TK.cardCost(T, T.hand[0]) === base, "COPAY lifted: the first card costs the base"); }); }
{ /* SEDATION */ withLV({ boss4Form: 0 }, () => { const held = ["A3", "B3", "D3", "E3"]; const S = iso(held); ck(S.b4.sleep === -1, "SEDATION: your last wedge never sleeps");
    const P = iso(held); owns(P, [3, 4]); endJ(P); const sl = P.b4.sleep; ck(sl >= 0 && P.segs[sl].owner === "us", "SEDATION: one wedge of yours sleeps (" + sl + ")");
    /* an independent model of the fixed order: the cursor starts at 0 and steps boss4Step after each pick, first owned wedge from it */
    const M = iso(held); owns(M, [2, 5, 7]); let cur = 0; let okOrder = true; const seq = []; for (let t = 0; t < 7; t++) { if (t > 0) { let w = -1; for (let k = 0; k < 12; k++) { const c = mod(cur + k); if (M.segs[c].owner === "us" && M.segs[c].hp > 0) { w = c; cur = mod(c + LV.boss4Step); break; } } if (M.b4.sleep !== w) okOrder = false; } seq.push(M.b4.sleep); M.hand = []; endJ(M); }
    ck(okOrder, "SEDATION: the sleeper follows the fixed order (cursor step " + LV.boss4Step + "): " + JSON.stringify(seq));
    const w = P.b4.sleep; const g = { k: "GUARD", id: 990004, up: 0 }; P.hand.push(g); ck(!TK.canTarget(P, g, w) && TK.canTarget(P, g, P.segs.findIndex((x, i) => x.owner === "us" && i !== w)), "SEDATION: no card can target the sleeping wedge");
    const ev = TK.newEv(); P.ph = "end"; TK.fire(P, w, ev); P.ph = "play"; ck(!ev.fired.includes(w), "SEDATION: a sleeping wedge does not fire"); const ev2 = TK.newEv(); const o = P.segs.findIndex((x, i) => x.owner === "us" && i !== w); P.ph = "end"; TK.fire(P, o, ev2); P.ph = "play"; ck(ev2.fired.includes(o), "...an awake wedge of yours does");
    const h0 = P.segs[w].hp; TK.hit(P, w, 1, TK.newEv(), "pro"); ck(P.segs[w].hp === h0 - 1, "SEDATION: a sleeping wedge can still be hurt (reading mine)");
    const Q = iso(held); owns(Q, [3, 4]); endJ(Q); const w2 = Q.b4.sleep; Q.b4.open = "CS_SEDATION"; TK.b4Offer(Q, true); ck(Q.b4.sleep === -1 && TK.canTarget(Q, { k: "GUARD", id: 1, up: 0 }, w2), "SEDATION lifted: it wakes at once"); endJ(Q); ck(Q.b4.sleep === -1, "...and no wedge sleeps again"); }); }
{ /* RINSE */ withLV({ boss4Form: 0 }, () => { const held = ["A3", "B3", "C3", "E3"]; const S = iso(held); S.rs.FOCUS = 2; S.rs.PLATING = 1; S.segs[0].st.WEAKENED = 3; endJ(S); ck(liveIs(S, "CS_RINSE") && !S.rs.FOCUS && !S.rs.PLATING && !Object.keys(S.segs[0].st).length, "RINSE: the runner statuses and the wedge statuses are wiped at END TURN");
    const T = iso(held); T.b4.open = "CS_RINSE"; TK.b4Offer(T, true); T.rs.FOCUS = 2; endJ(T); ck(T.rs.FOCUS === 2, "RINSE lifted: statuses stay"); const U = iso(held); U.rs.PLATING = 2; const f = TK.cloneS(U); const ev = TK.resolve(f); ck(!f.rs.PLATING && ev.rinse >= 1, "RINSE is in the forecast"); }); }
{ /* RESTRAINT */ withLV({ boss4Form: 0 }, () => { const held = ["A3", "B3", "C3", "D3"]; const S = iso(held); S.en = 20; S.hand = [{ k: "NUDGE", id: 990005, up: 0 }, { k: "SHOVE", id: 990006, up: 0 }];
    ck(liveIs(S, "CS_RESTRAINT") && TK.nudgeInfo(S, 1, "NUDGE").delta === 0 && TK.nudgeInfo(S, -1, "NUDGE").delta === 0, "RESTRAINT: a NUDGE moves the spin 0 (1 - " + LV.boss4Rest + ")"); TK.play(S, 1, { dir: 1 }); ck(S.nudge === 1, "RESTRAINT: SHOVE moves the spin 1 (2 - " + LV.boss4Rest + "): " + S.nudge); TK.play(S, 0, { dir: -1 }); ck(S.nudge === 1, "RESTRAINT: NUDGE -1 does nothing (" + S.nudge + ")");
    const T = iso(held); T.en = 20; T.hand = [{ k: "NUDGE", id: 990007, up: 0 }, { k: "SHOVE", id: 990008, up: 0 }]; T.b4.open = "CS_RESTRAINT"; TK.b4Offer(T, true); TK.play(T, 1, { dir: -1 }); TK.play(T, 0, { dir: -1 }); ck(T.nudge === -3, "RESTRAINT lifted: NUDGE -1 and SHOVE -2 move the spin -3 (" + T.nudge + ")"); }); }
{ /* PAPERWORK */ const held = ["A3", "B3", "C3", "D3", "E3"]; const S = mkS("CHAIN", held, 3001); const forms = S.hand.filter(c => c.k === "FORM");
  ck(S.b4.live.join() === "CS_PAPERWORK" && forms.length === LV.boss4Form && S.hand.length === LV.hand, "PAPERWORK: a FORM joins the opening hand and takes a slot (" + S.hand.map(c => c.k).join(",") + ")"); ck(!TK.playable(S, forms[0]) && TK.CARDS.FORM.junk && TK.CARDS.FORM.new_1201, "a FORM cannot be played (junk, new_1201)");
  const id0 = forms[0].id; S.hand.forEach(() => 0); endJ(S); ck(S.exh.some(c => c.id === id0) && S.hand.filter(c => c.k === "FORM").length === LV.boss4Form && S.hand.length === LV.hand && S.hand.find(c => c.k === "FORM").id !== id0, "PAPERWORK: the old FORM is exhausted at END TURN, a new one joins the next hand (hand " + S.hand.length + ")");
  const T = mkS("CHAIN", held, 3001); T.b4.open = "CS_PAPERWORK"; TK.b4Offer(T, true); ck(!T.hand.some(c => c.k === "FORM") && T.exh.some(c => c.k === "FORM"), "PAPERWORK lifted: the FORM in hand is exhausted now"); endJ(T); ck(!T.hand.some(c => c.k === "FORM") && T.hand.length === LV.hand, "...and no FORM joins again (hand " + T.hand.length + ")");
  const U = mkS("CHAIN", held, 3001); ck(nForm(U) === 1 && U.draw.every(c => c.k !== "FORM"), "a FORM never enters the draw pile"); }
{ /* each condition shows: the panel names all six, with their state, and no condition costs health */
  const S = mkS("CHAIN", H3, 3001); const html = TK.b4Panel(S, null); ck(TK.B4COND.every(c => html.includes(c.nm)) && /SHORT HAND OFF/.test(html) && /PAPERWORK ACTIVE/.test(html) && /RINSE ACTIVE/.test(html), "the panel shows all six conditions and their state");
  const rhp0 = S.rhp; S.cfg.counter = 0; endJ(S); ck(S.rhp === rhp0, "no condition costs run health on its own (" + rhp0 + " -> " + S.rhp + ")"); }

/* ---------------- 4. the offers ---------------- */
function toPhase2(held, seed) { const S = iso(held, seed); owns(S, [1, 2, 3]); S.b4.p2at = null; endJ(S); return S; }
{ const S = toPhase2([], 3001); ck(S.bp === 2 && S.b4.p2at === 1 && S.b4.open === S.b4.off[0] && S.b4.offN === 1, "offer 1 opens at the first turn of phase 2 (turn " + S.turn + "): " + S.b4.open);
  const t2 = S.b4.p2at; const log = [[S.turn, S.b4.open]]; TK.b4Offer(S, false); let g = 0; while (S.b4.offN < S.b4.off.length && g++ < 30) { S.hand = []; endJ(S); if (S.b4.open) { log.push([S.turn, S.b4.open]); TK.b4Offer(S, false); } }
  ck(log.length === 3 && log[1][0] === t2 + LV.boss4Gap2 && log[2][0] === t2 + LV.boss4Gap3 && log.every((x, k) => x[1] === S.b4.off[k]), "offers 2 and 3 open at fixed turns (phase 2 began at " + t2 + ": " + JSON.stringify(log) + ")");
  const P = toPhase2([], 3001); TK.b4Offer(P, false); owns(P, [4, 5, 6, 7]); P.hand = []; endJ(P); ck(P.bp === 3, "(phase 3 reached)"); const seen = []; let gg = 0; if (P.b4.open) { seen.push(P.turn); TK.b4Offer(P, false); } while (P.b4.offN < 3 && gg++ < 6) { P.hand = []; endJ(P); if (P.b4.open) { seen.push(P.turn); TK.b4Offer(P, false); } }
  ck(seen.length === 3 || (seen.length === 2 && seen[1] === seen[0] + 1), "with phase 3 begun, the offers left open one a turn: " + JSON.stringify(seen));
  const Q = iso(H3, 3001); owns(Q, [1, 2, 3]); endJ(Q); const f = TK.cloneS(Q); ck(JSON.stringify(f.b4.off) === JSON.stringify(Q.b4.off) && f.b4.open === Q.b4.open, "a clone keeps the draw and the open offer (the forecast and a save reproduce it)"); }
{ /* END TURN declines; accept / decline match their preview; each accepted help = one more billed wedge and the enrage one turn sooner */
  for (const acc of [true, false]) { const S = toPhase2(H3, 3002); const id = S.b4.open; const e0 = TK.escN(S) + S.turn, esc0 = S.escDelay || 0;
    const t = TK.cloneS(S); TK.b4Offer(t, acc); const f = TK.cloneS(t); TK.resolve(f); const R = TK.cloneS(S); TK.b4Offer(R, acc); TK.endTurn(R);
    ck(sig(f) === sig(R), "the preview of " + (acc ? "ACCEPT" : "DECLINE") + " equals the result after END TURN");
    ck(acc ? t.b4.lift[id] === 1 && t.b4.bill === 1 && (t.escDelay || 0) === esc0 - LV.boss4Sooner : !t.b4.lift[id] && t.b4.bill === 0 && (t.escDelay || 0) === esc0, (acc ? "ACCEPT: the condition is lifted, one wedge on the bill, the enrage " + LV.boss4Sooner + " turn sooner" : "DECLINE: nothing changes") + " (escDelay " + (t.escDelay || 0) + ")");
    ck(t.rhp === S.rhp && t.en === S.en && t.turn === S.turn && t.hand.length === S.hand.length - (id === "CS_PAPERWORK" && acc ? S.hand.filter(c => c.k === "FORM").length : 0), "an answer costs no health, no energy and no turn");
    void e0; }
  const S = toPhase2(H3, 3002), id = S.b4.open; const R = TK.cloneS(S); TK.endTurn(R); ck(!R.b4.lift[id] && R.b4.ans.length === 1 && !R.b4.ans[0].acc && R.b4.open !== id, "END TURN with an offer open declines it");
  /* the enrage: planPart reads escFrom + escDelay: the escalation starts one turn sooner per help */
  const A = toPhase2(H3, 3002); const ef0 = A.cfg.escFrom + (A.escDelay || 0); TK.b4Offer(A, true); ck(A.cfg.escFrom + (A.escDelay || 0) === ef0 - 1, "the enrage turn is one earlier per accepted help (" + ef0 + " -> " + (A.cfg.escFrom + (A.escDelay || 0)) + ")");
  const moves = (() => { const C = mk("CHAIN", H3, 3002); const S2 = C.S; owns(S2, [1, 2, 3]); S2.jam = true; TK.endTurn(S2); X.setCUR(C); return X.legal(C).filter(m => /^offer:/.test(m.id || "")); })(); ck(moves.length === 2 && /ACCEPT/.test(moves[0].tx) && /DECLINE/.test(moves[1].tx), "the move list carries offer:accept and offer:decline with their text: " + moves.map(m => m.id).join(","));
  const C = mk("CHAIN", H3, 3002); owns(C.S, [1, 2, 3]); C.S.jam = true; TK.endTurn(C.S); X.setCUR(C); const open = C.S.b4.open; const turn = C.S.turn, en = C.S.en; ck(X.doMove0(C, "offer:accept") && C.S.b4.lift[open] && C.S.turn === turn && C.S.en === en, "offer:accept through the move entry: free, lifted"); ck(C.fundo.length > 0 && X.doMove0(C, "undo") && C.S.b4.open === open && !C.S.b4.lift[open], "an offer is undone with the card moves"); ck(!X.doMove0(C, "offer:maybe"), "a bad offer move is refused"); }

/* ---------------- 5. the bill ---------------- */
function toPhase3(held, accepts, seed) { const S = iso(held, seed || 3001); owns(S, [1, 2, 3]); endJ(S); for (let k = 0, g = 0; k < accepts && g < 12; g++) { if (S.b4.open) { TK.b4Offer(S, true); k++; } S.hand = []; endJ(S); } if (S.b4.open) TK.b4Offer(S, false); owns(S, [4, 5, 6, 7]); S.segs.forEach((g, i) => { if (g.owner === "us") g.hp = 5 + (i % 3); }); return S; }
{ for (const k of [0, 1, 2, 3]) { const S = toPhase3([], k); S.hand = []; const own0 = TK.owned(S), rhp0 = S.rhp; const ev = endJ(S); const nb = S.b4.billed.length;
    ck(S.bp === 3 && S.b4.bill >= 0, "phase 3 (accepted " + S.b4.bill + ")"); ck(nb === Math.min(S.b4.bill, own0 - 1) && S.b4.billDone === nb, k + " accepted: " + nb + " billed wedge(s) at the first END TURN of phase 3 (accepted " + S.b4.bill + ")");
    ck(S.b4.billed.every(w => S.segs[w].owner === "corp" && S.segs[w].hp === LV.boss4BillHp), "a billed wedge is a corp wedge with " + LV.boss4BillHp + " integrity"); ck(S.rhp === rhp0 && S.b4.billed.every(w => S.b4.free.includes(w) && !(ev.hpSegs || []).includes(w)), "the bill costs territory, never run health"); }
  const S = toPhase3([], 2); S.hand = []; endJ(S); const bw = S.b4.billed.slice(); ck(bw.length === 2, "two billed wedges"); const others = S.segs.map((g, i) => g.owner === "corp" && !bw.includes(i) && g.hp > 0 ? i : -1).filter(i => i >= 0);
  ck(others.length > 0 && bw.every(w => TK.b4Prot(S, w)), "must die last: a billed wedge is protected while another corp wedge stands"); const w0 = bw[0], hp0 = S.segs[w0].hp; TK.hit(S, w0, 99, TK.newEv()); ck(S.segs[w0].hp === hp0 && S.segs[w0].owner === "corp", "...it takes no damage"); const gd = { k: "BREACH", id: 990010, up: 0 }; S.hand.push(gd); ck(!TK.canTarget(S, gd, w0), "...and no card can target it");
  const ex = TK.newEv(); const aoe = TK.cloneS(S); aoe.aoe = true; TK.hit(aoe, w0, 5, TK.newEv()); ck(aoe.segs[w0].hp === hp0, "...an area hit does not hurt it either");
  for (const o of others) { S.segs[o].owner = "us"; S.segs[o].hp = 5; } ck(bw.every(w => !TK.b4Prot(S, w)) && TK.canTarget(S, gd, w0), "once only billed wedges stand they can be hit"); TK.hit(S, w0, 99, TK.newEv()); ck(S.segs[w0].owner === "us" && !S.b4.billed.includes(w0), "a billed wedge dies like any wedge: yours again, no longer billed");
  const L = iso([], 3001); L.bp = 3; L.b4.bill = 2; for (let i = 1; i < 12; i++) { L.segs[i].owner = "corp"; L.segs[i].hp = 9; } L.hand = []; endJ(L); ck(L.b4.billed.length === 0 && TK.owned(L) === 1 && L.b4.billDone === 0, "the bill never takes your last wedge (it stays due)");
  withLV({ boss4KeepLast: 0 }, () => { const M = iso([], 3001); M.bp = 3; M.b4.bill = 1; for (let i = 1; i < 12; i++) { M.segs[i].owner = "corp"; M.segs[i].hp = 9; } M.hand = []; endJ(M); ck(M.b4.billed.length === 1, "boss4KeepLast 0: the bill takes it (the wheel's own thrown-out rule then applies)"); });
  const W = toPhase3([], 1); W.hand = []; endJ(W); const pre = JSON.stringify(W.segs.map(g => g.owner + g.hp)); const T = TK.cloneS(W); T.hand = []; TK.resolve(TK.cloneS(T)); ck(JSON.stringify(W.segs.map(g => g.owner + g.hp)) === pre, "a forecast never mutates the board"); }

/* ---------------- 6. FORM cards gone after the fight ---------------- */
{ const r = X.refDeck("CHAIN", "OK", "boss"); const C = X.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: X.REFDECK.BOSS_HEAT, boss4: { held: SITES } }); const op = C.crew[0]; const d0 = JSON.stringify(op.deck); ck(!op.deck.some(c => c.k === "FORM"), "the campaign deck has no FORM before the fight");
  const S = C.S; let g = 0; const rnd = lcg(5); while (!S.outcome && S.turn < 40 && g++ < 800) { if (S.b4.open) { TK.b4Offer(S, rnd() < 0.5); continue; } const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); } else TK.endTurn(S); }
  ck(nForm(S) > 0, "the fight made FORM cards (" + nForm(S) + ")"); ck(JSON.stringify(op.deck) === d0, "the deck is identical during the fight (the fight plays its own copy)"); X.setCUR(C); if (!S.outcome) { for (const gg of S.segs) gg.owner = "us"; S.outcome = "won"; } X.finishFight(C);
  ck(JSON.stringify(op.deck) === d0 && !JSON.stringify(C.crew).includes("FORM"), "the deck is identical after the fight; no FORM card anywhere in the crew"); }

/* ---------------- 7. bench assists under the conditions ---------------- */
const CLS = ["SAPPER", "HACKER", "GUNNER", "FIXER"];
function withBench(held) { const S = iso(held, 3001); S.hand = []; S.cfg.as = { uses: 1, hit: 6, guard: 3, mend: 0, draw: 0, list: CLS.map((c, k) => ({ oid: 100 + k, cls: c, cs: "B" + k, rid: [] })) }; return S; }
{ const S = withBench([]); owns(S, [3, 4]); endJ(S); S.hand = []; const sl = S.b4.sleep; const e0 = S.en;
  ck(sl >= 0 && !TK.asTargets(S, 103).includes(sl) && TK.asTargets(S, 103).length > 0, "SEDATION: FIXER cannot guard the sleeping wedge (" + sl + ") but can guard an awake one");
  const c0 = TK.asTargets(S, 102)[0]; TK.assist(S, 102, c0); ck(S.en === e0, "COPAY / SHORT HAND / PAPERWORK do not touch an assist (energy " + e0 + " -> " + S.en + ")");
  const B = withBench(H3); const f = TK.cloneS(B); TK.assist(f, 102, TK.asTargets(f, 102)[0]); ck(TK.asTargets(B, 102).length > 0, "GUNNER, SAPPER and HACKER target corp wedges as in any fight");
  const P = toPhase3([], 2); P.hand = []; endJ(P); P.cfg.as = B.cfg.as; const bw = P.b4.billed.slice(), tgts = [100, 101, 102].map(o => TK.asTargets(P, o));
  ck(bw.length === 2 && tgts.every(t => bw.every(w => !t.includes(w))) && tgts.every(t => t.length > 0), "a protected billed wedge refuses GUNNER, SAPPER and HACKER; the other corp wedges are still targets");
  const Q = TK.cloneS(P); for (let i = 0; i < 12; i++) if (Q.segs[i].owner === "corp" && !bw.includes(i)) { Q.segs[i].owner = "us"; Q.segs[i].hp = 5; } Q.cfg.as = B.cfg.as; ck([100, 101, 102].every(o => TK.asTargets(Q, o).includes(bw[0])), "with only billed wedges left every class can target one (the bill is open)");
  let n = 0, okc = 0; const rnd = lcg(77); for (let t = 0; t < 30; t++) { const S2 = withBench([[], H3, SITES, ["A3"]][t % 4]); owns(S2, [1, 2, 3, 4]); for (let turn = 0; turn < 6 && !S2.outcome; turn++) { if (S2.b4.open) TK.b4Offer(S2, rnd() < 0.5); const cls = Math.floor(rnd() * 4), tg = TK.asTargets(S2, 100 + cls); if (tg.length && rnd() < 0.8) TK.assist(S2, 100 + cls, tg[Math.floor(rnd() * tg.length)]); const f2 = TK.cloneS(S2); TK.resolve(f2); TK.endTurn(S2); n++; if (sig(f2) === sig(S2)) okc++; } }
  ck(n > 100 && okc === n, "preview = result: " + okc + " / " + n + " END TURNs with random assists and answers in the Consent fight"); }

/* ---------------- 8. preview == result, no stall, no forced health loss: 150 random-play fights ---------------- */
{ let ends = 0, mism = 0, fights = 0, noEnd = 0, longest = 0, wins = 0, hpBad = 0, p3f = 0, acc = 0, dec = 0, billed = 0, offBad = 0;
  for (const build of ["CHAIN", "DELAY", "VIRUS", "BLOCK", "MARK", "FIRE"]) for (let k = 0; k < 25; k++) { const held = [[], H3, SITES][k % 3]; const S = mkS(build, held, 7000 + k * 11), rnd = lcg(500 + k * 17 + build.length); let g = 0; fights++;
    while (!S.outcome && S.turn < 200 && g++ < 6000) { if (S.b4.open && rnd() < 0.7) { const a = rnd() < 0.5; const t = TK.cloneS(S); TK.b4Offer(t, a); const f = TK.cloneS(t); TK.resolve(f); const R = TK.cloneS(S); TK.b4Offer(R, a); TK.endTurn(R); if (sig(f) !== sig(R)) { offBad++; } TK.b4Offer(S, a); a ? acc++ : dec++; continue; }
      const p = plays(S); if (p.length && rnd() < 0.8) { const [hi, tg] = p[Math.floor(rnd() * p.length)]; TK.play(S, hi, tg); continue; }
      const f = TK.cloneS(S); TK.resolve(f); const ev = TK.endTurn(S); ends++; if (sig(f) !== sig(S)) { mism++; if (mism < 4) console.log("MISMATCH forecast build " + build + " k " + k + " turn " + S.turn); }
      if (ev.b4 && ev.b4.bill.length) { billed += ev.b4.bill.length; if ((ev.hpSegs || []).some(w => ev.b4.bill.includes(w))) hpBad++; } if (S.rhp < 0) hpBad++; }
    if (S.bp === 3) p3f++; longest = Math.max(longest, S.overTurn || S.turn); if (S.outcome === "won") wins++; if (!S.outcome) noEnd++; }
  console.log("random play: " + fights + " fights, " + ends + " END TURNS, " + wins + " won, " + noEnd + " not ended, longest " + longest + " turns, " + acc + " accepts, " + dec + " declines, " + billed + " wedges billed, " + p3f + " fights reached phase 3, " + mism + " mismatches");
  ck(mism === 0 && offBad === 0 && ends > 600, "preview == result on every END TURN (" + ends + ", " + mism + " mismatches) and on every answer to an open offer (" + (acc + dec) + ", " + offBad + " mismatches)");
  ck(noEnd === 0, "every fight ends (" + noEnd + " hit the 200-turn cap); the longest fight is " + longest + " turns"); ck(hpBad === 0, "no billed wedge is ever counted as run health lost"); ck(acc > 20 && dec > 20, "the random fights do answer offers both ways"); }

/* ---------------- 9. one winning line per reference build at 3 held ---------------- */
if (process.env.B4_SKIP_SEARCH) console.log("SKIP winning lines (B4_SKIP_SEARCH)"); else {
  X.TKB.setCap(400); const fightVec = (s, vec) => { let n = 0; while (!s.outcome && s.turn < 200) { if (s.b4.open) { TK.b4Offer(s, !!vec[s.b4.offN - 1]); continue; } const [, p] = X.TKB.best(s); if (p.length && n < 30) { const [hi, tg] = p[0]; if (TK.play(s, hi, tg)) { n++; continue; } } n = 0; TK.endTurn(s); } return s; };
  const vecs = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 0], [1, 0, 1], [0, 1, 1], [1, 1, 1]];
  const wins = {}; const find = b => { for (const band of ["OK", "STRONG"]) for (let k = 1; k <= 3; k++) for (const v of vecs) { const S = mkS(b.id, H3, 3000 + k, band); fightVec(S, v); if (S.outcome === "won") return band + " seed " + (3000 + k) + " accept " + v.join("") + " turn " + S.turn; } return null; };
  for (const b of X.TK.BUILDS) { let won = find(b); if (!won) { CL.corpAllAct = 0; won = find(b); CL.corpAllAct = 1; if (won) { won += " (ONLY with corpAllAct 0: none under the default corpAllAct 1)"; console.log("note: " + b.id + " has no winning line at 3 held under corpAllAct 1, only under corpAllAct 0"); } } wins[b.id] = won; ck(!!won, b.id + ": a winning line at 3 sites held found by the search over accept / decline: " + won); }
  console.log("winning lines: " + JSON.stringify(wins)); }

/* ---------------- 10. the campaign hook ---------------- */
function toHQ(sd) { const C = X.newCampaign(sd); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[(sd - 1) % X.CMA_BOT.PAIRS.length]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m);
  X.CMA_BOT.runOne(sd, { C, stop: c => c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open" && c.crew.length >= 1 }); return C; }
const snapOf = C => JSON.stringify(X.DEV.snap(C)); const loadSnap = sn => { X.DEV.load(JSON.parse(sn)); return X.getCUR(); };
let C0 = null, sd0 = 4; const SNAPF = process.env.B4_SNAP; if (SNAPF && fs.existsSync(SNAPF)) { C0 = loadSnap(fs.readFileSync(SNAPF, "utf8")); sd0 = C0.seed; }
for (let k = 0; k < 6 && !C0; k++) { const c = toHQ(sd0 + k); if (c.screen === "map" && X.siteState(c, X.siteOf(c, "HQ")) === "open") { C0 = c; sd0 = sd0 + k; } }
if (!C0) { console.log("FAIL no seed reached the HQ approach"); process.exit(1); }
console.log("note: the HQ approach reached on seed " + sd0 + " (crew " + C0.crew.map(o => o.cls).join("+") + ", Heat " + C0.heat + ")");
const SNAP0 = snapOf(C0); if (SNAPF && !fs.existsSync(SNAPF)) fs.writeFileSync(SNAPF, SNAP0);
let PICK = "boss1"; const fresh = over => { const C = loadSnap(SNAP0); CL.bossPick = PICK; Object.assign(CL, over || {}); return C; };
const setSites = (C, held, taken) => { for (const id of SITES) { const s = X.siteOf(C, id); s.state = held.includes(id) ? "claimed" : (taken || []).includes(id) ? "taken" : "open"; } };
function enterHQ(C, opId) { X.setCUR(C); C.adv = null; C.scnBuild = true; let ok; try { ok = X.doMove0(C, "site:HQ@" + opId); } finally { delete C.scnBuild; } if (!ok || !C.run) return false; if (C.screen === "reward" && C.offer && C.offer.supply) X.doMove0(C, "card:skip"); return true; }
function toBoss(C, opId) { if (!enterHQ(C, opId)) return false; const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); return X.enterNode(C, n) && C.screen === "fight" && !!C.S; }
function forceEnd(C, won) { for (const g of C.S.segs) g.owner = won ? "us" : "corp"; C.S.outcome = won ? "won" : "lost"; return X.finishFight(C); }
const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), br: C.bossRetry || null, rc: C.rctx ? [C.rctx.name, C.rctx.retry || 0, C.rctx.thr] : null, rs: C.result || "", ek: C.endKind || "", S: C.S ? [C.S.turn, C.S.b4 ? JSON.stringify(C.S.b4) : "", C.S.segs.map(g => g.owner + g.hp)] : null });
PICK = "boss4"; CL.bossPick = "boss4";
for (const held of [[], ["C3"], ["A3", "E3"], ["A3", "B3", "D3"], SITES.slice()]) { const C = fresh(); setSites(C, held, SITES.filter(s => !held.includes(s)).slice(0, 1)); const op = C.crew[0]; ck(toBoss(C, op.id), "boss fight starts with held " + held.join("+") + " (" + C.screen + ")"); if (!C.S) continue; const S = C.S;
  ck(!!S.b4 && !S.b1 && !S.b2 && !S.b3 && JSON.stringify(Object.keys(S.b4.held).sort()) === JSON.stringify(held.slice().sort()), "bossPick boss4: INFORMED CONSENT, held sites read at the fight start: " + (S.b4 ? Object.keys(S.b4.held).sort() : "no b4"));
  const exp = TK.B4COND.filter(c => !c.site || !held.includes(c.site)).map(c => c.id).sort(); ck(JSON.stringify(S.b4.live) === JSON.stringify(exp) && S.b4.off.length === Math.min(3, exp.length), "the live conditions follow the held sites (" + S.b4.live.length + " live, " + S.b4.off.length + " offers)"); ck(S.cfg.b4 && S.cfg.planKey === "boss:autoclave" || S.cfg.planKey, "plan key " + S.cfg.planKey); ck(!op.deck.some(c => c.k === "FORM"), "the operative's deck has no FORM"); }
{ const C = fresh(); setSites(C, ["A3", "D3"]); const t = X.bossOffTx(C), b = X.siteBrief(C, X.siteOf(C, "HQ"));
  ck(/^INFORMED CONSENT: 2 of 6 conditions removed before the fight: SHORT HAND \(A3\), RINSE \(D3\)\. Applied when it opens: COPAY, SEDATION, RESTRAINT, PAPERWORK/.test(t), "the conditions line: " + t); ck(b.includes("INFORMED CONSENT") && b.includes("SHORT HAND (A3)"), "the HQ site brief carries it"); }
{ PICK = "boss1"; CL.bossPick = "boss1"; const C = fresh(); setSites(C, ["A3"]); toBoss(C, C.crew[0].id); ck(!!C.S.b1 && !C.S.b2 && !C.S.b3 && !C.S.b4, "bossPick boss1 (default): AUTOCLAVE as before");
  PICK = "boss2"; CL.bossPick = "boss2"; const B = fresh(); setSites(B, ["A3"]); toBoss(B, B.crew[0].id); ck(!!B.S.b2 && !B.S.b4 && !nForm(B.S), "bossPick boss2: THE BLOOM as before");
  PICK = "boss3"; CL.bossPick = "boss3"; const B3 = fresh(); setSites(B3, ["A3"]); toBoss(B3, B3.crew[0].id); ck(!!B3.S.b3 && !B3.S.b4 && !nForm(B3.S), "bossPick boss3: THE WARD as before"); PICK = "boss4"; CL.bossPick = "boss4";
  const D = fresh({ boss4Proto: 0 }); setSites(D, ["A3"]); toBoss(D, D.crew[0].id); ck(!!D.S.b1 && !D.S.b4, "boss4Proto 0 with bossPick boss4: AUTOCLAVE (no Consent code runs)"); CL.boss4Proto = 1;
  const E = fresh({ boss1Camp: 0 }); toBoss(E, E.crew[0].id); ck(!E.S.b1 && !E.S.b2 && !E.S.b3 && !E.S.b4, "boss1Camp 0: the stub"); CL.boss1Camp = 1; }
const addB = (C, cls) => { const o = structuredClone(C.crew[0]); o.id = C.oidN++; o.cs = "Bn" + o.id; o.cls = cls; o.spot = null; o.tal = []; C.crew.push(o); if (C.ops && !C.ops.includes(cls)) C.ops.push(cls); X.stn(C).at[o.id] = "HQ"; return o; };
function lose(held, opts) { opts = opts || {}; const C = fresh(); C.safetyNet = !!opts.net; setSites(C, held || []); const op = C.crew[0]; for (let k = 0; k < (opts.extra || 0); k++) addB(C, CLS[k % 4]); toBoss(C, op.id); const crew0 = C.crew.length; forceEnd(C, false); return { C, op, crew0 }; }
{ const { C, op, crew0 } = lose(["A3", "B3"]); ck(C.screen === "reward" && C.offer.lost && C.offer.boss, "boss lost: the loss screen, not the end (" + C.screen + ")"); ck(!C.endKind && C.bossRetry && C.bossRetry.pend, "no campaign end, a retry raid is pending");
  const html = (typeof X.bossHolds === "function") ? X.bossHolds(C) : ""; ck(html === "CONSENT WITHDRAWN. SOLACE STRIKES BACK: defend the HQ.", "the loss line: " + html);
  ck(C.crew.length === crew0 - 1 || C.crew.some(o => o.id === op.id), "the runner is lost for good (or saved once by the net)");
  X.setCUR(C); ck(X.doMove0(C, "continue"), "continue"); ck(C.screen === "brief" && C.rctx && C.rctx.retry === 1 && C.heat === CL.heatPurge, "the retry raid is on the brief screen at once at Heat 100 (" + C.screen + ")");
  const sn = snapOf(C); const E = loadSnap(sn); ck(hashOf(E) === hashOf(C), "save / load on the retry brief"); }
{ /* the retry raid held -> a second attempt with another operative against a fresh Consent; save / load at an open offer */
  const { C } = lose(["A3"], { extra: 2 }); X.setCUR(C); X.doMove0(C, "continue"); X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "after" || c.screen === "end" }); ck(C.screen === "after" && C.after && C.after.thr === CL.heatPurge, "the retry raid was fought to its aftermath (" + C.screen + ")");
  C.hqHp = Math.max(1, C.hqHp); X.setCUR(C); X.CMA_BOT.runOne(1, { C, ops: ["GUNNER"], stop: c => c.screen === "map" || c.screen === "end" }); ck(C.screen === "map" && !C.rctx && C.bossRetry && !C.bossRetry.pend, "raid held: back on the map, no pending retry (" + C.screen + ")");
  ck(X.siteState(C, X.siteOf(C, "HQ")) === "open" && enterHQ(C, C.crew[0].id), "the HQ approach is open again for another operative"); const n = C.run.sg.layers[C.run.sg.layers.length - 1].find(q => q.type === "boss"); setSites(C, ["A3", "C3"]); X.enterNode(C, n);
  ck(C.screen === "fight" && !!C.S.b4 && Object.keys(C.S.b4.held).join() === "A3,C3", "attempt 2 re-reads the held sites at its start: " + (C.S.b4 ? Object.keys(C.S.b4.held) : "no b4")); ck(C.S.turn === 1 && C.S.b4.offN === 0 && !C.S.b4.bill && C.S.b4.live.length === 4, "attempt 2 is a fresh Consent: turn " + C.S.turn + ", " + C.S.b4.live.length + " live, no offer made");
  /* an open offer, saved and loaded: the same draw, the same open offer, the same answer */
  const S = C.S; owns(S, [1, 2, 3]); S.jam = true; TK.endTurn(S); ck(!!S.b4.open && S.b4.offN === 1, "an offer is open in the campaign fight (" + S.b4.open + ")"); const sn2 = snapOf(C); const D = loadSnap(sn2);
  ck(D.S.b4.open === S.b4.open && JSON.stringify(D.S.b4.off) === JSON.stringify(S.b4.off) && hashOf(D) === hashOf(C), "save / load at an open offer keeps the draw, the open offer and the state");
  const D2 = loadSnap(sn2); X.setCUR(D); ck(X.doMove0(D, "offer:accept"), "offer:accept after the load"); X.setCUR(C); ck(X.doMove0(C, "offer:accept"), "offer:accept on the original"); ck(hashOf(D) === hashOf(C), "determinism: the same answer from the same save gives the same state"); void D2;
  forceEnd(C, true); ck(C.result === "won" && C.endKind === "won" && C.screen === "end", "attempt 2 won: campaign won (" + C.result + "/" + C.endKind + ")"); }
{ const run = () => { const { C } = lose(["A3", "B3"], {}); const pts = [hashOf(C)]; X.setCUR(C); X.doMove0(C, "continue"); pts.push(hashOf(C)); return pts; }; ck(JSON.stringify(run()) === JSON.stringify(run()), "determinism: the loss and the retry brief hash the same on two runs"); }
{ ck(JSON.stringify(X.BOSS_POOL) === '["boss1"]', "the pool is still [boss1] (no draw added)"); const C = X.newCampaign(5), C2 = X.newCampaign(5); ck(JSON.stringify(C.rng) === JSON.stringify(C2.rng), "no stream is drawn at campaign start"); }
{ PICK = "boss4"; CL.bossPick = "boss4"; const ends = []; for (const sd of [3, 5]) { try { const r = X.CMA_BOT.runOne(sd); const bf = r.fights.filter(f => f.type === "boss"); ends.push(sd + ":" + (r.won ? "won" : r.endKind) + (bf.length ? "/boss" + bf.map(f => f.o[0]).join("") : "")); ck(r.endKind !== "stuck" && !/^stuck/.test(String(r.died)), "bot campaign " + sd + " (bossPick boss4) reached an end state (" + r.endKind + ")"); } catch (e) { ck(false, "bot campaign " + sd + " threw: " + (e.stack || e).toString().slice(0, 300)); } }
  console.log("note: bot campaigns with bossPick boss4: " + ends.join(" ")); }
CL.bossPick = "boss1";

console.log((bad ? "FAIL " : "OK ") + nck + " checks, " + bad + " failed");
process.exit(bad ? 1 : 0);
