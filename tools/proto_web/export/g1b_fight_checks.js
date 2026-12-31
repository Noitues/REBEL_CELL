/* G1b fight checks (v68-2, lever wheel2): the talents of the runner's wheel in the real fight engine. Required by g1_fixture.js (module.exports = function(X, ck)).
   A / B tests: the same fight (same seed, same constructed wedges and hand) with the wheel under test (A) and with no wheel (B); the difference is the talent. */
"use strict";
module.exports = function (X, ck) {
  const TK = X.TK, LV = TK.LV;
  const C = X.newCampaign(7); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[0])) X.doMove0(C, m);
  const op0 = C.crew[0], node = { type: "fight", tier: 1, arch: "bunker", pv: "" };
  const W = (core, seg) => ({ core: core || "", seg: Array.from({ length: 9 }, (_, i) => (seg && seg[i]) || ""), w2: 1 });
  /** a fight on the page's own cfg path (streetCfg) with the wheel w (null = none); wedges, hand, energy and seed set by o */
  function fight(w, o) {
    o = o || {}; const op = { ...op0 }; if (w) { op.wheel = w; op.tal = [w.core, ...w.seg].filter(x => x) } else { delete op.wheel; op.tal = [] }
    const cfg = X.streetCfg(C, node, op, 20, 20); if (o.cfg) Object.assign(cfg, o.cfg);
    const S = TK.newFight(cfg, o.seed || 3, op.deck.map(c => ({ ...c })));
    if (!o.keepEn) S.en = o.en || 9; if (!o.keepHand) S.hand = (o.hand || []).map((k, i) => ({ k, id: 900 + i, up: (o.up && o.up[i]) | 0 })); if (!o.keepHand) { S.draw = []; S.discard = [] }
    for (let i = 0; i < S.segs.length; i++) { const sp = (o.segs && o.segs[i]) || (i === 0 ? { owner: "us", hp: 3 } : { owner: "corp", hp: o.hp || 20, type: "NODE" }); S.segs[i] = { owner: sp.owner, type: sp.type || S.segs[i].type, hp: sp.hp, virus: 0, st: {} } }
    if (o.mod) o.mod(S); return S;
  }
  const ours = (...ix) => { const o = {}; for (const i of ix) o[i] = { owner: "us", hp: 3 }; return o };
  const diff = (wA, o, act, read, wB) => { const A = fight(wA, o), B = fight(wB || null, o); act(A); act(B); return read(A) - read(B) };
  const play = (S, hi, seg) => TK.play(S, hi, { seg });
  const hpOf = i => S => S.segs[i].hp;
  const T = (m, c) => ck(c, "netrun: " + m);
  const bd = LV.bombDmg;
  /* ---------- the 12 signatures ---------- */
  /* CLOSE QUARTERS */
  T("CQB +2 to a wedge touching yours", diff(W("CQB"), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -2);
  T("CQB EXTRA MAG +1", diff(W("CQB", ["SHOT"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -3);
  T("CQB: no bonus on a wedge two away (LONG SHOT lets the payload reach it)", diff(W("CQB", ["SCOPE"]), { hand: ["BREACH"] }, S => play(S, 0, 2), hpOf(2), W("", ["SCOPE"])) === 0);
  T("CQB LONG ARM: reach 2 gives the bonus two away", diff(W("CQB", ["SCOPE", "REACH"]), { hand: ["BREACH"] }, S => play(S, 0, 2), hpOf(2), W("", ["SCOPE"])) === -2);
  T("CQB CROSS-TRAINED: half (1)", diff(W("W_DEADSHOT", ["CT_CQB"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -1);
  /* SHRAPNEL */
  const bomb = S => { play(S, 0, 5); for (let k = 0; k < 4 && S.charges.length; k++) TK.endTurn(S) };
  const nb2 = S => S.segs[4].hp + S.segs[6].hp;
  { const h = Math.ceil(bd / 2), o = { hand: ["TIMEBOMB"], hp: 40, cfg: { counter: 0 }, mod: S => { S.cs = {} } };
    T("SHRAPNEL: both neighbors of the target take half the charge (" + h + " each)", diff(W("SHRAPNEL"), o, bomb, nb2) === -2 * h);
    T("SHRAPNEL EXTRA MAG +1 each", diff(W("SHRAPNEL", ["SHOT"]), o, bomb, nb2) === -2 * (h + 1));
    T("SHRAPNEL CROSS-TRAINED: half again", diff(W("HAGGLE", ["CT_SHRAPNEL"]), o, bomb, nb2) === -2 * Math.ceil(bd / 4));
    T("SHRAPNEL LONG ARM: two wedges each side", diff(W("SHRAPNEL", ["REACH"]), o, bomb, S => S.segs[3].hp + S.segs[7].hp) === -2 * h) }
  /* WRECKER */
  T("WRECKER: the first payload of turn 1 is played twice", diff(W("W_WRECK"), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -3);
  T("WRECKER EXTRA MAG: three times", diff(W("W_WRECK", ["SHOT"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -6);
  T("WRECKER: only the first payload", diff(W("W_WRECK"), { hand: ["BREACH", "BREACH"] }, S => { play(S, 0, 1); play(S, 0, 1) }, hpOf(1)) === -3);
  T("WRECKER CROSS-TRAINED: half of twice = once, no change", diff(W("HAGGLE", ["CT_W_WRECK"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === 0);
  /* STATIC BURST */
  T("STATIC BURST: a wedge you disable takes 2", diff(W("STATIC"), { hand: ["SCRAMBLE"] }, S => play(S, 0, 3), hpOf(3)) === -2);
  T("STATIC BURST EXTRA MAG +1", diff(W("STATIC", ["SHOT"]), { hand: ["SCRAMBLE"] }, S => play(S, 0, 3), hpOf(3)) === -3);
  T("STATIC BURST CROSS-TRAINED: 1", diff(W("HAGGLE", ["CT_STATIC"]), { hand: ["SCRAMBLE"] }, S => play(S, 0, 3), hpOf(3)) === -1);
  T("STATIC BURST ignores the shield", diff(W("STATIC"), { hand: ["SCRAMBLE"], segs: { 4: { owner: "corp", hp: 20, type: "FIREWALL" } } }, S => play(S, 0, 3), hpOf(3)) === -2);
  /* SWARM TACTICS */
  { const mk = S => { S.marks = { 1: 1, 3: 1, 7: 1 } }, rd = S => S.segs[3].hp + S.segs[7].hp;
    T("SWARM TACTICS: a hit on a MARKED wedge hits every other MARKED wedge for 1", diff(W("SWARMTAC"), { hand: ["BREACH"], mod: mk }, S => play(S, 0, 1), rd) === -2);
    T("SWARM TACTICS: target not marked, no spread", diff(W("SWARMTAC"), { hand: ["BREACH"], mod: S => { S.marks = { 3: 1, 7: 1 } } }, S => play(S, 0, 1), rd) === 0);
    T("SWARM TACTICS EXTRA MAG: 2 each", diff(W("SWARMTAC", ["SHOT"]), { hand: ["BREACH"], mod: mk }, S => play(S, 0, 1), rd) === -4) }
  /* GHOST */
  { const gh = S => { play(S, 0, 1); TK.endTurn(S) }, o = { hand: ["SCRAMBLE"], cfg: { counter: 1 }, segs: { 0: { owner: "us", hp: 9 }, 1: { owner: "corp", hp: 20, type: "NODE" } } };
    T("GHOST: a disabled wedge cannot counterattack", diff(W("W_GHOST"), o, gh, hpOf(0)) === 1);
    T("GHOST CROSS-TRAINED holds the counterattack rule", diff(W("HAGGLE", ["CT_W_GHOST"]), o, gh, hpOf(0)) === 1) }
  /* RANGE FINDER and LONG SHOT */
  { const tg = (w, i) => { const S = fight(w, { hand: ["BREACH"] }); return TK.canTarget(S, S.hand[0], i) };
    T("RANGE FINDER: any corp wedge can be targeted", tg(W("RANGEFINDER"), 6) && !tg(null, 6));
    T("RANGE FINDER CROSS-TRAINED: within 2 (half the reach)", tg(W("HAGGLE", ["CT_RANGEFINDER"]), 2) && !tg(W("HAGGLE", ["CT_RANGEFINDER"]), 3));
    T("LONG SHOT (major): one wedge further", tg(W("CQB", ["SCOPE"]), 2) && !tg(W("CQB", ["SCOPE"]), 3)) }
  /* VETERAN HANDS */
  T("VETERAN HANDS: +1 per upgrade (up 1)", diff(W("VETHANDS"), { hand: ["BREACH"], up: [1] }, S => play(S, 0, 1), hpOf(1)) === -1);
  T("VETERAN HANDS: +2 at two upgrades", diff(W("VETHANDS"), { hand: ["BREACH"], up: [2] }, S => play(S, 0, 1), hpOf(1)) === -2);
  T("VETERAN HANDS: nothing without an upgrade", diff(W("VETHANDS"), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === 0);
  /* DEADSHOT / EXECUTIONER */
  { const own = (w, hp0) => { const S = fight(w, { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: hp0, type: "NODE" } } }); play(S, 0, 1); return S.segs[1].owner };
    T("DEADSHOT: a hit that leaves 2 or less takes the wedge (5 - 3 = 2)", own(W("W_DEADSHOT"), 5) === "us" && own(null, 5) === "corp" && own(W("W_DEADSHOT"), 6) === "corp");
    T("DEADSHOT EXTRA MAG: threshold 3", own(W("W_DEADSHOT", ["SHOT"]), 6) === "us");
    T("DEADSHOT CROSS-TRAINED: threshold 1", own(W("HAGGLE", ["CT_W_DEADSHOT"]), 4) === "us" && own(W("HAGGLE", ["CT_W_DEADSHOT"]), 5) === "corp");
    T("EXECUTIONER: 2 or less", own(W("", ["EXEC"]), 5) === "us" && own(W("", ["EXEC"]), 6) === "corp");
    T("EXECUTIONER + DEADSHOT: threshold 3", own(W("W_DEADSHOT", ["EXEC"]), 6) === "us" && own(W("W_DEADSHOT", ["EXEC"]), 7) === "corp") }
  /* OVERSEER */
  { const pw = Object.keys(TK.CARDS).filter(k => TK.CARDS[k].kd === "POWER" && !TK.CARDS[k].uniq && TK.CARDS[k].cost > 0).sort(); const p0 = pw[0], p1 = pw[1];
    const cst = (w, n) => { const S = fight(w, { hand: [p0, p1], en: 20 }); if (n) TK.play(S, 0, {}); return TK.cardCost(S, S.hand[0]) };
    T("OVERSEER: the first POWER payload costs 0", cst(W("OVERSEER"), 0) === 0 && cst(null, 0) === TK.CARDS[p0].cost);
    T("OVERSEER: only the first", cst(W("OVERSEER"), 1) === TK.CARDS[p1].cost);
    T("OVERSEER CROSS-TRAINED: 1 less", cst(W("HAGGLE", ["CT_OVERSEER"]), 0) === Math.max(0, TK.CARDS[p0].cost - 1));
    T("OVERSEER EXTRA MAG: the first two", (() => { const S = fight(W("OVERSEER", ["SHOT"]), { hand: [p0, p1], en: 20 }); const a = TK.cardCost(S, S.hand[0]); TK.play(S, 0, {}); return a === 0 && TK.cardCost(S, S.hand[0]) === 0 })()) }
  /* FOREMAN */
  { const gd = (w, t) => { const S = fight(w, { hand: ["GUARD"], segs: ours(0, 1, 2, 3, 4) }); play(S, 0, t); return [0, 1, 2, 3, 4].map(i => S.guard[i] | 0).join() };
    T("FOREMAN: GUARD also covers both neighbors", gd(W("W_FOREMAN"), 2) === "0,1,1,1,0" && gd(null, 2) === "0,0,1,0,0");
    T("FOREMAN LONG ARM: reach 2", gd(W("W_FOREMAN", ["REACH"]), 2) === "1,1,1,1,1");
    T("FOREMAN CROSS-TRAINED: quarter, at least 1", gd(W("HAGGLE", ["CT_W_FOREMAN"]), 2) === "0,1,1,1,0") }
  /* the core signature's tags */
  { const tag = (m, f) => { const S = fight(W("CQB", [m]), { hand: ["BREACH"] }); play(S, 0, 1); return f(S) };
    T("STAR POWER: what the signature hits is EXPOSED", tag("STAR", S => S.segs[1].st.EXPOSED > 0));
    T("TRACER: what the signature hits is MARKED", tag("W_TRACER", S => !!S.marks[1]));
    T("ACID: what the signature hits gets 1 virus", tag("W_ACID", S => S.segs[1].virus === 1));
    T("SPIKE: what the signature hits is WEAKENED", tag("W_SPIKE", S => S.segs[1].st.WEAKENED > 0));
    T("a tag minor does nothing for a signature with no hit (GHOST)", (() => { const S = fight(W("W_GHOST", ["STAR"]), { hand: ["BREACH"] }); play(S, 0, 1); return !(S.segs[1].st.EXPOSED > 0) })()) }

  /* ---------- majors ---------- */
  const calm = { cfg: { counter: 0 }, mod: S => { S.cs = {} } };
  { const acts = (w, i) => { const S = fight(w, { ...calm, hp: 20, segs: { ...ours(0) } }); S.rot = 3; const ev = TK.endTurn(S); return ev.acts.filter(a => a.side === "us" && a.i === i && /fires/.test(a.label)).length };
    T("QUICK DRAW: a pointer that lands on one of your wedges fires it one more time", acts(W("", ["QUICK"]), 0) === acts(null, 0) + 1) }
  { const S = fight(W("", ["COMBO"]), { hand: ["BREACH", "BREACH"], segs: { 1: { owner: "corp", hp: 3, type: "NODE" } } }), B = fight(null, { hand: ["BREACH", "BREACH"], segs: { 1: { owner: "corp", hp: 3, type: "NODE" } } });
    const a0 = TK.cardCost(S, S.hand[1]); play(S, 0, 1); play(B, 0, 1);
    T("CHAIN RUNNER: after you take a wedge, your next payload this turn costs 1 less", a0 === 1 && S.segs[1].owner === "us" && TK.cardCost(S, S.hand[0]) === TK.cardCost(B, B.hand[0]) - 1) }
  T("OVERRIDE: when a disable wears off a wedge, it takes 3", diff(W("", ["OVERRIDE"]), { ...calm, hand: ["SCRAMBLE"] }, S => { play(S, 0, 3); TK.endTurn(S) }, hpOf(3)) === -3);
  T("OVERRIDE + SIGNAL BOOST: it takes 3 when the carried disable wears off, not before", (() => { const S = fight(W("", ["OVERRIDE", "SIGNAL"]), { ...calm, hand: ["SCRAMBLE"] }), B = fight(W("", ["SIGNAL"]), { ...calm, hand: ["SCRAMBLE"] }); play(S, 0, 3); play(B, 0, 3); TK.endTurn(S); TK.endTurn(B); const a = S.segs[3].hp - B.segs[3].hp; TK.endTurn(S); TK.endTurn(B); return a === 0 && S.segs[3].hp - B.segs[3].hp === -3 })());
  T("OVERPENETRATION: each hit also deals 1 to the next wedge behind the target", diff(W("", ["PIERCE"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(2)) === -1);
  T("OVERPENETRATION: not toward your own territory", diff(W("", ["PIERCE"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(11)) === 0);
  T("AP ROUNDS: payload hits ignore a FIREWALL shield", diff(W("", ["AP"]), { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: 20, type: "NODE" }, 2: { owner: "corp", hp: 20, type: "FIREWALL" } } }, S => play(S, 0, 1), hpOf(1)) === -1);
  { const aoe = Object.keys(TK.CARDS).filter(k => TK.hasTag(k, "aoe") && TK.CARDS[k].t === "adj").sort()[0];
    T("RESONANCE: an area payload deals +1 per wedge it hits beyond the first (" + aoe + ")", (() => { const A = fight(W("", ["RESON"]), { hand: [aoe], hp: 20, ...{ mod: S => { S.cs = {} } } }), B = fight(null, { hand: [aoe], hp: 20, mod: S => { S.cs = {} } }); play(A, 0, 1); play(B, 0, 1); const n = B.segs.filter((g, i) => g.hp < 20 && i).length; const dA = A.segs.reduce((a, g) => a + g.hp, 0) - B.segs.reduce((a, g) => a + g.hp, 0); return n >= 2 && dA === -n * Math.min(3, n - 1) })()) }
  { const rd = w => { const S = fight(w, { cfg: { counter: 0 }, hand: ["GUARD"], hp: 20, segs: { 0: { owner: "us", hp: 5 }, 1: { owner: "corp", hp: 20, type: "RELAY" } }, mod: S => { S.cs = {}; for (const g of S.segs) if (g.owner === "corp") g.type = "RELAY" } }); play(S, 0, 0); TK.endTurn(S); return S.guard[0] | 0 };
    T("FORTIFIER: GUARD on the beachhead wedge does not wear off at END TURN", rd(W("", ["FORT"])) === 1 && rd(null) === 0) }
  T("SECOND HOLSTER: the chosen payload starts in the opening hand", [1, 2, 3, 4, 5].every(sd => { const S = fight(W("", ["HOLSTER"]), { keepHand: true, keepEn: true, seed: sd }); return S.hand.some(c => c.k === S.cfg.g1.holster) }));
  /* ---------- minors (the twelve that add to the operative) ---------- */
  T("HOLLOW POINTS: +1 to a wedge that already lost integrity this turn", diff(W("", ["DMG"]), { hand: ["BREACH"], mod: S => { S.dmgSeg = { 1: 2 } } }, S => play(S, 0, 1), hpOf(1)) === -1 && diff(W("", ["DMG"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === 0);
  T("EDGE: the first payload hit each turn deals +1 (only the first)", diff(W("", ["W_EDGE"]), { hand: ["BREACH", "BREACH"] }, S => { play(S, 0, 1); play(S, 0, 1) }, hpOf(1)) === -1);
  T("EDGE twice stacks", diff(W("", ["W_EDGE", "W_EDGE"]), { hand: ["BREACH"] }, S => play(S, 0, 1), hpOf(1)) === -2);
  T("TRIGGER: +1 energy on turn 1", (() => { const a = fight(W("", ["W_TRIGGER"]), { keepHand: true, keepEn: true }), b = fight(null, { keepHand: true, keepEn: true }); return a.en === b.en + 1 })());
  T("SIGNAL BOOST: a disable lasts one turn longer", (() => { const S = fight(W("", ["SIGNAL"]), { ...calm, hand: ["SCRAMBLE"] }), B = fight(null, { ...calm, hand: ["SCRAMBLE"] }); play(S, 0, 3); play(B, 0, 3); TK.endTurn(S); TK.endTurn(B); const a = S.scram.includes(3) && !B.scram.includes(3); TK.endTurn(S); return a && !S.scram.includes(3) })());
  T("SKEET: +2 to TURRET and NODE wedges", diff(W("", ["SKEET"]), { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: 20, type: "TURRET" } } }, S => play(S, 0, 1), hpOf(1)) === -2 && diff(W("", ["SKEET"]), { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: 20, type: "ICE" } } }, S => play(S, 0, 1), hpOf(1)) === 0);
  T("TANK BUSTER: +2 to FIREWALL wedges and any wedge with a shield", diff(W("", ["TANK"]), { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: 20, type: "FIREWALL" } } }, S => play(S, 0, 1), hpOf(1)) === -2 && diff(W("", ["TANK"]), { hand: ["BREACH"], segs: { 1: { owner: "corp", hp: 20, type: "ICE" }, 2: { owner: "corp", hp: 20, type: "FIREWALL" } } }, S => play(S, 0, 1), hpOf(1)) === -2);
  T("FUSE: delayed charges deal +1", diff(W("", ["W_FUSE"]), { hand: ["TIMEBOMB"], hp: 40, ...{ cfg: { counter: 0 }, mod: S => { S.cs = {} } } }, bomb, hpOf(5)) === -1);
  T("SANDBAG: 1 GUARD on each wedge when END TURN starts", diff(W("", ["W_SANDBAG"]), { cfg: { counter: 1 }, mod: S => { S.cs = {} }, segs: { 0: { owner: "us", hp: 9 } } }, S => TK.endTurn(S), hpOf(0)) > 0);
  T("PATCH: the GUARD you place is +1", diff(W("", ["W_PATCH"]), { hand: ["GUARD"] }, S => play(S, 0, 0), S => S.guard[0] | 0) === 1);
  T("RELAY: draw +1 on turn 1", (() => { const a = fight(W("", ["W_RELAY"]), { keepHand: true, keepEn: true }), b = fight(null, { keepHand: true, keepEn: true }); return a.hand.length === b.hand.length + 1 })());
  T("RIG: start each fight with +1 PLATING", (() => { const a = fight(W("", ["W_RIG"]), { keepHand: true }), b = fight(null, { keepHand: true }); return (a.rs.PLATING | 0) === (b.rs.PLATING | 0) + 1 })());

  /* ---------- forecast = result: every END TURN of 200 random fights with random full wheels ---------- */
  { const G1 = X.AM.WH.g1, SIGS = G1.sigs; let r = 0x9e3779b9; const rnd = () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296 }, pk = a => a[Math.floor(rnd() * a.length)];
    const MAJ = Object.keys(G1.T).filter(k => G1.T[k].k === "MAJOR").sort(), MIN = Object.keys(G1.T).filter(k => G1.T[k].k === "MINOR").sort();
    const cards = Object.keys(TK.CARDS).filter(k => ["common", "uncommon", "rare"].includes(TK.CARDS[k].r) && !TK.CARDS[k].junk).sort();
    const archs = Object.keys(TK.ARCHS).filter(k => k !== "boss").sort();
    const snap = S => JSON.stringify([S.segs, S.rhp, Object.fromEntries(Object.entries(S.rs).filter(([k]) => k !== "THROTTLED" && k !== "JAMMED")), S.cs, S.charges, S.marks, S.scram, S.outcome, S.g1sx, S.guard]);
    let ends = 0, bad = 0, thrown = 0, played = 0, fights = 0, usedFx = {};
    for (let n = 0; n < 200; n++) {
      const w = { core: pk(SIGS), seg: [...Array(3)].map(() => pk(MAJ)).concat([...Array(6)].map(() => pk(MIN))), w2: 1 };
      const op = { ...op0, wheel: w, tal: [w.core, ...w.seg] }; op.deck = op0.deck.map(c => ({ ...c })).concat([...Array(8)].map((_, i) => ({ k: pk(cards), id: 700 + i, up: rnd() < 0.4 ? 1 : 0 })));
      const nd = { type: "fight", tier: 1 + Math.floor(rnd() * 4), arch: pk(archs), pv: "" };
      let S; try { const cfg = X.streetCfg(C, nd, op, 20, 20); S = TK.newFight(cfg, 11 + n, op.deck.map(c => ({ ...c }))) } catch (e) { thrown++; console.log("THROW start", n, String(e.stack).split("\n").slice(0, 3).join(" | ")); continue }
      fights++; for (const id of [w.core, ...w.seg]) usedFx[id] = 1;
      for (let turn = 0; turn < 7 && !S.outcome; turn++) {
        try {
          for (let k = 0; k < 8 && !S.outcome; k++) {
            const ok = []; S.hand.forEach((c, hi) => { const d = TK.CARDS[c.k]; if (!TK.playable(S, c)) return; if (["adj", "ours", "corp", "corpv"].includes(d.t)) { for (let i = 0; i < S.segs.length; i++) if (TK.canTarget(S, c, i)) ok.push([hi, { seg: i }]) } else if (d.t === "dir") { ok.push([hi, { dir: 1 }]); ok.push([hi, { dir: -1 }]) } else ok.push([hi, {}]) });
            if (!ok.length || rnd() < 0.15) break; const [hi, tg] = pk(ok); if (TK.play(S, hi, tg)) played++;
          }
          if (S.outcome) break;
          const f1 = TK.cloneS(S), f2 = structuredClone(S); TK.resolve(f1); TK.resolve(f2);
          if (snap(f1) !== snap(f2)) { bad++; if (bad < 4) console.log("clone differs from a deep copy, fight", n, "turn", turn) }
          TK.endTurn(S); ends++;
          if (snap(f1) !== snap(S)) { bad++; if (bad < 4) { const a = JSON.parse(snap(f1)), b = JSON.parse(snap(S)); const names = ["segs", "rhp", "rs", "cs", "charges", "marks", "scram", "outcome", "g1sx", "guard"]; console.log("forecast differs from the result, fight", n, "turn", turn, w.core, w.seg.join(), "fields:", names.filter((_, i) => JSON.stringify(a[i]) !== JSON.stringify(b[i])).join()) } }
        } catch (e) { thrown++; console.log("THROW", n, turn, String(e.stack).split("\n").slice(0, 3).join(" | ")); break }
      }
    }
    T("forecast = result on every END TURN of 200 random fights with random full wheels (" + fights + " fights, " + ends + " END TURNs, " + played + " plays, " + bad + " differ)", bad === 0 && ends > 600);
    T("no throws in the random fights (" + thrown + ")", thrown === 0);
    T("the random wheels used every signature and every minor", SIGS.every(s => usedFx[s]) && MIN.every(m => usedFx[m]));
  }

  /* ---------- the active list (step 5), HAGGLER (street), HEADHUNTER / TILL (credits), PACK RAT ---------- */
  { const lst = (core, seg) => { const op = { ...op0, wheel: W(core, seg) }; op.tal = [core, ...(seg || [])].filter(x => x); return X.g1FightList(op) };
    const ids = L => L.map(e => e.id).join();
    T("active list: the core signature and each sticker that acts in a fight, name + line", ids(lst("CQB", ["QUICK", "SHOT"])) === "CQB,QUICK,SHOT" && lst("CQB", ["QUICK"]).every(e => e.n && e.line && e.raid));
    T("active list: a tag minor under a signature that hits nothing is not listed (GHOST + STAR POWER)", ids(lst("W_GHOST", ["STAR"])) === "W_GHOST");
    T("active list: CROSS-TRAINED WRECKER rounds to no effect and is not listed; CROSS-TRAINED CQB is", ids(lst("HAGGLE", ["CT_W_WRECK"])) === "" && ids(lst("HAGGLE", ["CT_CQB"])) === "CT_CQB");
    T("active list: STAR POWER under CQB is listed", ids(lst("CQB", ["STAR"])) === "CQB,STAR");
    T("active list: nothing on the wheel, nothing listed", lst("", []).length === 0);
    /* every listed sticker is in force: each one changes something the fight engine reads (cfg.g1 field or cfg change) */
    const allOk = ["CQB", "SHRAPNEL", "W_WRECK", "STATIC", "SWARMTAC", "W_GHOST", "RANGEFINDER", "VETHANDS", "W_DEADSHOT", "OVERSEER", "W_FOREMAN"].every(sg => { const L = lst(sg, ["QUICK", "COMBO", "EXEC", "OVERRIDE", "PIERCE", "SCOPE", "AP", "RESON", "FORT"]); return L.length >= 9 });
    T("active list: the nine majors that act in a fight are listed under every signature", allOk) }
  { const op = { ...op0, wheel: W("HAGGLE", []) }; op.tal = ["HAGGLE"]; const idx = C.crew.indexOf(op0); const save = C.crew[idx]; C.crew[idx] = op; const run0 = C.run; C.run = { op: op.id };
    const p0 = X.hagOff(C), pr = X.remP(C, op), cp = X.cardP("BREACH"); op.wheel = W("HAGGLE", ["SHOT"]); const p1 = X.hagOff(C); op.wheel = W("HAGGLE", []); C.run = null; const pn = X.remP(C, op); C.run = run0; C.crew[idx] = save;
    T("HAGGLER: street purchases cost 2 less for this runner (removal " + pr + " vs " + pn + ", card " + cp + ")", p0 === 2 && pn - pr === 2 && p1 === 3);
    T("HAGGLER: no discount outside a street", pn === pr + 2) }
  { /* HEADHUNTER and TILL pay credits when the fight finishes (finishFight, street: unbanked credits) */
    const mkC = w => { const C2 = X.newCampaign(7); X.setCUR(C2); for (const m of X.CMA_BOT.startMoves(C2, X.CMA_BOT.PAIRS[0])) X.doMove0(C2, m); const o = C2.crew[0]; o.wheel = w; o.tal = [w.core, ...w.seg].filter(x => x); return { C2, o } };
    const { C2, o } = mkC(W("HAGGLE", ["HEAD", "W_TILL", "W_TILL"]));
    const cfg = X.streetCfg(C2, node, o, 20, 20); T("HEADHUNTER and TILL build into the fight cfg / wheel", cfg.g1.head === 3 && o.wheel.seg.filter(x => x === "W_TILL").length === 2);
    const S = TK.newFight(cfg, 3, o.deck.map(c => ({ ...c }))); S.hand = [{ k: "BREACH", id: 901, up: 0 }]; S.en = 9; for (let i = 0; i < 12; i++) S.segs[i] = i === 0 ? { owner: "us", hp: 3, type: "NODE", virus: 0, st: {} } : { owner: "corp", hp: 2, type: "NODE", virus: 0, st: {} };
    TK.play(S, 0, { seg: 1 }); T("HEADHUNTER: the first wedge you take in a fight pays 3 credits (once)", S.g1cr === 3 && (TK.play(S, S.hand.length ? 0 : -1, { seg: 11 }) || true) && S.g1cr === 3) }
};
