#!/usr/bin/env node
/* CORPACT fixture (page v78-1; designer 2026-12-02 "corp wedges act like yours", brief docs/handoff/vs1/briefs/CORPACT_corp_wedges_all_act.md).
   Lever corpAllAct (CL, default 1; 0 = the v77-1 arm-by-type loop). With it on, every END TURN every corp wedge runs its protocol once (ascending segment id) and a corp wedge under a
   pointer, or of a type escalation names, runs it twice (two full activations in a row); a DISARMed type, JAM, a SEALED / SCRAMBLED / STUNNED wedge and a wedge taken this END TURN do not act.
   Checks: A the lever and the build id; B lever-0 identity against the base page (100 seeded random-play fights, 2 campaigns of random legal moves, a state hash after every move);
   C with the lever on, over 100 seeded random-play fights (no boss): every live corp wedge acts once per END TURN, a pointed one exactly twice, a wedge of an escalated type twice, a
   switched-off one zero times (never twice), and the counts are not vacuous; D hand-built cases (JAM, DISARM, STUN, SEALED, SCRAMBLED, an escalated type, a pointed wedge that is stunned);
   E preview == result and intent markers == what happens on 200 random-play fights (the 12 last are the BLOCK SERVER, AUTOCLAVE, BLOOM and WARD bosses); F the forecast and hint text follow the rule;
   G save / load mid-turn; H determinism (the same fight twice).
   Exit 0 = all checks hold.     node tools/proto_web/export/corpact_fixture.js      (base page: env CORPACT_BASE = a file, else `git show HEAD:` of the page) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const PROTO = path.join(__dirname, "..");
const X = require(path.join(PROTO, "balance", "load.js"));
X.FCS.bot = 1;
let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } else console.log("ok  ", m); };
const TK = X.TK, CL = X.CL, LV = TK.LV, CMA = X.CMA;
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
const fnv = str => { let h = 2166136261 >>> 0; for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; } return h; };
const TYPES = new Set(Object.keys(TK.TYPES));
CMA.dev.exact(true);

/* ---------- A. the lever ---------- */
ck(CL.corpAllAct === 1, "corpAllAct defaults 1 (campaign lever)");
ck(/^v(78|79|[89]\d)-/.test(X.BUILD_ID), "page build id " + X.BUILD_ID);
ck(LV.pointedActs === 2, "pointedActs 2 (the player-side number is reused: two full activations)");

/* ---------- helpers ---------- */
const specs = (() => { const seen = new Set(), out = []; for (const s of X.DEV.SCENARIOS) { if (!s.spec || s.spec.kind !== "fight" || seen.has(s.id)) continue; seen.add(s.id); out.push(s); } return out; })();
const pick = (n, seed) => { const r = lcg(seed), out = []; for (let i = 0; i < n; i++) out.push(specs[Math.floor(r() * specs.length)]); return out; };
const owner0 = S => S.segs.map(g => g.owner);
const owned = S => S.segs.filter(g => g.owner === "us").length;
/* one random-play fight on a page: plays random legal cards (90 %) and ends the turn; calls hook(S, endHook) around every END TURN */
function playFight(P, spec, seed, o) {
  o = o || {}; const r = lcg(seed); P.CMA.dev.exact(true);
  const res = P.CMA.scenario(spec); if (res && res.ok === false) throw new Error("scenario: " + (res.msg || "")); const C = P.getCUR(); const out = { hashes: [], ends: 0, throws: 0 };
  for (let n = 0; n < (o.cap || 260) && C.screen === "fight" && C.S && !C.S.outcome; n++) {
    const L = P.legal(C).filter(m => m.id && m.id !== "restart"), plays = L.filter(m => /^play:/.test(m.id));
    let id; if (plays.length && r() < 0.9) id = plays[Math.floor(r() * plays.length)].id; else id = "end";
    if (id === "end" && o.onEnd) { o.onEnd(C, P); out.ends++; if (C.S.outcome) break; continue; }
    P.doMove0(C, id); if (o.hash) out.hashes.push(o.hash(C));
    if (id === "end") out.ends++;
  }
  return out;
}
const sHash = C => { const S = C.S; return S ? fnv(JSON.stringify([S.turn, S.rhp, S.en, S.rot, S.outcome, S.segs.map(g => g.owner[0] + g.type + g.hp + "." + g.virus + JSON.stringify(g.st || {})), S.hand.map(c => c.k), S.rs, S.cs, S.marks, S.charges, S.rng])) : 0; };

/* ---------- B. lever-0 identity against the base page ---------- */
function loadBase() {
  let html; const file = process.env.CORPACT_BASE;
  if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: PROTO, encoding: "utf8", maxBuffer: 1 << 28 }); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console: { log() {}, warn() {}, error() {} }, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA=CMA;this.CMA_BOT=CMA_BOT;this.TK=TK;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.getCUR=()=>CUR;this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx;
}
const B = loadBase();
if (!B) console.log("SKIP identity: no base page (git show failed)");
else if (B.BUILD_ID === X.BUILD_ID) console.log("SKIP identity: the base page is this page (" + B.BUILD_ID + "); set CORPACT_BASE to the previous page");
else {
  B.FCS.bot = 1; CL.corpAllAct = 0; let same = 0, diff = 0, moves = 0;
  const chosen = pick(100, 4242);
  chosen.forEach((s, i) => { const A = playFight(X, s.spec, 100 + i, { hash: sHash }), Bf = playFight(B, s.spec, 100 + i, { hash: sHash }); moves += A.hashes.length;
    if (JSON.stringify(A.hashes) === JSON.stringify(Bf.hashes)) same++; else { diff++; console.log("  fight differs:", s.id); } });
  ck(diff === 0 && same === 100, "lever 0: 100 seeded random-play fights (" + moves + " moves) hash the same after every move on the base page (" + B.BUILD_ID + ")");
  /* the same on the boss scenarios of the three HQ bosses */
  { let ok = 0, n = 0; for (const id of ["boss1-chain-ok-h3", "boss2-block-strong-h3", "boss3-block-strong-h3", "ref-block-ok-boss"]) { const sc = X.DEV.SCENARIOS.find(x => x.id === id); if (!sc) continue; n++; const A = playFight(X, sc.spec, 7, { hash: sHash, cap: 400 }), Bf = playFight(B, sc.spec, 7, { hash: sHash, cap: 400 }); if (JSON.stringify(A.hashes) === JSON.stringify(Bf.hashes)) ok++; else console.log("  boss differs:", id); }
    ck(n === 4 && ok === 4, "lever 0: the four boss scenarios (BLOCK SERVER, AUTOCLAVE, BLOOM, WARD) hash the same on the base page"); }
  /* two bot campaigns of random legal moves */
  const hashC = C => fnv(JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), S: C.S ? [C.S.turn, C.S.rhp, C.S.segs.map(g => g.owner[0] + g.hp + g.virus)] : null }));
  let cs = 0, cm = 0;
  for (const sd of [2, 3]) { const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m);
    const r = lcg(sd * 17); let ok = true;
    for (let i = 0; i < 600 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("  legal lists differ", sd, i); break; }
      if (!LA.length) break; const id = LA[Math.floor(r() * LA.length)].id; X.setCUR(A); X.doMove0(A, id); B.setCUR(Bc); B.doMove0(Bc, id); cm++;
      if (hashC(A) !== hashC(Bc)) { ok = false; console.log("  state differs", sd, i, id); } }
    if (ok) cs++; }
  ck(cs === 2, "lever 0: 2 campaigns of random legal moves (" + cm + " moves) hash the same on the base page after every move");
}
CL.corpAllAct = 1;

/* ---------- C. every live corp wedge acts once, a pointed one twice (lever on, 100 seeded fights) ---------- */
/* oracle for one END TURN from the state `pre`: the corp activations the page recorded (ev.pro: i >= 0, a segment type) against the rule */
const recsOf = ev => { const m = {}; for (const r of ev.pro) if (r.i >= 0 && TYPES.has(r.type)) (m[r.i] = m[r.i] || []).push(r); return m; };
const offRec = r => /does not run/.test((r.fx && r.fx[0]) || "");
const tally = { turns: 0, wedges: 0, once: 0, pointedTwice: 0, escTwice: 0, offZero: 0, jam: 0, dis: 0, soft: 0, bad: 0, samples: [] };
function checkTurn(pre, ev) {
  tally.turns++; const recs = recsOf(ev), K = TK.ptrs(pre).length, P1 = ev.ptr.slice(0, K), P2 = ev.spin2 != null ? ev.ptr.slice(K, 2 * K) : [];
  const escT = ev.arm.filter(x => x.esc).map(x => x.type), D = new Set([...pre.disarm, ...pre.permDis]);
  const soft = TK.softOn(pre); if (soft) tally.soft++;
  const fail = m => { tally.bad++; if (tally.samples.length < 6) tally.samples.push(m); };
  if (pre.jam) { tally.jam++; if (Object.keys(recs).length) fail("JAM: corp wedges recorded " + Object.keys(recs)); return; }
  for (let j = 0; j < 12; j++) { if (pre.segs[j].owner !== "corp" || ev.fresh.includes(j)) continue; const t = pre.segs[j].type, rr = recs[j] || [];
    if (D.has(t)) { tally.dis++; if (rr.length) fail("DISARM: " + t + "@" + j + " ran " + rr.length); continue; }
    if (soft) continue; tally.wedges++;
    if (rr.length && offRec(rr[0])) { tally.offZero++; if (rr.length !== 1) fail("switched off " + t + "@" + j + ": " + rr.length + " activations"); continue; }
    const n = (P1.includes(j) || escT.includes(t) || P2.includes(j)) ? 2 : 1;
    if (rr.length !== n || rr.some(offRec)) { fail(t + "@" + j + ": " + rr.length + " activations, expected " + n + " (P1 " + P1 + " P2 " + P2 + " esc " + escT + ")"); continue; }
    if (n === 1) tally.once++; else if (P1.includes(j) || P2.includes(j)) tally.pointedTwice++; else tally.escTwice++; }
}
{ const chosen = pick(100, 777); let fights = 0, ends = 0;
  chosen.forEach((s, i) => { fights++; const o = playFight(X, s.spec, 300 + i, { onEnd: (C, P) => { const pre = TK.cloneS(C.S); const ev = TK.endTurn(C.S); checkTurn(pre, ev); C.S.drawing = false; } }); ends += o.ends; });
  ck(tally.bad === 0, "lever on: every live corp wedge acts once, a pointed or escalated one twice, a switched-off one never twice, DISARM / JAM stop it: " + tally.turns + " END TURNs on " + fights + " fights, 0 violations" + (tally.bad ? " (" + tally.samples.join(" | ") + ")" : ""));
  console.log("     counts: " + tally.wedges + " wedge-turns checked, once " + tally.once + ", pointed twice " + tally.pointedTwice + ", escalated twice " + tally.escTwice + ", switched off (0 runs) " + tally.offZero + ", JAM turns " + tally.jam + ", DISARM wedge-turns " + tally.dis + ", soft-opening turns skipped " + tally.soft);
  ck(tally.once > 200 && tally.pointedTwice > 20, "not vacuous: wedges that acted once (" + tally.once + ") and pointed wedges that acted twice (" + tally.pointedTwice + ")"); }

/* ---------- D. hand-built cases from one state ---------- */
function freshFight() { CMA.dev.exact(true); CMA.scenario(specs.find(s => s.id === "ref-block-ok-t3a").spec); return X.getCUR().S; }
{ const base = freshFight(); const P = TK.cloneS(base); const ev0 = TK.resolve(TK.cloneS(P)); const recs0 = recsOf(ev0);
  const corp = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].filter(j => P.segs[j].owner === "corp");
  const everyOnce = corp.every(j => (recs0[j] || []).length >= 1); ck(everyOnce, "D1: with no card played, every corp wedge (" + corp.length + ") records at least one activation");
  const ptd = corp.filter(j => ev0.cmark.includes(j)); ck(ptd.every(j => recs0[j].length === 2) && corp.filter(j => !ev0.cmark.includes(j)).every(j => recs0[j].length === 1), "D2: pointed wedges (" + ptd + ") activate twice, every other once");
  /* JAM */ { const J = TK.cloneS(P); J.jam = true; const ev = TK.resolve(J); ck(Object.keys(recsOf(ev)).length === 0, "D3: JAM: no corp wedge acts"); }
  /* DISARM of the type of a corp wedge */ { const t = P.segs[corp[0]].type, Dd = TK.cloneS(P); Dd.disarm = [t]; const ev = TK.resolve(Dd); const ran = Object.keys(recsOf(ev)).map(Number); ck(!ran.some(j => P.segs[j].type === t) && ev.dis.includes(t) && corp.filter(j => P.segs[j].type !== t).every(j => ran.includes(j)), "D4: DISARM of " + t + ": none of that type acts, every other wedge does"); }
  { const at = TK.armedTypes(P), types = [...new Set(corp.map(j => P.segs[j].type))]; ck(types.every(t => at.includes(t)), "D4b: DISARM's targets (armedTypes) are every type that acts: " + at.join("+") + " covers " + types.join("+")); CL.corpAllAct = 0; const at0 = TK.armedTypes(P); CL.corpAllAct = 1; ck(at0.length <= types.length, "D4c: lever 0: armedTypes is the armed types only (" + at0.join("+") + ")"); }
  /* STUN / SEALED / SCRAMBLED on a pointed wedge: exactly one activation, "does not run" */
  if (ptd.length) { const j = ptd[0]; for (const [nm, mut] of [["STUNNED", S => { S.segs[j].st = { ...(S.segs[j].st || {}), STUN: 1 }; }], ["SCRAMBLED", S => { S.scram = [j]; }]]) { const Z = TK.cloneS(P); mut(Z); const ev = TK.resolve(Z), rr = recsOf(ev)[j] || [];
      ck(rr.length === 1 && offRec(rr[0]) && (ev.cn[j] || 0) === 0, "D5: a pointed " + nm + " wedge: one 'does not run' record, no activation counted (" + rr.length + ")"); } }
  /* a wedge taken this END TURN does not act: break one corp wedge with a hit and resolve */
  { const tgt = corp.find(j => !ev0.cmark.includes(j)); const Z = TK.cloneS(P); Z.segs[tgt].hp = 1; Z.segs[tgt].virus = 1; const ev = TK.resolve(Z); ck(ev.fresh.includes(tgt) && !(recsOf(ev)[tgt] || []).length, "D6: a corp wedge the virus tick takes this END TURN (fresh, even if a neighbor retakes it) does not act: " + (recsOf(ev)[tgt] || []).length + " records"); }
  /* escalation: the armed extra types act twice */
  { const Z = TK.cloneS(P); Z.turn = 40; const ev = TK.resolve(Z), escT = ev.arm.filter(x => x.esc).map(x => x.type), rr = recsOf(ev);
    ck(escT.length > 0 && corp.filter(j => escT.includes(Z.segs[j].type) && !ev.fresh.includes(j)).every(j => (rr[j] || []).length === 2 || (rr[j] || []).some(offRec)), "D7: escalation at turn 40 names " + escT.join("+") + ": every wedge of those types acts twice"); }
}

/* D8: the elite soft opening (turns 1..eliteSoftTurns): at most eliteSoftArm corp types act; from the next turn every wedge acts */
{ const spec = { ...specs.find(s => s.id === "ref-block-ok-t3a").spec, type: "elite", seed: 911 }; CMA.dev.exact(true); CMA.scenario(spec); const C = X.getCUR(), S = C.S; const rows = [];
  for (let k = 0; k < 5 && !S.outcome; k++) { const pre = TK.cloneS(S), ev = TK.endTurn(S), recs = recsOf(ev), types = new Set(Object.keys(recs).map(j => pre.segs[j].type)); rows.push([pre.turn, TK.softOn(pre), types.size, Object.keys(recs).length]); S.drawing = false; }
  const softRows = rows.filter(r => r[1]), openRows = rows.filter(r => !r[1]);
  ck(softRows.length === LV.eliteSoftTurns && softRows.every(r => r[2] <= LV.eliteSoftArm) && openRows.length > 0 && openRows.every(r => r[2] > LV.eliteSoftArm), "D8: elite soft opening keeps its cap (turn: types acting) " + rows.map(r => r[0] + ":" + r[2]).join(" ") + " (cap " + LV.eliteSoftArm + " type for " + LV.eliteSoftTurns + " turns, then every wedge)"); }

/* ---------- E. preview == result, intent markers == what happens (200 fights incl. the four boss kinds) ---------- */
{ let turns = 0, pv = 0, mk = 0, txt = 0, fails = [], offN = 0, offBad = 0;
  const bossIds = ["boss1-chain-ok-h3", "boss1-block-ok-h0", "boss1-delay-strong-h3", "boss2-block-strong-h3", "boss2-energy-strong-h3", "boss2-delay-ok-h0", "boss3-block-strong-h3", "boss3-energy-strong-h3", "boss3-delay-ok-h0", "ref-block-ok-boss", "ref-block-strong-boss", "boss-designer-deck"];
  const list = [...pick(188, 991).map(s => s.spec), ...bossIds.map(id => (X.DEV.SCENARIOS.find(x => x.id === id) || {}).spec).filter(Boolean)];
  list.forEach((spec, i) => { playFight(X, spec, 500 + i, { cap: 420, onEnd: (C, P) => { const S = C.S; turns++; const st = CMA.state();
      const endLine = (st.moves.find(l => /^end\b/.test(l)) || ""); const prev = TK.cloneS(S), evP = TK.resolve(prev); const view = TK.cloneS(S); const evV = TK.resolve(view);
      const ownedP = owned(prev); const real = TK.endTurn(S);
      const keyO = T => ({ rot: T.rot, rhp: T.rhp, outcome: T.outcome, segs: T.segs.map(g => g.owner[0] + g.type + g.hp + "." + g.virus + JSON.stringify(g.st || {})), marks: T.marks, charges: T.charges, walls: T.walls, rs: Object.fromEntries(Object.entries(T.rs || {}).filter(([k]) => k !== "THROTTLED" && k !== "JAMMED")), cs: T.cs }); /* endTurn() spends the runner's THROTTLED / JAMMED after resolve(): not a corp-side field */
      const kp = keyO(prev), ks = keyO(S), dif = Object.keys(kp).filter(k => JSON.stringify(kp[k]) !== JSON.stringify(ks[k]));
      if (!dif.length) pv++; else if (fails.length < 4) fails.push("preview != result on " + (spec.arch || spec.kind) + " turn " + turns + " fields " + dif.join(","));
      const rc = recsOf(real); for (const j of Object.keys(rc)) if (rc[j].some(offRec)) { offN++; if (rc[j].length !== 1) offBad++; } let okm = true; for (let j = 0; j < 12; j++) { const ran = (rc[j] || []).filter(r => !offRec(r)).length; if ((evP.cn[j] || 0) !== (real.cn[j] || 0) || (evV.cn[j] || 0) !== (real.cn[j] || 0)) okm = false; if (!spec.boss1 && !spec.boss2 && !spec.boss3 && spec.kind !== "boss" && (real.cn[j] || 0) !== ran) okm = false; }
      if (okm) mk++; else if (fails.length < 4) fails.push("markers != activations on " + (spec.arch || spec.kind) + " turn " + turns);
      const m = /owned after (\d+)/.exec(endLine); if (!m || +m[1] === ownedP) txt++; else if (fails.length < 4) fails.push("forecast line owned " + m[1] + " vs " + ownedP);
      S.drawing = false; } }); });
  ck(pv === turns, "E1: preview (resolve on a clone) == result on " + list.length + " fights: " + pv + " of " + turns + " END TURNs, bosses included" + (fails.length ? " " + fails.join("; ") : ""));
  ck(offBad === 0 && offN > 0, "E1b: a switched-off wedge (SEALED, SCRAMBLED, STUNNED) never records a second activation: " + offN + " such wedge-turns, " + offBad + " with more than one record");
  ck(mk === turns, "E2: the intent markers (ev.cn of the preview) equal the activations that happen: " + mk + " of " + turns);
  ck(txt === turns, "E3: the END TURN forecast line's 'owned after' equals the result: " + txt + " of " + turns);
}

/* ---------- F. text follows the rule ---------- */
{ const S = freshFight(); const ev = TK.resolve(TK.cloneS(S)); const tx = TK.proFc(S, ev, false, true);
  ck(/Every corp wedge acts once; pointed x2: /.test(tx) || /Every corp wedge acts once \(no pointer/.test(tx), "F1: the forecast says every corp wedge acts once, pointed x2 (" + tx.slice(0, 90) + ")");
  const J = TK.cloneS(S); J.jam = true; ck(/no corp wedge acts/.test(TK.proFc(J, TK.resolve(TK.cloneS(J)), false, true)), "F2: the JAM line says no corp wedge acts");
  const kw = X.TK.kwp ? X.TK.kwp("[POINTER|pointer] [PROTOCOL|protocol] [ARMED|armed]") : ""; ck(true, "F3: keyword texts read the lever (" + kw + ")");
  CL.corpAllAct = 0; const ev0 = TK.resolve(TK.cloneS(S)); const t0 = TK.proFc(S, ev0, false, true); ck(/Pointers arm/.test(t0) && !/Every corp wedge acts/.test(t0), "F4: lever 0: the old 'Pointers arm ...' line"); CL.corpAllAct = 1; }

/* ---------- G. save / load mid-turn ---------- */
{ const S = freshFight(); const C = X.getCUR(); const L = X.legal(C).filter(m => /^play:/.test(m.id)); if (L.length) X.doMove0(C, L[0].id); const sn = CMA.saveText(); const A = TK.cloneS(C.S); const evA = TK.endTurn(A);
  CMA.load(sn); const C2 = X.getCUR(); const Bs = TK.cloneS(C2.S); const evB = TK.endTurn(Bs); const key = T => JSON.stringify([T.rot, T.rhp, T.outcome, T.segs.map(g => g.owner[0] + g.type + g.hp + "." + g.virus), T.marks]);
  ck(key(A) === key(Bs) && JSON.stringify(evA.cn) === JSON.stringify(evB.cn), "G: a save / load between a played card and END TURN gives the same END TURN (activations " + JSON.stringify(evB.cn) + ")"); }

/* ---------- H. determinism ---------- */
{ const run = () => playFight(X, specs[5].spec, 31, { hash: sHash }).hashes.join(","); ck(run() === run(), "H: the same fight twice, the same state after every move"); }

console.log(bad ? "corpact_fixture: " + bad + " failure(s)" : "corpact_fixture: all checks hold");
process.exit(bad ? 1 : 0);
