/* G1c checks (v68-3, lever wheel2): the raid lines of the majors and minors G1 left unbuilt, the raid "active from talents" list, the two pick moves
   (SECOND HOLSTER, MENDER), the bench majors after a netrun or raid. Required by g1_fixture.js (module.exports = function(X, ck)).
   A / B tests through the REAL raid engine (AM.resolveRound): the same raid with the sticker (A) and without it (B); the difference is the line. */
"use strict";
module.exports = function (X, ck) {
  const AM = X.AM, G = AM.WH.g1, T = (m, c) => ck(c, "G1c: " + m);
  /** one operative (Aa) on a spot, wheel2 wheel {core, seg}, its weapon(s), the units of round 1; o.lv = raid levers */
  function mk(o) {
    o = o || {};
    const s = AM.newState(7, { lv: { wheelRule: 1, wheel2: 1, TICKS: 8, ...(o.lv || {}) }, roster: [{ cs: "Aa", cls: o.cls || "GUNNER", traits: [], lv: 5, xp: 0, tal: [], offers: [], starters: [o.wk || "SMG"], sst: [o.st || 1], smod: [null] }] });
    const op = s.ops[0]; const sg = Array(9).fill(""); (o.seg || []).forEach((k, i) => { sg[i] = k });
    op.wheel = { core: o.core || "", seg: sg, w2: 1 }; op.tal = [op.wheel.core, ...sg].filter(x => x);
    op.spot = o.spot != null ? o.spot : 27; op.last = op.spot; s.hpPct = o.hp || 100;
    s.waves[0] = (o.units || ["T"]).map(k => ({ k, cut: false, lane: 1 }));
    if (o.lf != null) s.lf = [o.lf];
    for (const d of o.dev || []) s.dev.push({ id: s.did++, k: d.k, cell: d.cell, hp: d.hp != null ? d.hp : 8 });
    return s;
  }
  const run = s => { const c = structuredClone(s); const ev = AM.resolveRound(c); return { c, ev } };
  const hpLost = ev => ev.units.reduce((a, u) => a + (u.hp0 - u.hp), 0);
  const hitsOf = ev => ev.units.reduce((a, u) => a + Object.values(u.hits).reduce((x, y) => x + y, 0), 0);
  const ab = (a, b) => { const A = mk(a), B = mk({ ...a, seg: [], core: b && b.core !== undefined ? b.core : a.core, ...(b || {}) }); return { A, B, ra: run(A), rb: run(B) } };
  const listIds = (s, i) => G.raidList(s, s.ops[i || 0]).map(e => e.id);

  /* ---------- 1. QUICK DRAW: acts on tick 0, before the corp moves; the old extra tick-1 action is gone ---------- */
  { const x = ab({ seg: ["QUICK"], units: ["T", "T", "T", "T"], hp: 30 });
    const c = AM.opCalc(x.A, x.A.ops[0]).list[0], c0 = AM.opCalc(x.B, x.B.ops[0]).list[0];
    T("QUICK DRAW: the action is flagged quick and the old extra tick-1 action is gone", c.quick === true && !c0.quick && (c.t1extra | 0) === (c0.t1extra | 0));
    T("QUICK DRAW: A kills on tick 0 (B cannot)", x.ra.ev.kills.some(k => k.tick === 0) && !x.rb.ev.kills.some(k => k.tick === 0));
    T("QUICK DRAW: a unit killed on tick 0 never moved (before the corp moves)", x.ra.ev.units.filter(u => u.kill && u.kill.tick === 0).every(u => u.end === u.start));
    T("QUICK DRAW: it is one more action: every kill comes one tick earlier than without it (" + x.ra.ev.kills.map(k => k.tick) + " vs " + x.rb.ev.kills.map(k => k.tick) + ")", x.ra.ev.kills.length === x.rb.ev.kills.length && x.ra.ev.kills.every((k, i) => k.tick === x.rb.ev.kills[i].tick - 1));
    T("QUICK DRAW: a jam weapon acts on tick 0 too", (() => { const q = ab({ seg: ["QUICK"], cls: "HACKER", wk: "JAMMER", units: ["T", "T"], hp: 400 }); return q.ra.ev.frames[0].units.some(u => /J/.test(u.st)) || q.ra.ev.units.some(u => u.jt > 0) })());
    T("QUICK DRAW: the active list names it only when it acts", listIds(x.A).join() === "QUICK" && listIds(x.B).length === 0); }

  /* ---------- 2. CHAIN RUNNER: a kill buys one more shot at once; the extra shot buys none ---------- */
  { const x = ab({ seg: ["COMBO"], wk: "RAIL", units: ["T", "T", "T", "T"], hp: 5 });
    const kt = ev => { const m = {}; for (const k of ev.kills) m[k.tick] = (m[k.tick] || 0) + 1; return m };
    const a = kt(x.ra.ev), b = kt(x.rb.ev);
    T("CHAIN RUNNER: one shot a tick kills one unit without it, two with it (" + JSON.stringify(a) + " vs " + JSON.stringify(b) + ")", Object.keys(b).length > 0 && Object.values(b).every(n => n === 1) && Object.values(a).some(n => n === 2));
    T("CHAIN RUNNER cannot loop: never more than twice the base shots in one tick, four units, one RAIL shot", Object.values(a).every(n => n <= 2));
    const y = ab({ seg: ["COMBO"], wk: "SMG", units: ["T", "T", "T", "T", "T", "T", "T", "T"], hp: 5 }), ka = kt(y.ra.ev);
    T("CHAIN RUNNER cannot loop: SMG (3 shots) kills at most 6 a tick even against 8 weak units (" + JSON.stringify(ka) + ")", Object.values(ka).every(n => n <= 6) && Object.keys(ka).length > 0);
    const z = ab({ seg: ["COMBO"], wk: "RAIL", units: ["T", "T"], hp: 3000 });
    T("CHAIN RUNNER: no kill, no extra shot", hitsOf(z.ra.ev) === hitsOf(z.rb.ev));
    T("CHAIN RUNNER: the active list names it only when the weapon can shoot", listIds(x.A).join() === "COMBO"); }

  /* ---------- 3. OVERRIDE: a jam that wears off takes 3 ---------- */
  { const x = ab({ seg: ["OVERRIDE"], cls: "HACKER", wk: "JAMMER", units: ["T", "T", "T"], hp: 400 });
    const wears = e => e.units.reduce((a, u) => a + u.jt, 0), d = hpLost(x.ra.ev) - hpLost(x.rb.ev), jammed = wears(x.ra.ev);
    T("OVERRIDE: each jam that wore off took " + AM.LVDEF.g1OvrDmg + " (" + jammed + " wear-offs, " + d + " damage)", jammed > 0 && d === jammed * AM.LVDEF.g1OvrDmg);
    T("OVERRIDE: the damage ignores armor", (() => { const y = ab({ seg: ["OVERRIDE"], cls: "HACKER", wk: "JAMMER", units: ["R", "R"], hp: 400 }); const j = y.ra.ev.units.reduce((a, u) => a + u.jt, 0); return j > 0 && hpLost(y.ra.ev) - hpLost(y.rb.ev) === j * AM.LVDEF.g1OvrDmg })());
    T("OVERRIDE: no jam, no damage (an SMG operative)", (() => { const y = ab({ seg: ["OVERRIDE"], units: ["T"], hp: 400 }); return hpLost(y.ra.ev) === hpLost(y.rb.ev) })());
    T("OVERRIDE: the active list names it", listIds(x.A).join() === "OVERRIDE"); }

  /* ---------- 4. FORTIFIER: a barricade next to it cannot be broken in round 1 ---------- */
  { const dev = [{ k: "BARRICADE", cell: 37, hp: 2 }], un = ["T", "T", "T", "T", "T", "T"];
    const x = ab({ seg: ["FORT"], units: un, hp: 400, dev });
    const wA = x.ra.ev.walls.find(w => w.cell === 37), wB = x.rb.ev.walls.find(w => w.cell === 37);
    T("FORTIFIER: without it the barricade breaks in round 1", wB && wB.broke && wB.hp === 0);
    T("FORTIFIER: with it the barricade stops at " + AM.LVDEF.g1FortFloor + " integrity in round 1 and its device survives", wA && !wA.broke && wA.hp === AM.LVDEF.g1FortFloor && x.ra.c.dev.some(d => d.k === "BARRICADE" && d.hp === AM.LVDEF.g1FortFloor));
    const far = ab({ seg: ["FORT"], units: un, hp: 400, dev: [{ k: "BARRICADE", cell: 38, hp: 2 }] }); const wf = far.ra.ev.walls.find(w => w.cell === 38);
    T("FORTIFIER: a barricade two cells away is not protected", wf && wf.broke);
    const r2 = mk({ seg: ["FORT"], units: un, hp: 400, dev }); r2.round = 2; r2.waves[1] = un.map(k => ({ k, cut: false, lane: 1 })); const e2 = run(r2).ev.walls.find(w => w.cell === 37);
    T("FORTIFIER: in round 2 the barricade breaks", e2 && e2.broke);
    T("FORTIFIER: the active list names it only in round 1 with a barricade next to it", listIds(x.A).join() === "FORT" && listIds(r2).length === 0 && listIds(mk({ seg: ["FORT"] })).length === 0);
    const wk = ab({ seg: ["FORT"], units: ["W", "W", "W"], hp: 400, dev }); const ww = wk.ra.c.dev.find(d => d.k === "BARRICADE");
    T("FORTIFIER: a corp Wrecker cannot take it below the floor either", !ww || ww.hp >= AM.LVDEF.g1FortFloor); }

  /* ---------- 5. TRAINER: one more option on a Resupply roll, the setup shop and a level-up offer ---------- */
  { const lvA = { armoryRule: 1, resupplyOffers: 2 };
    const a = run(mk({ seg: ["TRAINER"], lv: lvA, units: ["T"] })).c, b = run(mk({ lv: lvA, units: ["T"] })).c, n = c => c.shop.length + c.dshop.length + c.mshop.length;
    T("TRAINER: the Resupply roll has one more option (" + n(a) + " vs " + n(b) + ")", n(a) === n(b) + AM.LVDEF.g1TrainerExtra);
    const a0 = run(mk({ seg: ["TRAINER"], units: ["T"] })).c, b0 = run(mk({ units: ["T"] })).c;
    T("TRAINER: the setup weapon shop has one more offer", a0.shop.length === b0.shop.length + AM.LVDEF.g1TrainerExtra);
    const o = mk({ seg: ["TRAINER"], core: "W_DEADSHOT" }); const offA = AM.WH.roll(o, o.ops[0]);
    const p = mk({ core: "W_DEADSHOT" }); const offB = AM.WH.roll(p, p.ops[0]);
    T("TRAINER: a level-up offer has one more option (" + offA.length + " vs " + offB.length + ")", offA.length === offB.length + AM.LVDEF.g1TrainerExtra);
    const bench = mk({ seg: ["TRAINER"] }); bench.ops[0].spot = null;
    T("TRAINER: a benched holder adds nothing", G.trainer(bench) === 0 && G.trainer(o) === AM.LVDEF.g1TrainerExtra);
    T("TRAINER: always on the active list while stationed", listIds(o).includes("TRAINER")); }

  /* ---------- 6. EDGE: the first hit of each round deals +1 ---------- */
  { const one = ab({ seg: ["W_EDGE"], wk: "RAIL", units: ["T"], hp: 3000 }), two = ab({ seg: ["W_EDGE", "", "", "W_EDGE"], wk: "RAIL", units: ["T"], hp: 3000 });
    T("EDGE: the round deals exactly +1 more (first hit only)", hpLost(one.ra.ev) - hpLost(one.rb.ev) === AM.LVDEF.g1EdgeDmg && hitsOf(one.ra.ev) === hitsOf(one.rb.ev));
    T("EDGE: twice on one wheel stacks (+2)", hpLost(two.ra.ev) - hpLost(two.rb.ev) === 2 * AM.LVDEF.g1EdgeDmg);
    const s = mk({ seg: ["W_EDGE"], units: ["T", "T"], hp: 400 }); const s2 = AM.newState(7, { lv: { wheelRule: 1, wheel2: 1, TICKS: 8 }, roster: [{ cs: "Aa", cls: "GUNNER", traits: [], lv: 5, xp: 0, tal: [], offers: [], starters: ["RAIL"], sst: [1], smod: [null] }, { cs: "Bb", cls: "GUNNER", traits: [], lv: 5, xp: 0, tal: [], offers: [], starters: ["RAIL"], sst: [1], smod: [null] }] });
    for (const [i, sp] of [[0, 27], [1, 28]]) { const op = s2.ops[i]; op.wheel = { core: "", seg: i === 0 ? ["W_EDGE", "", "", "", "", "", "", "", ""] : Array(9).fill(""), w2: 1 }; op.tal = i === 0 ? ["W_EDGE"] : []; op.spot = sp; op.last = sp } s2.waves[0] = [{ k: "T", cut: false, lane: 1 }]; s2.hpPct = 3000;
    const s3 = structuredClone(s2); for (const op of s3.ops) { op.wheel.seg = Array(9).fill(""); op.tal = [] }
    T("EDGE: it is the first hit of THAT operative (a second operative without it gets nothing)", hpLost(run(s2).ev) - hpLost(run(s3).ev) === AM.LVDEF.g1EdgeDmg);
    T("EDGE: the active list names it with an SMG", listIds(one.A).join() === "W_EDGE"); }

  /* ---------- 7. RELAY: devices it stands next to reach +1 ---------- */
  { const sen = [{ k: "SENTRY", cell: 28 }], un = ["T", "T", "T"];
    const x = ab({ seg: ["W_RELAY"], units: un, hp: 100, lf: 5, dev: sen, wk: "PISTOL" });
    const A = x.A, dv = A.dev[0], shots = ev => ev.kills.filter(k => /Sentry/.test(k.by)).length + ev.units.reduce((a, u) => a + Object.keys(u.hits).filter(h => /Sentry/.test(h)).length, 0);
    T("RELAY: the device next to it has reach +" + AM.LVDEF.g1RelayReach + " (g1Relay)", G.relay(A, dv) === AM.LVDEF.g1RelayReach && G.relay(x.B, x.B.dev[0]) === 0);
    T("RELAY: a SENTRY reaches a unit 3 cells away (A fires, B does not)", shots(x.ra.ev) > 0 && shots(x.rb.ev) === 0);
    const far = mk({ seg: ["W_RELAY"], units: un, hp: 100, lf: 5, dev: [{ k: "SENTRY", cell: 9 }], wk: "PISTOL" });
    T("RELAY: a device the operative does not stand next to gets nothing", G.relay(far, far.dev[0]) === 0);
    T("RELAY: two on one wheel stack", (() => { const t = mk({ seg: ["W_RELAY", "", "", "W_RELAY"], dev: sen }); return G.relay(t, t.dev[0]) === 2 * AM.LVDEF.g1RelayReach })());
    const dr = mk({ seg: ["W_RELAY"], dev: [{ k: "DRONE", cell: 28 }, { k: "BARRICADE", cell: 31, hp: 4 }], units: ["T"], hp: 400, lf: 5 });
    T("RELAY: a Repair Drone reaches a barricade 3 cells away", (() => { const A = run(dr), B = run(mk({ dev: [{ k: "DRONE", cell: 28 }, { k: "BARRICADE", cell: 31, hp: 4 }], units: ["T"], hp: 400, lf: 5 })); return JSON.stringify(A.ev.devs.map(d => d.fx)) !== JSON.stringify(B.ev.devs.map(d => d.fx)) })());
    T("RELAY: the active list names it only next to a device with a reach", listIds(x.A).join() === "W_RELAY" && listIds(far).length === 0); }

  /* ---------- 8. STAR POWER / TRACER / ACID / SPIKE: what the CORE signature hits ---------- */
  { const base = { core: "W_WRECK", wk: "SMG", hp: 3000 };
    const tr = ab({ ...base, wk: "RAIL", seg: ["W_TRACER"], units: ["T"] }), ex = tr.ra.ev, hh = hitsOf(ex);
    T("TRACER: the next hit on a MARKED unit deals +" + AM.LVDEF.g1MarkDmg + " (" + (hpLost(ex) - hpLost(tr.rb.ev)) + " extra over " + hh + " hits)", hpLost(ex) - hpLost(tr.rb.ev) === (hh - 1) * AM.LVDEF.g1MarkDmg);
    const ac = ab({ ...base, seg: ["W_ACID"], units: ["H"] });
    T("ACID: a unit the signature hit loses " + AM.LVDEF.g1AcidShred + " armor (a Heavy takes more)", hpLost(ac.ra.ev) > hpLost(ac.rb.ev));
    const ac2 = ab({ ...base, seg: ["W_ACID"], units: ["T"] });
    T("ACID: nothing to lose on an unarmored unit", hpLost(ac2.ra.ev) === hpLost(ac2.rb.ev));
    const st = ab({ ...base, seg: ["STAR"], units: ["T"] });
    T("STAR POWER: what the signature hits is EXPOSED (it takes extra damage from the hits after)", hpLost(st.ra.ev) > hpLost(st.rb.ev));
    const sp = ab({ ...base, seg: ["W_SPIKE"], units: ["T", "T"] }), ma = x => x.ev.units.reduce((a, u) => a + u.end, 0);
    T("SPIKE: what the signature hits is slowed (it ends the round behind)", ma(sp.ra) < ma(sp.rb));
    for (const [id, nm] of [["STAR", "STAR POWER"], ["W_TRACER", "TRACER"], ["W_ACID", "ACID"], ["W_SPIKE", "SPIKE"]]) {
      const n = ab({ core: "HAGGLE", wk: "SMG", hp: 3000, seg: [id], units: ["H"] });
      T(nm + ": a signature that hits nothing (HAGGLER) gets no tag", hpLost(n.ra.ev) === hpLost(n.rb.ev) && JSON.stringify(n.ra.ev.units.map(u => u.end)) === JSON.stringify(n.rb.ev.units.map(u => u.end)));
      const ct = ab({ core: "HAGGLE", wk: "SMG", hp: 3000, seg: ["CT_W_WRECK", id], units: ["H"] }, { seg: ["CT_W_WRECK"] });
      T(nm + ": a CROSS-TRAINED signature carries no tag (only the core signature)", hpLost(ct.ra.ev) === hpLost(ct.rb.ev) && JSON.stringify(ct.ra.ev.units.map(u => u.end)) === JSON.stringify(ct.rb.ev.units.map(u => u.end))) }
    T("the tags follow each core signature's own hit (STATIC: its jam damage; SHRAPNEL: splash)", (() => {
      const a = ab({ core: "STATIC", cls: "HACKER", wk: "JAMMER", hp: 400, seg: ["W_TRACER"], units: ["T"] }); const hs = a.ra.ev.units.some(u => Object.keys(u.hits).some(h => /static/.test(h)));
      const b = ab({ core: "SHRAPNEL", cls: "SAPPER", wk: "GL", hp: 400, seg: ["W_ACID"], units: ["H", "H"] }); return hs && hpLost(b.ra.ev) >= hpLost(b.rb.ev) })());
    T("the tag minors are listed when the core signature hits something, not otherwise", listIds(tr.A).join() === "W_WRECK,W_TRACER" && !listIds(mk({ core: "HAGGLE", seg: ["W_TRACER"] })).includes("W_TRACER")); }

  /* ---------- 9. TILL stays on a weapon that pays by itself; SKEET and TANK BUSTER stack ---------- */
  { const x = ab({ seg: ["W_TILL"], wk: "BOUNTY" in AM.WPN ? "BOUNTY" : "SMG", units: ["T"], hp: 5 });
    const k = AM.opCalc(x.A, x.A.ops[0]).list[0]; T("TILL (wheel2): the weapon's own pay and TILL both ride on the action", (k.till | 0) === 1);
    const t2 = ab({ seg: ["TANK", "", "", "TANK"], wk: "RAIL", units: ["H"], hp: 3000 }); T("TANK BUSTER twice stacks (+4 on an armored unit)", hpLost(t2.ra.ev) - hpLost(t2.rb.ev) === 4 * hitsOf(t2.ra.ev)); }

  /* ---------- 10. the raid active list ---------- */
  { const s = mk({ core: "W_WRECK", seg: ["QUICK", "COMBO", "AP", "SHOT", "DMG", "MENDER", "W_TILL", "HOLSTER"], units: ["T"], dev: [{ k: "BARRICADE", cell: 37, hp: 4 }] });
    const L = G.raidList(s, s.ops[0]), ids = L.map(e => e.id);
    T("raid list: name + raid line + the netrun line (dimmed) on every entry", L.length > 0 && L.every(e => e.n && e.line === G.T[e.id].rl && e.other === G.T[e.id].nl));
    T("raid list: a bench major never appears for a stationed operative", !ids.includes("MENDER"));
    T("raid list: HOLSTER, QUICK, COMBO, SHOT, DMG, W_WRECK, TILL are on", ["HOLSTER", "QUICK", "COMBO", "SHOT", "DMG", "W_WRECK", "W_TILL"].every(i => ids.includes(i)));
    const nb = mk({ core: "W_WRECK", seg: ["QUICK"] }); nb.ops[0].spot = null; T("raid list: a benched operative has none", G.raidList(nb, nb.ops[0]).length === 0);
    /* every listed sticker that changes opCalc changes it when taken off; every unlisted one does not (exact by construction: checked by removal) */
    let bad = 0; for (const cs of [{ core: "CQB", seg: ["SHOT", "REACH", "EXEC", "SKEET", "TANK", "AP", "PIERCE", "SCOPE"] }, { core: "STATIC", cls: "HACKER", wk: "JAMMER", seg: ["SIGNAL", "W_GHOST", "OVERRIDE", "W_SPIKE", "SHOT"] }, { core: "SHRAPNEL", cls: "SAPPER", wk: "GL", seg: ["W_FUSE", "RESON", "W_RIG", "HEAD", "W_ACID", "REACH"] }]) {
      const t = mk({ ...cs, units: ["T"] }), L2 = G.raidList(t, t.ops[0]).map(e => e.id), base = JSON.stringify(AM.opCalc(t, t.ops[0])), w = t.ops[0].wheel;
      for (const id of [w.core, ...w.seg].filter(x => x)) { const ix = w.core === id ? "core" : w.seg.indexOf(id); const keep = id; if (ix === "core") w.core = ""; else w.seg[ix] = ""; const ch = JSON.stringify(AM.opCalc(t, t.ops[0])) !== base; if (ix === "core") w.core = keep; else w.seg[ix] = keep; if (ch !== L2.includes(id)) bad++ } }
    T("raid list = the stickers whose removal changes the operative's numbers (" + bad + " differ)", bad === 0); }

  /* ---------- 11. sticker text: the current mode's line first ---------- */
  { const t = G.tx("QUICK"); T("sticker text: netrun line first by default, raid line second", t.startsWith("Netrun: ") && t.includes(" Raid: "));
    T("G1T texts: QUICK DRAW raid line is the sheet's, AP ROUNDS and GHOST netrun lines are the resolved ones", G.T.QUICK.rl === "Acts on tick 0, before the corp moves." && G.T.AP.nl === "Your payload hits ignore shields, ADAPT and dampening on corp wedges." && G.T.W_GHOST.nl === "A disabled corp wedge cannot counterattack.");
    T("CROSS-TRAINED: every flavor has its own one-line text in both modes", G.sigs.every(id => { const c = G.T["CT_" + id]; return c.nl.length > 0 && c.rl.length > 0 && c.nl.length < 160 && c.rl.length < 160 && !/\n/.test(c.nl + c.rl) })); }

  /* ---------- 12. the two pick moves, MENDER and BANKER / FAST LEARNER after a netrun or a raid ---------- */
  { const mkC = seed => { X.CL.wheel2 = 1; const C = X.newCampaign(seed); X.setCUR(C); for (const m of X.CMA_BOT.startMoves(C, X.CMA_BOT.PAIRS[0])) X.doMove0(C, m); for (const [cls, cs] of [["HACKER", "Hh"], ["FIXER", "Ff"]]) X.addOp(C, cls, { ...C.crew[0], cls, cs, wheel: undefined, tal: [], offers: [], xp: 0 }); return C };
    const C = mkC(5), op = C.crew[0];
    op.wheel = { core: "CQB", seg: ["HOLSTER", "", "", "", "", "", "", "", ""], w2: 1 }; op.tal = ["CQB", "HOLSTER"]; C.screen = "map";
    const keys = [...new Set(op.deck.filter(c => c.k && X.TK.CARDS[c.k] && !X.TK.CARDS[c.k].junk && !X.TK.CARDS[c.k].ans).map(c => c.k))].sort(), dflt = op.deck.filter(c => X.TK.CARDS[c.k] && !X.TK.CARDS[c.k].junk && !X.TK.CARDS[c.k].ans).slice().sort((a, b) => a.id - b.id)[0].k;
    const hm = () => X.legal(C).filter(m => m.id && m.id.startsWith("holster:")).map(m => m.id);
    T("SECOND HOLSTER: the legal list = every other payload of the deck (" + hm().length + " of " + (keys.length - 1) + ")", hm().length === keys.filter(k => k !== dflt).length && hm().every(i => i.startsWith("holster:" + op.id + ":")));
    T("SECOND HOLSTER: the default (no pick) is the first deck payload by id", !op.holster && X.g1NetCfg(op).holster === dflt);
    const pick = keys.find(k => k !== dflt); T("SECOND HOLSTER: the move stores the pick on the operative and the fight cfg reads it", X.doMove0(C, "holster:" + op.id + ":" + pick) && op.holster === pick && X.g1NetCfg(op).holster === pick);
    T("SECOND HOLSTER: the fight starts with it in the opening hand", (() => { const cfg = X.streetCfg(C, { type: "fight", tier: 1, arch: "bunker", pv: "" }, op, 20, 20); const S = X.TK.newFight(cfg, 3, op.deck.map(c => ({ ...c }))); return S.hand.some(c => c.k === pick) })());
    T("SECOND HOLSTER: refused for a payload not in the deck and for an operative without the sticker", !X.doMove0(C, "holster:" + op.id + ":NOPE") && (() => { const o2 = C.crew[1]; return !o2 || !X.doMove0(C, "holster:" + o2.id + ":" + dflt) })());
    op.holster = undefined;
    /* MENDER */
    const D = mkC(6); D.screen = "map"; X.CL.cellRule = 1; const bo = D.crew[D.crew.length - 1]; bo.wheel = { core: "", seg: ["MENDER", "", "", "", "", "", "", "", ""], w2: 1 }; bo.tal = ["MENDER"]; if (!D.bench) D.bench = []; D.bench.push(bo.id); D.crew.forEach(o => { if (o !== bo && D.bench.includes(o.id) && o.id !== bo.id) D.bench.splice(D.bench.indexOf(o.id), 1) });
    const crack = n => { D.hqHp = D.hqMax - n; X.cellSync(D) };
    crack(3); const cr0 = D.cell.rootDmg.slice(); D.cell.mq = 0; X.cellAfterNetrun(D);
    T("MENDER: three cracked wedges, one repair: a pick waits (mq 1) and nothing is mended yet", D.cell.mq === 1 && D.hqHp === D.hqMax - 3);
    const mm = () => X.legal(D).filter(m => m.id && m.id.startsWith("mend:")).map(m => m.id);
    T("MENDER: the legal list = one move per cracked wedge", mm().join() === cr0.map(w => "mend:" + w).join());
    const w = cr0[1]; T("MENDER: mend:W repairs 1 on that wedge", X.doMove0(D, "mend:" + w) && D.hqHp === D.hqMax - 2 && !D.cell.rootDmg.includes(w) && D.cell.rootDmg.length === 2 && D.cell.mq === 0);
    T("MENDER: refused with no pick waiting, and for an uncracked wedge", !X.doMove0(D, "mend:" + D.cell.rootDmg[0]) && mm().length === 0);
    crack(1); const only = D.cell.rootDmg[0]; X.cellAfterNetrun(D);
    T("MENDER: one cracked wedge is no choice: mended at once, no move", D.hqHp === D.hqMax && D.cell.mq === 0 && mm().length === 0 && !D.cell.rootDmg.includes(only));
    crack(0); X.cellAfterNetrun(D); T("MENDER: no cracked wedge, no move and nothing happens", D.hqHp === D.hqMax && !D.cell.mq && mm().length === 0);
    crack(3); X.cellAfterNetrun(D); X.cellAfterNetrun(D); const k2 = D.cell.mq; T("MENDER: two pays, three cracked wedges: two picks wait (" + k2 + ")", k2 === 2 && mm().length === 3);
    { let n = 0; X.CMA_BOT.runOne(6, { C: D, stop: c => n++ >= 1 }); T("MENDER: the bot picks the lowest cracked wedge", D.cell.mq === 1 && !D.cell.rootDmg.includes(cr0[0]) || D.cell.mq === 1 && D.hqHp === D.hqMax - 2) }
    T("MENDER: an after-raid pay works the same (cellBenchPay)", (() => { crack(3); D.cell.mq = 0; D.rs = null; const r = X.cellBenchPay(D); return D.cell.mq === 1 && r.some(e => e.tal === "MENDER") })());
    /* BANKER and FAST LEARNER */
    const E = mkC(8); E.screen = "map"; X.CL.cellRule = 1; const b1 = E.crew[E.crew.length - 1]; b1.wheel = { core: "", seg: ["BANK", "LEARN", "", "", "", "", "", "", ""], w2: 1 }; b1.tal = ["BANK", "LEARN"]; E.bench = [b1.id]; E.crew.filter(o => o !== b1).forEach(o => { o.xp = 0 });
    const act = E.crew.filter(o => !E.bench.includes(o.id)); E.run = { op: act[0].id }; const c0 = E.credits;
    X.cellAfterNetrun(E); T("BANKER: +4 credits after a netrun", E.credits === c0 + 4);
    T("FAST LEARNER: after a netrun only the operative that took part (the runner) gains 1 XP", act[0].xp === 1 && act.slice(1).every(o => o.xp === 0));
    for (const o of act) o.xp = 0; E.run = null; E.rs = { ops: act.slice(0, 1).map(o => ({ id: o.id })) }; const c1 = E.credits; X.cellBenchPay(E);
    T("BANKER: +4 credits after a raid", E.credits === c1 + 4);
    T("FAST LEARNER: after a raid each operative of that raid gains 1 XP, the others none", act[0].xp === 1 && act.slice(1).every(o => o.xp === 0)); E.rs = null; }

  /* ---------- 13. preview = result on 200 random raids with random full wheels (three rounds each) ---------- */
  { let r = 0x1234567; const rnd = () => { r = (Math.imul(r, 1664525) + 1013904223) >>> 0; return r / 4294967296 }, pk = a => a[Math.floor(rnd() * a.length)];
    const MAJ = Object.keys(G.T).filter(k => G.T[k].k === "MAJOR" && !G.T[k].bench).sort(), MIN = Object.keys(G.T).filter(k => G.T[k].k === "MINOR").sort(), SIGS = G.sigs;
    const WK = Object.keys(AM.WPN).filter(k => !AM.WPN[k].rare && !AM.WPN[k].n6).sort(), UN = ["T", "B", "H", "R", "D", "S", "W", "M", "F", "E", "K", "N"];
    const used = {}; let raids = 0, rounds = 0, diff = 0, thrown = 0, tick0 = 0, runner = 0, ovr = 0, fort = 0, sig = 0, relayD = 0;
    for (let n = 0; n < 200; n++) {
      try {
        const nOp = 1 + Math.floor(rnd() * 3), spots = [27, 28, 21, 19, 30].sort(() => rnd() - 0.5).slice(0, nOp);
        const s = AM.newState(1 + n, { lv: { wheelRule: 1, wheel2: 1, TICKS: 8, armoryRule: n % 2 }, roster: spots.map((sp, i) => ({ cs: "R" + i, cls: pk(["GUNNER", "SAPPER", "HACKER", "FIXER"]), traits: [], lv: 5, xp: 0, tal: [], offers: [], starters: [pk(WK), pk(WK)], sst: [1, 1 + Math.floor(rnd() * 3)], smod: [null, null] })) });
        s.ops.forEach((op, i) => { const w = { core: pk(SIGS), seg: [...Array(3)].map(() => pk(MAJ)).concat([...Array(6)].map(() => pk(MIN))), w2: 1 }; op.wheel = w; op.tal = [w.core, ...w.seg]; op.spot = spots[i]; op.last = spots[i]; for (const id of [w.core, ...w.seg]) used[id] = 1 });
        s.hpPct = 60 + Math.floor(rnd() * 300); const nu = 3 + Math.floor(rnd() * 6);
        for (let q = 0; q < 3; q++) s.waves[q] = [...Array(nu)].map(() => ({ k: pk(UN), cut: false, lane: 1 }));
        for (const d of [...Array(Math.floor(rnd() * 4))].map(() => ({ k: pk(["BARRICADE", "SENTRY", "BEACON", "DRONE", "LURE", "MAST", "MINE", "TAR"]), cell: pk([28, 37, 38, 29, 20, 21, 22, 36, 30]), hp: 6 }))) s.dev.push({ id: s.did++, ...d });
        raids++;
        for (let q = 0; q < 3 && !s.result; q++) {
          const fc = AM.forecast(s), c = structuredClone(s), ev = AM.resolveRound(c); rounds++;
          const same = JSON.stringify(fc.frames.map(f => [f.units, f.walls])) === JSON.stringify(ev.frames.map(f => [f.units, f.walls])) && JSON.stringify(fc.kills) === JSON.stringify(ev.kills);
          if (!same) { diff++; if (diff < 4) console.log("preview differs: raid", n, "round", q + 1) }
          if (ev.kills.some(k => k.tick === 0)) tick0++; if (s.ops.some(o => o.wheel.seg.includes("COMBO"))) runner++; if (s.ops.some(o => o.wheel.seg.includes("OVERRIDE"))) ovr++; if (s.ops.some(o => o.wheel.seg.includes("FORT"))) fort++; if (s.ops.some(o => ["STAR", "W_TRACER", "W_ACID", "W_SPIKE"].some(t => o.wheel.seg.includes(t)))) sig++; if (s.ops.some(o => o.wheel.seg.includes("W_RELAY"))) relayD++;
          /* the active list equals the effects applied: the list never throws and only names stickers the operative holds */
          for (const op of s.ops) for (const e of G.raidList(s, op)) if (![op.wheel.core, ...op.wheel.seg].includes(e.id)) diff++;
          Object.assign(s, c);
        }
      } catch (e) { thrown++; if (thrown < 4) console.log("THROW", n, String(e.stack).split("\n").slice(0, 4).join(" | ")) }
    }
    T("preview = result on 200 random raids with random full wheels (" + raids + " raids, " + rounds + " rounds, " + diff + " differ)", diff === 0 && raids === 200 && rounds > 400);
    T("no throws in the random raids (" + thrown + ")", thrown === 0);
    T("the random wheels used every signature, every major (not bench) and every minor", SIGS.every(i => used[i]) && MIN.every(i => used[i]) && MAJ.every(i => used[i]));
    T("the random raids reached the new lines (tick-0 kills " + tick0 + ", CHAIN RUNNER wheels " + runner + ", OVERRIDE " + ovr + ", FORTIFIER " + fort + ", signature tags " + sig + ", RELAY " + relayD + ")", tick0 > 0 && runner > 10 && ovr > 10 && fort > 10 && sig > 10 && relayD > 10); }
};
