/* TS-A (tag template drop A, 2026-11-30): the derivation tables of the tag schema. DATA ONLY: every new field is computed here from the
   page's own rows by a table; no JSON file is typed per row. export_proto.js calls deriveTags(OUTS, {ev, WARN}) after the ops merge; tag_check.js
   and balance/tag_census.js read the result. Template: docs/design/power_template/TAG_TEMPLATE.md @ 0308cf96f (branch claude/tag-template-9cb5a5);
   plan: docs/design/v2/TAG_SCHEMA_PLAN.md. Closed vocabulary: enum values are UPPER_CASE strings, field names snake_case, arrays for
   multi-value, `id` is the join key of every new file, no nesting deeper than one dict level. Old fields are never renamed or removed. */
"use strict";

const TEMPLATE_SHA = "d1e51e68c";   /* v1.1 (ADDENDUM_v1_1.md, data/tag_template_v1_1.json of branch claude/tag-template-9cb5a5); TS-A was 0308cf96f */
const MODES = ["NETRUN", "RAID", "CAMPAIGN"];

/* ------------------------------------------------------------------ vocabulary (template sections 2, 3, 5, 9) */
const FAMILY_IDS = ["GUARD", "JAM", "CORRODE", "BLAST", "HUNT", "FUSE", "STEER", "FLOW", "INTEL", "SURGE", "MOMENTUM", "RIG"];
const FAMILIES = {
  GUARD: { netrun_face: "BLOCK", raid_face: ["BLOCK", "MEND"], scaler: "guard / barricade hp" },
  JAM: { netrun_face: "DISABLE", raid_face: ["SLOW"], scaler: "jam stacks / held units" },
  CORRODE: { netrun_face: "VIRUS", raid_face: ["SHRED"], scaler: "virus / burn stacks, EXPOSED", new_raid_values: ["BURN"] },
  BLAST: { netrun_face: "SPLASH", raid_face: ["BOMBARD"], scaler: "units / segments hit" },
  HUNT: { netrun_face: "MARK", raid_face: ["SNIPE"], scaler: "marks / priority targets" },
  FUSE: { netrun_face: "DELAY", raid_face: ["TRAP"], scaler: "charges / armed traps", new_raid_values: ["TRAP"] },
  STEER: { netrun_face: "POINTER", raid_face: ["REDIRECT"], scaler: "moves / redirected units" },
  FLOW: { netrun_face: "ENERGY", raid_face: ["ECON"], scaler: "energy / credits" },
  INTEL: { netrun_face: "DRAW", raid_face: ["SUPPORT"], scaler: "cards drawn / reach granted" },
  SURGE: { netrun_face: "FIRE", raid_face: ["RATE"], scaler: "fires / shots", new_raid_values: ["RATE"] },
  MOMENTUM: { netrun_face: "CHAIN", raid_face: ["ON_KILL_CHAIN"], scaler: "takes / kills this turn or round" },
  RIG: { netrun_face: "POWER", raid_face: ["KIT"], scaler: "powers in play / stars / slots" },
};
/* derivation tables (plan "Derivation tables"; listed in tags.json legacy_map) */
/* TS-B: these four tables (fight tag -> family, raid role -> family, weapon type -> axis, status -> state_id) live in the PAGE (TAGDATA in campaign_auto.html), so the export and the engine cannot disagree */
const PAGE_TAGS = (() => {
  const fs = require("fs"), vm = require("vm"), path = require("path");
  const html = fs.readFileSync(process.env.HTML || path.join(__dirname, "..", "campaign_auto.html"), "utf8");
  const ctx = { structuredClone, console, Math, setTimeout }; vm.createContext(ctx);
  vm.runInContext(html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>")), ctx);
  return JSON.parse(vm.runInContext("JSON.stringify(TAGDATA)", ctx));
})();
const FIGHT_TAG_FAMILY = PAGE_TAGS.fight_tag_family;
const C2_TALENT = PAGE_TAGS.c2_talent || {}, C2_OPEN = PAGE_TAGS.c2_open || {};   /* v63 (talentBoth, C2): family + the number each talent grows; family -> fight-opening bonus */
const C1_FAMILY = PAGE_TAGS.c1_family || {};   /* v62 (gapC1, C1): per-object family for the 8 objects that had no build; the page table, read only when the export runs at gapC1 1 */
const RAID_ROLE_FAMILY = PAGE_TAGS.raid_role_family;
const RARITY_MAP = { start: "STARTER", common: "COMMON", uncommon: "UNCOMMON", rare: "RARE", unique: "UNIQUE", junk: "COMMON" /* junk is never offered: no template value for "none" */ };
const RAR_NUM = { 1: "COMMON", 2: "UNCOMMON", 3: "RARE" };   /* mods / devices keep AM.RAR's index; checked against AM.RAR by the exporter */
const FIRE_PATTERNS = ["AUTO", "HEAVY", "RAMP", "ALPHA", "BUILD", "TECH"];
const DAMAGE_TYPES = {
  KINETIC: { is: "bullets, blades, slugs", strong_vs: ["INFANTRY"], weak_vs: ["ARMOR"], state: null, feeds_family: null, netrun_face: "a payload hit" },
  ENERGY: { is: "lasers, plasma, arcs", strong_vs: ["ARMOR"], weak_vs: ["SHIELD"], state: "EXPOSED", feeds_family: ["HUNT", "SURGE"], netrun_face: "turret / node fire" },
  BURN: { is: "thermite, flame", strong_vs: ["INFANTRY"], weak_vs: ["ROBOT"], state: "BURNING", feeds_family: ["CORRODE"], netrun_face: "fire tick" },
  CRYO: { is: "freeze rounds, coolant", strong_vs: ["FAST"], weak_vs: ["VEHICLE"], state: "SLOWED", feeds_family: ["JAM"], netrun_face: "stun / delay a protocol" },
  SONIC: { is: "resonators, shock", strong_vs: ["SHIELD", "RANGED", "SWARM"], weak_vs: ["ARMOR"], state: "STUNNED", feeds_family: ["JAM", "BLAST"], netrun_face: "disable" },
  VIRUS: { is: "code, nanites, EMP-borne malware", strong_vs: ["ROBOT", "VEHICLE"], weak_vs: ["INFANTRY"], state: "CORRUPTED", feeds_family: ["CORRODE"], netrun_face: "virus" },
};
const DAMAGE_TAGS = {
  PIERCE: "passes through SHIELD", AP: "ignores ARMOR", EXPLOSIVE: "area on impact", LINE: "continues down the lane through every unit", CHAIN: "jumps to the next nearest unit",
  SPLIT: "divides its shots across fast or flying targets", INDIRECT: "arcs over walls and blockers", DELAYED: "lands N ticks later", TRAP: "fires on contact",
  DISRUPT: "stops a ROBOT / VEHICLE / device for a tick; breaks shield", KNOCKBACK: "pushes the unit back N cells", DOT: "the damage repeats each tick", SILENT: "no noise, no reveal",
};
const ENEMY_BODY = ["INFANTRY", "VEHICLE", "ROBOT", "BOSS"];
const ENEMY_BEHAVIOR = { speed: ["NORMAL", "FAST", "SLOW"], layer: ["GROUND", "FLYING"], reach: ["MELEE", "RANGED"], approach: ["DIRECT", "STEALTH"], entry: ["FRONT", "FLANK"], focus: ["OBJECTIVE", "OPERATIVES", "DEVICES"], group: ["SOLO", "SWARM"] };
const STATE_V1_1 = ["EMPOWERED", "HASTED", "DRAINED", "RESISTANT"];   /* TS-A2: new state words (FOCUS, TEMPO, THROTTLED, ADAPT / ANTIVIRUS) */
const HOLDERS = ["YOU", "YOURS", "CORP", "UNIT", "THEIRS"];            /* TS-A2: who holds a state: the runner / cell, your segment or operative, the wheel / corp side, a raid enemy, a corp segment */
const TARGET_STATE = ["JAMMED", "SLOWED", "FROZEN", "HELD", "BURNING", "CORRUPTED", "EXPOSED", "MARKED", "PULLED", "KNOCKED", "DISRUPTED", "STUNNED", "REVEALED", "HURT", "LOW_HP"];
const SEGMENT_STATE = ["MARKED", "INFECTED", "CORRODE", "EXPOSED", "WEAKENED", "STUN", "SEALED", "CHARGED", "GUARDED", "JAMMED"];
const SEGMENT_TYPE = ["CACHE", "CORE", "FIREWALL", "ICE", "NODE", "RELAY", "SPAWNER", "TURRET"];
const CLASSES = ["FIXER", "GUNNER", "HACKER", "SAPPER", "NEUTRAL"];
const OBJECT_TYPES = ["CARD", "UNIQUE", "IMPLANT", "TALENT", "WEAPON", "WEAPON_RIDER", "MOD", "DEVICE", "TRAIT", "TRAIT_SYNERGY", "CHAIN_SEAM", "RAID_RELIC", "SITE_ASSET", "CELL_DOCTRINE", "CLASS", "ASSIST"];
const AXES = {
  object_type: OBJECT_TYPES, scope: ["NETRUN", "RAID", "CAMPAIGN", "BOTH"], rarity5: ["STARTER", "COMMON", "UNCOMMON", "RARE", "EPIC", "UNIQUE"], tier: ["SIGNATURE", "MAJOR", "MINOR", "SEAM"],
  class: CLASSES, family: FAMILY_IDS, card_kind: ["ATTACK", "POWER", "POS"], keywords: ["EXHAUST", "INNATE", "RETAIN", "ONE_PER_CELL", "JUNK", "UNPLAYABLE"],
  card_target: ["NONE", "CORP", "CORPV", "OURS", "ADJ", "DIR"], lifetime: ["DECK", "FIGHT", "TURN"], origin: ["REWARD", "STARTER", "CREATED", "CORP"], enters: ["DRAW", "DISCARD", "HAND", "EXHAUST"],
  fire_pattern: FIRE_PATTERNS, damage_type: Object.keys(DAMAGE_TYPES), damage_tags: Object.keys(DAMAGE_TAGS), delivery: ["DIRECT", "PLACED", "AURA"], range_band: ["NEAR", "MID", "FAR"],
  position: ["CROSSING", "ALONE", "LINKED", "DUG_IN", "NO_GO", "FRONT"],
  strong_vs: [...ENEMY_BODY, ...[].concat(...Object.values(ENEMY_BEHAVIOR)).filter((v, i, a) => a.indexOf(v) === i), "ARMOR", "SHIELD"],
  applies: [...new Set([...TARGET_STATE, ...SEGMENT_STATE, ...STATE_V1_1])], applies_to: ["NETRUN", "RAID", "ASSIST"], state_id: [...new Set([...TARGET_STATE, ...SEGMENT_STATE, ...STATE_V1_1])], holder: HOLDERS,
  campaign_tag: ["CREW", "INFO", "WAR"], run_event: ["REWARD", "SHOP", "REST", "NETRUN_START", "NETRUN_END", "RAID_START", "RAID_END", "SITE_CLAIMED", "SITE_LOST", "LEVEL_UP", "MERGE"],
  segment_type: SEGMENT_TYPE, zone: ["HAND", "DRAW", "DISCARD", "EXHAUST"],
  enemy_body: ENEMY_BODY, enemy_behavior: ENEMY_BEHAVIOR,
  mode: MODES,
};
const NO_STATE_WORD = null;

/* ------------------------------------------------------------------ hook vocabulary (template section 5) */
const HOOK_TRIGGERS = [
  ["ON_FIGHT_START", ["NETRUN"]], ["ON_RAID_START", ["RAID"]], ["ON_TURN_START", ["NETRUN"]], ["ON_ROUND_START", ["RAID"]], ["ON_TURN_END", ["NETRUN"]], ["ON_ROUND_END", ["RAID"]],
  ["ON_FIRST", ["NETRUN", "RAID"]], ["ON_EVERY_NTH", ["NETRUN", "RAID"]], ["ON_APPLY", ["NETRUN", "RAID"]], ["ON_STATE_EXPIRES", ["NETRUN", "RAID"]], ["ON_DAMAGE_TAKEN", ["NETRUN", "RAID"]],
  ["ON_BLOCKED", ["NETRUN", "RAID"]], ["ON_LOSE", ["NETRUN", "RAID"]],
  ["ON_PLAY", ["NETRUN"]], ["ON_TAKE", ["NETRUN"]], ["ON_DRAW", ["NETRUN"]], ["ON_EXHAUST", ["NETRUN"]], ["ON_DISCARD", ["NETRUN"]], ["ON_SHUFFLE", ["NETRUN"]], ["ON_POINTER_LANDS", ["NETRUN"]],
  ["ON_FIRE", ["NETRUN"]], ["ON_CARD_ENTERS", ["NETRUN"]], ["ON_CHARGE_SET", ["NETRUN"]], ["ON_DETONATE", ["NETRUN", "RAID"]],
  ["ON_ENEMY_ACTS", ["NETRUN", "RAID"]], ["ON_TICK", ["RAID"]], ["ON_RAID_END", ["RAID"]], ["ON_FIGHT_END", ["NETRUN"]],
  ["ON_PLACE", ["RAID"]], ["ON_SHOT", ["RAID"]], ["ON_FIRST_SHOT", ["RAID"]], ["ON_HIT", ["NETRUN", "RAID"]], ["ON_KILL", ["RAID"]], ["ON_SMASH", ["RAID"]], ["ON_UNIT_ENTERS", ["RAID"]], ["ON_REDIRECT", ["RAID"]],
  ["ON_ASSIST_USED", ["CAMPAIGN"]], ["ON_REWARD", ["CAMPAIGN"]], ["ON_SHOP", ["CAMPAIGN"]], ["ON_LEVEL_UP", ["CAMPAIGN"]], ["ON_MERGE", ["CAMPAIGN"]], ["ON_SITE_CLAIMED", ["CAMPAIGN"]],
  ["ON_SITE_LOST", ["CAMPAIGN"]], ["ON_HEAT", ["CAMPAIGN"]],
];
const HOOK_FILTERS = [
  ["IF_FAMILY", MODES], ["IF_TARGET", ["RAID"]], ["IF_TARGET_STATE", ["NETRUN", "RAID"]], ["IF_DEFENSE", ["RAID"]], ["IF_SEGMENT_TYPE", ["NETRUN"]], ["IF_CLASS", MODES], ["IF_FIRE_PATTERN", ["RAID"]],
  ["IF_DAMAGE_TYPE", ["NETRUN", "RAID"]], ["IF_DAMAGE_TAG", ["RAID"]], ["IF_POSITION", ["RAID"]], ["IF_RANGE", ["RAID"]], ["IF_COUNT", MODES], ["IF_LOW", MODES], ["IF_SCOPE", MODES], ["IF_CHARGED", ["NETRUN"]],
];
const HOOK_SCALERS = [
  ["PER_COUNT", MODES], ["PER_STACK", ["NETRUN", "RAID"]], ["PER_STAR", ["RAID"]], ["PER_LEVEL", MODES], ["EQUAL_TO", MODES], ["X_COST", ["NETRUN"]], ["RAMP", ["RAID"]], ["MULTIPLY", MODES], ["PERMANENT", MODES],
];
const HOOK_VERBS = [
  ["DAMAGE", MODES], ["APPLY", MODES], ["CLEAR", MODES], ["PREVENT", MODES], ["GAIN", MODES], ["DRAW", ["NETRUN"]], ["CREATE", MODES], ["MOVE", ["NETRUN", "RAID"]], ["MOVE_CARD", ["NETRUN"]], ["BLOCK", MODES], ["PLACE", ["NETRUN", "RAID"]], ["REPEAT", MODES],
  ["CONVERT", MODES], ["CAPTURE", MODES], ["ADVANCE", MODES], ["MODIFY_RULE", MODES], ["SPREAD", MODES],
];

/* TS-A2: count ids the scaler PER_COUNT may name beyond the page counts (addendum section 4): [id, modes, arguments] */
const HOOK_COUNTS = [["kills", ["RAID"], "round | tick"], ["shots", ["RAID"], "tick | round"], ["armed_traps", ["RAID"], "reach"], ["charges", ["NETRUN", "RAID"], "wheel | ours | theirs"], ["LEFT", ["NETRUN"], "energy | marks | hand (at END TURN)"]];

/* page hook id (ops vocabulary `hooks`) -> template trigger. `approx` = no exact template word (reported as a candidate for a ruling). */
const HOOK_TRIGGER = {
  "play.before": "ON_PLAY", "play.after": "ON_PLAY", "take": "ON_TAKE", "take_first_turn": "ON_FIRST", "lose_seg": "ON_LOSE", "guard_block": "ON_BLOCKED", "power_played": "ON_PLAY",
  "card_played": "ON_PLAY", "draw_junk": "ON_DRAW", "fight.start": "ON_FIGHT_START", "turn.start": "ON_TURN_START", "end.pre": "ON_TURN_END", "end.energy_left": "ON_TURN_END",
  "end.marks": "ON_TURN_END", "end.after_ticks": "ON_TURN_END", "end.draw": "ON_TURN_END", "give_status": "ON_APPLY", "draw_card": "ON_DRAW", "proto.run": "ON_ENEMY_ACTS",
  "fire.ours": "ON_FIRE", "pointer.lands_corp": "ON_POINTER_LANDS", "pointer.lands_ours": "ON_POINTER_LANDS", "hit.after": "ON_HIT", "hit.overkill": "ON_TAKE",
  "hit.taken": "ON_DAMAGE_TAKEN", "hit.protocol_on_ours": "ON_DAMAGE_TAKEN", "area_hit": "ON_HIT", "end.ticks": "ON_TURN_END", "end.pre_charges": "ON_TURN_END", "charge.set": "ON_CHARGE_SET", "charge.detonate": "ON_DETONATE",
  "end.status": "ON_STATE_EXPIRES", "end.hand": "ON_TURN_END", "end.clean": "ON_TURN_END", "end.health": "ON_TURN_END", "turn.energy": "ON_TURN_END", "take_virus": "ON_TAKE",
  "r.round_start": "ON_ROUND_START", "r.tick_start": "ON_TICK", "r.shot": "ON_SHOT", "r.hit": "ON_HIT", "r.kill": "ON_KILL", "r.move": "ON_UNIT_ENTERS", "r.wall_press": "ON_BLOCKED",
  "r.wall_break": "ON_SMASH", "r.tick_end": "ON_TICK", "r.round_end": "ON_ROUND_END", "r.aftermath": "ON_RAID_END",
};
/* page hooks with no exact template word: the nearest word is used and the hook is listed (a ruling decides whether to add a word) */
const HOOK_APPROX = {};   /* TS-A2: empty (every page hook has a v1.1 trigger word; the arguments are in HOOK_ARGS) */
/* TS-A2: the argument a v1.1 trigger word takes for a page hook (the hook record names the word only) */
const HOOK_ARGS = {
  "hit.after": "ON_HIT (a hit dealt by us)", "area_hit": "ON_HIT(AREA)", "hit.overkill": "ON_TAKE + EQUAL_TO(overkill)", "proto.run": "ON_ENEMY_ACTS(protocol)", "r.tick_start": "ON_TICK(start)", "r.tick_end": "ON_TICK(end)",
  "r.aftermath": "ON_RAID_END", "end.energy_left": "ON_TURN_END + PER_COUNT(LEFT energy)", "end.marks": "ON_TURN_END + PER_COUNT(LEFT marks)", "end.hand": "ON_TURN_END + PER_COUNT(LEFT hand)", "turn.energy": "ON_TURN_END + PER_COUNT(LEFT energy)",
};
/* hooks whose END TURN leftover is a count argument: the hook record gets scaler PER_COUNT when the row names no count itself */
const LEFT_HOOKS = ["end.energy_left", "end.marks", "end.hand", "turn.energy"];
const OP_VERB = {
  hit: "DAMAGE", status: "APPLY", stack_mul: "APPLY", virus: "APPLY", virus_spread: "SPREAD", virus_purge_hit: "DAMAGE", heal: "BLOCK", clear_virus: "CLEAR", clear_debuffs: "CLEAR",
  runner_heal: "GAIN", draw: "DRAW", draw_to: "DRAW", draw_until_kind: "DRAW", energy: "GAIN", guard: "BLOCK", fire: "REPEAT", lockon: "APPLY", charge: "APPLY", charges_detonate: "DAMAGE",
  charges_advance: "ADVANCE", mark: "APPLY", unmark: "CLEAR", take: "CAPTURE", power: "CREATE", turn_flag: "MODIFY_RULE", scramble: "APPLY", disarm_type: "APPLY", nudge: "MOVE",
  wall_own: "PLACE", seal_own: "PLACE", wheel_status_reset: "CLEAR", junk_exhaust: "MOVE_CARD", shuffle_discard: "MOVE_CARD", spend_hp: "GAIN", branch: "MODIFY_RULE", trigger: "MODIFY_RULE",
  damage_mod: "MODIFY_RULE", start_status: "APPLY", start_mod: "MODIFY_RULE", named: "MODIFY_RULE", retake: "CAPTURE", cancel: "PREVENT", status_set: "APPLY", status_extend: "MODIFY_RULE",
  cost_mod: "MODIFY_RULE", rule_mod: "MODIFY_RULE", barrier: "BLOCK", immune: "PREVENT", replay_card: "REPEAT", junk_in: "CREATE", aim: "MOVE", aim_land: "MOVE", wall_corp: "PLACE",
  seal_corp: "PLACE", scrub: "CLEAR", defuse: "CLEAR", purge_marks: "CLEAR", mark_spread: "SPREAD", fight_flag: "MODIFY_RULE", health_mod: "MODIFY_RULE", play_lock: "PREVENT",
  r_act: "MODIFY_RULE", r_aura: "MODIFY_RULE", r_wave: "CONVERT", r_wave_append: "CREATE",
};
/* ops whose effect has no exact verb in the template (they are expressed as MODIFY_RULE or the nearest verb): candidates for a ruling */
const OP_NO_WORD = {};   /* TS-A2: empty (every op has a v1.1 verb; arguments and tags in OP_ARGS) */
/* TS-A2: how an op maps onto its v1.1 verb (arguments the hook record does not carry) */
const OP_ARGS = {
  clear_virus: "CLEAR(VIRUS)", clear_debuffs: "CLEAR(debuffs)", unmark: "CLEAR(MARKED)", purge_marks: "CLEAR(MARKED)", scrub: "CLEAR(state)", defuse: "CLEAR(CHARGED)", wheel_status_reset: "CLEAR(state, CORP)",
  cancel: "PREVENT(damage | state)", immune: "PREVENT(state)", play_lock: "PREVENT(play)", take: "CAPTURE(segment, YOU)", retake: "CAPTURE(segment, CORP)", junk_exhaust: "MOVE_CARD(junk, HAND, EXHAUST)",
  shuffle_discard: "MOVE_CARD(all, DISCARD, DRAW)", charges_advance: "ADVANCE(CHARGED, -n)", stack_mul: "APPLY(state, PER_STACK x MULTIPLY)", spend_hp: "GAIN(HP, -n) tag COST", power: "MODIFY_RULE lifetime FIGHT",
  turn_flag: "MODIFY_RULE lifetime TURN", fight_flag: "MODIFY_RULE lifetime FIGHT", health_mod: "MODIFY_RULE", r_wave: "CONVERT(unit A -> unit B)", r_wave_append: "CREATE(unit)",
};
/* the hook-record tag the addendum asks for (the hook shape is frozen at 4 keys: the tag is told here, not carried on the row) */
const OP_TAG = { spend_hp: "COST" };
const OP_LIFETIME = { power: "FIGHT", turn_flag: "TURN", fight_flag: "FIGHT" };
/* page condition -> template filter (null = a state test of the engine with no template filter) */
const COND_FILTER = {
  seg_taken_now: "IF_TARGET_STATE", seg_landing: null, seg_guarded: "IF_TARGET_STATE", seg_has_status: "IF_TARGET_STATE", seg_infected_or_marked: "IF_TARGET_STATE", seg_both_nb_ours: "IF_POSITION",
  seg_hp_le: "IF_LOW", seg_owner_corp: null, seg_marked: "IF_TARGET_STATE", seg_unmarked: "IF_TARGET_STATE", seg_no_charge: "IF_CHARGED", seg_opposite_corp: "IF_POSITION", seg_type_in: "IF_SEGMENT_TYPE",
  seg_not_scrambled: null, seg_not_lockon: null, seg_unguarded: "IF_TARGET_STATE", seg_no_cm: null, seg_not_psealed: null, seg_armed_type_free: null, seg_wall_bound_free: null, seg_stun_free: "IF_TARGET_STATE",
  seg_infected: "IF_TARGET_STATE", seg_spill_ok: null, taken_gt0: "IF_COUNT", card_took: "IF_COUNT", chain_active: "IF_COUNT", played_kind: "IF_FAMILY", exists: null, flag_unset: null, power_absent: "IF_COUNT",
  ptr_lands_ours: null, has_junk: "IF_COUNT", has_charges: "IF_CHARGED", charge_left_gt1: "IF_CHARGED", runner_debuffed_or_our_virus: "IF_TARGET_STATE", wheel_enrage_or_adapt: "IF_TARGET_STATE",
  nth_in_turn: "IF_COUNT", nth_in_fight: "IF_COUNT", played_turn_ge: "IF_COUNT", card_is: "IF_FAMILY", card_is_not: "IF_FAMILY", always: null, never: null, seg_adj_ours: "IF_POSITION",
  seg_next_to_gun: "IF_POSITION", seg_owner_us: null, seg_stack_sum_gt0: "IF_TARGET_STATE", prev_gt0: "IF_COUNT", runner_has_status: "IF_TARGET_STATE", wheel_has_status: "IF_TARGET_STATE", seg_overkill: "IF_LOW",
  src_is: "IF_DAMAGE_TYPE", card_kind_is: "IF_FAMILY", card_has_tag: "IF_FAMILY", card_cost_ge: "IF_COUNT", card_targets_corp: null, card_archetype: "IF_FAMILY", first_in_turn: "IF_COUNT",
  first_in_fight: "IF_COUNT", nth_take_turn: "IF_COUNT", nth_take_fight: "IF_COUNT", energy_zero: "IF_COUNT", seg_fresh_free: null, phase_is: "IF_SCOPE", seg_virus_ge: "IF_TARGET_STATE",
  hand_has_card: "IF_COUNT", card_is_answer: null, seg_rebootable: null, seg_ptr_fresh_free: null, step_has_wall: null, turn_mod: "IF_COUNT", never_nested: null, seg_status_le: "IF_LOW",
  r_tag: "IF_FAMILY", r_has: "IF_FIRE_PATTERN", r_unit_state: "IF_TARGET_STATE", r_alone: "IF_POSITION", r_near_x: "IF_RANGE", r_home: "IF_POSITION", r_solo_weapon: "IF_COUNT",
};
/* page count id -> scaler */
const COUNT_SCALER = {
  drawn_this_turn: "PER_COUNT", discard_size: "PER_COUNT", marks_held: "PER_COUNT", owned: "PER_COUNT", owned_minus_1: "PER_COUNT", taken_this_turn: "PER_COUNT", seg_stack_sum: "PER_STACK",
  seg_virus: "PER_STACK", seg_corrode: "PER_STACK", seg_exposed: "PER_STACK", hand_size: "PER_COUNT", hand_room: "PER_COUNT", guns_owned: "PER_COUNT", disabled_n: "PER_COUNT", x: "X_COST",
  ptrs_near_target: "PER_COUNT", owned_spawner_cache: "PER_COUNT", prev: "EQUAL_TO", powers_in_play: "PER_COUNT", other_powers: "PER_COUNT", cards_played_turn: "PER_COUNT", energy_left: "PER_COUNT",
  target_hp: "EQUAL_TO", marks_held_corp: "PER_COUNT", status_stacks: "PER_STACK", overkill: "EQUAL_TO", hit_dmg: "EQUAL_TO", energy_unspent: "PER_COUNT", takes_in_fight: "PER_COUNT",
  takes_in_turn: "PER_COUNT", virus_on_seg: "PER_STACK", r_auto_ops_near: "PER_COUNT", r_star_above_1: "PER_STAR",
};

/* ------------------------------------------------------------------ states (statuses.json) */
/* status id -> template state word (segment_state / target_state). null = the status has no template state word (listed in the report). */
const STATUS_STATE = PAGE_TAGS.status_state;
/* status / segment state -> the family that makes it and counts it (readers: census) */
const STATE_FAMILY = {
  CORRODE: "CORRODE", EXPOSED: "CORRODE", INFECTED: "CORRODE", BURNING: "CORRODE", CORRUPTED: "CORRODE", JAMMED: "JAM", STUN: "JAM", STUNNED: "JAM", WEAKENED: "JAM", BRITTLE: "JAM", SLOWED: "JAM", FROZEN: "JAM",
  HELD: "JAM", PLATING: "GUARD", THORNS: "GUARD", SHROUD: "GUARD", GUARDED: "GUARD", WALL: "GUARD", MARKED: "HUNT", TETHER: "HUNT", TRACED: "HUNT", CHARGED: "FUSE", FOCUS: "SURGE", TEMPO: "MOMENTUM", EMPOWERED: "SURGE", HASTED: "MOMENTUM", DRAINED: "FLOW",
  PULLED: "STEER", KNOCKED: "STEER",
};

/* TS-A2: who holds a status (axis `holder`, field `state_holder` on statuses.json rows; the old `holder` field runner / wheel / seg is untouched). Rule: old holder runner -> YOU,
   wheel -> CORP, seg -> THEIRS (a corp segment); the addendum's rows and the segments you hold are the exceptions below. */
const OLD_HOLDER = { runner: "YOU", wheel: "CORP", seg: "THEIRS" };
const STATE_HOLDER_EXC = { REBOOT: "YOURS", PWALL: "YOURS", SEALED: "YOURS" };   /* a key segment you took; a bar between your own segments; your quarantined segment */

/* ------------------------------------------------------------------ weapons, mods, devices */
const WEAPON_DAMAGE_TYPE = { PULSE: "ENERGY", LANCE: "ENERGY", EMP: "ENERGY", WORMP: "VIRUS", GAUSS: "ENERGY", SONIC: "SONIC", CRYO: "CRYO", THERM: "BURN", TESLA: "ENERGY", PRISM: "ENERGY" };                       /* "Pulse weapons ENERGY" (plan); everything else KINETIC */
const WEAPON_TYPE_TAG = Object.fromEntries(Object.keys(PAGE_TAGS.weapon_type_axis).filter(k => PAGE_TAGS.weapon_type_axis[k] === "damage_tags").map(k => [k, k]));   /* weapon types EXPLOSIVE and SILENT become damage_tags */
const FIELD_TAG = { ap: "AP", pierce_line: "LINE", knock: "KNOCKBACK" };   /* a row field / op field -> damage tag */
const FIELD_APPLIES = { shred: "EXPOSED", jam: "JAMMED", jam_dmg: "JAMMED", slick: "SLOWED", knock: "KNOCKED" };  /* a row field -> state it applies */
const FIELD_STRONG = { skeet_dmg: ["FAST", "FLYING"], tank_dmg: ["ARMOR"], vs_jam_dmg: [], vs_hurt_dmg: [], vs_held_dmg: [] };
const WEAPON_TAG_EXTRA = { MORTAR: ["INDIRECT"], POD: ["SPLIT"], ORBIT: ["DELAYED"], EMP: ["DISRUPT"], WORMP: ["DOT"], GAUSS: ["PIERCE", "LINE"], THERM: ["TRAP", "DOT"], TESLA: ["CHAIN"] };   /* v66 (C6): the damage tags of the new weapons (the page's WDT is the same table; c5_fixture / c6_fixture compare) */
const WEAPON_APPLIES_EXTRA = { EMP: ["DISRUPTED"], WORMP: ["CORRUPTED"], SONIC: ["STUNNED"], CRYO: ["SLOWED", "FROZEN"], THERM: ["BURNING"] };   /* v66 (C6): the state each new weapon applies (page: u.dis, u.cor, u.stn, u.cry / u.frz, u.brn) */
const WEAPON_DELIVERY_EXTRA = { SONIC: "AURA" };
const WEAPON_REROLED = { WIRE: true, BOUNTYG: true };   /* v66 (C6): existing weapons that gained a role (TRAP, RATE): family follows the role */                                      /* template: INDIRECT = Mortar Tube */
const RANGE_BAND_RULE = { NEAR: [0, 2], MID: [3, 4], FAR: [5, 99] };                    /* reach in cells; a weapon with no reach (BUILD) is NEAR */
const DEVICE_DELIVERY = { BEACON: "AURA", MAST: "AURA" };                               /* every other device is PLACED */
const DEVICE_DAMAGE_TYPE = { MINE: "KINETIC", SENTRY: "KINETIC", SHOCK: "ENERGY" };
const DEVICE_APPLIES = { TAR: ["SLOWED"], LURE: ["PULLED"], GATE: ["PULLED"], SHOCK: ["STUNNED"], BARRICADE: ["HELD"] };
const RELIC_FAMILY = { armorer: "RIG", claymore: "FUSE", fence: "FLOW", longrifle: "HUNT", quarter: "RIG" };
const RELIC_SCOPE = "RAID";
const SITE_ASSET_FAMILY = { TURRET: "SURGE", RELAY: "INTEL", NODE: "INTEL", SPAWNER: "HUNT", CACHE: "FLOW", FIREWALL: "GUARD" };
const SITE_ASSET_DELIVERY = { TURRET: "PLACED", RELAY: "AURA", NODE: "AURA", SPAWNER: "PLACED", CACHE: "PLACED", FIREWALL: "PLACED" };
const DOC_SCOPE = { bench_xp_pct: "CAMPAIGN", raid_lever: "RAID", first_fight_wedge: "NETRUN", route_preview: "CAMPAIGN", reward_cards: "CAMPAIGN", scorch: "CAMPAIGN", wave_preview: "CAMPAIGN", launch_from_taken: "CAMPAIGN", start_reward: "CAMPAIGN", bench_cap: "CAMPAIGN", active_cap: "CAMPAIGN", hq_action_discount: "CAMPAIGN", root_repair_half: "CAMPAIGN", station_free: "CAMPAIGN", first_netrun_no_heat: "CAMPAIGN" };
const UNIT_BODY = PAGE_TAGS.unit_body || { T: "INFANTRY", B: "VEHICLE", D: "ROBOT", E: "ROBOT", F: "INFANTRY", H: "INFANTRY", R: "INFANTRY", S: "INFANTRY", M: "VEHICLE", W: "VEHICLE" };   /* v65 (C5): the page table (the four C5 units are in it) */
/* v65 (C5): which EXISTING objects answer which enemy value, by an engine rule that exists (the census reads strong_vs): a DECOY takes ranged fire first; the Long Rifle reaches the Sniper first; a SENTRY covers the rear; TAR and GATE hold a Wrecker before it reaches a device; BEACON reveals a STEALTH unit, MINE and SHOCK hit it unseen; burst weapons (HEAVY) kill SLOW units in reach; MINE and CHARGE blasts hit every body of a SWARM. ROBOT, VEHICLE and SHIELD stay open for the weapon drop C6 (EMP, VIRUS weapon, railgun / sonic). */
const OBJECT_STRONG = { weapon: { LONG: ["OPERATIVES", "RANGED"], CROSS: ["SLOW"], MORTAR: ["SLOW"], CHARGE: ["SWARM"], EMP: ["ROBOT", "VEHICLE", "SHIELD"], WORMP: ["ROBOT", "VEHICLE"], GAUSS: ["ARMOR", "SHIELD"], SONIC: ["RANGED", "SHIELD", "SWARM"], CRYO: ["FAST"], THERM: ["INFANTRY", "SWARM"], TESLA: ["SWARM", "ROBOT"], PRISM: ["BOSS", "SLOW"] }, device: { DECOY: ["OPERATIVES", "RANGED", "FLANK"], SENTRY: ["FLANK"], TAR: ["DEVICES"], GATE: ["DEVICES"], BEACON: ["STEALTH"], MINE: ["STEALTH", "SWARM"], SHOCK: ["STEALTH"] } };
/* what the template says each enemy value invites (section D "the answer it invites" + section C strong-vs): used for raid_counter answered_by_* */
const ANSWER_BY = {
  FAST: { damage_type: ["CRYO"], damage_tag: [] }, FLYING: { damage_type: [], damage_tag: ["EXPLOSIVE", "SPLIT"] }, RANGED: { damage_type: ["SONIC"], damage_tag: [] },
  SWARM: { damage_type: ["SONIC"], damage_tag: ["EXPLOSIVE", "CHAIN"] }, ARMOR: { damage_type: ["ENERGY"], damage_tag: ["AP"] }, SHIELD: { damage_type: ["SONIC"], damage_tag: ["PIERCE", "DISRUPT"] },
  INFANTRY: { damage_type: ["KINETIC", "BURN"], damage_tag: [] }, ROBOT: { damage_type: ["VIRUS"], damage_tag: ["DISRUPT"] }, VEHICLE: { damage_type: ["VIRUS"], damage_tag: ["DISRUPT"] },
};

/* ------------------------------------------------------------------ helpers */
const uniq = a => a.filter((v, i) => a.indexOf(v) === i);
const sortBy = (a, order) => a.slice().sort((x, y) => order.indexOf(x) - order.indexOf(y));
const famOfFight = t => FIGHT_TAG_FAMILY[t] || null;
const famOfRole = r => (r in RAID_ROLE_FAMILY ? RAID_ROLE_FAMILY[r] : undefined);
const famList = a => sortBy(uniq(a.filter(Boolean)), FAMILY_IDS);
/* class gate: exactly one class -> that class; none or several -> NEUTRAL (the old array stays on the row: classes / starter_bias_classes) */
const classOf = list => (list && list.length === 1 && CLASSES.includes(list[0]) ? list[0] : "NEUTRAL");
function opsSlots(row) {
  if (!row || !row.ops) return [];
  if (Array.isArray(row.ops)) return [["base", row.ops]];
  return Object.keys(row.ops).filter(k => Array.isArray(row.ops[k])).map(k => [k, row.ops[k]]);
}
const SLOT_ORDER = ["base", "power", "proto", "asset", "fire", "passive", "slot", "star3", "star4"];
function primarySlot(row) {
  const s = opsSlots(row).filter(x => x[1].length);
  if (!s.length) return null;
  s.sort((a, b) => (SLOT_ORDER.indexOf(a[0]) < 0 ? 99 : SLOT_ORDER.indexOf(a[0])) - (SLOT_ORDER.indexOf(b[0]) < 0 ? 99 : SLOT_ORDER.indexOf(b[0])));
  return s[0];
}
/* every node of a JSON value */
function walkNodes(v, f) { if (Array.isArray(v)) v.forEach(x => walkNodes(x, f)); else if (v && typeof v === "object") { f(v); for (const k of Object.keys(v)) walkNodes(v[k], f); } }

/* ------------------------------------------------------------------ hooks of one ops row */
const SHOT_FIELDS = /dmg|shots|ap$|^ap$|chain|splash|silent|exec|big|rng|hose|reach|cross|pierce|knock|shred|blast|vol_shots|akimbo|opener|band_pct|reson|slick|wired|pay|head_pay|kill_pay/;
/** The template hook of one row: {trigger, filters[], verb, scaler}; null when the row has no op. `ctx` = {kind: object kind of the row}. */
function hookOf(row, kind, stats) {
  const slot = primarySlot(row);
  if (!slot) return null;
  const ops = slot[1];
  let op = ops[0], trigger = null, inner = op;
  if (op.op === "trigger") { trigger = HOOK_TRIGGER[op.on] !== undefined ? HOOK_TRIGGER[op.on] : null; if (op.on in HOOK_APPROX && stats) stats.triggerApprox[op.on] = (stats.triggerApprox[op.on] || 0) + 1; if (trigger === null && stats) stats.noTrigger[op.on] = (stats.noTrigger[op.on] || 0) + 1; inner = Array.isArray(op.then) && op.then[0] ? op.then[0] : op; }
  else if (kind === "CARD" || kind === "UNIQUE") trigger = "ON_PLAY";
  else if (op.op === "start_status" || op.op === "start_mod" || kind === "IMPLANT") trigger = "ON_FIGHT_START";
  else if (kind === "PROTOCOL") trigger = "ON_ENEMY_ACTS";
  else if (kind === "PLAN_STEP") trigger = "ON_TURN_END";
  else if (kind === "STATUS") trigger = op.op === "damage_mod" ? "ON_DAMAGE_TAKEN" : "ON_TURN_END";
  else if (kind === "DOCTRINE_WAVE") trigger = "ON_ROUND_START";
  else if (op.op === "r_act" && SHOT_FIELDS.test(op.field || "")) trigger = "ON_SHOT";
  else if (/^r_|raid/.test(op.op) || kind === "RAID") trigger = "ON_RAID_START";
  else trigger = "ON_TURN_END";
  /* nested op of a branch / trigger: use the first op that has a verb of its own */
  let verb = OP_VERB[inner.op] || OP_VERB[op.op] || null;
  if (inner.op === "branch" && Array.isArray(inner.ops) && inner.ops[0]) verb = OP_VERB[inner.ops[0].op] || verb;
  if (verb && inner.op in OP_NO_WORD && stats) stats.verbApprox[inner.op] = (stats.verbApprox[inner.op] || 0) + 1;
  /* filters: every condition of the slot's ops */
  const fl = new Set(); let scaler = null;
  const takeFilters = x => walkNodes(x, n => { if (typeof n.c === "string" && n.c in COND_FILTER) { if (COND_FILTER[n.c]) fl.add(COND_FILTER[n.c]); } else if (typeof n.c === "string" && stats) stats.unmappedCond[n.c] = 1; });
  takeFilters(ops); if (row.ops_ok) takeFilters(row.ops_ok[0]);
  if (op.op === "trigger" && (op.once || op.nth || op.every)) fl.add("IF_COUNT");
  walkNodes(ops, n => { if (!scaler && typeof n.count === "string" && n.count in COUNT_SCALER) scaler = COUNT_SCALER[n.count]; });
  if (!scaler) walkNodes(ops, n => { if (!scaler && n.op === "stack_mul") scaler = "MULTIPLY"; });
  if (!scaler && op.op === "trigger" && LEFT_HOOKS.includes(op.on)) scaler = "PER_COUNT";
  return { trigger, filters: sortBy([...fl], HOOK_FILTERS.map(x => x[0])), verb, scaler };
}

/* ------------------------------------------------------------------ rows to tag */
/** Locators of every row that carries ops (the rows of ops/*.ops.json after the merge): [file, kind, rows(D)] */
const OPS_ROWS = [
  ["cards.json", "CARD", d => d.cards], ["uniques.json", "UNIQUE", d => d.uniques], ["statuses.json", "STATUS", d => d.statuses], ["implants.json", "IMPLANT", d => d.implants],
  ["junk.json", "JUNK", d => d.junk], ["protocols.json", "PROTOCOL", d => d.types], ["plans.json", "PLAN_STEP", d => d.steps], ["talents.json", "RAID", d => d.talents], ["traits.json", "RAID", d => d.traits],
  ["traits.json", "RAID", d => d.synergies], ["weapons.json", "RAID", d => d.weapons], ["mods.json", "RAID", d => d.mods], ["devices.json", "RAID", d => d.devices],
  ["units.json", "RAID", d => d.units], ["doctrines.json", "DOCTRINE_WAVE", d => d.doctrines], ["chains.json", "RAID", d => d.chains], ["talent_wheel.json", "RAID", d => d.talents],
];
/** rows of the dict-shaped tables (key = id): emplacements.json ops, roles.json roles, devices.json link_effects. Returns [file, kind, id, row] */
function dictOpsRows(D) {
  const out = [];
  const E = D["emplacements.json"];
  for (const k of Object.keys(E.ops || {})) out.push(["emplacements.json", "RAID", k, { ops: E.ops[k] }, E.ops, k]);
  const R = D["roles.json"];
  for (const k of Object.keys(R.roles || {})) out.push(["roles.json", "RAID", k, R.roles[k], null, null]);
  const L = D["devices.json"].link_effects || {};
  for (const k of Object.keys(L)) out.push(["devices.json", "RAID", k, L[k], null, null]);
  return out;
}
/** every ops row as {file, id, row, kind}; used by tag_check.js too */
function allOpsRows(D) {
  const out = [];
  for (const [f, kind, get] of OPS_ROWS) { const rows = get(D[f]) || []; for (const r of rows) out.push({ file: f, id: r.id != null ? r.id : r.key, row: r, kind }); }
  for (const [f, kind, id, row] of dictOpsRows(D)) out.push({ file: f, id, row, kind });
  return out;
}

/* ------------------------------------------------------------------ the derivation */
function deriveTags(D, env) {
  env = env || {};
  const WARN = env.WARN || [];
  const REPORT = { unclassified: [], choices: [], hookStats: { triggerApprox: {}, noTrigger: {}, verbApprox: {}, unmappedCond: {} }, counts: {} };
  const note = (kind, id, why) => REPORT.unclassified.push({ kind, id, why });
  const cardsJ = D["cards.json"], junkJ = D["junk.json"], uqJ = D["uniques.json"], impJ = D["implants.json"], wJ = D["weapons.json"], modJ = D["mods.json"], devJ = D["devices.json"];
  const trJ = D["traits.json"], talJ = D["talents.json"], whJ = D["talent_wheel.json"], wcfg = D["talent_wheel_config.json"], docJ = D["cell_doctrine.json"], clsJ = D["classes.json"];
  const rolesJ = D["roles.json"], chJ = D["chains.json"], camJ = D["campaign.json"], emJ = D["emplacements.json"], unitsJ = D["units.json"], stJ = D["statuses.json"], ctrJ = D["raid_counter.json"];
  const RARNUM = env.AM_RAR ? env.AM_RAR : null;
  if (RARNUM) for (const k of [1, 2, 3]) if (RARNUM[k] !== { 1: "common", 2: "uncommon", 3: "rare" }[k]) throw new Error("EXPORT FAILED: tags: AM.RAR index " + k + " is " + RARNUM[k] + ", the table RAR_NUM expects common / uncommon / rare");
  const starterSet = new Set([].concat(...cardsJ.classes.map(c => c.starter || []), (camJ.crew_roll && camJ.crew_roll.starter_core) || []));
  const junkPlayable = {}; for (const j of junkJ.junk) junkPlayable[j.id] = !!j.playable_junk;
  const createdBy = {}; for (const u of uqJ.uniques) if (u.cost_def && u.cost_def.k === "junk") (createdBy[u.cost_def.card] = createdBy[u.cost_def.card] || []).push(u.id);
  const poolOf = id => (wcfg.config.pool && wcfg.config.pool[id]) || null;

  /* ---- cards, uniques, junk (card axes) */
  function cardAxes(c) {
    const isJunk = !!c.junk, isUq = !!c.unique;
    const kd = c.kind;
    const cardKind = ["ATTACK", "POWER", "POS"].includes(kd) ? kd : "ATTACK";
    const fam = isUq ? famOfFight(c.unique_def && c.unique_def.build) : null;
    let fams = isUq ? famList([fam]) : famList([...(c.builds || []).map(famOfFight), famOfFight(kd)]);
    const c1fam = env.gapC1 && C1_FAMILY[c.id]; if (c1fam) fams = famList(c1fam.slice());
    if (isUq && !fam) note("unique", c.id, "build " + (c.unique_def && c.unique_def.build) + " is a class build, no family: family []");
    const kw = [];
    if (c.exhaust) kw.push("EXHAUST"); if (c.inn) kw.push("INNATE"); if (c.one_per_cell) kw.push("ONE_PER_CELL"); if (isJunk) kw.push("JUNK");
    if (isJunk && junkPlayable[c.id] === false) kw.push("UNPLAYABLE");
    const o = {
      object_type: isUq ? "UNIQUE" : "CARD", scope: "NETRUN", rarity5: RARITY_MAP[c.rarity], class: isUq ? (CLASSES.includes(c.unique_def && c.unique_def.class) ? c.unique_def.class : "NEUTRAL") : classOf(c.classes),
      family: fams, card_kind: cardKind, keywords: sortBy(kw, AXES.keywords), card_target: String(c.target || "none").toUpperCase(), lifetime: isJunk ? "FIGHT" : "DECK",
      origin: isJunk ? "CORP" : (c.rarity === "start" || starterSet.has(c.id)) ? "STARTER" : "REWARD", enters: "DRAW",
    };
    if (c1fam) o.new_1201 = true;
    if (!o.rarity5) throw new Error("EXPORT FAILED: tags: card rarity " + c.rarity + " has no rarity5");
    if (isUq && !(c.unique_def && CLASSES.includes(c.unique_def.class))) note("unique", c.id, "no class on the unique definition: class NEUTRAL");
    if (!isUq && (c.classes || []).length > 1) note("card", c.id, "pooled by " + c.classes.join("+") + ": class NEUTRAL (the gate is not one class; `classes` keeps the list)");
    return o;
  }
  const cardAxesById = {};
  for (const c of cardsJ.cards) { const a = cardAxes(c); cardAxesById[c.id] = a; Object.assign(c, a); }
  for (const j of junkJ.junk) {
    const c = cardsJ.cards.find(x => x.id === j.id);
    if (!c) throw new Error("EXPORT FAILED: tags: junk " + j.id + " is not a card row");
    Object.assign(j, cardAxesById[j.id]);
    j.created_by = (createdBy[j.id] || []).slice().sort();   /* unique ids whose COST puts a copy in the deck (those copies: origin CREATED, lifetime DECK) */
    c.created_by = j.created_by;
  }
  REPORT.choices.push("GLITCH: page verified: a corp plan step dumps junk with junkIn(), which shuffles it into the FIGHT's draw pile (gone after the fight): origin CORP, lifetime FIGHT, enters DRAW. A unique's COST pushes a copy onto the operative's deck for good (uqJunk): that copy is origin CREATED, lifetime DECK; the row cannot carry both, so `created_by` lists the uniques that do it (" + (createdBy.GLITCH || []).join(", ") + ").");
  for (const u of uqJ.uniques) {
    const c = cardsJ.cards.find(x => x.id === u.id);
    Object.assign(u, { object_type: "UNIQUE", scope: "NETRUN", rarity5: "UNIQUE", class: CLASSES.includes(u.class) ? u.class : "NEUTRAL", family: C1_FAMILY[u.id] && env.gapC1 ? famList(C1_FAMILY[u.id].slice()) : famList([famOfFight(u.build)]), ...(C1_FAMILY[u.id] && env.gapC1 ? { new_1201: true } : {}) });
    if (c) { for (const k of ["card_kind", "keywords", "card_target", "lifetime", "origin", "enters"]) u[k] = c[k]; }
  }

  /* ---- implants */
  const C4R = env.c4rows ? Object.fromEntries(env.c4rows.map(r => [r.id, r])) : {};
  for (const i of impJ.implants) {
    if (!FIGHT_TAG_FAMILY[i.build]) note("implant", i.id, "no build tag: family []");
    Object.assign(i, { object_type: "IMPLANT", scope: "NETRUN", rarity5: RARITY_MAP[i.rarity], family: C1_FAMILY[i.id] && env.gapC1 ? famList(C1_FAMILY[i.id].slice()) : famList([famOfFight(i.build)]), applies_to: ["NETRUN"], ...(C1_FAMILY[i.id] && env.gapC1 ? { new_1201: true } : {}) });
    /* v64 (implantRaid, C4): an implant with a raid half is scope BOTH, applies_to NETRUN + RAID, on the SAME family; its raid hook fires at the start of the raid */
    { const r = C4R[i.id]; if (env.implantRaid && r && r.raid_half) { const f0 = (i.family || [])[0]; if (f0 && f0 !== r.family) throw new Error("EXPORT FAILED: C4 family of " + i.id + " is " + f0 + " in the tag derivation, " + r.family + " in the page table"); i.family = famList([r.family]); i.scope = "BOTH"; i.applies_to = ["NETRUN", "RAID"]; i.raid_hook = { trigger: "ON_RAID_START", filters: [], verb: "MODIFY_RULE", scaler: null }; i.new_1201 = true; } }
  }
  if (impJ.iupb) { /* the build upgrade riders are text of the implants' '+' version: no tag fields */ }

  /* ---- statuses */
  for (const s of stJ.statuses) {
    s.state_id = STATUS_STATE[s.id] !== undefined ? STATUS_STATE[s.id] : NO_STATE_WORD;
    s.state_holder = STATE_HOLDER_EXC[s.id] || OLD_HOLDER[s.holder] || null;
    if (s.state_id === null) note("status", s.id, "no template state word (" + s.holder + " " + s.side + "): state_id null");
  }

  /* ---- weapons */
  const roleFam = roles => famList((roles || []).map(famOfRole));
  const fieldsOf = row => { const f = new Set(Object.keys(row)); walkNodes(row.ops, n => { if (typeof n.field === "string") f.add(n.field); }); for (const r of [row.star3_rider, row.star4_rider]) if (r && r.id) f.add(r.id); return f; };
  const bandOf = reach => { const r = reach == null ? 0 : reach; for (const k of Object.keys(RANGE_BAND_RULE)) if (r >= RANGE_BAND_RULE[k][0] && r <= RANGE_BAND_RULE[k][1]) return k; return "FAR"; };
  for (const w of wJ.weapons) {
    const fields = fieldsOf(w), tags = [];
    for (const t of w.type_tags) if (WEAPON_TYPE_TAG[t]) tags.push(WEAPON_TYPE_TAG[t]);
    for (const f of fields) if (FIELD_TAG[f]) tags.push(FIELD_TAG[f]);
    for (const t of WEAPON_TAG_EXTRA[w.id] || []) tags.push(t);
    const applies = [], strong = [];
    for (const f of fields) { if (FIELD_APPLIES[f]) applies.push(FIELD_APPLIES[f]); for (const s of FIELD_STRONG[f] || []) strong.push(s); }
    for (const s of OBJECT_STRONG.weapon[w.id] || []) strong.push(s);
    for (const s of WEAPON_APPLIES_EXTRA[w.id] || []) applies.push(s);
    if (OBJECT_STRONG.weapon[w.id] || WEAPON_REROLED[w.id]) w.new_1201 = true;   /* v65 (C5): strong_vs changed on this existing weapon; v66 (C6): or its roles (WIRE + TRAP, BOUNTYG + RATE) */
    Object.assign(w, {
      object_type: "WEAPON", scope: "RAID", rarity5: RARITY_MAP[w.rarity], class: classOf(w.starter_bias_classes), family: roleFam(w.roles),
      fire_pattern: sortBy(w.type_tags.filter(t => PAGE_TAGS.weapon_type_axis[t] === "fire_pattern"), FIRE_PATTERNS), damage_type: WEAPON_DAMAGE_TYPE[w.id] || "KINETIC", damage_tags: sortBy(uniq(tags), AXES.damage_tags),
      delivery: WEAPON_DELIVERY_EXTRA[w.id] || (w.type_tags.includes("BUILD") ? "PLACED" : "DIRECT"), range_band: bandOf(w.reach), strong_vs: sortBy(uniq(strong), AXES.strong_vs), applies: sortBy(uniq(applies), AXES.applies),
    });
    if (!w.fire_pattern.length) note("weapon", w.id, "no fire pattern in type_tags (" + w.type_tags.join("+") + "): fire_pattern []");
    if (!w.roles.length) REPORT.choices.push("weapon " + w.id + ": no raid role: family [] (colorless, role DAMAGE)");
  }
  /* ---- mods */
  for (const m of modJ.mods) {
    const fields = fieldsOf(m), tags = [], applies = [], strong = [];
    if (m.id === "SPLASH") tags.push("EXPLOSIVE");
    for (const f of fields) { if (FIELD_TAG[f]) tags.push(FIELD_TAG[f]); if (FIELD_APPLIES[f]) applies.push(FIELD_APPLIES[f]); for (const s of FIELD_STRONG[f] || []) strong.push(s); }
    if (m.id === "SLOW") applies.push("SLOWED");
    if (m.id === "SHRED") applies.push("EXPOSED");
    const rl = (rolesJ.role_tab.M || {})[m.id] || [];
    Object.assign(m, { object_type: "MOD", scope: "RAID", rarity5: RAR_NUM[m.rar], family: roleFam(rl), damage_tags: sortBy(uniq(tags), AXES.damage_tags), strong_vs: sortBy(uniq(strong), AXES.strong_vs), applies: sortBy(uniq(applies), AXES.applies) });
    if (!rl.length) note("mod", m.id, "no raid role in role_tab.M: family []");
  }
  /* ---- devices */
  for (const d of devJ.devices) {
    const fields = fieldsOf(d), strong = [];
    for (const f of fields) for (const s of FIELD_STRONG[f] || []) strong.push(s);
    for (const s of OBJECT_STRONG.device[d.id] || []) strong.push(s);
    if (OBJECT_STRONG.device[d.id]) d.new_1201 = true;   /* v65 (C5): strong_vs changed on this existing device */
    Object.assign(d, { object_type: "DEVICE", scope: "RAID", rarity5: RAR_NUM[d.rar], class: classOf(d.signature_for_classes), family: roleFam(d.roles), delivery: DEVICE_DELIVERY[d.id] || "PLACED", damage_type: DEVICE_DAMAGE_TYPE[d.id] || null,
      strong_vs: sortBy(uniq(strong), AXES.strong_vs), applies: DEVICE_APPLIES[d.id] || [] });
    if (!d.damage_type) REPORT.choices.push("device " + d.id + ": deals no damage: damage_type null");
  }
  /* ---- traits */
  const sigOf = {}; for (const c of Object.keys(trJ.class_signature)) for (const t of trJ.class_signature[c]) (sigOf[t] = sigOf[t] || []).push(c);
  for (const t of trJ.traits) {
    const rl = (rolesJ.role_tab.T || {})[t.id] || [];
    Object.assign(t, { object_type: "TRAIT", scope: "RAID", class: classOf(sigOf[t.id] || []), family: roleFam(rl) });
    if (!rl.length) note("trait", t.id, "no raid role in role_tab.T: family []");
    if ((sigOf[t.id] || []).length > 1) note("trait", t.id, "signature of " + sigOf[t.id].join("+") + ": class NEUTRAL");
  }
  for (const s of trJ.synergies) Object.assign(s, { object_type: "TRAIT_SYNERGY", scope: "RAID" });
  /* ---- chains (seams) */
  for (const c of chJ.chains) Object.assign(c, { object_type: "CHAIN_SEAM", scope: "RAID" });
  /* ---- relics, site assets */
  for (const k of Object.keys(camJ.relics)) Object.assign(camJ.relics[k], { object_type: "RAID_RELIC", scope: RELIC_SCOPE, family: famList([RELIC_FAMILY[k]]) });
  emJ.asset_rows = emJ.kinds.map(k => ({ id: k, object_type: "SITE_ASSET", scope: "RAID", family: famList([SITE_ASSET_FAMILY[k]]), delivery: SITE_ASSET_DELIVERY[k] }));
  /* ---- talents (raid list + wheel) */
  const C2R = env.c2rows ? Object.fromEntries(env.c2rows.map(r => [r.id, r])) : {};
  const c2Face = (t, id) => { const r = C2R[id]; if (!env.talentBoth || !C2_TALENT[id] || !r) return; const old = t.family.slice(); if (old.length && old[0] !== r.family) throw new Error("EXPORT FAILED: C2 family of " + id + " is " + old[0] + " in the tag derivation, " + r.family + " in the page table"); t.family = famList([r.family]); t.scope = "BOTH"; t.new_1201 = true; if (t.proto_id && t.text !== undefined) { t.text_old = t.text; if (r.net_text) t.text += " " + r.net_text; }
    const o = C2_OPEN[r.family]; t.faces = [ id === "COMBO" ? { face: "NETRUN", effect: "start_mod", field: "chain_energy", kept: 1 } : { face: "NETRUN", effect: "open", open_tag: o.k, stacks: r.netrun_stacks }, { face: "RAID", effect: "ops", kept: 1 }, { face: "BENCH", effect: "bench_pct", lever: "benchTalentPct", netrun: "points toward one " + o.k + " opening stack a fight", raid: "percent damage = lever x value / base" } ];
    t.grows = { what: r.grows, value: r.raid_value, base_key: r.base_key, base: r.raid_base, pct: r.raid_pct, in_band: r.raid_in_band, proposal: r.raid_proposal, proposal_lever: r.raid_proposal_lever, netrun_pct: r.net_pct, netrun_in_band: r.net_in_band, netrun_proposal: r.net_proposal }; };
  const classInText = t => { const m = /\b(FIXER|GUNNER|HACKER|SAPPER)\b/i.exec(t || ""); return m ? m[1].toUpperCase() : null; };
  for (const t of talJ.talents) {
    const p = poolOf(t.id);
    if (!p) throw new Error("EXPORT FAILED: tags: talent " + t.id + " has no talent_wheel_config pool row");
    const both = /Netrun:/.test(t.tx || "");
    Object.assign(t, { object_type: "TALENT", scope: both ? "BOTH" : "RAID", grower_tier: p.tier, class: p.tier === "SIGNATURE" ? (t.c && CLASSES.includes(t.c) ? t.c : classInText(t.tx) || "NEUTRAL") : "NEUTRAL", family: famList([famOfRole(p.tag)]) });
    c2Face(t, t.id);
    if (p.tier === "SIGNATURE" && t.class === "NEUTRAL") note("talent", t.id, "signature with no class in `c` or text: class NEUTRAL");
  }
  for (const t of whJ.talents) {
    const both = /Netrun:/.test(t.text || "");
    Object.assign(t, { object_type: "TALENT", scope: both ? "BOTH" : "RAID", grower_tier: t.tier || "SEAM", class: CLASSES.includes(t.class_id) ? t.class_id : "NEUTRAL", family: C1_FAMILY[t.proto_id] && env.gapC1 ? famList(C1_FAMILY[t.proto_id].slice()) : famList([famOfRole(t.tag)]), ...(C1_FAMILY[t.proto_id] && env.gapC1 ? { new_1201: true } : {}) });
    { const e = Object.entries(t); const g = e.splice(e.findIndex(x => x[0] === "grower_tier"), 1)[0]; e.splice(e.findIndex(x => x[0] === "tier") + 1, 0, g); for (const k of Object.keys(t)) delete t[k]; Object.assign(t, Object.fromEntries(e)); }   /* TS-B: key order as committed in 1f4f55c39 (grower_tier right after tier) */
    c2Face(t, t.proto_id);
    if (!t.tag) note("talent", t.proto_id, "the chain seam effect carries no tag: family []");
  }
  /* ---- cell doctrines, classes */
  for (const r of docJ.rows) { const c1 = r.c1_family && env.gapC1; Object.assign(r, { object_type: "CELL_DOCTRINE", scope: c1 ? "BOTH" : DOC_SCOPE[r.effect] || "CAMPAIGN", family: c1 ? famList(r.c1_family.slice()) : [], campaign_tag: r.tags[0] }); delete r.c1_family; }
  for (const c of clsJ.classes) {
    const aff = new Set(); for (const wid of c.weapon_types || []) { const w = wJ.weapons.find(x => x.id === wid); if (w) for (const p of w.fire_pattern) aff.add(p); }
    Object.assign(c, { object_type: "CLASS", scope: "BOTH", class: c.id, family: roleFam(c.class_roles), fire_pattern: sortBy([...aff], FIRE_PATTERNS) });
  }

  /* ---- hooks on every ops row */
  const hs = REPORT.hookStats; let nHook = 0, nNull = 0;
  for (const { file, row, kind } of allOpsRows(D)) {
    const slot = primarySlot(row);
    row.hook = slot ? hookOf(row, kind, hs) : null;
    if (row.hook) nHook++; else nNull++;
  }
  /* dict-shaped rows keep their hook beside the ops */
  for (const [file, kind, id, row, parent, key] of dictOpsRows(D)) {
    if (file === "emplacements.json") { const h = primarySlot(row) ? hookOf(row, kind, hs) : null; D["emplacements.json"].hooks = D["emplacements.json"].hooks || {}; D["emplacements.json"].hooks[id] = h; }
  }
  REPORT.counts.hook_rows = nHook; REPORT.counts.hook_null_rows = nNull;

  /* ---- raid counters: answered_by_* (flat arrays) */
  const unitById = {}; for (const u of unitsJ.units) unitById[u.id] = u;
  const enemies = enemyRows(unitsJ.units);
  const enemyById = {}; for (const e of enemies) enemyById[e.id] = e;
  for (const c of ctrJ.counters) {
    const fam = famList([famOfRole(c.counter_role), famOfRole(c.alt_role)]);
    const e = enemyById[c.unit]; const vals = [];
    if (e) { vals.push(e.body); for (const p of Object.keys(ENEMY_BEHAVIOR)) if (e[p]) vals.push(e[p]); if (e.armor > 0) vals.push("ARMOR"); if (e.shield > 0) vals.push("SHIELD"); }
    const dt = [], dg = [];
    for (const v of vals) if (ANSWER_BY[v]) { dt.push(...ANSWER_BY[v].damage_type); dg.push(...ANSWER_BY[v].damage_tag); }
    c.answered_by_family = fam; c.answered_by_damage_type = sortBy(uniq(dt), AXES.damage_type); c.answered_by_damage_tag = sortBy(uniq(dg), AXES.damage_tags);
    if (c.counter_role === "any") REPORT.choices.push("raid_counter " + c.unit + ": counter_role 'any' (no counter needed): answered_by_family []");
  }
  /* ---- vocabulary entries get their template word */
  const V = D["ops_vocabulary.json"];
  if (V) {
    for (const k of Object.keys(V.ops)) V.ops[k].template_word = OP_VERB[k] || null;
    V.template_words = {
      hooks: Object.fromEntries(V.hooks.map(h => [h, HOOK_TRIGGER[h] === undefined ? null : HOOK_TRIGGER[h]])),
      conditions: Object.fromEntries(V.conditions.map(c => [c, COND_FILTER[c] === undefined ? null : COND_FILTER[c]])),
      counts: Object.fromEntries(V.counts.map(c => [c, COUNT_SCALER[c] === undefined ? null : COUNT_SCALER[c]])),
      note: "TS-A: the nearest template word of each page id (template section 5). null = no template word (a state test of the engine, or a trigger the template does not name). hooks: see tags.json legacy_map.trigger_approx for the inexact ones; ops: tags.json legacy_map.op_no_word for the ones with no exact verb.",
    };
  }
  /* sanity: every id the page uses has a table entry */
  if (V) {
    const miss = [];
    for (const k of Object.keys(V.ops)) if (!(k in OP_VERB)) miss.push("op " + k);
    for (const h of V.hooks) if (!(h in HOOK_TRIGGER)) miss.push("hook " + h);
    for (const c of V.conditions) if (!(c in COND_FILTER)) miss.push("cond " + c);
    for (const c of V.counts) if (!(c in COUNT_SCALER)) miss.push("count " + c);
    if (miss.length) throw new Error("EXPORT FAILED: tags: vocabulary ids with no table entry: " + miss.join(", "));
  }

  const out = buildFiles(D, enemies, REPORT);
  return { files: out, report: REPORT };
}

/** the 10 raid units re-described (template section D): body + non-default behavior + armor / shield / hp */
function enemyRows(units) {
  return units.slice().sort((a, b) => (a.id < b.id ? -1 : 1)).map(u => {
    const e = { id: u.id, name: u.n, body: UNIT_BODY[u.id] };
    if (!e.body) throw new Error("EXPORT FAILED: tags: unit " + u.id + " has no body in UNIT_BODY");
    if (u.spd > 1 || u.fast) e.speed = "FAST"; else if (u.slowN) e.speed = "SLOW";
    if (u.air) e.layer = "FLYING";
    if (u.stealth) e.approach = "STEALTH";
    if (u.swarm) e.group = "SWARM";
    if (u.rng) e.reach = "RANGED";
    if (u.flank) e.entry = "FLANK";
    if (u.wreck) e.focus = "DEVICES"; else if (u.rng) e.focus = "OPERATIVES";
    e.armor = u.armor || 0; e.shield = u.shield_value || 0; e.hp = u.hp_value;
    if (u.new_1201) e.new_1201 = true;
    return e;
  });
}

function buildFiles(D, enemies, REPORT) {
  const files = {};
  const csv = o => JSON.parse(JSON.stringify(o));
  /* tags.json */
  const carriesOf = (scope, must, optional, deferred, note) => ({ scope, must, optional: optional || [], deferred: deferred || [], ...(note ? { note } : {}) });
  const CARD_AXES = ["rarity5", "class", "family", "card_kind", "keywords", "card_target", "lifetime", "origin", "enters"];
  const carries = {
    CARD: carriesOf(["NETRUN"], ["object_type", "scope", ...CARD_AXES], ["created_by"], ["applies (segment_state)", "damage_tags (target)", "cost"], "junk rows are cards with keyword JUNK, origin CORP, lifetime FIGHT; rarity5 COMMON (never offered)"),
    UNIQUE: carriesOf(["NETRUN"], ["object_type", "scope", ...CARD_AXES], [], [], "rarity5 UNIQUE; carries the card axes (a unique is a card): a deviation from the template matrix"),
    IMPLANT: carriesOf(["NETRUN", "BOTH"], ["object_type", "scope", "rarity5", "family", "applies_to"], [], ["class (reads)"], "applies_to today always [NETRUN]"),
    TALENT: carriesOf(["BOTH", "RAID"], ["object_type", "scope", "grower_tier", "class", "family"], [], [], "ruling B wants BOTH; today only talents whose text names a Netrun face are BOTH, the rest RAID (the gap C2 closes); class NEUTRAL unless a SIGNATURE"),
    CELL_DOCTRINE: carriesOf(["NETRUN", "RAID", "CAMPAIGN", "BOTH"], ["object_type", "scope", "family", "campaign_tag"], [], [], "ruling B: BOTH (gap C3, page v62 gapC1 1: one family, a netrun face and a raid face); at gapC1 0 scope is the doctrine's effect and family []"),
    WEAPON: carriesOf(["RAID"], ["object_type", "scope", "rarity5", "class", "family", "fire_pattern", "damage_type", "damage_tags", "delivery", "range_band", "strong_vs", "applies"], [], []),
    MOD: carriesOf(["RAID"], ["object_type", "scope", "rarity5", "family", "damage_tags", "strong_vs", "applies"], [], ["damage_type (convert)", "range_band"]),
    DEVICE: carriesOf(["RAID"], ["object_type", "scope", "rarity5", "class", "family", "delivery", "damage_type", "strong_vs", "applies"], [], [], "damage_type null = deals no damage; family 1-2 (LURE has two roles)"),
    TRAIT: carriesOf(["RAID"], ["object_type", "scope", "class", "family"], [], []),
    TRAIT_SYNERGY: carriesOf(["RAID"], ["object_type", "scope"], [], ["reads: weapon type (`g`) and trait (`t`)"]),
    CHAIN_SEAM: carriesOf(["RAID"], ["object_type", "scope"], [], ["reads: two role groups (`need`)"]),
    RAID_RELIC: carriesOf(["RAID"], ["object_type", "scope", "family"], [], ["rarity5 (no relic rarity exists today)"]),
    SITE_ASSET: carriesOf(["RAID"], ["object_type", "scope", "family", "delivery"], [], []),
    CLASS: carriesOf(["BOTH"], ["object_type", "scope", "class", "family", "fire_pattern"], [], [], "family = the families of the class's two raid roles (FIXER: BLOCK and MEND are both GUARD: one family)"),
    ASSIST: carriesOf(["BOTH"], ["id", "object_type", "scope", "class", "family", "rarity5", "uses", "restock"], [], [], "no rows until gap drop C7"),
    WEAPON_RIDER: carriesOf(["RAID"], [], [], ["star", "family"], "star 3 / 4 riders are fields of the weapon rows (star3_rider / star4_rider), not rows"),
  };
  const bounds = {
    CARD: { identity: "one family action for energy; the deck is the build", bound: "50-100 % of the starter attack; a rare may pay for a setup, <= 150 %" },
    UNIQUE: { identity: "the capstone rule of one family, with a cost (junk)", bound: "one rule change; at most 1 per campaign today" },
    IMPLANT: { identity: "one trigger or one rule on a family; NETRUN, or BOTH with a raid half on the same family", bound: "6-10 per operative lifetime, 1-3 per netrun, the most expensive shop item (designer T4)" },
    TALENT: { identity: "an operative's growth on its family; works in both modes", bound: "active 50-100 %, bench 5-10 % (designer K5); signature = class core (T3: 2-3 per class)" },
    CELL_DOCTRINE: { identity: "a cell-wide rule on a family or campaign tag, both modes, placed once", bound: "10-25 % on one number, or one rule" },
    WEAPON: { identity: "the raid damage source: type x kind x shape x delivery, strong vs 1-2 target kinds", bound: "50-150 % of the median shooter by cost; star step 50-100 %" },
    WEAPON_RIDER: { identity: "one rule unlocked by merging (star 3 / 4)", bound: "one rule per star" },
    MOD: { identity: "converts or extends a weapon (kind, shape, reach, vs a target kind)", bound: "<= 50 % of the weapon" },
    DEVICE: { identity: "placed effect on the path (trap, wall, aura, redirect)", bound: "one job, one target kind or state" },
    TRAIT: { identity: "an operative's fixed personality: position / family / weapon type", bound: "25-50 % in its condition" },
    TRAIT_SYNERGY: { identity: "trait x weapon type payoff", bound: "x2 class, condition-gated" },
    CHAIN_SEAM: { identity: "two families on one operative's wheel", bound: "+1 per seam, <= 3 (today)" },
    RAID_RELIC: { identity: "site- or raid-level rule", bound: "one rule" },
    SITE_ASSET: { identity: "site- or raid-level rule", bound: "one rule" },
    CLASS: { identity: "starting pool, 2 families, weapon affinity", bound: "-" },
    ASSIST: { identity: "a benched operative's one-time help in a fight (netrun or raid), like an StS potion; restocked by paying at a shop", bound: "one use per fight; one card-sized burst (50-100 % of the starter attack, or one rule for one turn / round)" },
  };
  const fams = {}; for (const f of FAMILY_IDS) fams[f] = csv(FAMILIES[f]);
  fams._colorless = { raid_face: ["DAMAGE"], note: "plain damage, no family (like StS colorless cards): objects with family []" };
  files["tags.json"] = {
    note: "TS-A (tag template drop A): the closed vocabulary of the tag schema. Source: docs/design/power_template/TAG_TEMPLATE.md and data/tag_template.json of branch claude/tag-template-9cb5a5 (template_sha), docs/design/v2/TAG_SCHEMA_PLAN.md. Enum values are UPPER_CASE strings; a value not listed here fails tag_check.js. `carries` = which fields each object type has on its rows (must = every row has it, optional = may be absent, deferred = in the template but not delivered in drop A). New fields are derived by tables in tags_derive.js (legacy_map lists them); old fields (kd, role, r, weapon type names, build, classes) are untouched.",
    template_sha: TEMPLATE_SHA, families: fams, axes: csv(AXES), damage_types: csv(DAMAGE_TYPES), damage_tag_text: csv(DAMAGE_TAGS), carries, bounds,
    hook_ref: "hooks.json holds the hook vocabulary (triggers, filters, scalers, verbs); every row with ops carries `hook` {trigger, filters, verb, scaler} in those words",
    legacy_map: {
      fight_tag_to_family: FIGHT_TAG_FAMILY, raid_role_to_family: Object.fromEntries(Object.keys(RAID_ROLE_FAMILY).map(k => [k, RAID_ROLE_FAMILY[k] || "COLORLESS"])), rarity_to_rarity5: RARITY_MAP, rar_index_to_rarity5: RAR_NUM,
      card_kind: "kind ATTACK / POWER / POS stay; the ten family-named kinds (DELAY DRAW SPLASH BLOCK FIRE MARK VIRUS DISABLE ENERGY CHAIN) fold into `family` and the card_kind is ATTACK (the page default: `kd` absent)",
      card_family: "family = families of the card's builds (the 12 fight tags) plus the family of a family-named kind (EXPLOIT kind CHAIN, SYSCALL kind DRAW add a second family); uniques: the family of the unique's build; class builds (CLASS) have no family",
      class_rule: "exactly one class gate -> that class; no gate or several -> NEUTRAL (the old arrays `classes` / `starter_bias_classes` / `signature_for_classes` keep the list)",
      weapon_type_to_axis: { AUTO: "fire_pattern", HEAVY: "fire_pattern", BUILD: "fire_pattern", TECH: "fire_pattern", RAMP: "fire_pattern", EXPLOSIVE: "damage_tags", SILENT: "damage_tags" },
      weapon_damage_type: WEAPON_DAMAGE_TYPE, weapon_damage_type_default: "KINETIC", weapon_field_to_damage_tag: FIELD_TAG, field_to_applies: FIELD_APPLIES, field_to_strong_vs: FIELD_STRONG, weapon_extra_damage_tags: WEAPON_TAG_EXTRA,
      range_band_rule: RANGE_BAND_RULE, device_delivery: DEVICE_DELIVERY, device_delivery_default: "PLACED", device_damage_type: DEVICE_DAMAGE_TYPE, device_applies: DEVICE_APPLIES,
      relic_family: RELIC_FAMILY, site_asset_family: SITE_ASSET_FAMILY, site_asset_delivery: SITE_ASSET_DELIVERY, cell_doctrine_scope_by_effect: DOC_SCOPE,
      talent_scope: "BOTH when the talent text names a Netrun face (the 'Netrun:' marker), else RAID", status_to_state_id: Object.fromEntries(Object.keys(STATUS_STATE).map(k => [k, STATUS_STATE[k]])),
      state_to_family: STATE_FAMILY, unit_body: UNIT_BODY, answer_by: ANSWER_BY,
      trigger_approx: HOOK_APPROX, op_no_word: OP_NO_WORD, trigger_args: HOOK_ARGS, op_args: OP_ARGS, op_tag: OP_TAG, op_lifetime: OP_LIFETIME,
      status_holder: Object.fromEntries(D["statuses.json"].statuses.map(x => [x.id, x.state_holder])), status_holder_rule: "old holder runner -> YOU, wheel -> CORP, seg -> THEIRS; exceptions REBOOT, PWALL, SEALED -> YOURS (addendum section 3)",
      v1_1: "TS-A2: template v1.1 (addendum d1e51e68c): verbs CLEAR PREVENT CAPTURE MOVE_CARD ADVANCE; triggers ON_HIT (both modes) ON_ENEMY_ACTS ON_TICK ON_RAID_END ON_FIGHT_END; states EMPOWERED HASTED DRAINED RESISTANT; axis holder; count ids in hooks.json counts",
      hook_trigger: Object.fromEntries(Object.keys(HOOK_TRIGGER).map(k => [k, HOOK_TRIGGER[k]])), op_verb: OP_VERB, cond_filter: Object.fromEntries(Object.keys(COND_FILTER).map(k => [k, COND_FILTER[k]])), count_scaler: COUNT_SCALER,
    },
  };
  /* hooks.json */
  const lst = rows => rows.map(([id, modes]) => ({ id, modes: modes.slice() }));
  files["hooks.json"] = { note: "TS-A: the hook vocabulary (template section 5). A row's effect is [trigger] [filter*] verb [scaler]; `modes` = the modes the word is defined in. A new word needs a ruling. TS-A2 (template v1.1): + verbs CLEAR PREVENT MOVE_CARD CAPTURE ADVANCE, triggers ON_ENEMY_ACTS ON_TICK ON_RAID_END ON_FIGHT_END (ON_HIT and ON_DETONATE in both modes); `counts` = the count ids PER_COUNT names beyond the page counts. Rows carry `hook` {trigger, filters[], verb, scaler} in these words (names without arguments).",
    template_sha: TEMPLATE_SHA, triggers: lst(HOOK_TRIGGERS), filters: lst(HOOK_FILTERS), scalers: lst(HOOK_SCALERS), verbs: lst(HOOK_VERBS),
    counts: HOOK_COUNTS.map(([id, modes, args]) => ({ id, modes: modes.slice(), args })) };
  /* enemies.json */
  files["enemies.json"] = { note: "TS-A: the 10 raid units re-described in template words (section D): one body + the non-default value of each behavior pair + defense numbers. A pair that is not on the row takes its default (the first value of tags.json axes.enemy_behavior[pair]). id = the unit id of units.json (rows and goldens of units.json are untouched). armor / shield / hp are flat; shield 0 until gap C5; hp = the lever default of the unit (units.json hp_value).",
    schema: ["id", "name", "body", "speed", "layer", "reach", "approach", "entry", "focus", "group", "armor", "shield", "hp", "new_1201"], rows: enemies };
  files["assists.json"] = { note: "TS-A: object type ASSIST (template section 9, designer P2): a benched operative's one-time help in every fight, restocked by paying at a shop. Schema only; rows arrive with gap drop C7.",
    schema: ["id", "object_type", "scope", "class", "family", "rarity5", "uses", "restock", "hook"], rows: [] };
  files["boss_abilities.json"] = { note: "TS-A: corp-side axis boss_ability (template section 9): each HQ boss ability carries the same tags as everything else; growers read the tags, never a boss by name. Schema only; the five bosses of HQ_BOSSES.md come later.",
    schema: ["id", "boss", "name", "body", "speed", "layer", "reach", "approach", "entry", "focus", "group", "armor", "shield", "hp", "damage_type", "target_state", "segment_state", "punishes_family", "switched_off_by"], rows: [] };
  return files;
}

/* TS-A2 census reader rule (addendum section 4 and 5): what names MOMENTUM / FUSE / SURGE although the TS-A table did not map it */
const MOM_COUNTS = ["taken_this_turn", "takes_in_turn", "takes_in_fight"];
const MOM_CONDS = ["chain_active"];
const MOM_FIELDS = ["chain", "chain_any", "kill_pay", "knock"];                   /* raid ON_KILL chains */
const FUSE_CONDS = ["seg_no_charge", "has_charges", "charge_left_gt1"];
const FUSE_OPS = ["charges_advance", "charges_detonate", "defuse"];               /* ADVANCE, DAMAGE of charges, CLEAR(CHARGED) */
const SURGE_FIELDS = ["hose", "vol_shots", "ramp"];
/** the reads of one row (for the census; NOT a schema field): {family[], state[], damage_tag[], fire_pattern[], class[], keyword[]} */
function readsOf(row, D) {
  const r = { family: new Set(), state: new Set(), damage_tag: new Set(), fire_pattern: new Set(), class: new Set(), segment_type: new Set(), damage_type: new Set(), keyword: new Set(), card_kind: new Set() };
  const addState = s => { if (typeof s !== "string") return; r.state.add(s); if (STATE_FAMILY[s]) r.family.add(STATE_FAMILY[s]); };
  walkNodes(row.ops, n => {
    if (n.count === "status_stacks" || n.op === "stack_mul" || n.op === "status_extend") { if (typeof n.st === "string") addState(n.st); }
    if (n.c === "seg_has_status" || n.c === "runner_has_status" || n.c === "wheel_has_status" || n.c === "seg_status_le") addState(n.st || n.status);
    if (n.c === "seg_marked" || n.c === "seg_infected_or_marked") { addState("MARKED"); }
    if (n.c === "seg_infected" || n.c === "seg_virus_ge") addState("INFECTED");
    if (n.c === "seg_guarded" || n.c === "seg_unguarded") addState("GUARDED");
    if (n.c === "card_kind_is" || n.c === "played_kind") { const k = n.kind; if (FIGHT_TAG_FAMILY[k]) r.family.add(FIGHT_TAG_FAMILY[k]); if (["ATTACK", "POWER", "POS"].includes(k)) r.card_kind.add(k); }
    if (n.c === "card_has_tag") { const f = { aoe: "BLAST", disabler: "JAM", nudge: "STEER", splice: "FLOW" }[n.tag]; if (f) r.family.add(f); }
    if (n.c === "card_archetype") r.keyword.add("ARCHETYPE");
    if (n.c === "seg_type_in" && Array.isArray(n.types)) n.types.forEach(t => r.segment_type.add(t));
    if (n.c === "r_tag" && n.tag) { const f = RAID_ROLE_FAMILY[n.tag]; if (f) r.family.add(f); }
    if (n.c === "r_has" && typeof n.field === "string") { if (FIELD_TAG[n.field]) r.damage_tag.add(FIELD_TAG[n.field]); if (/splash|blast/.test(n.field)) r.damage_tag.add("EXPLOSIVE"); if (n.field === "silent_mul") r.damage_tag.add("SILENT"); if (n.field === "wall") r.fire_pattern.add("BUILD"); }
    if (n.c === "src_is" && n.src === "virus") r.damage_type.add("VIRUS");
    if (n.c === "r_unit_state") addState(n.tag);   /* v66 (C6): a raid unit state read (SLOWED / DISRUPTED / STUNNED / FROZEN / BURNING / CORRUPTED) */
    if (n.c === "r_has" && typeof n.field === "string") { if (n.field === "trap_uses") r.damage_tag.add("TRAP"); if (n.field === "trap_burn_dot" || n.field === "corrupt_dot") r.damage_tag.add("DOT"); if (n.field === "ramp_step") r.fire_pattern.add("RAMP"); }
    if (typeof n.sel === "string") { if (/virus/.test(n.sel)) r.family.add("CORRODE"); if (/mark/.test(n.sel)) r.family.add("HUNT"); }
    if (n.op === "mark_spread" || n.op === "detonate_marks") r.family.add("HUNT");
    if (n.count === "marks_held" || n.count === "marks_held_corp") r.family.add("HUNT");
    if (typeof n.count === "string" && MOM_COUNTS.includes(n.count)) r.family.add("MOMENTUM");
    if (typeof n.c === "string" && MOM_CONDS.includes(n.c)) r.family.add("MOMENTUM");
    if (n.count === "r_auto_ops_near") r.family.add("SURGE");
    if (typeof n.c === "string" && FUSE_CONDS.includes(n.c)) r.family.add("FUSE");
    if (typeof n.op === "string" && FUSE_OPS.includes(n.op)) r.family.add("FUSE");
    if (n.on === "charge.set" || n.on === "charge.detonate") r.family.add("FUSE");
    if (n.op === "r_act" && typeof n.field === "string") { if (MOM_FIELDS.includes(n.field)) r.family.add("MOMENTUM"); if (SURGE_FIELDS.includes(n.field)) r.family.add("SURGE"); }
    if (typeof n.op === "string" && OP_VERB[n.op] === "REPEAT") r.family.add("SURGE");
    if (n.count === "powers_in_play" || n.count === "other_powers") { r.family.add("RIG"); r.card_kind.add("POWER"); }
    if (n.count === "seg_virus" || n.count === "virus_on_seg") r.family.add("CORRODE");
    if (n.count === "disabled_n") r.family.add("JAM");
    if (n.count === "guns_owned") r.family.add("SURGE");
    if (n.count === "drawn_this_turn") r.family.add("INTEL");
  });
  if (row.g && typeof row.g === "string") { if (WEAPON_TYPE_TAG[row.g]) r.damage_tag.add(WEAPON_TYPE_TAG[row.g]); else r.fire_pattern.add(row.g); }   /* trait synergy: reads a weapon type */
  if (Array.isArray(row.need)) for (const grp of row.need) for (const role of grp) { const f = RAID_ROLE_FAMILY[role]; if (f) r.family.add(f); }   /* chain seams read two role groups */
  return r;
}

module.exports = { TEMPLATE_SHA, MODES, FAMILY_IDS, FAMILIES, FIGHT_TAG_FAMILY, RAID_ROLE_FAMILY, AXES, ENEMY_BEHAVIOR, ENEMY_BODY, DAMAGE_TYPES, HOOK_TRIGGERS, HOOK_FILTERS, HOOK_SCALERS, HOOK_VERBS,
  STATE_FAMILY, ANSWER_BY, OP_NO_WORD, HOOK_APPROX, WEAPON_TYPE_TAG, deriveTags, allOpsRows, primarySlot, readsOf, hookOf, enemyRows };
