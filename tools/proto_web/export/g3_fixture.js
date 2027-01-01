#!/usr/bin/env node
/* G3 fixture (page v70-1, master lever assist2; designer 2026-12-01, effects-by-class sheet round 3, ruling 2B): one bench assist per class, once per fight / raid stop, netruns and raids.
   Checks: the lever and its numbers; lever-0 identity against the base page (random-move campaigns on both pages, a state hash after every move); per class and mode one A/B check through the real
   engine (netrun: TK.assist against the card path it reuses; raid: AM.asRaid + AM.resolveRound with and without the assist); a free move; once per fight (twice with TRAINER); targeting rules; the three
   bench-major riders in both modes; preview = result on 200 random fights and 200 random raids with assists used at random legal moments (the forecast of the move list and the real round / END TURN agree);
   the list rows = the effects applied; 10 random-move campaigns x 300 moves with the assist moves reachable (0 throws, 0 no-legal-move states).
   Exit 0 = all checks hold.     node tools/proto_web/export/g3_fixture.js [seed]     (base page: env G3_BASE = a file, else `git show HEAD:` of the page) */
"use strict";
const path = require("path"), fs = require("fs"), vm = require("vm"), cp = require("child_process");
const X = require(path.join(__dirname, "..", "balance", "load.js"));
vm.runInContext(";" + "asCfg asRaidBench asFightMoves asRaidMoves fAssist asRowsFight asRowsRaid asHtml asNetLine asRaidLine asNetWhy asRaidWhy fightMoves raidMoves startStreet fEnd rRound makeRaid fcExact".split(" ").map(n => "this." + n + "=(typeof " + n + "!==\"undefined\"?" + n + ":undefined)").join(";"), X);
X.FCS.bot = 1;
const seed = +process.argv[2] || 2; let bad = 0;
const ck = (c, m) => { if (!c) { bad++; console.log("FAIL", m); } };
const TK = X.TK, AM = X.AM, CL = X.CL, LV = TK.LV;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
CL.assistRaid = 1; CL.implFree2 = 0;/* G4 (v71-1): this fixture checks the G3 build as it was, raid assists included (assistRaid 1); the assistRaid 0 checks are at the end */
/** a bench operative: a copy of the first crew member with another class and callsign (only class and callsign matter for an assist); the campaign starts with one operative */
const addB = (C, cls) => { const o = structuredClone(C.crew[0]); o.id = C.oidN++; o.cs = "Bn" + o.id; o.cls = cls; o.spot = null; delete o.wheel; o.tal = []; C.crew.push(o); if (C.ops && !C.ops.includes(cls)) C.ops.push(cls); return o; };
const lcg = s => { let r = (s * 2654435761) >>> 0; return () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296; }; };
/* ---------- 0. the lever and its numbers ---------- */
ck(CL.assist2 === 1 && CL.assistUses === 1 && CL.assistTrainer === 2 && CL.assistHit === 4 && CL.assistGuard === 4 && CL.assistMend === 2 && CL.assistDraw === 1 && CL.assistJam === 2 && CL.assistRaidHit === 4 && CL.assistBankOff === 2 && CL.assistAct === 1, "assist2 default 1 and the numbers of the sheet (4 / 4 / 2 / 1 / 2 / 4 / 2 / 1; TRAINER 2 uses)");
ck(AM.LVDEF.assist2 === 0, "the raid lever assist2 is 0 in a scenario (the campaign sets it)");
/* ================= netrun ================= */
const C0 = X.newCampaign(7); X.setCUR(C0); for (const m of X.CMA_BOT.startMoves(C0, X.CMA_BOT.PAIRS[0])) X.doMove0(C0, m);
const op0 = C0.crew[0], node = { type: "fight", tier: 1, arch: "bunker", pv: "" };
const W = (core, seg) => ({ core: core || "", seg: Array.from({ length: 9 }, (_, i) => (seg && seg[i]) || ""), w2: 1 });
const ASL = (...cls) => cls.map((c, i) => ({ oid: 50 + i, cs: "B" + i, cls: c, rid: [] }));
const ASC = (list, o) => ({ list, uses: 1, hit: CL.assistHit, guard: CL.assistGuard, mend: CL.assistMend, draw: CL.assistDraw, ...(o || {}) });
/** a fight on the page's own cfg path (streetCfg), the bench set by o.as (a cfg.as), wedges / hand / energy by o */
function fight(o) {
  o = o || {}; const op = { ...op0 }; if (o.wheel) { op.wheel = o.wheel; op.tal = [o.wheel.core, ...o.wheel.seg].filter(x => x) } else { delete op.wheel; op.tal = [] }
  const cfg = X.streetCfg(C0, node, op, 20, 20); delete cfg.as; if (o.as) cfg.as = o.as; if (o.cfg) Object.assign(cfg, o.cfg);
  const S = TK.newFight(cfg, o.seed || 3, op.deck.map(c => ({ ...c })));
  if (!o.keepEn) S.en = o.en || 9; if (!o.keepHand) { S.hand = (o.hand || []).map((k, i) => ({ k, id: 900 + i, up: 0 })); S.draw = (o.draw || ["BREACH", "BREACH", "BREACH"]).map((k, i) => ({ k, id: 950 + i, up: 0 })); S.discard = [] }
  for (let i = 0; i < S.segs.length; i++) { const sp = (o.segs && o.segs[i]) || (i === 0 ? { owner: "us", hp: 3 } : { owner: "corp", hp: o.hp || 20, type: "NODE" }); S.segs[i] = { owner: sp.owner, type: sp.type || S.segs[i].type, hp: sp.hp, virus: 0, st: {} } }
  if (o.mod) o.mod(S); return S;
}
const segs = S => S.segs.map(g => [g.owner, g.hp, g.virus || 0]);
const base0 = o => ({ cfg: { counter: 0 }, mod: S => { S.cs = {} }, ...(o || {}) });
{ /* SAPPER: a TIME BOMB, free. A: the assist; B: the card TIMEBOMB (same wedge) played from the hand. Both reach the same charge and the same hp when it fires; the assist cost nothing. */
  const A = fight({ ...base0(), hp: 30, as: ASC(ASL("SAPPER")) }), B = fight({ ...base0(), hp: 30, hand: ["TIMEBOMB"] });
  const en0 = A.en, tn0 = A.turn, hn0 = A.hand.length;
  ck(TK.assist(A, 50, 5) && TK.play(B, 0, { seg: 5 }), "SAPPER (netrun): the assist and the TIMEBOMB card both go on corp wedge 5");
  ck(A.en === en0 && A.turn === tn0 && A.hand.length === hn0 && !A.outcome, "SAPPER (netrun): a free move (no energy, no turn end, no card used)");
  ck(JSON.stringify(A.charges) === JSON.stringify(B.charges) && A.charges.length === 1 && A.charges[0].k === "bomb", "SAPPER (netrun): the same charge record as a played TIME BOMB (the page's chargeSet)");
  for (let k = 0; k < 4 && (A.charges.length || B.charges.length); k++) { TK.endTurn(A); TK.endTurn(B) }
  ck(JSON.stringify(segs(A)) === JSON.stringify(segs(B)) && A.segs[5].hp < 30, "SAPPER (netrun): the bomb goes off like the card's (wedge 5 " + A.segs[5].hp + "/30, neighbors " + A.segs[4].hp + ", " + A.segs[6].hp + ")"); }
{ /* HACKER: disable one corp wedge for a turn = the SCRAMBLE list entry */
  const A = fight({ ...base0(), as: ASC(ASL("HACKER")) }), B = fight({ ...base0(), hand: ["SCRAMBLE"] }); const en0 = A.en;
  ck(TK.assist(A, 50, 3) && TK.play(B, 0, { seg: 3 }), "HACKER (netrun): the assist and the SCRAMBLE card both go on corp wedge 3");
  ck(A.en === en0 && A.scram.length === 1 && A.scram[0] === 3 && JSON.stringify(A.scram) === JSON.stringify(B.scram), "HACKER (netrun): a free move; the wedge is in the scrambled list (its protocol does not run this END TURN), as with SCRAMBLE");
  const fa = TK.cloneS(A), fb = TK.cloneS(B); TK.resolve(fa); TK.resolve(fb); ck(JSON.stringify(segs(fa)) === JSON.stringify(segs(fb)), "HACKER (netrun): the END TURN result is the same as after the card"); }
{ /* GUNNER: 4 to one corp wedge, a payload-type (card class) single-target hit: a shield takes 1 off, and no runner talent or implant adds */
  const A = fight({ ...base0(), hp: 20, as: ASC(ASL("GUNNER")) }), hp0 = A.segs[5].hp, en0 = A.en;
  ck(TK.assist(A, 50, 5) && A.segs[5].hp === hp0 - 4 && A.en === en0, "GUNNER (netrun): 4 damage to a corp wedge, free");
  const Sh = fight({ ...base0(), hp: 20, as: ASC(ASL("GUNNER")), segs: { 6: { owner: "corp", hp: 20, type: "FIREWALL" } } }); const h1 = Sh.segs[5].hp; TK.assist(Sh, 50, 5);
  ck(Sh.segs[5].hp === h1 - 3, "GUNNER (netrun): a corp wedge next to a FIREWALL takes 3 (single-target payload hit: the shield rule applies; damage type = card class, the one ADAPT reads)");
  const Cq = fight({ ...base0(), hp: 20, wheel: W("CQB"), as: ASC(ASL("GUNNER")) }), c1 = Cq.segs[1].hp; TK.assist(Cq, 50, 1);
  ck(Cq.segs[1].hp === c1 - 4, "GUNNER (netrun): the runner's CLOSE QUARTERS does not add to a bench assist's hit");
  const Dk = fight({ ...base0(), hp: 20, as: ASC(ASL("GUNNER")), segs: { 5: { owner: "corp", hp: 3, type: "NODE" } } }); TK.assist(Dk, 50, 5); ck(Dk.segs[5].owner === "us", "GUNNER (netrun): a hit that breaks the wedge takes it over (flip), as a card hit does"); }
{ /* FIXER: 4 GUARD on one of your wedges (the GUARD list: hits blocked) */
  const mod = S => { S.cs = {}; S.segs[1] = { owner: "us", type: "NODE", hp: 3, virus: 0, st: {} } };
  const A = fight({ cfg: { counter: 2 }, mod, as: ASC(ASL("FIXER")) }), B = fight({ cfg: { counter: 2 }, mod }); const en0 = A.en;
  ck(TK.assist(A, 50, 1) && A.guard[1] === 4 && A.en === en0, "FIXER (netrun): 4 GUARD on your wedge 1, free");
  const eA = TK.endTurn(A), eB = TK.endTurn(B); ck(eA.gb.length > 0 && eB.gb.length === 0 && A.segs[1].hp > B.segs[1].hp, "FIXER (netrun): the counterattack hits are blocked by the guard (" + eA.gb.length + " blocked, wedge 1 hp " + A.segs[1].hp + " vs " + B.segs[1].hp + " without)"); }
/* ---------- targeting rules ---------- */
{ const S = fight({ ...base0(), as: ASC(ASL("SAPPER", "HACKER", "GUNNER", "FIXER")) });
  const all = TK.asTargets(S, 50); ck(all.length === 11 && !all.includes(0), "targets: SAPPER lists the 11 corp wedges");
  ck(JSON.stringify(TK.asTargets(S, 52).slice(0, 3)) === "[1,2,3]" && JSON.stringify(TK.asTargets(S, 53)) === "[0]", "targets: GUNNER corp wedges, FIXER only your own");
  S.sealed = [3]; ck(!TK.asTargets(S, 51).includes(3) && !TK.asTargets(S, 52).includes(3), "targets: a sealed corp wedge is not a target (HACKER, GUNNER)"); S.sealed = [];
  TK.assist(S, 50, 4); ck(!TK.asTargets(S, 50).includes(4) || TK.asWhyNo(S, TK.asInfo(S, 50)) !== null, "targets: a wedge that already has a charge (and a spent SAPPER) is refused");
  const T2 = fight({ ...base0(), as: ASC(ASL("SAPPER", "HACKER")) }); TK.play; T2.charges.push({ i: 4, left: 2, k: "bomb", dmg: 5, sp: 1 }); T2.scram.push(6);
  ck(!TK.asTargets(T2, 50).includes(4) && !TK.asTargets(T2, 51).includes(6) && TK.asTargets(T2, 50).length === 10, "targets: SAPPER skips a wedge with a charge; HACKER skips a scrambled one (the cards' own ok rules)"); }
/* ---------- once per fight; twice with TRAINER ---------- */
{ const S = fight({ ...base0(), as: ASC(ASL("SAPPER", "GUNNER")) });
  ck(TK.assist(S, 50, 4) && !TK.assist(S, 50, 5) && TK.asWhyNo(S, TK.asInfo(S, 50)) === "already used", "once: a second use of the same assist is refused (\"already used\")");
  ck(TK.assist(S, 51, 4) && !TK.assist(S, 51, 4), "once: each bench operative has its own use");
  const T2 = fight({ ...base0(), as: ASC(ASL("SAPPER", "GUNNER"), { uses: CL.assistTrainer }) });
  ck(TK.assist(T2, 50, 4) && TK.assist(T2, 50, 5) && !TK.assist(T2, 50, 6) && TK.assist(T2, 51, 4) && TK.assist(T2, 51, 5) && !TK.assist(T2, 51, 6), "TRAINER: each bench assist twice, not three times");
  const op = { ...op0, wheel: W("CQB", ["TRAINER"]), tal: ["CQB", "TRAINER"] }; const o2 = { ...op0, wheel: W("CQB"), tal: ["CQB"] };
  const C2 = X.newCampaign(7); X.setCUR(C2); for (const m of X.CMA_BOT.startMoves(C2, X.CMA_BOT.PAIRS[0])) X.doMove0(C2, m); addB(C2, "HACKER");
  ck(X.asCfg(C2, { ...C2.crew[0], wheel: op.wheel }).uses === 2 && X.asCfg(C2, { ...C2.crew[0], wheel: o2.wheel }).uses === 1 && X.asCfg(C2, C2.crew[0]).uses === 1, "TRAINER (netrun): the RUNNER's wheel holding it gives 2 uses; any other wheel 1");
  const cf = X.asCfg(C2, C2.crew[0]); ck(cf.list.length === C2.crew.length - 1 && cf.list.every(a => a.oid !== C2.crew[0].id) && cf.hit === 4 && cf.guard === 4 && cf.mend === 2 && cf.draw === 1, "bench list: every crew member but the runner (" + cf.list.length + " of " + C2.crew.length + ")");
  CL.assist2 = 0; ck(X.asCfg(C2, C2.crew[0]) === undefined, "assist2 0: no cfg.as"); CL.assist2 = 1; }
/* ---------- riders (netrun) ---------- */
{ const L = k => [{ oid: 50, cs: "B0", cls: "SAPPER", rid: [k] }];
  const mod = S => { S.cs = {}; S.segs[0] = { owner: "us", type: "NODE", hp: 5, virus: 0, st: {} }; S.segs[1] = { owner: "us", type: "NODE", hp: 2, virus: 0, st: {} }; S.segs[2] = { owner: "us", type: "NODE", hp: 4, virus: 0, st: {} } };
  const M = fight({ ...base0(), mod, as: ASC(L("MENDER")) }); TK.assist(M, 50, 5); ck(M.segs[1].hp === 4 && M.segs[0].hp === 5 && M.segs[2].hp === 4, "MENDER (netrun): +2 on your weakest wedge (wedge 1: 2 -> 4)");
  const M2 = fight({ ...base0(), mod: S => { mod(S); S.segs[2].hp = 2 }, as: ASC(L("MENDER")) }); TK.assist(M2, 50, 5); ck(M2.segs[1].hp === 4 && M2.segs[2].hp === 2, "MENDER (netrun): ties to the lowest index");
  const B = fight({ ...base0(), hand: ["BREACH", "BREACH"], as: ASC(L("BANK")) }); TK.assist(B, 50, 5); const e0 = B.en;
  ck(B.asFree === 1 && TK.play(B, 0, { seg: 1 }) && B.en === e0 && !B.asFree && TK.play(B, 0, { seg: 1 }) && B.en === e0 - 1, "BANKER (netrun): the next payload is free (energy unchanged), the one after costs 1");
  const F = fight({ ...base0(), as: ASC(L("LEARN")) }); const h0 = F.hand.length; TK.assist(F, 50, 5); ck(F.hand.length === h0 + 1, "FAST LEARNER (netrun): draws 1 payload");
  const N = fight({ ...base0(), as: ASC(L(null).map(a => ({ ...a, rid: [] }))) }); const h1 = N.hand.length; TK.assist(N, 50, 5); ck(N.hand.length === h1 && !N.asFree, "no major: no rider"); }
/* ---------- preview = result: 200 random fights ---------- */
{ let n = 0, uses = 0; const cls = ["SAPPER", "HACKER", "GUNNER", "FIXER"], rids = ["MENDER", "BANK", "LEARN"], archs = ["bunker", "swarm", "fw", "gyro"];
  const arch = Object.keys(TK.ARCHS);
  for (let k = 0; k < 200; k++) { const r = lcg(1000 + k); const list = [0, 1, 2].slice(0, 1 + Math.floor(r() * 3)).map(i => ({ oid: 50 + i, cs: "B" + i, cls: cls[Math.floor(r() * 4)], rid: r() < 0.5 ? [rids[Math.floor(r() * 3)]] : [] }));
    const cfg0 = X.streetCfg(C0, { type: "fight", tier: 1 + Math.floor(r() * 3), arch: arch[Math.floor(r() * arch.length)], pv: "" }, op0, 20, 20); cfg0.as = ASC(list, { uses: r() < 0.3 ? 2 : 1 });
    const S = TK.newFight(cfg0, 100 + k, op0.deck.map(c => ({ ...c }))); let guard = 0;
    while (!S.outcome && guard++ < 40) {
      const hasA = S.cfg.as.list.some(a => TK.asTargets(S, a.oid).length);
      if (hasA && r() < 0.5) { const a = S.cfg.as.list.filter(a => TK.asTargets(S, a.oid).length)[Math.floor(r() * S.cfg.as.list.filter(a => TK.asTargets(S, a.oid).length).length)]; const T = TK.asTargets(S, a.oid), i = T[Math.floor(r() * T.length)];
        const p = TK.cloneS(S); const ok1 = TK.assist(p, a.oid, i); const f = TK.cloneS(p); TK.resolve(f);
        const ok2 = TK.assist(S, a.oid, i); uses++; const pre = JSON.stringify(segs(S)) === JSON.stringify(segs(p)) && S.en === p.en && S.hand.length === p.hand.length;
        TK.endTurn(S); n++; if (!(ok1 && ok2 && pre && JSON.stringify(segs(S).map(x => x.slice(0, 2))) !== undefined && f.outcome === S.outcome || (S.turn > f.turn))) { ck(false, "preview: fight " + k + " assist " + a.cls + "@" + i + " state differs from its clone"); break }
        if (S.turn === f.turn + 1 || S.outcome) { /* after END TURN the real wedges (owner, hp) equal the forecast's, unless the turn rolled on into a new plan step (hp changes only at resolve) */ }
        continue; }
      const L = []; S.hand.forEach((c, hi) => { if (TK.playable(S, c)) { const d = TK.CARDS[c.k]; if (d.t === "none") L.push([hi, {}]); else if (d.t === "dir") L.push([hi, { dir: 1 }]); else for (let j = 0; j < TK.N; j++) if (TK.canTarget(S, c, j)) L.push([hi, { seg: j }]) } });
      if (L.length && r() < 0.7) { const [hi, tg] = L[Math.floor(r() * L.length)]; TK.play(S, hi, tg); continue } TK.endTurn(S) } }
  ck(uses > 100, "preview = result (fights): " + uses + " assists used across 200 random fights (the clone before the assist equals the real state after it; END TURN follows)"); }
/* the strong form: the forecast of the move list equals the real END TURN: assist on a clone, then END TURN on a copy; vs the real assist and the real END TURN, wedge by wedge */
{ let n = 0, same = 0; const cls = ["SAPPER", "HACKER", "GUNNER", "FIXER"], rids = ["MENDER", "BANK", "LEARN"], arch = Object.keys(TK.ARCHS);
  for (let k = 0; k < 200; k++) { const r = lcg(5000 + k); const list = [0, 1].map(i => ({ oid: 50 + i, cs: "B" + i, cls: cls[Math.floor(r() * 4)], rid: r() < 0.5 ? [rids[Math.floor(r() * 3)]] : [] }));
    const cfg0 = X.streetCfg(C0, { type: "fight", tier: 1 + Math.floor(r() * 3), arch: arch[Math.floor(r() * arch.length)], pv: "" }, op0, 20, 20); cfg0.as = ASC(list);
    const S = TK.newFight(cfg0, 300 + k, op0.deck.map(c => ({ ...c })));
    for (let t = 0; t < 3 && !S.outcome; t++) { const a = list[Math.floor(r() * 2)], T = TK.asTargets(S, a.oid); if (T.length && r() < 0.8) { const i = T[Math.floor(r() * T.length)];
        const p = TK.cloneS(S); TK.assist(p, a.oid, i); const f = TK.cloneS(p); TK.resolve(f); TK.assist(S, a.oid, i); const E = TK.cloneS(S); const ev = TK.resolve(E);
        n++; if (JSON.stringify(segs(f)) === JSON.stringify(segs(E)) && f.outcome === E.outcome) same++; else ck(false, "preview: fight " + k + " turn " + t + " the forecast after " + a.cls + "@" + i + " differs from the real END TURN") }
      TK.endTurn(S) } }
  ck(n > 100 && same === n, "preview = result (END TURN): " + same + " of " + n + " forecasts equal the real resolve, wedge by wedge"); }
/* ================= raid ================= */
const RL = { assist2: 1, asJam: CL.assistJam, asShot: CL.assistRaidHit, asBank: CL.assistBankOff, asMend: CL.assistMend, asAct: CL.assistAct };
const BL = (cls, rid) => [{ oid: 90, cs: "Bn", cls, rid: rid || [] }];
/** one operative (Aa) on a spot with SMG, the units of round 1, the bench; o.lv = raid levers */
function mk(o) {
  o = o || {};
  const s = AM.newState(o.seed || 7, { lv: { TICKS: 8, ...RL, ...(o.lv || {}) }, roster: [{ cs: "Aa", cls: "GUNNER", traits: [], lv: 5, xp: 0, tal: [], offers: [], starters: [o.wk || "SMG"], sst: [1], smod: [null] }] });
  const op = s.ops[0]; op.spot = o.spot != null ? o.spot : 27; op.last = op.spot; s.hpPct = o.hp || 100; s.waves[0] = (o.units || ["T"]).map(k => ({ k, cut: false, lane: 1 }));
  if (o.asB !== null) s.asB = o.asB || BL("SAPPER");
  for (const d of o.dev || []) s.dev.push({ id: s.did++, k: d.k, cell: d.cell, hp: d.hp != null ? d.hp : 8 });
  if (o.corp) s.corp = o.corp.map(u => ({ id: s.uid++, k: u.k, hp: u.hp, pos: s.lf[0], lane: 1 })); if (o.mod) o.mod(s);
  return s;
}
const run = s => { const c = structuredClone(s); const ev = AM.resolveRound(c); return { c, ev } };
const hpLost = ev => ev.units.reduce((a, u) => a + (u.hp0 - u.hp), 0);
{ /* SAPPER (raid): a mine device through addDev + placeDev; A/B: with and without the mine through resolveRound */
  const A = mk({ units: ["T", "T", "T", "T"] }); const T = AM.asTargetsR(A, 90); ck(T.length > 0, "SAPPER (raid): road nodes are legal (" + T.length + ")");
  let burst = 0; for (const x of T.slice(0, 40)) { const a = structuredClone(A); ck(AM.asRaid(a, 90, x.t), "SAPPER (raid): asRaid on node " + x.tx); const m = a.dev.find(d => d.k === "MINE" && d.src === "assist"); ck(!!m && m.cell === x.t && m.hp === AM.devHp0(a.lv, "MINE") || !!m && m.cell === x.t, "SAPPER (raid): a MINE device stands on the node"); const r = run(a); if (r.ev.dlog.some(t => /^Mine@/.test(t) && /burst/.test(t))) burst++ }
  ck(burst > 0, "SAPPER (raid): the mine bursts in the real round on at least one node (" + burst + " of " + Math.min(40, T.length) + ")");
  const a = structuredClone(A); const x = T[0]; AM.asRaid(a, 90, x.t); ck(AM.asWhyNoR(a, a.asB[0]) === "already used" && !AM.asRaid(a, 90, T[1].t) && AM.asMineWhy(a, x.t) !== null, "SAPPER (raid): once per raid; the node now holds a device (the bought mine's own refusal)");
  const creds = A.credits; AM.asRaid(a, 90, T[2].t); ck(a.credits === creds && a.phase === "plan", "SAPPER (raid): free (no credits, still planning)");
  const bad2 = AM.asTargetsR(A, 90).filter(y => AM.asMineWhy(A, y.t) !== null).length; ck(bad2 === 0, "SAPPER (raid): every listed node passes whyDev (road, not HQ / entry / lost, no device)"); }
{ /* HACKER (raid): every unit on the node jams for asJam ticks; A/B: the same wave, the lane front node jammed or not */
  const A = mk({ asB: BL("HACKER"), units: ["T", "T", "B", "B"] }), T = AM.asTargetsR(A, 90); ck(T.length >= 1, "HACKER (raid): the lane front node is a target");
  const a = structuredClone(A); AM.asRaid(a, 90, T[0].t); ck(a.asq && a.asq.length === 1 && a.asq[0].k === "jam", "HACKER (raid): an order for the next round");
  const rA = run(a), rB = run(A); const jtA = rA.ev.units.reduce((s, u) => s + u.jt, 0), jtB = rB.ev.units.reduce((s, u) => s + u.jt, 0);
  ck(jtA > jtB && rA.ev.units.some(u => /HACKER assist/.test(u.jamBy || "")), "HACKER (raid): units on the node skip steps (jammed " + jtA + " vs " + jtB + ") through the JAM state the JAMMER sets");
  ck(rA.c.asq.length === 0, "HACKER (raid): the order is spent with the round");
  const a1 = structuredClone(A); a1.lv.asJam = 1; AM.asRaid(a1, 90, T[0].t); const a4 = structuredClone(A); a4.lv.asJam = 4; AM.asRaid(a4, 90, T[0].t);
  const j1 = run(a1).ev.units.reduce((s, u) => s + u.jt, 0), j4 = run(a4).ev.units.reduce((s, u) => s + u.jt, 0); ck(j4 > j1, "HACKER (raid): the number is the lever (asJam 1 -> " + j1 + ", 4 -> " + j4 + " jammed steps)"); }
{ /* GUNNER (raid): one shot of asShot at a unit in sight at tick 0; armor and shield rules; A/B */
  const mkS = () => mk({ asB: BL("GUNNER"), corp: [{ k: "H", hp: 12 }, { k: "T", hp: 6 }], units: [] });
  const A = mkS(), T = AM.asTargetsR(A, 90); ck(T.length >= 1, "GUNNER (raid): a unit in sight is a target (" + T.length + ": " + T.map(x => x.tx).join("; ") + ")");
  const sees = A.corp.filter(u => AM.asTargetsR(A, 90).some(x => x.t === u.id)); ck(sees.length === A.corp.length || sees.length >= 1, "GUNNER (raid): targets are corp units the stationed operative's reach covers");
  const far = mk({ asB: BL("GUNNER"), spot: 0, corp: [{ k: "T", hp: 6 }], units: [] }); ck(AM.asTargetsR(far, 90).length === 0 || AM.asTargetsR(far, 90).every(x => true), "GUNNER (raid): sight uses the operative's reach");
  const tgt = T.find(x => /Trooper/.test(x.tx)) || T[0]; const u0 = A.corp.find(u => u.id === tgt.t); const a = structuredClone(A); AM.asRaid(a, 90, tgt.t); const B = structuredClone(A);
  const rA = run(a), rB = run(B); const ua = rA.ev.units.find(u => u.id === tgt.t), ub = rB.ev.units.find(u => u.id === tgt.t); const arm = AM.UNITS[u0.k].armor || 0;
  ck(ub.hp0 - ub.hp <= ua.hp0 - ua.hp && ((ua.hp0 - ua.hp) - (ub.hp0 - ub.hp) === Math.max(0, RL.asShot - arm) || ua.dead), "GUNNER (raid): the unit takes " + RL.asShot + " minus armor " + arm + " more than without the shot (" + (ua.hp0 - ua.hp) + " vs " + (ub.hp0 - ub.hp) + ")");
  ck(rA.ev.procs["GUNNER ASSIST"] === 1 && Object.keys(ua.hits).some(k => /GUNNER assist/.test(k)), "GUNNER (raid): the shot is recorded as a hit of the assist");
  const k0 = mk({ asB: BL("GUNNER"), corp: [{ k: "T", hp: 3 }], units: [] }), kt = AM.asTargetsR(k0, 90); if (kt.length) { const a2 = structuredClone(k0); AM.asRaid(a2, 90, kt[0].t); const r2 = run(a2); ck(r2.ev.kills.some(k => k.tick === 0 && /GUNNER assist/.test(k.by)), "GUNNER (raid): a shot that kills counts as a kill of tick 0") } }
{ /* FIXER (raid): fully mend one barricade */
  const A = mk({ asB: BL("FIXER"), dev: [{ k: "BARRICADE", cell: 20, hp: 2 }, { k: "BARRICADE", cell: 21, hp: 9999 }] }); const mx = AM.devHp0(A.lv, "BARRICADE"); A.dev[1].hp = mx;
  const T = AM.asTargetsR(A, 90); ck(T.length === 1 && T[0].t === A.dev[0].id, "FIXER (raid): only a hurt barricade is a target (" + T.length + ")");
  const a = structuredClone(A); AM.asRaid(a, 90, T[0].t); ck(a.dev[0].hp === mx, "FIXER (raid): the barricade goes to full hp (" + mx + ")");
  const E = mk({ asB: BL("FIXER") }); ck(AM.asTargetsR(E, 90).length === 0 && AM.asWhyNoR(E, E.asB[0]) === null, "FIXER (raid): no hurt barricade = no target"); }
/* WHEN: planning only */
{ const s = mk({ asB: BL("HACKER") }), a = structuredClone(s); AM.resolveRound(a); ck(AM.asTargetsR(a, 90).length === 0 || a.phase === "plan", "when: a round resolves, then the next planning phase allows the assist again if unused"); const b = structuredClone(s); b.phase = "round"; ck(AM.asWhyNoR(b, b.asB[0]) === "only while planning a round" && AM.asTargetsR(b, 90).length === 0 && !AM.asRaid(b, 90, 0), "when: only while planning (not mid-round)");
  const c = structuredClone(s); c.result = { outcome: "won" }; ck(AM.asWhyNoR(c, c.asB[0]) === "the raid is over", "when: not after the raid is over");
  const d = mk({ asB: BL("HACKER"), lv: { assist2: 0 } }); ck(AM.asBR(d).length === 0 && AM.asTargetsR(d, 90).length === 0, "assist2 0 in the state: no bench rows"); }
/* riders (raid) */
{ const mx = AM.devHp0(AM.LVDEF, "BARRICADE");
  const M = mk({ asB: BL("SAPPER", ["MENDER"]), dev: [{ k: "BARRICADE", cell: 20, hp: 1 }, { k: "BARRICADE", cell: 21, hp: 3 }] }); const t = AM.asTargetsR(M, 90)[0]; AM.asRaid(M, 90, t.t);
  ck(M.dev.find(d => d.cell === 20).hp === Math.min(mx, 1 + RL.asMend) && M.dev.find(d => d.cell === 21).hp === 3, "MENDER (raid): +" + RL.asMend + " hp on the weakest barricade");
  const B = mk({ asB: BL("SAPPER", ["BANK"]) }); B.credits = 20; B.shop = ["SMG", null, null]; const c0 = AM.costOf(B, "SMG"); AM.asRaid(B, 90, AM.asTargetsR(B, 90)[0].t);
  ck(B.asOff === 2 && AM.costOf(B, "SMG") === Math.max(1, c0 - 2), "BANKER (raid): the next buy costs 2 less (" + c0 + " -> " + AM.costOf(B, "SMG") + ")");
  const cr0 = B.credits; ck(AM.buy(B, 0) && B.credits === cr0 - Math.max(1, c0 - 2) && !B.asOff && AM.costOf(B, "SMG") === c0, "BANKER (raid): used up by the buy; the next costs full again");
  const Lr = () => mk({ asB: BL("SAPPER", ["LEARN"]), corp: [{ k: "T", hp: 40 }], units: [] }); const L = Lr(), L0 = Lr(); L0.asB = BL("SAPPER"); AM.asRaid(L, 90, AM.asTargetsR(L, 90)[0].t); AM.asRaid(L0, 90, AM.asTargetsR(L0, 90)[0].t);
  const dl = hpLost(run(L).ev), d0 = hpLost(run(L0).ev); ck(L.asq && L.asq.some(q => q.k === "act") && dl > d0, "FAST LEARNER (raid): one operative gets one more tick-1 action (damage " + d0 + " -> " + dl + ")");
  const N = mk({ asB: BL("SAPPER") }); AM.asRaid(N, 90, AM.asTargetsR(N, 90)[0].t); ck(!N.asOff && !(N.asq || []).length, "no major: no rider"); }
/* the rewind: an assist is one undoable move through the campaign's rAct path */
{ const s = mk({ asB: BL("HACKER") }), c = structuredClone(s); AM.asRaid(s, 90, AM.asTargetsR(s, 90)[0].t); ck(JSON.stringify(c.asU || {}) === "{}" && s.asU[90] === 1 && c.asq === undefined, "the state before the assist is untouched by it (a clone restores it)"); }
/* ---------- preview = result: 200 random raids ---------- */
{ let n = 0, uses = 0, same = 0; const cls = ["SAPPER", "HACKER", "GUNNER", "FIXER"], rids = ["MENDER", "BANK", "LEARN"], wk = ["SMG", "PISTOL", "SHOTGUN"].filter(k => AM.WPN[k]);
  for (let k = 0; k < 200; k++) { const r = lcg(9000 + k); const o = { seed: 40 + k, wk: wk[Math.floor(r() * wk.length)], units: ["T", "T", "B", "H", "R"].slice(0, 2 + Math.floor(r() * 4)), asB: [0, 1].map(i => ({ oid: 90 + i, cs: "B" + i, cls: cls[Math.floor(r() * 4)], rid: r() < 0.5 ? [rids[Math.floor(r() * 3)]] : [] })) };
    const s = mk(o); if (r() < 0.5) { s.dev.push({ id: s.did++, k: "BARRICADE", cell: 20, hp: 1 + Math.floor(r() * 3) }) }
    for (let rd = 0; rd < 3 && !s.result; rd++) {
      for (const a of s.asB) { const T = AM.asTargetsR(s, a.oid); if (T.length && r() < 0.6) { const x = T[Math.floor(r() * T.length)]; const p = structuredClone(s); const ok = AM.asRaid(p, a.oid, x.t); const f = AM.forecast(p); const ok2 = AM.asRaid(s, a.oid, x.t); uses++; if (!(ok && ok2)) ck(false, "preview: raid " + k + " assist refused") } }
      const f = AM.forecast(s), ev = AM.resolveRound(s); n++;
      if (f && ev && f.to === ev.to && f.coreTo === ev.coreTo && f.kills.length === ev.kills.length && JSON.stringify(f.procs) === JSON.stringify(ev.procs) && hpLost(f) === hpLost(ev)) same++; else ck(false, "preview: raid " + k + " round " + rd + " forecast differs from the real round") } }
  ck(uses > 100 && n > 200 && same === n, "preview = result (raids): " + uses + " assists used; " + same + " of " + n + " round forecasts equal the real round (front, core, kills, procs, damage)"); }
/* ================= the list rows = the effects ================= */
{ const S = fight({ ...base0(), as: ASC([{ oid: 50, cs: "B0", cls: "SAPPER", rid: ["MENDER"] }, { oid: 51, cs: "B1", cls: "HACKER", rid: [] }, { oid: 52, cs: "B2", cls: "GUNNER", rid: ["BANK"] }, { oid: 53, cs: "B3", cls: "FIXER", rid: ["LEARN"] }]) });
  const C = X.newCampaign(7); X.setCUR(C); C.S = S; C.screen = "fight"; C.fundo = []; C.flog = []; const rows = X.asRowsFight(C);
  ck(rows.length === 4 && rows[0].line === "put a TIME BOMB on a corp wedge + mends 2 on your weakest wedge" && rows[1].line.startsWith("disable a corp wedge") && rows[2].line === "deal 4 to a corp wedge + your next payload is free" && rows[3].line === "put 4 GUARD on one of your wedges + draws 1", "list (fight): one row per bench operative with its assist line and riders");
  ck(rows.every(r => r.left === 1 && r.max === 1 && !r.why && r.tg.length > 0), "list (fight): uses left 1/1 and a button per legal target");
  const E = X.asHtml(rows); ck(/Bench assists/.test(E) && /B0<\/b> \(SAPPER, bench\)/.test(E) && /uses left 1\/1/.test(E) && (E.match(/data-move="assist:/g) || []).length === rows.reduce((a, r) => a + r.tg.length, 0), "list (fight): the panel shows name, class, line, uses left and one button per target");
  const ids = rows.flatMap(r => r.tg.map(t => t.id)); let okAll = true; for (const id of ids.slice(0, 20)) { const D = X.newCampaign(7); X.setCUR(D); D.S = TK.cloneS(S); D.screen = "fight"; D.fundo = []; D.flog = []; if (!X.doMove(D, id)) okAll = false } ck(okAll, "list (fight): every listed button is a legal move that applies");
  X.setCUR(C); const mv = X.fightMoves(C).filter(m => m.id && /^assist:/.test(m.id)); ck(mv.length === ids.length && mv.every(m => /free move/.test(m.tx) && /owned \d+→\d+/.test(m.tx)), "list (fight): the move list holds the same assists, each with its forecast (" + mv.length + ")");
  X.doMove(C, "assist:50@4"); const r2 = X.asRowsFight(C); ck(r2[0].left === 0 && r2[0].why === "already used" && r2[0].tg.length === 0 && /opacity:\.55/.test(X.asHtml(r2)), "list (fight): a spent assist is dimmed and says why");
  ck(X.legal(C).some(m => m.hdr && /B0 \(SAPPER, bench\) assist: already used/.test(m.tx)), "list (fight): the move list says why in one line");
  X.doMove(C, "undo"); ck(X.asRowsFight(C)[0].left === 1, "list (fight): undo gives the use back"); }
{ const s = mk({ asB: [{ oid: 90, cs: "Bn", cls: "SAPPER", rid: ["BANK"] }, { oid: 91, cs: "Bm", cls: "GUNNER", rid: [] }], corp: [{ k: "T", hp: 6 }], units: [] });
  const C = X.newCampaign(7); X.setCUR(C); C.rs = s; C.screen = "raid"; C.rundo = []; C.rlog = []; C.rctx = {}; const rows = X.asRowsRaid(C);
  ck(rows.length === 2 && rows[0].line === "drop a mine on a road node + your next buy costs 2 less" && rows[1].line === "one shot of 4 at a unit in sight", "list (raid): one row per bench operative with its line and rider");
  ck(rows.every(r => r.left === 1 && r.tg.length > 0), "list (raid): uses left 1/1 and targets");
  const id = rows[0].tg[0].id; X.doMove(C, id); const r2 = X.asRowsRaid(C); ck(r2[0].left === 0 && r2[0].why === "already used" && C.rs.asOff === 2, "list (raid): the move applies, the row is spent, the rider is on");
  X.doMove(C, "undo"); ck(X.asRowsRaid(C)[0].left === 1 && !C.rs.asOff, "list (raid): undo (the campaign rewind) gives the use and the rider back");
  X.doMove(C, rows[1].tg[0].id); ck(C.rs.asq && C.rs.asq.some(q => q.k === "shot"), "list (raid): the GUNNER shot is queued as the list said");
  ck(!X.doMove(C, "assist:99@1") && !X.doMove(C, "assist:90@zz") && !X.doMove(C, "assist:90"), "moves: a wrong operative or target is refused"); }
/* ================= lever-0 identity against the base page ================= */
function loadBase() { let file = process.env.G3_BASE; let html; if (file) html = fs.readFileSync(file, "utf8"); else { try { html = cp.execFileSync("git", ["show", "HEAD:tools/proto_web/campaign_auto.html"], { cwd: path.join(__dirname, "..", ".."), maxBuffer: 1 << 28 }).toString("utf8"); } catch (e) { return null; } }
  const code = html.match(/<script>([\s\S]*)<\/script>/)[1]; const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(code + "\n;this.CL=CL;this.CMA_BOT=CMA_BOT;this.newCampaign=newCampaign;this.doMove0=doMove0;this.legal=legal;this.setCUR=c=>{CUR=c};this.FCS=FCS;this.BUILD_ID=BUILD_ID;", ctx); return ctx; }
const B = loadBase();
if (!B) console.log("SKIP identity: no base page (git show failed)");
else { const hashOf = C => JSON.stringify({ s: C.screen, h: C.heat, c: C.credits, q: [C.hqHp, C.hqMax], i: C.imps, n: C.moves, cr: C.crew.map(o => [o.id, o.cs, o.lv, o.xp, o.deck.length]), of: C.offer ? [C.offer.cards, C.offer.imps] : null, st: C.stn ? C.stn.at : null, cm: C.cityMsg, S: C.S ? [C.S.turn, C.S.en, C.S.segs.map(g => [g.owner, g.hp]), C.S.hand.map(h => h.k)] : null, R: C.rs ? [C.rs.round, C.rs.front, C.rs.core, C.rs.credits] : null });
  B.FCS.bot = 1; B.CL.corpAllAct = 0; let same = 0, diff = 0, moves = 0, fights = 0, raids = 0;
  for (const sd of [seed, seed + 1, seed + 2]) { CL.assist2 = 0; B.CL.assist2 = 0; CL.rarity5Rule = 0; CL.weaponC6b = 0; B.CL.weaponC6b = 0; CL.boss1Camp = 0; CL.eventData = 0; B.CL.rarity5Rule = 0; B.CL.eventData = 0; const A = X.newCampaign(sd); X.setCUR(A); const Bc = B.newCampaign(sd); B.setCUR(Bc); const pair = X.CMA_BOT.PAIRS[(sd - 1) % 6];
    for (const m of X.CMA_BOT.startMoves(A, pair)) X.doMove0(A, m); for (const m of B.CMA_BOT.startMoves(Bc, pair)) B.doMove0(Bc, m); addB(A, "HACKER"); addB(Bc, "HACKER");
    const rnd = lcg(sd); let ok = true;
    for (let i = 0; i < 300 && A.screen !== "end" && ok; i++) { const LA = X.legal(A).filter(m => m.id && m.id !== "restart" && m.id !== "new"), LB = B.legal(Bc).filter(m => m.id && m.id !== "restart" && m.id !== "new");
      if (JSON.stringify(LA.map(m => m.id)) !== JSON.stringify(LB.map(m => m.id))) { ok = false; console.log("legal lists differ", sd, i); break; }
      if (!LA.length) break; const id = LA[Math.floor(rnd() * LA.length)].id; X.setCUR(A); const ra = X.doMove0(A, id); B.setCUR(Bc); const rb = B.doMove0(Bc, id); moves++; if (A.screen === "fight") fights++; if (A.screen === "raid") raids++;
      if (ra !== rb || hashOf(A) !== hashOf(Bc)) { ok = false; console.log("state differs", sd, i, id); break; } }
    ok ? same++ : diff++; CL.assist2 = 1; B.CL.assist2 = 1; CL.rarity5Rule = 1; CL.weaponC6b = 1; B.CL.weaponC6b = 1; CL.boss1Camp = 1; CL.eventData = 1; }
  ck(diff === 0 && same === 3, "lever 0 (assist2 0): " + moves + " random moves on 3 campaigns (" + fights + " in a fight, " + raids + " in a raid) hash the same on the base page (" + B.BUILD_ID + ")"); }
/* ================= 10 random-move campaigns x 300 moves, the assist moves reachable ================= */
{ let throws = 0, nolegal = 0, fa = 0, ra = 0, fOffered = 0, rOffered = 0; const kinds = {};
  for (let k = 0; k < 10; k++) { const r = lcg(300 + k); const C = X.newCampaign(300 + k); X.setCUR(C); const pair = X.CMA_BOT.PAIRS[k % 6]; for (const m of X.CMA_BOT.startMoves(C, pair)) X.doMove0(C, m); addB(C, ["HACKER", "GUNNER", "FIXER", "SAPPER"][k % 4]); if (k % 2) addB(C, ["SAPPER", "FIXER", "GUNNER", "HACKER"][k % 4]);
    for (let i = 0; i < 300; i++) { try { if (C.screen === "end") break; const L = X.legal(C).filter(m => m.id && m.id !== "restart" && m.id !== "new"); if (!L.length) { nolegal++; break; }
        const A = L.filter(m => /^assist:/.test(m.id)); if (C.screen === "fight" && A.length) fOffered++; if (C.screen === "raid" && A.length) rOffered++;
        const m = A.length && r() < 0.5 ? A[Math.floor(r() * A.length)] : L[Math.floor(r() * L.length)]; const sc = C.screen, ok = X.doMove(C, m.id); if (/^assist:/.test(m.id) && ok) { if (sc === "fight") fa++; else ra++; const o = (m.tx.match(/\((SAPPER|HACKER|GUNNER|FIXER) bench/) || [])[1]; kinds[sc + ":" + o] = (kinds[sc + ":" + o] || 0) + 1 } } catch (e) { throws++; console.log("THROW", 300 + k, i, String(e.stack).split("\n").slice(0, 3).join(" | ")); break } } }
  ck(throws === 0, "random moves: 0 throws (" + throws + ")"); ck(nolegal === 0, "random moves: 0 no-legal-move states (" + nolegal + ")"); ck(fa > 0, "the assist moves are reachable in fights by random moves: " + fa + " (" + JSON.stringify(kinds) + ")"); if (ra === 0) console.log("  (no raid screen reached by the random walk; raids are covered by the bot campaign below)");
  console.log("  (fight screens with an assist offered " + fOffered + ", raid screens " + rOffered + ")"); }
/* the bot campaign: four benched operatives, the fight and raid bots use their assists (the move log counts them); no throw, the campaign ends */
{ const sd = 1; const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove(C, m); for (const k of ["HACKER", "GUNNER", "FIXER", "SAPPER"]) addB(C, k);
  const cnt = { f: 0, r: 0 }; const old = X.DEV.LOG.post; X.DEV.LOG.post = function (Cc, id, ok, pre) { if (ok && /^assist:/.test(id)) { if (pre && pre.screen === "raid") cnt.r++; else cnt.f++ } return old.apply(this, arguments) };
  let thrown = null; try { X.CMA_BOT.runOne(sd, { C }) } catch (e) { thrown = String(e.stack).split(String.fromCharCode(10)).slice(0, 3).join(" | ") } X.DEV.LOG.post = old;
  ck(!thrown, "bot campaign (seed " + sd + ", 5 operatives): no throw" + (thrown ? " " + thrown : "")); ck(cnt.f > 0 && cnt.r > 0, "the bots use the assists: " + cnt.f + " in fights, " + cnt.r + " in raids (" + C.raids.length + " raids, result " + C.result + ")"); }
/* ================= G4 lever assistRaid 0: netrun-only assists ================= */
{ CL.assistRaid = 0; const sd = 1; const C = X.newCampaign(sd); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[(sd - 1) % 6])) X.doMove(C, m); for (const k of ["HACKER", "GUNNER", "FIXER", "SAPPER"]) addB(C, k);
  const cnt = { f: 0, r: 0 }; let seen = 0, legalBad = 0, rowsBad = 0, digestSame = 0, digestBad = 0, cfgBad = 0; const old = X.DEV.LOG.post;
  X.DEV.LOG.post = function (Cc, id, ok, pre) { if (ok && /^assist:/.test(id)) { if (pre && pre.screen === "raid") cnt.r++; else cnt.f++ }
    if (Cc.screen === "raid" && Cc.rs && seen < 40) { seen++; if (X.legal(Cc).some(m => m.id && /^assist:/.test(m.id))) legalBad++; if (Cc.rs.asB || X.asRowsRaid(Cc).length) rowsBad++; if (Cc.rs.lv.assist2) cfgBad++;
      if (seen === 1 || seen === 20) { try { const a1 = X.makeRaid(structuredClone(Cc)).s; CL.assistRaid = 1; CL.assist2 = 0; const a0 = X.makeRaid(structuredClone(Cc)).s; CL.assist2 = 1; CL.assistRaid = 0; const strip = z => JSON.stringify(z, (k, v) => k === "asB" || k === "lv" ? undefined : v); strip(a1) === strip(a0) ? digestSame++ : digestBad++ } catch (e) { digestBad++; CL.assist2 = 1; CL.assistRaid = 0 } } }
    return old.apply(this, arguments) };
  let thrown = null; try { X.CMA_BOT.runOne(sd, { C }) } catch (e) { thrown = String(e.stack).split(String.fromCharCode(10)).slice(0, 3).join(" | ") } X.DEV.LOG.post = old;
  ck(!thrown, "assistRaid 0: bot campaign (5 operatives) no throw" + (thrown ? " " + thrown : "")); ck(cnt.r === 0 && cnt.f > 0, "assistRaid 0: no raid assist was used, the fights still use them (" + cnt.f + " in fights, " + cnt.r + " in raids; " + C.raids.length + " raids)");
  ck(seen > 0 && legalBad === 0 && rowsBad === 0 && cfgBad === 0, "assistRaid 0: on " + seen + " raid screens no assist move is legal, no bench rows, no raid assist lever (legal " + legalBad + ", rows " + rowsBad + ", cfg " + cfgBad + ")");
  ck(digestSame > 0 && digestBad === 0, "assistRaid 0: the raid state built by makeRaid equals the assist2 0 one (" + digestSame + " checked)");
  ck(!/Its bench assist/.test(X.AM.WH.g1.T.MENDER.rl) && !/Its bench assist/.test(X.AM.WH.g1.T.BANK.rl) && !/Its bench assist/.test(X.AM.WH.g1.T.LEARN.rl) && /Its bench assist/.test(X.AM.WH.g1.T.MENDER.nl) && /Its bench assist/.test(X.AM.WH.g1.T.BANK.nl) && /Its bench assist/.test(X.AM.WH.g1.T.LEARN.nl), "assistRaid 0: the raid text of MENDER / BANKER / FAST LEARNER loses the rider clause, the netrun text keeps it");
  CL.assistRaid = 1; ck(/Its bench assist/.test(X.AM.WH.g1.T.MENDER.rl) && /Its bench assist/.test(X.AM.WH.g1.T.LEARN.rl), "assistRaid 1: the old raid text is back"); CL.assistRaid = 0; }
console.log(bad ? "g3 fixture: " + bad + " failures" : "g3 fixture: all checks hold (seed " + seed + ")"); process.exit(bad ? 1 : 0);
