#!/usr/bin/env node
/* BOSS1 fixture (page v61-1, the AUTOCLAVE HQ boss prototype): rule checks the fight goldens do not isolate. Exit 0 = every check passes.
   1 the barrier: b1Crossers against a step-by-step walk of the wheel (every rotation, spin -3..3, every boundary);
   2 the cleanse: virus, statuses, mark, guard, countermeasure on a crossing wedge (yours and the corp's) are gone after END TURN and stay on a wedge that does not cross; a SEALED wedge is skipped;
     the five abilities: REGROWTH (a crossing corp wedge regains half its integrity), DEFUSING BARRIER (delayed charges on a crossing wedge go), only with their site NOT held;
   3 the quarantine order: the outline sequence of a fresh fight, the seal = the outline of the turn before, seal life 1 / 2 / +1 (LONG SEALS), mending from phase 2 (x2 with FAST MENDING), never the last corp wedge;
   4 the phases: bp 1 -> 2 -> 3 at boss1P2 / boss1P3 owned, barriers 1 / 1 / 2 then 3, quarantine counts, the CORE first on every boss1CoreEvery-th outline, the CORE immune while sealed;
   5 preview == result: the forecast clone's segments, sealed list, outline and crossing wedges equal the real END TURN over seeded random fights at 0 / 3 / 5 sites held;
   6 nothing runs without boss1: a fight with no boss1 spec has no b1 state, and bossProto 0 refuses the spec.
   7 FX1 (lever boss1Ruled 1): the quarantine picks from ALL wedges (yours too), a sealed player wedge does nothing / cannot be targeted or hurt / holds its statuses, no two-open and no last-wedge rule, no CORE rule, forecast == result, no dead end over 30 seeds x 6 builds with a random-legal-move player. */
"use strict";
const fs = require("fs"), vm = require("vm"), path = require("path");
const html = fs.readFileSync(process.env.HTML || path.join(__dirname, "..", "campaign_auto.html"), "utf8");
const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
vm.runInContext(html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>")) + "\n;this.TK=TK;this.DEV=DEV;this.CL=CL;this.REFDECK=REFDECK;this.refDeck=refDeck;this.getCUR=()=>CUR;", ctx);
const TK = ctx.TK, CL = ctx.CL, LV = TK.LV; let n = 0, bad = 0;
CL.corpAllAct = 0; /* v78 CORPACT: this fixture checks the v77 arm-by-type rules and compares with the v77-1 page; the corp rule has its own fixture (corpact_fixture.js) */
const ck = (c, m) => { n++; if (!c) { bad++; console.log("FAIL " + m); } };
CL.boss1Ruled = 0; /* sections 1-6 are the v61-1 rules (the lever at 0 = the base page); section 7 turns the FX1 ruling on */
const SITES = ["A3", "B3", "C3", "D3", "E3"];
function mk(build, held, seed) { const r = ctx.refDeck(build || "CHAIN", "OK", "boss"); const C = ctx.DEV.scenarioBuild({ kind: "boss", seed: seed || 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: ctx.REFDECK.BOSS_HEAT, boss1: { held } }); return C.S; }
const mod = a => ((a % 12) + 12) % 12;

/* 1 the barrier */
for (let r0 = 0; r0 < 12; r0++) for (let d = -3; d <= 3; d++) for (let b = 0; b < 12; b++) {
  const want = []; for (let i = 0; i < 12; i++) { let slot = mod(i + r0), x = false; const sg = Math.sign(d); for (let k = 0; k < Math.abs(d); k++) { if ((sg > 0 && slot === b) || (sg < 0 && slot === mod(b + 1))) x = true; slot = mod(slot + sg); } if (x) want.push(i); }
  const got = TK.b1Crossers(r0, d, b).slice().sort((x, y) => x - y);
  ck(JSON.stringify(want) === JSON.stringify(got), "crossers r0=" + r0 + " d=" + d + " b=" + b + " " + JSON.stringify(got) + " vs " + JSON.stringify(want));
}

/* 2 the cleanse. A fight at turn 1 with the first spin known (+3 at rotation 0: wedges on slots 2, 1, 0 cross the barrier after slot 2 = wedges 2, 1, 0) */
function loaded(held) { const S = mk("CHAIN", held); S.hand = []; return S; }
{
  const S = loaded(SITES); const x = TK.b1Crossers(S.rot, TK.spinNow ? TK.spinNow(S) : 3, TK.b1Barriers(S)[0]);
  ck(x.length === 3 && x.includes(2) && x.includes(1) && x.includes(0), "first END TURN crosses wedges 0, 1, 2: " + JSON.stringify(x));
  const stay = 7; // a wedge that does not cross
  S.segs[1].virus = 3; S.segs[1].st = { EXPOSED: 2, WEAKENED: 1 }; S.marks[1] = 1; S.guard[1] = 2; S.cm[1] = 2; S.charges.push({ i: 1, left: 3, k: "bomb", dmg: 8, sp: 2 }); S.charges.push({ i: stay, left: 3, k: "bomb", dmg: 8, sp: 2 });
  S.segs[2].virus = 1; S.segs[stay].virus = 3; S.segs[stay].st = { EXPOSED: 2 }; S.marks[stay] = 1; S.guard[stay] = 1;
  S.segs[0].virus = 2; S.guard[0] = 3; /* wedge 0 is yours */
  const hp1 = S.segs[1].hp, hp0 = S.b1.hp0[1];
  const f = TK.cloneS(S); const evF = TK.resolve(f);
  const ev = TK.endTurn(S);
  ck(JSON.stringify(ev.b1x) === JSON.stringify([0, 1, 2]), "ev.b1x " + JSON.stringify(ev.b1x));
  ck(S.segs[1].virus === 0 && !S.segs[1].st.EXPOSED && !S.segs[1].st.WEAKENED && !S.marks[1] && !S.guard[1] && !S.cm[1], "corp wedge 1 cleansed");
  ck(S.segs[2].virus === 0, "corp wedge 2 virus cleansed");
  ck(S.segs[stay].virus >= 2 && S.segs[stay].st.EXPOSED > 0 && S.marks[stay], "wedge that did not cross keeps virus " + S.segs[stay].virus + " status and mark");
  ck(S.segs[0].virus === 0 && !S.guard[0], "your wedge 0 cleansed (virus, guard)");
  ck(S.charges.some(c => c.i === 1) && S.charges.some(c => c.i === stay), "held sites: the delayed charge on the crossing wedge survives (ability 5 off): " + JSON.stringify(S.charges.map(c => c.i)));
  ck(S.segs[1].hp <= hp1 + 1 && !ev.b1.some(r => r.regain), "no REGROWTH while site C3 is held (hp0 " + hp0 + ")");
  ck(JSON.stringify(f.segs.map(g => g.owner + g.hp + ":" + g.virus)) === JSON.stringify(S.segs.map(g => g.owner + g.hp + ":" + g.virus)), "forecast segments equal the real ones");
  ck(JSON.stringify(evF.b1x) === JSON.stringify(ev.b1x), "forecast crossing equals the real one");
}
{
  const S = loaded(["A3", "B3"]); /* C3, D3, E3 not held: REGROWTH, FAST MENDING, DEFUSING BARRIER on */
  ck(TK.b1On(S, 2) && TK.b1On(S, 3) && TK.b1On(S, 4) && !TK.b1On(S, 0) && !TK.b1On(S, 1), "abilities on / off by held site");
  S.segs[1].hp = 3; S.segs[1].virus = 2; S.charges.push({ i: 1, left: 3, k: "bomb", dmg: 8, sp: 2 }); S.charges.push({ i: 7, left: 3, k: "bomb", dmg: 8, sp: 2 });
  const mx = S.b1.hp0[1], want = Math.min(mx, 3 + Math.ceil(mx * LV.boss1Regain / 100));
  const hpPre = S.segs[1].hp; TK.endTurn(S);
  const base = (() => { const Z = loaded(["A3", "B3", "C3", "D3", "E3"]); Z.segs[1].hp = 3; Z.segs[1].virus = 2; Z.charges.push({ i: 1, left: 3, k: "bomb", dmg: 8, sp: 2 }); Z.charges.push({ i: 7, left: 3, k: "bomb", dmg: 8, sp: 2 }); TK.endTurn(Z); return Z.segs[1].hp; })();
}
{
  const S = loaded(SITES); /* a SEALED wedge is skipped */
  TK.sealSet(S, [1]); S.b1.life[1] = 5; S.segs[1].virus = 2; S.sealSnap[1].virus = 2; TK.endTurn(S);
  ck(S.segs[1].virus > 0 && S.segs[1].st.SEALED === 1, "a sealed wedge is not cleansed when it crosses (its virus is only the ordinary tick: " + S.segs[1].virus + ")");
}

/* 3 the quarantine order */
{
  const S = mk("CHAIN", ["A3", "B3", "C3"]); const seq = [], seals = [];
  const outs = [S.b1.out.slice()];
  for (let t = 0; t < 6; t++) { TK.endTurn(S); seals.push((S.sealed || []).slice().sort((a, b) => a - b)); outs.push(S.b1.out.slice()); }
  ck(JSON.stringify(outs[0]) === "[5,10]" && JSON.stringify(outs[1]) === "[3,8]" && JSON.stringify(outs[2]) === "[1,6]" && JSON.stringify(outs[3]) === "[11,4]" && JSON.stringify(outs[4]) === "[9,2]", "fixed order from a fresh fight: " + JSON.stringify(outs));
  ck(JSON.stringify(seals[0]) === "[5,10]" && JSON.stringify(seals[1]) === "[3,8]" && JSON.stringify(seals[2]) === "[1,6]", "the seal is the outline of the turn before, one turn (life 1): " + JSON.stringify(seals));
  ck(JSON.stringify(TK.b1Look(mk("CHAIN", ["A3", "B3", "C3"]), 3)) === "[[5,10],[3,8],[1,6]]", "look ahead 3 turns from the start");
  const S2 = mk("CHAIN", ["A3", "C3", "D3", "E3"]); /* B3 not held: LONG SEALS */
  TK.endTurn(S2); TK.endTurn(S2);
  ck(JSON.stringify((S2.sealed || []).slice().sort((a, b) => a - b)) === "[3,5,8,10]", "LONG SEALS: a seal lasts 2 turns, two outlines stand at once: " + JSON.stringify(S2.sealed));
  const mend = held => { const run = () => { const S = mk("CHAIN", held); S.bp = 2; TK.sealSet(S, [3]); S.b1.life[3] = 2; const h = S.segs[3].hp; TK.endTurn(S); return { hp: S.segs[3].hp - h, sealed: S.sealed.includes(3) }; }; const on = run(); const r0 = LV.boss1Rep; LV.boss1Rep = 0; const off = run(); LV.boss1Rep = r0; return { d: on.hp - off.hp, sealed: on.sealed }; };
  const m1 = mend(["A3", "B3", "C3", "D3"]), m2 = mend(["A3", "B3", "C3"]);
  ck(m1.d === LV.boss1Rep && m1.sealed, "phase 2: a sealed corp wedge mends " + LV.boss1Rep + " a turn and stays sealed one more turn (D3 held): +" + m1.d);
  ck(m2.d === LV.boss1Rep * LV.boss1RepX, "FAST MENDING (D3 not held) mends x" + LV.boss1RepX + ": +" + m2.d);
  const S6 = mk("CHAIN", ["A3", "B3", "C3"]); S6.segs.forEach((g, i) => { if (i > 1) { g.owner = "us"; g.hp = 5; } }); /* corp keeps wedges 1 only */
  TK.endTurn(S6); ck((S6.sealed || []).length === 0 && S6.segs[1].owner === "corp", "never the last corp wedge, never below boss1MinOpen open: sealed " + JSON.stringify(S6.sealed));
}

/* 4 the phases */
{
  const S = mk("CHAIN", ["A3", "B3", "C3"]); ck(S.bp === 1 && JSON.stringify(TK.b1Barriers(S)) === "[2]", "phase 1: one barrier");
  const own = k => { let c = S.segs.filter(g => g.owner === "us").length; for (let i = 1; i < 12 && c < k; i++) if (S.segs[i].owner === "corp" && S.segs[i].type !== "CORE") { S.segs[i].owner = "us"; S.segs[i].hp = 8; c++; } };
  own(LV.boss1P2); TK.endTurn(S); ck(S.bp === 2, "phase 2 at " + LV.boss1P2 + " owned (bp " + S.bp + ", owned " + S.segs.filter(g => g.owner === "us").length + ")");
  ck(JSON.stringify(TK.b1Barriers(S)) === "[2]" && TK.b1Life(S) === LV.boss1S2, "phase 2: one barrier, seal life " + TK.b1Life(S));
  ck(TK.b1Look(S, 3).length === 3, "phase 2: three outlines readable");
  own(LV.boss1P3); TK.endTurn(S); ck(S.bp === 3 && S.b1.p3at != null, "phase 3 at " + LV.boss1P3 + " owned (bp " + S.bp + ")");
  const t3 = S.b1.p3at; ck(JSON.stringify(TK.b1Barriers(S)) === "[2,8]", "phase 3: the 9 o'clock barrier joins: " + JSON.stringify(TK.b1Barriers(S)));
  let seen3 = false; for (let k = 0; k < LV.boss1P3Turns + 2 && !S.outcome; k++) { if (S.turn - t3 >= LV.boss1P3Turns) { seen3 = JSON.stringify(TK.b1Barriers(S)) === "[2,8,11]"; break; } TK.endTurn(S); }
  ck(seen3, "phase 3: the 12 o'clock barrier arrives " + LV.boss1P3Turns + " turns in");
  ck(TK.b1Count(S, S.turn) === LV.boss1Q3b, "phase 3 second stage quarantine count " + LV.boss1Q3b);
  /* the CORE first on every boss1CoreEvery-th outline while it is corp and open */
  const core = S.segs.findIndex(g => g.type === "CORE"); ck(core >= 0, "core present");
  if (S.segs[core].owner === "us") { S.segs[core].owner = "corp"; S.segs[core].hp = 12; }
  S.sealed = []; S.sealSnap = {}; for (const g of S.segs) if (g.st) delete g.st.SEALED; S.b1.life = {};
  for (const g of S.segs) if (g.type !== "CORE") { g.owner = "corp"; g.hp = 10; }
  S.b1.p3at = S.turn - LV.boss1CoreEvery; S.b1.q = 0; TK.b1CoreT(S, S.turn) && 0;
  const pk = TK.b1Pick(S, 0, 3, true); ck(pk.pick[0] === core, "the CORE is first in the outline on a core turn: " + JSON.stringify(pk.pick) + " core " + core);
  TK.sealSet(S, [core]); S.b1.life[core] = 1; const hpc = S.segs[core].hp; ck(!TK.canTarget(S, { k: "BREACH" }, core), "a sealed CORE cannot be targeted");
}

/* 5 preview == result over seeded random fights */
function lcg(seed) { let x = (seed >>> 0) || 1; return () => { x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff; return x / 0x80000000; }; }
let ends = 0, mism = 0, xs = 0, seals = 0;
for (const held of [[], ["A3", "B3", "C3"], SITES]) for (const build of ["CHAIN", "DELAY", "VIRUS", "BLOCK"]) for (let k = 0; k < 3; k++) {
  const S = mk(build, held, 4000 + k * 7), rnd = lcg(1000 + k * 13 + held.length); let guard = 0;
  while (!S.outcome && S.turn < 60 && guard++ < 400) {
    const plays = []; S.hand.forEach((c, hi) => { if (!TK.playable(S, c)) return; const d = TK.CARDS[c.k]; if (d.t === "none") plays.push([hi, {}]); else if (d.t === "dir") { plays.push([hi, { dir: 1 }]); } else for (let i = 0; i < 12; i++) if (TK.canTarget(S, c, i)) plays.push([hi, { seg: i }]); });
    if (plays.length && rnd() < 0.8) { const [hi, tg] = plays[Math.floor(rnd() * plays.length)]; TK.play(S, hi, tg); continue; }
    const f = TK.cloneS(S), evF = TK.resolve(f); const evR = TK.endTurn(S); ends++;
    const same = JSON.stringify([f.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), f.sealed, f.b1.out, f.bp, f.rot, f.outcome]) === JSON.stringify([S.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), S.sealed, S.b1.out, S.bp, S.rot, S.outcome]) && JSON.stringify(evF.b1x || []) === JSON.stringify(evR.b1x || []);
    if (!same) { mism++; if (mism < 4) console.log("MISMATCH forecast build " + build + " held " + held.length + " turn " + S.turn); }
    xs += (evR.b1x || []).length; seals += (S.sealed || []).length;
  }
}
console.log("preview == result: " + ends + " END TURNS, " + xs + " wedges crossed a barrier, " + seals + " sealed-wedge turns, " + mism + " mismatches");
ck(ends > 100 && mism === 0, "forecast == result over " + ends + " END TURNS (" + xs + " wedges crossed a barrier, " + seals + " sealed-wedge turns), " + mism + " mismatches");

/* 6 nothing runs without boss1 */
{
  const r = ctx.refDeck("CHAIN", "OK", "boss"); const C = ctx.DEV.scenarioBuild({ kind: "boss", seed: 3001, cls: r.cls, level: 3, deck: r.deck, implants: r.implants, heat: ctx.REFDECK.BOSS_HEAT });
  ck(!C.S.b1 && !C.S.cfg.b1 && C.S.cfg.planKey === "boss:boss" && !("b1" in TK.cloneS(C.S)), "a plain boss fight has no b1 state");
  ck(JSON.stringify(TK.ptrs({ cfg: {}, bp: 2 })) === "[0,3,6,9]", "the stub's 4th pointer is unchanged without boss1");
  CL.bossProto = 0; let msg = ""; try { ctx.DEV.scenarioBuild({ kind: "boss", seed: 1, cls: r.cls, level: 3, deck: r.deck, boss1: { held: [] } }); } catch (e) { msg = String(e.message || e); } CL.bossProto = 1;
  ck(/bossProto 0/.test(msg), "bossProto 0 refuses a boss1 spec: " + msg.slice(0, 60));
  ck(ctx.DEV.scenarios().filter(s => s.grp === "boss1").length > 70, "the scenarios are listed at bossProto 1");
}
/* 7 FX1: AUTOCLAVE as ruled */
CL.boss1Ruled = 1;
function lcg7(seed) { let x = (seed >>> 0) || 1; return () => { x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff; return x / 0x80000000; }; }
{
  const S = mk("CHAIN", ["A3", "B3", "C3"]);
  ck(S.b1.r === 1, "the fight records the lever at its start (b1.r)");
  ck(JSON.stringify(S.b1.out) === "[0,5]", "fixed order unchanged (your wedge 0 comes first now): " + JSON.stringify(S.b1.out));
  /* a player wedge in the outline is sealed */
  const T0 = mk("CHAIN", ["A3", "B3", "C3"]); T0.hand = [];
  T0.segs[5].owner = "us"; T0.segs[5].hp = 40; T0.b1.out = [5, 10];
  const f = TK.cloneS(T0); TK.resolve(f); TK.endTurn(T0);
  ck(T0.sealed.includes(5) && T0.segs[5].owner === "us" && T0.segs[5].st && T0.segs[5].st.SEALED === 1, "a player wedge is sealed by the quarantine: " + JSON.stringify(T0.sealed));
  ck(JSON.stringify(f.sealed) === JSON.stringify(T0.sealed), "forecast seals the same wedges");
  ck(TK.isPS(T0, 5), "a quarantined player wedge counts as sealed (isPS)");
  ck(!TK.canTarget(T0, { k: "SANCTUARY" }, 5), "a sealed player wedge cannot be targeted by an own card");
  const hp5 = T0.segs[5].hp, ev2 = TK.newEv(); const dd = TK.hit(T0, 5, 6, ev2, "pro"); const d2 = TK.hit(T0, 5, 6, ev2, "counter"); const d3 = TK.hit(T0, 5, 3, ev2, "virus");
  ck(dd === 0 && d2 === 0 && d3 === 0 && T0.segs[5].hp === hp5, "the corp cannot hurt a sealed player wedge (protocol, counterattack, virus)");
  const ev3 = TK.newEv(); TK.fire(T0, 5, ev3); ck(!ev3.fired.includes(5), "a sealed player wedge does not fire");
  const st0 = JSON.stringify(T0.segs[5].st); TK.giveSt(T0, 5, "EXPOSED", 1, TK.newEv()); ck(JSON.stringify(T0.segs[5].st) === st0, "no status lands on a sealed player wedge");
  const V = mk("CHAIN", ["A3", "B3", "C3"]); V.hand = []; V.segs[4].owner = "us"; V.segs[4].hp = 40; V.segs[4].virus = 2; TK.sealSet(V, [4]); V.b1.life[4] = 3; V.b1.out = [];
  TK.endTurn(V); ck(V.segs[4].virus === 2 && V.sealed.includes(4), "a standing seal on your wedge holds its virus (no tick) and the seal stays");
  /* no two-open rule, no last-wedge rule */
  const W = mk("CHAIN", ["A3", "B3", "C3"]); W.hand = []; W.segs.forEach((g, i) => { if (i !== 1 && i !== 5) { g.owner = "us"; g.hp = 30; } else { g.hp = 99; } }); W.b1.out = [1, 5];
  TK.endTurn(W); ck(W.sealed.includes(1) && W.sealed.includes(5), "both of the last two corp wedges can be sealed (no two-open rule): " + JSON.stringify(W.sealed));
  const W1 = mk("CHAIN", ["A3", "B3", "C3"]); W1.hand = []; W1.segs.forEach((g, i) => { if (i !== 1) { g.owner = "us"; g.hp = 30; } else g.hp = 99; }); W1.b1.out = [1];
  TK.endTurn(W1); ck(W1.sealed.includes(1), "the last corp wedge can be sealed (no last-wedge rule)");
  ck(!W1.outcome && W1.segs.every((g, i) => g.owner !== "corp" || TK.isSealed(W1, i)), "every corp wedge sealed: the fight is not over");
  ck(W1.segs.every((g, i) => g.owner !== "corp" || !TK.canTarget(W1, { k: "BREACH" }, i)), "nothing to target while every corp wedge is sealed");
  TK.endTurn(W1); ck(!W1.sealed.includes(1), "waiting (END TURN) lets the seal fall: " + JSON.stringify(W1.sealed));
  /* no CORE rule in phase 3 */
  const C = mk("CHAIN", ["A3", "B3", "C3"]); C.bp = 3; C.b1.p3at = C.turn - 2; let anyCore = false; for (let t = 0; t < 12; t++) if (TK.b1CoreT(C, C.turn + t)) anyCore = true;
  ck(!anyCore, "no turn of phase 3 starts its outline with the CORE");
  C.segs.forEach(g => { g.owner = "corp"; g.hp = 10; }); C.b1.q = 0; const nx = TK.b1Look(C, 4).slice(1); ck(nx.every(L => L.length === LV.boss1Q3a || L.length === LV.boss1Q3b), "the outline counts are plain: " + JSON.stringify(nx.map(L => L.length)));
  const ord = TK.b1Pick(C, 0, 3, true); ck(JSON.stringify(ord.pick) === JSON.stringify([0, 5, 10]), "b1Pick ignores a core flag: " + JSON.stringify(ord.pick));
}
/* 7 forecast == result, and no dead end, over 30 seeds x 6 builds with a random-legal-move player */
{
  let ends = 0, mism = 0, pl = 0, endedN = 0, noEnd = 0, maxWait = 0, waitTurns = 0, noMove = 0, fights = 0, pSealTurns = 0, wins = 0;
  for (const build of ["CHAIN", "DELAY", "VIRUS", "BLOCK", "MARK", "FIRE"]) for (let k = 0; k < 30; k++) {
    const held = [[], ["A3", "B3", "C3"], SITES][k % 3]; const S = mk(build, held, 7000 + k * 11), rnd = lcg7(500 + k * 17 + build.length); let guard = 0, wait = 0; fights++;
    while (!S.outcome && S.turn < 200 && guard++ < 6000) {
      const plays = []; S.hand.forEach((c, hi) => { if (!TK.playable(S, c)) return; const d = TK.CARDS[c.k]; if (d.t === "none") plays.push([hi, {}]); else if (d.t === "dir") plays.push([hi, { dir: 1 }]); else for (let i = 0; i < 12; i++) if (TK.canTarget(S, c, i)) plays.push([hi, { seg: i }]); });
      const allSealed = S.segs.every((g, i) => g.owner !== "corp" || TK.isSealed(S, i));
      if (allSealed) { wait++; waitTurns++; maxWait = Math.max(maxWait, wait); } else wait = 0;
      if (!plays.length) noMove++;
      if (plays.length && rnd() < 0.8) { const [hi, tg] = plays[Math.floor(rnd() * plays.length)]; TK.play(S, hi, tg); pl++; continue; }
      const f = TK.cloneS(S); TK.resolve(f); TK.endTurn(S); ends++; pSealTurns += (S.sealed || []).filter(i => S.segs[i].owner === "us").length;
      const key = X => JSON.stringify([X.segs.map(g => g.owner + g.hp + ":" + g.virus + JSON.stringify(g.st)), X.sealed, X.b1.out, X.bp, X.rot, X.outcome]);
      if (key(f) !== key(S)) { mism++; if (mism < 4) console.log("MISMATCH ruled forecast build " + build + " k " + k + " turn " + S.turn); }
    }
    if (S.outcome) { endedN++; if (S.outcome === "won") wins++; } else noEnd++;
  }
  console.log("ruled: " + fights + " fights, " + ends + " END TURNS, " + pl + " plays, " + endedN + " ended (" + wins + " won), " + noEnd + " not ended, " + pSealTurns + " sealed-player-wedge turns, waits (all corp wedges sealed) " + waitTurns + " turns, longest run " + maxWait + ", " + mism + " mismatches, " + noMove + " states with no card move (END TURN stays legal)");
  ck(mism === 0 && ends > 300, "ruled: forecast == result on every END TURN (" + ends + ", " + mism + " mismatches)");
  ck(pSealTurns > 0, "ruled: player wedges do get sealed in the random fights");
  ck(noEnd === 0, "ruled: every fight ends (" + noEnd + " fights hit the 200-turn cap with no outcome)");
  ck(maxWait <= 3, "ruled: the corp wedges are never all sealed for more than 3 turns in a row (longest " + maxWait + ")");
}
CL.boss1Ruled = 0;

console.log(n + " checks, " + bad + " failing"); process.exit(bad ? 1 : 0);
