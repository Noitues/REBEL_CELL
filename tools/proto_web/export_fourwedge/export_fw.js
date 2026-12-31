#!/usr/bin/env node
/* Four-wedge export for the Godot port (plan step B0): data tables + golden fights, all read from the engine block of
   tools/proto_web/four_wedge.html. No dependencies, no DOM. Two runs give identical bytes.
     node tools/proto_web/export_fourwedge/export_fw.js
   Then: node tools/proto_web/export_fourwedge/replay_golden.js   (exit 0 = every digest equal, preview = result) */
"use strict";
const fs = require("fs"), path = require("path"), crypto = require("crypto");
const L = require("./fw_load.js");
const { FW, engineSrc, page } = L.load();
const OUT = __dirname, DATA = path.join(OUT, "data"), GOLD = path.join(OUT, "golden");
for (const d of [DATA, GOLD]) fs.mkdirSync(d, { recursive: true });
for (const f of fs.readdirSync(GOLD)) fs.unlinkSync(path.join(GOLD, f));
const put = (f, o) => fs.writeFileSync(path.join(DATA, f), JSON.stringify(o, null, 1) + "\n");

/* ---------- data ---------- */
const CARDTXT = L.pageConst(page, "CARDTXT"), CARDFX = L.pageConst(page, "CARDFX"), EPW = L.pageConst(page, "EPW");
const face = {}; for (const r of JSON.parse(fs.readFileSync(path.join(OUT, "../../../docs/handoff/fourwedge/CARD_FACE_TEXT.json"), "utf8")).rows) face[r.id] = r;
const cards = {};
for (const k in FW.CARDS) { const c = FW.CARDS[k], t = FW.tagsOf(k), f = face[k]; if (!f) throw new Error("no face text for " + k);
  cards[k] = { id: k, name: FW.cname(k), cost: k === "SURGE" ? "X" : c.cost, rarity: c.r, plays_as: c.k, kind: t.kind, target: t.target, family: t.family, tags: t.tags,
    only_on: c.only || "", exhaust: !!c.x, converts_to: (L.engineConst(engineSrc, "CONV"))[k] || "", is_status: !!c.st,
    rule_text: CARDTXT[k] || (c.uq ? FW.UNIQUES[c.uq].line + " COST: " + FW.UNIQUES[c.uq].cost : c.junk ? "Costs 1, does nothing." : ""), readings: CARDFX[k] || null,
    face: { attack: f.attack, defend: f.defend, heal: f.heal, status: f.status, line: f.line, timing: f.timing, multiplier: f.multiplier, duration: f.duration, rewrites: f.rewrites } }; }
put("cards.json", { note: Object.keys(cards).length + " cards. plays_as: buff = sits on one of your wedges and is used up when the wedge acts; now = acts when played; power = lasts the fight. readings = [ATTACK, DEFEND, HEAL, STATUS] page text for a buff. The RULE of each card is in the engine (info / doAct / play); rule_text is the page's one-line wording.", cards });
const STATE_DESC = { BLOCK: ["w.blk > 0", "soaks damage"], IMMUNE: ["w.res has a key", "that status cannot land on it"], FORTIFIED: ["w.blk > 0 and (w.kb > 0 or BULWARK on a wedge of yours)", "its block does not clear"],
  EMPOWERED: ["holds AMP, or corp offensive wedge while enrage > 0", "its action is +n"], HASTED: ["holds OVERCLOCK", "acts once more"], HOT: ["holds HOT", "each action after the first +2, +3, +4"],
  LATE: ["holds DELAY", "acts once more in the late step"], LOCKED_ON: ["holds LOCKON", "counts as under a needle"], CONVERTED: ["info(s,i).t differs from w.t (a mode card, or w.sd)", "acts as another wedge type this turn"],
  THREAT: ["corp wedge under a needle", "acts twice and adds the enemy's signature status"], UNDER_NEEDLE: ["pos(s,i) is a needle slot", "acts twice"], JUST_TAKEN: ["w.fl", "changed sides this turn; sits out until the next turn"],
  REFLECTING: ["w.rf (REFLECT on the DEFEND that guarded it)", "the damage its block stops goes back to the attacker"], COUNTER: ["w.cm (COUNTERMEASURE on the DEFEND that guarded it)", "a wedge that hits it gets JAM 1"],
  MIRROR: ["w.mir (REFLECT on a STATUS wedge: the wedge itself)", "a status aimed at it goes back to the sender"], LEECH: ["w.dr (DRAIN on the DEFEND that guarded it)", "it restores health equal to the damage its block stops"],
  CHARGED: ["w.b holds ARMED (the wedge held TIME BOMB and sat out last turn; either side)", "its next action counts double"] };
put("statuses.json", { note: "statuses = counts on a wedge (w.st), cap status_cap each. helps 1 = a state that helps its wedge (THORNS): not a harmful status, so EXPLOIT and AUTO-DOC do not count it. CHARGED is a wedge state (TIME BOMB), not a count. reading 1 = a status card with the four readings. leaves / hook / sides DESCRIBE the rule; the decay itself is hand-written in the resolver (see ENGINE_ORDER.md). wedge_states are names for conditions the engine already has (FW.states); nothing resolves from them. The guard states REFLECTING, COUNTER, MIRROR, LEECH (tag sheet v3) clear at the wedge's side's next block reset and when the wheel turns. other_flags have no sheet name.",
  status_cap: FW.CFG.stMax, statuses: FW.STATUSES, reading_statuses: FW.STAT,
  wedge_states: FW.STATE_NAMES.map(id => ({ id, when: STATE_DESC[id][0], means: STATE_DESC[id][1] })),
  other_flags: { hw: "HARDWIRE: its buffs are not used up", sd: "corp mode for this turn: true = WALL MODE (acts as a DEFEND), 2 = FIELD MEDIC (HEAL), 3 = TURRET MODE (ATTACK), 4 = SIGNAL MODE (STATUS)" } });
const families = {}; for (const f in FW.FAMILIES) { const F = FW.FAMILIES[f]; families[f] = { id: f, name: F.nm, cls: F.cls, signature: F.sig, grow: F.grow, idea: F.idea, counter_enemy: FW.COUNTER[f] || "" }; }
put("families.json", { note: "A family = its signature + the cards it grows into. Reward pool of an operative = the grow cards of every family of its class + pool. Signatures are never offered. v22 (tag template v1.3): a card's own family tag (cards.json) is a family name, ENERGY or DRAW (the two pool families) or BASIC; the list pool below is unchanged.", families, pool: FW.POOL, basic: ["AMP", "RANGE", "OVERCLOCK", "SPIKE"], starter_deck: FW.STARTER("<signature>"), uncommon: L.engineConst(engineSrc, "UNC") });
put("targets.json", { note: "Who a card may be played on (FW.canPlay is the rule).", targets: {
  TG_OWN_WEDGE: "one of your wedges (every buff; FORTIFY, FIRE NOW, TRIAGE, HARDWIRE). Extra limits: only_on type; a mode card not on a wedge already of that type; TRIAGE not on the core or a full wedge; OVERDRAW needs more than CFG.overdraw health and not the core; FIRE NOW not on a just-taken wedge; HARDWIRE not twice",
  TG_CORP_WEDGE: "any corp wedge", TG_THREAT_WEDGE: "a corp wedge under a needle", TG_NEAR_NEEDLE: "any wedge one step from a needle (NUDGE turns the wheel so it is under it)",
  TG_HAYWIRE_WEDGE: "a corp wedge with HAYWIRE > 0", TG_WEAK_CORP_WEDGE: "a corp wedge with health below CFG.execHp (EXECUTE)", TG_ANY_WEDGE: "the four mode cards: one of your wedges not already that type (buff), or a corp wedge that is not that type and holds no corp mode yet (one turn)",
  TG_NO_TARGET: "no wedge (index -1). A power already in play cannot be played again" } });
const enemies = {}; for (const e in FW.ENEMIES) { const E = FW.ENEMIES[e];
  enemies[e] = { id: e, name: E.nm, tier: E.tier, guide: !!E.guide, boss: E.boss || "", wedge_hp: E.hp, walls: E.walls || [], signature_status: E.sig, power: E.pw || "", power_text: E.pw ? EPW[E.pw] : "",
    layout: E.layout.split(" ").map((c, i) => ({ slot: i, owner: c[0] === "P" ? "PLAYER" : "CORP", type: { A: "ATTACK", D: "DEFEND", H: "HEAL", S: "STATUS" }[c[1]] })),
    spins: E.spins, opening: E.opening, loop: E.loop, enrage_from: E.enrageFrom }; }
put("enemies.json", { note: "Corp side, fixed (never scales off the player). layout: 12 slots clockwise. spins: wheel steps per turn, cycled (turn t uses spins[(t-1) % n]). opening / loop: the buffs the corp puts on its wedges at the start of each turn, [target, card]; target = a slot or \"N\" = every corp wedge under a needle that turn. A wall slot has double health. elites (v23, designer 2026-12-09): the elite enemy set, its own pool, never drawn for a normal fight; the prototype's run takes one of them as fight 3 (FW.runEnemies(family, elite)).", enemies, run_order: FW.RUN, counter_by_family: FW.COUNTER, elites: FW.ELITES });
put("config.json", { note: "Lever defaults (FW.CFG) and the fight setup. integrity modes: \"\" = off, \"core\" = your HEAL wedge is the operative, \"block\" = each wedge the corp takes costs 1 after intBlock free ones.",
  wedges: FW.N, needles: FW.NEEDLES, cfg: FW.CFG, type_order: ["HEAL", "DEFEND", "STATUS", "ATTACK"], sides_order: ["PLAYER", "CORP", "LATE (player DELAY wedges)", "TICK"],
  fight_setup: { player_wedge_hp: FW.CFG.pHp, hand: FW.CFG.hand, energy: FW.CFG.energy, turn1: "every corp wedge starts with JAM 1 (2 under a needle): no health loss on turn 1", deck: "starter_deck of the family unless a deck is passed" },
  run: { fights: 3, enemies: "run_order, fight 2 = the family's counter enemy where one exists", reward: "after fights 1 and 2: 4 cards offered (FW.offer), take 2", fight_seed: "run seed + fight index * 101" } });
{ const s = { rng: Math.imul(1, 2654435761) | 0 }; const src = L.fnSrc(engineSrc, "rnd") + "\n" + L.fnSrc(engineSrc, "shuffle");
  const samples = {}; for (const seed of [1, 2, 3, 12345]) { const fs2 = FW.newFight("intake", seed, "virus"); samples[seed] = { rng_after_setup: fs2.rng, hand: fs2.hand, draw_top_last: fs2.draw }; }
  put("rng.json", { note: "One stream per fight: s.rng (int32). Seeded rng = imul(seed, 2654435761) | 0. Only the draw pile shuffle uses it (at setup and when the discard pile is reshuffled). A run has its own stream for offers: (imul(seed, 40503) | 0) + imul(fight index + 1, 7919).", source: src, start_state_seed1: s.rng, samples_intake_virus_starter: samples }); }

/* ---------- talents, implants, uniques (v20) ---------- */
{ const P = FW.PERKS; const row = id => { const p = P[id]; return { id, campaign_b_id: id.replace(/^I_/, ""), name: p.nm, kind: p.kind, state: p.st, n: p.n, n2: p.n2, line: p.line, hook: p.hook }; };
  const STATES = { FIGHT: "a rule inside the fight: pass the id in the fight's perks list", INPUT: "the campaign sets a fight input (deck, enBonus); no fight rule", SEAM: "campaign only; nothing in the fight", CORE: "a signature: picks the family",
    NEEDS_LINE: "no four-wedge line yet (designer)", NOT_BUILT: "has a line, not in the engine yet", WAIT: "waits for something that does not exist yet", DROP: "dropped for four-wedge" };
  const sigs = Object.keys(FW.SIGNATURES).map(id => { const f = FW.SIGNATURES[id], F = FW.FAMILIES[f]; return { id, kind: "SIGNATURE", state: "CORE", family: f, family_name: F.nm, cls: F.cls, card: F.sig, sig_number: FW.SIG_NUMBER[F.sig], sig_reach: FW.SIG_REACH[F.sig] }; });
  const CT = { CT_CQB: "CQB", CT_HAGGLE: "HAGGLE", CT_OVERSEER: "OVERSEER", CT_RANGEFINDER: "RANGEFINDER", CT_SHRAPNEL: "SHRAPNEL", CT_STATIC: "STATIC", CT_SWARMTAC: "SWARMTAC", CT_VETHANDS: "VETHANDS", CT_W_DEADSHOT: "W_DEADSHOT", CT_W_FOREMAN: "W_FOREMAN", CT_W_GHOST: "W_GHOST", CT_W_WRECK: "W_WRECK" };
  put("talents.json", { note: "The talent wheel in a four-wedge fight (Campaign B ids, talent_wheel2.json). core_rule: the signature picked at level 2 names the fight's family; the fight starts as FW.newFight(enemy, seed, family, deck, {perks, holster, enBonus, mode}) and the deck is the family's starter (9 basics + the signature card) plus what the run added. A signature has no other fight rule. majors and minors: state FIGHT = pass the id in perks; the rule is in the engine (ENGINE_ORDER.md section G) and line says it in words. hook = [trigger, filters, verb, scaler] in the words of Campaign B's hooks.json; it DESCRIBES the rule, nothing resolves from it. n / n2 = the numbers the rule reads.",
    states: STATES, core_rule: "signature -> family -> the signature card sits in the starter deck; EXTRA MAG and LONG ARM read sig_number / sig_reach of that card on a wedge of yours that holds it",
    signatures: sigs, majors: Object.keys(P).filter(k => P[k].kind === "MAJOR").map(row), minors: Object.keys(P).filter(k => P[k].kind === "MINOR").map(row),
    cross_trained: { rule: "every CT_* row is the major CROSS: the deck gets one copy of that signature's card", rows: Object.keys(CT).map(id => ({ id, adds_card: FW.FAMILIES[FW.SIGNATURES[CT[id]]].sig, of_signature: CT[id] })) },
    outputs: { cred: "credits the fight earned (HEADHUNTER, TILL): read s.cred when the fight ends" }, inputs: { perks: "ids with state FIGHT", holster: "SECOND HOLSTER: the card id that starts in the opening hand (must be in the deck)", enBonus: "DEEP WELL: +energy on turn 1", corpHpBonus: "a harder fight (elite): every corp wedge has that much more health and max health (a wall: double, then + this); a wedge the corp takes back has it too", enrageShift: "a harder fight (elite): enrage starts that many turns earlier" } });
  put("implants.json", { note: "The 54 Campaign B implants read for four-wedge (ids = I_ + the Campaign B id, so the implant OVERSEER and the implant CAPACITOR do not collide with the signature and the card). Same fields as talents.json.", states: STATES, implants: Object.keys(P).filter(k => P[k].kind === "IMPLANT").map(row),
    not_in_the_54: ["RECLAIM, BALLAST, LAST LINE: built in v24 as I_RECLAIM, I_BALLAST, I_LASTLINE (block integrity only)", "v24 also adds 8 majors, 7 minors and 6 implants with new ids (no Campaign B id): see perks with a line and no campaign row"] });
  put("uniques.json", { note: "The 14 Campaign B uniques as four-wedge cards (v21, lines ruled by the designer 2026-12-07). state CARD = a card in cards.json (id = card): put it in the deck. Each is a power for the fight, gone once played (MASTER KEY: a NOW card, exhausted). cost_when deck = the cost is on in every fight whose deck holds the card (the engine reads the deck at newFight and lists UQ_<card> among the held perks); play = paid when the card is played. adds_card = a card the CAMPAIGN adds to the deck when the unique is taken (the engine does not add it). The prototype's rewards never offer a unique or GLITCH (rarity Q / J).",
    uniques: Object.keys(FW.UNIQUES).map(id => { const u = FW.UNIQUES[id]; return { id, card: u.card, name: FW.cname(u.card), cls: u.cls, family: u.fam, state: "CARD", plays_as: FW.CARDS[u.card].k, line: u.line, cost: u.cost, cost_when: u.when, adds_card: u.adds || "" }; }) }); }

/* ---------- goldens ---------- */
const famIds = Object.keys(FW.FAMILIES), enemyIds = Object.keys(FW.ENEMIES).filter(k => !FW.ENEMIES[k].guide && !FW.ENEMIES[k].boss), MODES = ["", "core", "block"], MAXT = 14;
const lcg = seed => { let x = (seed * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; };
function deckOf(f, kind) { if (kind === "starter") return null; const F = FW.FAMILIES[f], q = famIds.indexOf(f); let d = FW.STARTER(F.sig).concat(F.grow);
  for (let n = 0; n < 4; n++) d.push(FW.POOL[(q * 3 + n) % FW.POOL.length]);
  if (kind === "stack") d = d.concat(F.sig, F.sig, F.grow, F.grow);
  if (kind === "class") for (const g of famIds) if (g !== f && FW.FAMILIES[g].cls === F.cls) d = d.concat(FW.FAMILIES[g].sig, FW.FAMILIES[g].grow);
  return d; }
const score = c => { let v = 0; for (const w of c.w) v += w.o === "P" ? 20 + w.hp : -w.hp; return v + (c.outcome === "win" ? 1000 : c.outcome === "lose" ? -1000 : 0); };
function pick(s, policy, R, seen) { const mv = FW.moves(s); if (!mv.length) return null;
  { const g = FW.guideStep(s); if (g) return g.do === "play" ? mv[0] : null; } /* a forced step of the guided fight */
  if (policy === "cover") { /* PUPPET needs a haywire wedge first: set it up when both are in hand */
    if (s.hand.includes("PUPPET") && !seen.PUPPET && s.en >= 2 && !mv.some(m => s.hand[m.h] === "PUPPET")) { const hm = mv.filter(m => s.hand[m.h] === "HAYWIRE"); if (hm.length) return hm[Math.floor(R() * hm.length)]; }
    if (R() < 0.12) return null; const fresh = mv.filter(m => !seen[s.hand[m.h]]); const pool = fresh.length ? fresh : mv; return pool[Math.floor(R() * pool.length)]; }
  let best = null, bv = score(FW.preview(s).after);
  for (const m of mv) { const c = FW.clone(s); FW.play(c, m.h, m.i); const v = score(c.outcome ? c : FW.preview(c).after); if (v > bv) { bv = v; best = m; } }
  return best; }
const CFG0 = JSON.parse(JSON.stringify(FW.CFG));
function record(spec) { Object.assign(FW.CFG, CFG0, spec.cfg || {}); let deck = deckOf(spec.family, spec.deck); if (spec.extra) deck = (deck || FW.STARTER(FW.FAMILIES[spec.family].sig)).concat(spec.extra);
  const s = FW.newFight(spec.enemy, spec.seed, spec.family, deck, { mode: spec.mode, perks: spec.perks, holster: spec.holster, enBonus: spec.enBonus, corpHpBonus: spec.corpHpBonus, enrageShift: spec.enrageShift, held: spec.held, bench: spec.bench });
  const R = lcg(spec.seed * 977 + famIds.indexOf(spec.family) * 31 + enemyIds.indexOf(spec.enemy)), seen = {}, cov = {}, steps = [];
  const note = () => { s.w.forEach((w, i) => { for (const k in w.st) if (w.st[k] > 0) cov["status:" + k + ":" + w.o] = 1; for (const n of FW.states(s, i)) cov["state:" + n] = 1; if (w.sd && w.o === "P" && (w.sd === 5 || w.sd === 2)) cov["corpchange:" + (w.sd === 5 ? "NULL" : "HEAL")] = 1; else if (w.sd) cov["corpmode:" + ({ 2: "MEDIC", 3: "TURRET", 4: "SIGMODE" }[w.sd] || "WALLMODE")] = 1; }); if (s.enr > 0) cov["enrage"] = 1; };
  cov["enemy:" + spec.enemy] = cov["mode:" + (spec.mode || "off")] = cov["family:" + spec.family] = 1; note();
  const start = L.digest(FW, s);
  while (!s.outcome && s.turn <= (spec.maxT || MAXT)) { let m, guard = 0;
    /* bench assists (v26): used at the start of a turn, half the time each */
    if (spec.bench) for (let q = 0; q < 4 && !s.outcome; q++) { const as = FW.assists(s); if (!as.length || R() < 0.5) break; const a = as[Math.floor(R() * as.length)]; if (!FW.assist(s, a.a, a.i)) throw new Error("assist refused"); cov["assist:" + a.a] = 1; steps.push({ assist: [a.a, a.i], digest: L.digest(FW, s) }); }
    if (s.bz) { cov["boss:phase" + s.bz.ph] = 1; if (s.w.some(w => w.sl > 0)) cov["boss:sealed"] = 1; if (FW.bars(s).length > 2) cov["boss:three_barriers"] = 1; }
    while (!s.outcome && guard++ < 40 && (m = pick(s, spec.policy, R, seen))) { const k = s.hand[m.h]; if (k === "MEDIC" && s.w[m.i].o === "P") cov["medic:own"] = 1; if (!FW.play(s, m.h, m.i)) throw new Error("illegal move");
      seen[k] = cov["card:" + k] = 1; note(); steps.push({ play: [m.h, m.i], card: k, digest: L.digest(FW, s) }); }
    if (s.outcome) break;
    const pv = FW.preview(s); const r = FW.endTurn(s); if (pv.board !== r.board) throw new Error("preview != result in " + JSON.stringify(spec));
    for (const e of r.ev) { cov["event:" + e.k + (e.late ? ":late" : "")] = 1; for (const f of e.fx) if (f.flip) cov["take:" + f.flip] = 1;
      /* the guard states live inside SEND IT (set by a DEFEND / STATUS action, cleared when the wheel turns): read them from the event snapshots */
      if (e.snap) for (const w of e.snap) { for (const k in w.st) if (w.st[k] > 0) cov["status:" + k + ":" + w.o] = 1; /* a status given and faded inside one SEND IT (CORRODE, THORNS) */ if (w.rf) cov["state:REFLECTING"] = 1; if (w.cm) cov["state:COUNTER"] = 1; if (w.mir) cov["state:MIRROR"] = 1; if (w.dr) cov["state:LEECH"] = 1; } } note();
    steps.push({ end: 1, events: r.ev.map(e => [e.k, e.i, e.o || "", e.late ? 1 : 0]), board: JSON.parse(r.board), digest: L.digest(FW, s) }); }
  cov["outcome:" + (s.outcome || "open")] = 1;
  return { spec, deck: deck || FW.STARTER(FW.FAMILIES[spec.family].sig), start, steps, end: { outcome: s.outcome, turn: s.turn, state: s }, cov: Object.keys(cov).sort() }; }
const cands = []; let ci = 0;
for (const family of famIds) for (const deck of ["starter", "grown", "class", "stack"]) for (const policy of ["greedy", "cover"]) for (let seed = 1; seed <= 3; seed++) {
  const enemy = ci % 4 === 1 && FW.COUNTER[family] ? FW.COUNTER[family] : enemyIds[(ci + famIds.indexOf(family)) % enemyIds.length];
  cands.push({ family, deck, policy, seed: seed + famIds.indexOf(family) * 10, enemy, mode: MODES[Math.floor(ci / 2) % 3] }); ci++; }
const recs = cands.map(record);
const want = {}; for (const k in FW.CARDS) if (!FW.CARDS[k].uq && !FW.CARDS[k].junk) want["card:" + k] = 1; for (const k in FW.STATUSES) want["status:" + k + (FW.STATUSES[k].helps ? ":P" : ":C")] = 1; for (const n of FW.STATE_NAMES) want["state:" + n] = 1;
for (const e of enemyIds) want["enemy:" + e] = 1; for (const m of ["off", "core", "block"]) want["mode:" + m] = 1; for (const k of ["outcome:win", "outcome:lose", "take:P", "take:C", "event:act:late", "event:tick", "event:skip", "enrage", "corpmode:WALLMODE", "corpmode:MEDIC", "corpmode:TURRET", "corpmode:SIGMODE", "corpchange:NULL", "corpchange:HEAL", "medic:own"]) want[k] = 1;
const have = {}, chosen = [];
Object.assign(FW.CFG, CFG0);
for (;;) { let best = -1, bn = 0; recs.forEach((r, i) => { if (chosen.includes(i)) return; const n = r.cov.filter(c => !have[c]).length; if (n > bn) { bn = n; best = i; } }); if (best < 0) break; chosen.push(best); for (const c of recs[best].cov) have[c] = 1; }
for (const f of famIds) for (const pol of ["greedy", "cover"]) if (chosen.length < 36 && !chosen.some(i => recs[i].spec.family === f && recs[i].spec.policy === pol)) { const i = recs.findIndex((r, j) => !chosen.includes(j) && r.spec.family === f && r.spec.policy === pol); if (i >= 0) chosen.push(i); }
chosen.sort((a, b) => a - b);
/* lever fights: one or more levers off their defaults. A seed is kept only when its lever card was played and the fight ends in a different state than with the defaults. */
const LEVERS = [["fire", "intake", { hot: 2 }, ["HOT"]], ["delay", "sepsis", { probe: 2 }, ["PROBE"]], ["chain", "firebreak", { cascade: 2 }, ["CASCADE"]], ["splash", "intake", { firestorm: 2 }, ["FIRESTORM"]],
  ["virus", "purge", { sterile: 2 }, ["VIRUS"]], ["disable", "warden", { weakened: 2 }, ["WEAKENED"]], ["mark", "strike", { exposed: 2, exploit: 2, sideEffect: 2 }, ["EXPOSED", "EXPLOIT", "SIDEEFFECT"]], ["block", "sepsis", { thorns: 2 }, ["THORNS"]]];
const leverRecs = [], leverMiss = [];
for (const [family, enemy, cfg, need] of LEVERS) { let got = null;
  for (let seed = 1; seed <= 40 && !got; seed++) { const spec = { family, deck: "stack", policy: "cover", seed, enemy, mode: "" };
    const a = record(Object.assign({ cfg }, spec)); if (!need.every(k => a.cov.includes("card:" + k))) continue;
    const b = record(spec); if (JSON.stringify(a.end.state) !== JSON.stringify(b.end.state)) got = a; }
  if (got) leverRecs.push(got); else leverMiss.push("lever:" + Object.keys(cfg).join("+")); }
Object.assign(FW.CFG, CFG0);

/* perk fights (v20): fights started with talents / implants. A perk counts as covered by a fight only when taking that one perk out changes the fight. */
const FIGHTP = Object.keys(FW.PERKS).filter(k => FW.PERKS[k].st === "FIGHT");
const EXTRA = ["NUDGE", "NUDGE", "BLACKOUT", "PAINT", "JAM", "DELAY", "ALL", "BULWARK", "FORTIFY", "OVERCLOCK", "SCRAMBLE", "FIRENOW", "VIRUS"];
const strip = r => JSON.stringify([r.steps.map(st => { const d = st.digest.slice(); d[19] = 0; return [st.play || 0, d]; }), r.end.state.cred]);
function proven(spec) { const a = record(spec); const sa = strip(a); return { rec: a, ok: spec.perks.filter(id => strip(record(Object.assign({}, spec, { perks: spec.perks.filter(x => x !== id) }))) !== sa) }; }
const perkRecs = [], perkHave = {};
/* perk fights are searched on the six enemies of v22 (the five newer elites are covered by the plain fights): several perks need a WARDEN fight to be proven */
const PERK_EN = enemyIds.filter(e => FW.ENEMIES[e].tier !== "RACK" && (FW.ENEMIES[e].tier !== "ELITE" || e === "warden"));
function bestOf(perks, fams, seeds, mode, extra) { let best = null;
  for (const family of fams) for (const policy of ["greedy", "cover"]) for (const cfg of [null, { amp: 3 }]) for (let seed = 1; seed <= seeds; seed++) {
    const spec = { family, deck: "stack", extra: extra || EXTRA, policy, seed, enemy: PERK_EN[(seed + famIds.indexOf(family)) % PERK_EN.length], mode, perks, holster: "NUDGE", enBonus: seed % 2 ? 2 : 0 }; if (cfg) spec.cfg = cfg;
    const p = proven(spec); if (!best || p.ok.length > best.ok.length) best = p; if (best.ok.length === perks.length) return best; }
  return best; }
{ let todo = FIGHTP.filter(id => !["SHOT", "REACH"].includes(id)), round = 0;
  while (todo.length && round < 40) { const grp = todo.slice(0, 6); const fams = [0, 1, 2].map(q => famIds[(round * 3 + q) % famIds.length]);
    const best = bestOf(grp, fams, 4, ["block", "", "core"][round % 3]);
    if (best.ok.length) { perkRecs.push(best); for (const id of best.ok) perkHave["perk:" + id] = 1; }
    todo = todo.filter(id => !grp.includes(id)).concat(grp.filter(id => !best.ok.includes(id))); round++; }
  /* v24: a perk the rounds did not prove gets its own search, in the family and with the cards its line needs: [families, extra cards, integrity mode] */
  const NEEDX = { NECRO: [["virus"], ["VIRUS", "VIRUS"], ""], HANDOFF: [["mark"], ["PAINT", "PAINT", "MARK"], ""], AFTER: [["delay"], ["DELAY", "DELAY"], ""], CHAINB: [["splash"], ["ALL", "RANGE"], ""], WARM: [["fire"], ["HOT", "HOT"], ""],
    REFIT: [["rewire"], ["TURRET", "WALLMODE", "MEDIC", "SIGMODE"], ""], RETOOL: [["rewire"], ["TURRET", "WALLMODE", "MEDIC"], ""], I_SPAREPARTS: [["rewire"], ["TURRET", "WALLMODE", "SIGMODE"], ""], I_QUICKCHANGE: [["rewire"], ["TURRET", "WALLMODE"], ""],
    BADW: [["haywire"], ["HAYWIRE", "HAYWIRE"], ""], SHORTF: [["haywire"], ["HAYWIRE", "PUPPET"], ""], I_STRAY: [["haywire"], ["HAYWIRE", "PUPPET"], ""], I_REMOTE: [["haywire"], ["HAYWIRE", "PUPPET"], ""],
    I_LEECH: [["drain"], ["TOXIN", "TOXIN", "TOXIN"], ""], I_BLOODBANK: [["drain"], ["OVERDRAW", "OVERDRAW"], ""], I_FILTER: [["virus", "mark"], ["GLITCH", "GLITCH"], ""], I_ETCHING: [["virus"], ["VIRUS", "VIRUS"], ""], I_SNAPNUDGE: [["pointer"], ["NUDGE"], ""],
    I_RECLAIM: [famIds, [], "block"], I_BALLAST: [famIds, [], "block"], I_LASTLINE: [famIds, [], "block"] };
  for (const id of FIGHTP.filter(x => !["SHOT", "REACH"].includes(x) && !perkHave["perk:" + x])) { const nx = NEEDX[id] || [famIds, [], ""]; let best = null;
    for (const mode of [nx[2], "block", ""].filter((m, n, a) => a.indexOf(m) === n)) { best = bestOf([id], nx[0], 10, mode, EXTRA.concat(nx[1])); if (best.ok.length) break; }
    if (best.ok.length) { perkRecs.push(best); perkHave["perk:" + id] = 1; } }
  /* the signature minors, once per family: EXTRA MAG and LONG ARM change something else for every signature card */
  for (const family of famIds) { const best = bestOf(["SHOT", "REACH"], [family], 12, "");
    if (best.ok.length) { perkRecs.push(best); for (const id of best.ok) perkHave["sig:" + family + ":" + id] = 1; } }
}
const perkWant = FIGHTP.filter(id => !["SHOT", "REACH"].includes(id)).map(id => "perk:" + id).concat(famIds.map(f => "sig:" + f + ":SHOT"), famIds.filter(f => FW.SIG_REACH[FW.FAMILIES[f].sig] !== "none").map(f => "sig:" + f + ":REACH"));
const perkMiss = perkWant.filter(k => !perkHave[k]);
Object.assign(FW.CFG, CFG0);

/* unique fights (v21): the unique is in the deck and starts in the hand (SECOND HOLSTER). Kept only when the card was played and the fight is different with the card's LINE switched off (its cost stays on in both). */
const UQX = ["TURRET", "TURRET", "PAINT", "SIDEEFFECT", "MARK", "WIDEBAND", "AMPLIFIER", "SPOILS", "LIFELINE", "DEADLINE", "RANGE", "RANGE", "ALL", "JAM", "VIRUS", "VIRUS", "DELAY", "FORTIFY", "FORTIFY", "NUDGE", "BLACKOUT"];
const CLSFAM = { SAPPER: "virus", FIXER: "block", HACKER: "mark", GUNNER: "fire" };
const stripU = r => JSON.stringify(r.steps.map(st => { const d = st.digest.slice(); d[8] = 0; return [st.play || 0, d]; }));
const uqRecs = [], uqMiss = [];
for (const uid in FW.UNIQUES) { const U = FW.UNIQUES[uid], k = U.card; let got = null;
  const fams = [U.fam || CLSFAM[U.cls]].concat(famIds.filter(f => f !== (U.fam || CLSFAM[U.cls])));
  /* integrity "block" first; a line that needs a longer fight (CROSSFIRE NEXUS) is then searched with integrity off */
  search: for (const [mode, ns] of [["block", 8], ["", 24]]) for (const family of fams) for (const policy of ["cover", "greedy"]) for (let seed = 1; seed <= ns; seed++) {
    const spec = { family, deck: "grown", extra: UQX.concat(k, U.adds || []), policy, seed, enemy: enemyIds[(seed + famIds.indexOf(family)) % enemyIds.length], mode, perks: ["HOLSTER", "I_NEURAL", "I_PLAGUE"], holster: k, enBonus: 2, unique: k };
    const a = record(spec); if (!a.cov.includes("card:" + k)) continue;
    FW.CARDS[k].off = true; const b = record(spec); delete FW.CARDS[k].off;
    if (stripU(a) !== stripU(b)) { got = a; break search; } }
  if (got) { got.cov = got.cov.concat("unique:" + k); got.unique = k; uqRecs.push(got); } else uqMiss.push("unique:" + k); }
Object.assign(FW.CFG, CFG0);
/* elite fights (v22b): the two fight inputs corpHpBonus and enrageShift. A fight is kept only when taking EACH input out alone changes it. */
const eliteRecs = [], eliteMiss = [];
{ let got = null; search: for (const family of ["virus", "chain", "block"]) for (let seed = 1; seed <= 30; seed++) { const base = { family, deck: "grown", policy: "greedy", seed, enemy: "warden", mode: "block" };
    const a = record(Object.assign({ corpHpBonus: 2, enrageShift: 3 }, base)), b = record(Object.assign({ enrageShift: 3 }, base)), c = record(Object.assign({ corpHpBonus: 2 }, base));
    const e = x => JSON.stringify([x.steps.length, x.end.state.w, x.end.turn, x.end.outcome]); if (e(a) !== e(b) && e(a) !== e(c) && a.cov.includes("enrage")) { got = a; break search; } }
  if (got) { got.cov = got.cov.concat("input:corpHpBonus", "input:enrageShift"); got.elite = 1; eliteRecs.push(got); } else eliteMiss.push("input:corpHpBonus+enrageShift"); }
/* the guided first fight (v25): one fight per integrity mode; the greedy policy plays on after the four forced steps */
const guideRecs = ["block", "core", ""].map((mode, n) => { const r = record({ family: ["virus", "chain", "block"][n], deck: "starter", policy: "greedy", seed: n + 1, enemy: FW.GUIDE.enemy, mode }); r.guide = 1; r.cov = r.cov.concat("input:guide"); return r; });
{ const orders = {}; for (let sd = 1; sd <= 20; sd++) orders[sd] = FW.rackOrder(sd);
  put("rack.json", { note: "The street-end racks (designer 2026-12-10 \"1: All, 2A\"; ENGINE_ORDER.md section M). racks: the set, in engine order (the enemies are in enemies.json, tier RACK). The set is shuffled once by the campaign seed (rule: section M point 2); street n (0-based) ends in order[n % racks.length]. orders: that order for seeds 1 to 20, as a check. Every number is a placeholder.", racks: FW.RACKS, multiplier: 69069, orders }); }
put("guide.json", { note: "The guided first fight (designer 2026-12-10). Start it with newFight(enemy, seed, family): the deck given is ignored (deck below, then the family's signature card, drawn in this order, no shuffle before the first reshuffle), perks, holster and enBonus are ignored. steps = the forced moves in order: while one is left, canPlay allows only that card on that wedge (do = play: card k on slot i) and endTurn returns null unless the step is a send. pre = lines shown before the step, read one by one. after = lines with no forced move (t = the turn they show on; no t = until the fight ends). at = what the arrow points at (card, send, forecast, needle, taken, corp, defend, wheel). The count of steps done (gi) is in the digest, before the board. The fight gives no reward and its integrity is not banked (page rule; the port decides).", enemy: FW.GUIDE.enemy, deck: FW.GUIDE.deck, steps: FW.GUIDE.steps, after: FW.GUIDE.after });
/* the HQ boss (v26): AUTOCLAVE with bench assists, at 0 / 3 / 5 sites held. Kept: one fight per held set, plus the first that reaches phase 3 and the first won, when the others did not */
const bossRecs = [], bossMiss = [];
{ const ALLH = Object.keys(FW.BOSS.autoclave.sites), BENCH = Object.keys(FW.ASSIST); const all = [];
  for (const held of [[], ALLH.slice(0, 3), ALLH]) for (const family of ["virus", "chain", "block", "delay"]) for (const policy of ["greedy", "cover"]) for (let seed = 1; seed <= 3; seed++) { const r = record({ family, deck: "grown", policy, seed, enemy: "autoclave", mode: "block", held, bench: BENCH, extra: ["NUDGE", "NUDGE"], maxT: 40 }); r.boss = 1; r.cov = r.cov.concat("input:held:" + held.length, "input:bench"); all.push(r); }
  const need = ["input:held:0", "input:held:3", "input:held:5", "boss:phase2", "boss:phase3", "boss:sealed", "outcome:win", "outcome:lose", "card:NUDGE"].concat(BENCH.map(c => "assist:" + c)); const got = {};
  for (const k of need) { if (got[k]) continue; const r = all.find(x => x.cov.includes(k)); if (!r) { bossMiss.push("boss:" + k); continue; } if (!bossRecs.includes(r)) bossRecs.push(r); for (const q of r.cov) got[q] = 1; } }
put("boss.json", { note: "The HQ boss AUTOCLAVE and the bench assists (designer 2026-12-10; ENGINE_ORDER.md section L). Start the boss with newFight(\"autoclave\", seed, family, deck, {held: [site ids or ability ids], bench: [classes]}). held: each tier 3 site held switches its ability OFF (sites). bars: barrier boundaries as needle positions (3 = between the 2 and 3 o'clock wedges). order: the quarantine order by slot. Every number is a placeholder.", boss: FW.BOSS, order: FW.QORD, assists: FW.ASSIST, assist_numbers: { GUNNER: FW.CFG.asGun, SAPPER: FW.CFG.asCharge, HACKER: FW.CFG.asJam, FIXER: FW.CFG.asBlock } });
const index = []; let nsteps = 0;
chosen.map(ri => recs[ri]).concat(leverRecs, perkRecs.map(p => { p.rec.proven = p.ok; p.rec.cov = p.rec.cov.concat(p.ok.map(id => "perk:" + id)); return p.rec; }), uqRecs, eliteRecs, guideRecs, bossRecs).forEach((r, n) => { const id = String(n + 1).padStart(2, "0") + "_" + r.spec.family + "_" + r.spec.enemy + "_" + r.spec.deck + "_" + r.spec.policy + "_s" + r.spec.seed + (r.spec.mode ? "_" + r.spec.mode : "") + (r.boss ? "_boss_h" + r.spec.held.length : r.guide ? "_guided" : r.elite ? "_elite" : r.spec.unique ? "_unique_" + r.spec.unique.toLowerCase() : r.spec.perks ? "_perks" : r.spec.cfg ? "_lever" : "");
  const head = { id, enemy: r.spec.enemy, seed: r.spec.seed, family: r.spec.family, mode: r.spec.mode, cfg: r.spec.cfg || {}, perks: r.spec.perks || [], holster: r.spec.perks ? r.spec.holster : "", en_bonus: r.spec.perks ? r.spec.enBonus : 0, corp_hp_bonus: r.spec.corpHpBonus || 0, enrage_shift: r.spec.enrageShift || 0, held: r.spec.held || [], bench: r.spec.bench || [], deck: r.deck, start: r.start };
  fs.writeFileSync(path.join(GOLD, id + ".json"), "{\n" + Object.keys(head).map(k => JSON.stringify(k) + ":" + JSON.stringify(head[k])).join(",\n") + ",\n\"steps\":[\n" + r.steps.map(x => JSON.stringify(x)).join(",\n") + "\n],\n\"end\":" + JSON.stringify(r.end) + "\n}\n");
  nsteps += r.steps.length; index.push({ file: id + ".json", outcome: r.end.outcome || "open", turns: r.end.turn, steps: r.steps.length, cfg: r.spec.cfg || {}, perks: r.spec.perks || [], perks_proven: r.proven || [], unique_proven: r.unique || "", corp_hp_bonus: r.spec.corpHpBonus || 0, enrage_shift: r.spec.enrageShift || 0, covers: r.cov }); });
const missing = Object.keys(want).filter(k => !have[k]).concat(leverMiss, perkMiss, uqMiss, eliteMiss, bossMiss);
/* reward offers: the four cards offered after fights 1 and 2 */
const offers = []; for (const f of famIds) for (const seed of [1, 2, 3]) { const run = FW.newRun(f, seed, ""); const o1 = FW.offer(run); FW.take(run, o1.slice(0, 2)); offers.push({ family: f, seed, after_fight_1: o1, taken: o1.slice(0, 2), after_fight_2: FW.offer(run), reward_pool: FW.rewardPool(run) }); }
fs.writeFileSync(path.join(GOLD, "offers.json"), JSON.stringify({ note: "FW.offer for a new run; the first two cards are taken after fight 1.", offers }, null, 1) + "\n");
fs.writeFileSync(path.join(GOLD, "index.json"), JSON.stringify({ note: "Golden fights. cfg = the levers set off their defaults for that fight (empty = all defaults; set them on FW.CFG before the fight, reset after). A step is a play [hand index, wedge index or -1] or an end of turn (SEND IT + the wheel turning). digest = the state after the step (layout in README.md). board on an end step = the wheel right after SEND IT, before the wheel turns; the preview made before SEND IT gives the same board.", fights: index, covered: Object.keys(have).concat(Object.keys(perkHave), uqRecs.map(r => "unique:" + r.unique)).sort(), not_covered: missing }, null, 1) + "\n");
const info = { engine: (engineSrc.match(/Four-wedge fight engine \(([^)]*)\)/) || [])[1], engine_block_sha256: crypto.createHash("sha256").update(engineSrc).digest("hex"), cards: Object.keys(cards).length, statuses: Object.keys(FW.STATUSES).length,
  enemies: Object.keys(FW.ENEMIES).length, families: famIds.length, golden_fights: chosen.length + leverRecs.length + perkRecs.length + uqRecs.length + eliteRecs.length + guideRecs.length + bossRecs.length, guided_fights: guideRecs.length, boss_fights: bossRecs.length, unique_fights: uqRecs.length, lever_fights: leverRecs.length, perk_fights: perkRecs.length, perks_fight: FIGHTP.length, golden_steps: nsteps, candidates: recs.length, not_covered: missing };
put("export_info.json", info); console.log(JSON.stringify(info, null, 1));
if (missing.length) { console.error("NOT COVERED: " + missing.join(", ")); process.exit(2); }
