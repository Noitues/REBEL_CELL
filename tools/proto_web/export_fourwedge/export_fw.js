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
    rule_text: CARDTXT[k] || "", readings: CARDFX[k] || null,
    face: { attack: f.attack, defend: f.defend, heal: f.heal, status: f.status, line: f.line, timing: f.timing, multiplier: f.multiplier, duration: f.duration, rewrites: f.rewrites } }; }
put("cards.json", { note: Object.keys(cards).length + " cards. plays_as: buff = sits on one of your wedges and is used up when the wedge acts; now = acts when played; power = lasts the fight. readings = [ATTACK, DEFEND, HEAL, STATUS] page text for a buff. The RULE of each card is in the engine (info / doAct / play); rule_text is the page's one-line wording.", cards });
const STATE_DESC = { BLOCK: ["w.blk > 0", "soaks damage"], IMMUNE: ["w.res has a key", "that status cannot land on it"], FORTIFIED: ["w.blk > 0 and (w.kb > 0 or BULWARK on a wedge of yours)", "its block does not clear"],
  EMPOWERED: ["holds AMP, or corp offensive wedge while enrage > 0", "its action is +n"], HASTED: ["holds OVERCLOCK", "acts once more"], HOT: ["holds HOT", "each action after the first +2, +3, +4"],
  LATE: ["holds DELAY", "acts once more in the late step"], LOCKED_ON: ["holds LOCKON", "counts as under a needle"], CONVERTED: ["info(s,i).t differs from w.t (a mode card, or w.sd)", "acts as another wedge type this turn"],
  THREAT: ["corp wedge under a needle", "acts twice and adds the enemy's signature status"], UNDER_NEEDLE: ["pos(s,i) is a needle slot", "acts twice"], JUST_TAKEN: ["w.fl", "changed sides this turn; sits out until the next turn"],
  REFLECTING: ["w.rf (REFLECT on the DEFEND that guarded it)", "the damage its block stops goes back to the attacker"], COUNTER: ["w.cm (COUNTERMEASURE on the DEFEND that guarded it)", "a wedge that hits it gets JAM 1"],
  MIRROR: ["w.mir (REFLECT on a STATUS wedge: the wedge itself)", "a status aimed at it goes back to the sender"], LEECH: ["w.dr (DRAIN on the DEFEND that guarded it)", "it restores health equal to the damage its block stops"] };
put("statuses.json", { note: "statuses = counts on a wedge (w.st), cap status_cap each. reading 1 = a status card with the four readings. leaves / hook / sides DESCRIBE the rule; the decay itself is hand-written in the resolver (see ENGINE_ORDER.md). wedge_states are names for conditions the engine already has (FW.states); nothing resolves from them. The guard states REFLECTING, COUNTER, MIRROR, LEECH (tag sheet v3) clear at the wedge's side's next block reset and when the wheel turns. other_flags have no sheet name.",
  status_cap: FW.CFG.stMax, statuses: FW.STATUSES, reading_statuses: FW.STAT,
  wedge_states: FW.STATE_NAMES.map(id => ({ id, when: STATE_DESC[id][0], means: STATE_DESC[id][1] })),
  other_flags: { hw: "HARDWIRE: its buffs are not used up", sd: "corp mode for this turn: true = WALL MODE (acts as a DEFEND), 2 = FIELD MEDIC (HEAL), 3 = TURRET MODE (ATTACK), 4 = SIGNAL MODE (STATUS)" } });
const families = {}; for (const f in FW.FAMILIES) { const F = FW.FAMILIES[f]; families[f] = { id: f, name: F.nm, cls: F.cls, signature: F.sig, grow: F.grow, idea: F.idea, counter_enemy: FW.COUNTER[f] || "" }; }
put("families.json", { note: "A family = its signature + the cards it grows into. Reward pool of an operative = the grow cards of every family of its class + pool. Signatures are never offered.", families, pool: FW.POOL, basic: ["AMP", "RANGE", "OVERCLOCK", "SPIKE"], starter_deck: FW.STARTER("<signature>"), uncommon: L.engineConst(engineSrc, "UNC") });
put("targets.json", { note: "Who a card may be played on (FW.canPlay is the rule).", targets: {
  TG_OWN_WEDGE: "one of your wedges (every buff; FORTIFY, FIRE NOW, TRIAGE, HARDWIRE). Extra limits: only_on type; a mode card not on a wedge already of that type; TRIAGE not on the core or a full wedge; OVERDRAW needs more than CFG.overdraw health and not the core; FIRE NOW not on a just-taken wedge; HARDWIRE not twice",
  TG_CORP_WEDGE: "any corp wedge", TG_THREAT_WEDGE: "a corp wedge under a needle", TG_NEAR_NEEDLE: "any wedge one step from a needle (NUDGE turns the wheel so it is under it)",
  TG_HAYWIRE_WEDGE: "a corp wedge with HAYWIRE > 0", TG_WEAK_CORP_WEDGE: "a corp wedge with health below CFG.execHp (EXECUTE)", TG_ANY_WEDGE: "the four mode cards: one of your wedges not already that type (buff), or a corp wedge that is not that type and holds no corp mode yet (one turn)",
  TG_NO_TARGET: "no wedge (index -1). A power already in play cannot be played again" } });
const enemies = {}; for (const e in FW.ENEMIES) { const E = FW.ENEMIES[e];
  enemies[e] = { id: e, name: E.nm, tier: E.tier, wedge_hp: E.hp, walls: E.walls || [], signature_status: E.sig, power: E.pw || "", power_text: E.pw ? EPW[E.pw] : "",
    layout: E.layout.split(" ").map((c, i) => ({ slot: i, owner: c[0] === "P" ? "PLAYER" : "CORP", type: { A: "ATTACK", D: "DEFEND", H: "HEAL", S: "STATUS" }[c[1]] })),
    spins: E.spins, opening: E.opening, loop: E.loop, enrage_from: E.enrageFrom }; }
put("enemies.json", { note: "Corp side, fixed (never scales off the player). layout: 12 slots clockwise. spins: wheel steps per turn, cycled (turn t uses spins[(t-1) % n]). opening / loop: the buffs the corp puts on its wedges at the start of each turn, [target, card]; target = a slot or \"N\" = every corp wedge under a needle that turn. A wall slot has double health.", enemies, run_order: FW.RUN, counter_by_family: FW.COUNTER });
put("config.json", { note: "Lever defaults (FW.CFG) and the fight setup. integrity modes: \"\" = off, \"core\" = your HEAL wedge is the operative, \"block\" = each wedge the corp takes costs 1 after intBlock free ones.",
  wedges: FW.N, needles: FW.NEEDLES, cfg: FW.CFG, type_order: ["HEAL", "DEFEND", "STATUS", "ATTACK"], sides_order: ["PLAYER", "CORP", "LATE (player DELAY wedges)", "TICK"],
  fight_setup: { player_wedge_hp: FW.CFG.pHp, hand: FW.CFG.hand, energy: FW.CFG.energy, turn1: "every corp wedge starts with JAM 1 (2 under a needle): no health loss on turn 1", deck: "starter_deck of the family unless a deck is passed" },
  run: { fights: 3, enemies: "run_order, fight 2 = the family's counter enemy where one exists", reward: "after fights 1 and 2: 4 cards offered (FW.offer), take 2", fight_seed: "run seed + fight index * 101" } });
{ const s = { rng: Math.imul(1, 2654435761) | 0 }; const src = L.fnSrc(engineSrc, "rnd") + "\n" + L.fnSrc(engineSrc, "shuffle");
  const samples = {}; for (const seed of [1, 2, 3, 12345]) { const fs2 = FW.newFight("intake", seed, "virus"); samples[seed] = { rng_after_setup: fs2.rng, hand: fs2.hand, draw_top_last: fs2.draw }; }
  put("rng.json", { note: "One stream per fight: s.rng (int32). Seeded rng = imul(seed, 2654435761) | 0. Only the draw pile shuffle uses it (at setup and when the discard pile is reshuffled). A run has its own stream for offers: (imul(seed, 40503) | 0) + imul(fight index + 1, 7919).", source: src, start_state_seed1: s.rng, samples_intake_virus_starter: samples }); }

/* ---------- goldens ---------- */
const famIds = Object.keys(FW.FAMILIES), enemyIds = Object.keys(FW.ENEMIES), MODES = ["", "core", "block"], MAXT = 14;
const lcg = seed => { let x = (seed * 2654435761) >>> 0; return () => { x = (Math.imul(x, 1664525) + 1013904223) >>> 0; return x / 4294967296; }; };
function deckOf(f, kind) { if (kind === "starter") return null; const F = FW.FAMILIES[f], q = famIds.indexOf(f); let d = FW.STARTER(F.sig).concat(F.grow);
  for (let n = 0; n < 4; n++) d.push(FW.POOL[(q * 3 + n) % FW.POOL.length]);
  if (kind === "stack") d = d.concat(F.sig, F.sig, F.grow, F.grow);
  if (kind === "class") for (const g of famIds) if (g !== f && FW.FAMILIES[g].cls === F.cls) d = d.concat(FW.FAMILIES[g].sig, FW.FAMILIES[g].grow);
  return d; }
const score = c => { let v = 0; for (const w of c.w) v += w.o === "P" ? 20 + w.hp : -w.hp; return v + (c.outcome === "win" ? 1000 : c.outcome === "lose" ? -1000 : 0); };
function pick(s, policy, R, seen) { const mv = FW.moves(s); if (!mv.length) return null;
  if (policy === "cover") { /* PUPPET needs a haywire wedge first: set it up when both are in hand */
    if (s.hand.includes("PUPPET") && !seen.PUPPET && s.en >= 2 && !mv.some(m => s.hand[m.h] === "PUPPET")) { const hm = mv.filter(m => s.hand[m.h] === "HAYWIRE"); if (hm.length) return hm[Math.floor(R() * hm.length)]; }
    if (R() < 0.12) return null; const fresh = mv.filter(m => !seen[s.hand[m.h]]); const pool = fresh.length ? fresh : mv; return pool[Math.floor(R() * pool.length)]; }
  let best = null, bv = score(FW.preview(s).after);
  for (const m of mv) { const c = FW.clone(s); FW.play(c, m.h, m.i); const v = score(c.outcome ? c : FW.preview(c).after); if (v > bv) { bv = v; best = m; } }
  return best; }
const CFG0 = JSON.parse(JSON.stringify(FW.CFG));
function record(spec) { Object.assign(FW.CFG, CFG0, spec.cfg || {}); const deck = deckOf(spec.family, spec.deck); const s = FW.newFight(spec.enemy, spec.seed, spec.family, deck, { mode: spec.mode });
  const R = lcg(spec.seed * 977 + famIds.indexOf(spec.family) * 31 + enemyIds.indexOf(spec.enemy)), seen = {}, cov = {}, steps = [];
  const note = () => { s.w.forEach((w, i) => { for (const k in w.st) if (w.st[k] > 0) cov["status:" + k + ":" + w.o] = 1; for (const n of FW.states(s, i)) cov["state:" + n] = 1; if (w.sd) cov["corpmode:" + ({ 2: "MEDIC", 3: "TURRET", 4: "SIGMODE" }[w.sd] || "WALLMODE")] = 1; }); if (s.enr > 0) cov["enrage"] = 1; };
  cov["enemy:" + spec.enemy] = cov["mode:" + (spec.mode || "off")] = cov["family:" + spec.family] = 1; note();
  const start = L.digest(FW, s);
  while (!s.outcome && s.turn <= MAXT) { let m, guard = 0;
    while (!s.outcome && guard++ < 40 && (m = pick(s, spec.policy, R, seen))) { const k = s.hand[m.h]; if (k === "MEDIC" && s.w[m.i].o === "P") cov["medic:own"] = 1; if (!FW.play(s, m.h, m.i)) throw new Error("illegal move");
      seen[k] = cov["card:" + k] = 1; note(); steps.push({ play: [m.h, m.i], card: k, digest: L.digest(FW, s) }); }
    if (s.outcome) break;
    const pv = FW.preview(s); const r = FW.endTurn(s); if (pv.board !== r.board) throw new Error("preview != result in " + JSON.stringify(spec));
    for (const e of r.ev) { cov["event:" + e.k + (e.late ? ":late" : "")] = 1; for (const f of e.fx) if (f.flip) cov["take:" + f.flip] = 1;
      /* the guard states live inside SEND IT (set by a DEFEND / STATUS action, cleared when the wheel turns): read them from the event snapshots */
      if (e.snap) for (const w of e.snap) { if (w.rf) cov["state:REFLECTING"] = 1; if (w.cm) cov["state:COUNTER"] = 1; if (w.mir) cov["state:MIRROR"] = 1; if (w.dr) cov["state:LEECH"] = 1; } } note();
    steps.push({ end: 1, events: r.ev.map(e => [e.k, e.i, e.o || "", e.late ? 1 : 0]), board: JSON.parse(r.board), digest: L.digest(FW, s) }); }
  cov["outcome:" + (s.outcome || "open")] = 1;
  return { spec, deck: deck || FW.STARTER(FW.FAMILIES[spec.family].sig), start, steps, end: { outcome: s.outcome, turn: s.turn, state: s }, cov: Object.keys(cov).sort() }; }
const cands = []; let ci = 0;
for (const family of famIds) for (const deck of ["starter", "grown", "class", "stack"]) for (const policy of ["greedy", "cover"]) for (let seed = 1; seed <= 3; seed++) {
  const enemy = ci % 4 === 1 && FW.COUNTER[family] ? FW.COUNTER[family] : enemyIds[(ci + famIds.indexOf(family)) % enemyIds.length];
  cands.push({ family, deck, policy, seed: seed + famIds.indexOf(family) * 10, enemy, mode: MODES[Math.floor(ci / 2) % 3] }); ci++; }
const recs = cands.map(record);
const want = {}; for (const k in FW.CARDS) want["card:" + k] = 1; for (const k in FW.STATUSES) want["status:" + k + ":C"] = 1; for (const n of FW.STATE_NAMES) want["state:" + n] = 1;
for (const e of enemyIds) want["enemy:" + e] = 1; for (const m of ["off", "core", "block"]) want["mode:" + m] = 1; for (const k of ["outcome:win", "outcome:lose", "take:P", "take:C", "event:act:late", "event:tick", "event:skip", "enrage", "corpmode:WALLMODE", "corpmode:MEDIC", "corpmode:TURRET", "corpmode:SIGMODE", "medic:own"]) want[k] = 1;
const have = {}, chosen = [];
Object.assign(FW.CFG, CFG0);
for (;;) { let best = -1, bn = 0; recs.forEach((r, i) => { if (chosen.includes(i)) return; const n = r.cov.filter(c => !have[c]).length; if (n > bn) { bn = n; best = i; } }); if (best < 0) break; chosen.push(best); for (const c of recs[best].cov) have[c] = 1; }
for (const f of famIds) for (const pol of ["greedy", "cover"]) if (chosen.length < 36 && !chosen.some(i => recs[i].spec.family === f && recs[i].spec.policy === pol)) { const i = recs.findIndex((r, j) => !chosen.includes(j) && r.spec.family === f && r.spec.policy === pol); if (i >= 0) chosen.push(i); }
chosen.sort((a, b) => a - b);
/* lever fights: one or more levers off their defaults. A seed is kept only when its lever card was played and the fight ends in a different state than with the defaults. */
const LEVERS = [["fire", "intake", { hot: 2 }, ["HOT"]], ["delay", "sepsis", { probe: 2 }, ["PROBE"]], ["chain", "firebreak", { cascade: 2 }, ["CASCADE"]], ["splash", "intake", { firestorm: 2 }, ["FIRESTORM"]],
  ["virus", "purge", { sterile: 2 }, ["VIRUS"]], ["disable", "warden", { weakened: 2 }, ["WEAKENED"]], ["mark", "strike", { exposed: 2, exploit: 2, sideEffect: 2 }, ["EXPOSED", "EXPLOIT", "SIDEEFFECT"]]];
const leverRecs = [], leverMiss = [];
for (const [family, enemy, cfg, need] of LEVERS) { let got = null;
  for (let seed = 1; seed <= 40 && !got; seed++) { const spec = { family, deck: "stack", policy: "cover", seed, enemy, mode: "" };
    const a = record(Object.assign({ cfg }, spec)); if (!need.every(k => a.cov.includes("card:" + k))) continue;
    const b = record(spec); if (JSON.stringify(a.end.state) !== JSON.stringify(b.end.state)) got = a; }
  if (got) leverRecs.push(got); else leverMiss.push("lever:" + Object.keys(cfg).join("+")); }
Object.assign(FW.CFG, CFG0);
const index = []; let nsteps = 0;
chosen.map(ri => recs[ri]).concat(leverRecs).forEach((r, n) => { const id = String(n + 1).padStart(2, "0") + "_" + r.spec.family + "_" + r.spec.enemy + "_" + r.spec.deck + "_" + r.spec.policy + "_s" + r.spec.seed + (r.spec.mode ? "_" + r.spec.mode : "") + (r.spec.cfg ? "_lever" : "");
  const head = { id, enemy: r.spec.enemy, seed: r.spec.seed, family: r.spec.family, mode: r.spec.mode, cfg: r.spec.cfg || {}, deck: r.deck, start: r.start };
  fs.writeFileSync(path.join(GOLD, id + ".json"), "{\n" + Object.keys(head).map(k => JSON.stringify(k) + ":" + JSON.stringify(head[k])).join(",\n") + ",\n\"steps\":[\n" + r.steps.map(x => JSON.stringify(x)).join(",\n") + "\n],\n\"end\":" + JSON.stringify(r.end) + "\n}\n");
  nsteps += r.steps.length; index.push({ file: id + ".json", outcome: r.end.outcome || "open", turns: r.end.turn, steps: r.steps.length, cfg: r.spec.cfg || {}, covers: r.cov }); });
const missing = Object.keys(want).filter(k => !have[k]).concat(leverMiss);
/* reward offers: the four cards offered after fights 1 and 2 */
const offers = []; for (const f of famIds) for (const seed of [1, 2, 3]) { const run = FW.newRun(f, seed, ""); const o1 = FW.offer(run); FW.take(run, o1.slice(0, 2)); offers.push({ family: f, seed, after_fight_1: o1, taken: o1.slice(0, 2), after_fight_2: FW.offer(run), reward_pool: FW.rewardPool(run) }); }
fs.writeFileSync(path.join(GOLD, "offers.json"), JSON.stringify({ note: "FW.offer for a new run; the first two cards are taken after fight 1.", offers }, null, 1) + "\n");
fs.writeFileSync(path.join(GOLD, "index.json"), JSON.stringify({ note: "Golden fights. cfg = the levers set off their defaults for that fight (empty = all defaults; set them on FW.CFG before the fight, reset after). A step is a play [hand index, wedge index or -1] or an end of turn (SEND IT + the wheel turning). digest = the state after the step (layout in README.md). board on an end step = the wheel right after SEND IT, before the wheel turns; the preview made before SEND IT gives the same board.", fights: index, covered: Object.keys(have).sort(), not_covered: missing }, null, 1) + "\n");
const info = { engine: (engineSrc.match(/Four-wedge fight engine \(([^)]*)\)/) || [])[1], engine_block_sha256: crypto.createHash("sha256").update(engineSrc).digest("hex"), cards: Object.keys(cards).length, statuses: Object.keys(FW.STATUSES).length,
  enemies: enemyIds.length, families: famIds.length, golden_fights: chosen.length + leverRecs.length, lever_fights: leverRecs.length, golden_steps: nsteps, candidates: recs.length, not_covered: missing };
put("export_info.json", info); console.log(JSON.stringify(info, null, 1));
if (missing.length) { console.error("NOT COVERED: " + missing.join(", ")); process.exit(2); }
