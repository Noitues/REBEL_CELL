extends RefCounted
## Campaign B importer library (PORT_SPEC 4.2, slice S1). Reads tools/proto_web/export/data/*.json and
## builds, in memory, every Campaign B resource and the four generated config classes; writes
## them as .tres / .gd text with fixed bytes (same input = same output) and compares them back.
## Fails loudly: an unknown field, an unknown operation, an unknown id or a table that disagrees with the
## levers is an error, never a skip. The raid kit (slices S1r, S1x) is imported like the rest; raid behaviors are
## operations (`ops`) validated against the vocabulary.
## Used by import_b.gd (the tool), check_import.gd and the tuning test. No class_name: preload it.

const BContent := preload("res://scripts/data/b_content_data.gd")

const SCHEMA_DIR := "res://scripts/data"
const DEFAULT_EXPORT := "res://tools/proto_web/export/data"
const DEFAULT_CONTENT := "res://content/b"
const DEFAULT_CONFIG := "res://content/config"

## Export files that are not content: fixtures for later slices (parity, RNG, S1b) or the export's own info.
const NON_CONTENT_FILES: Array[String] = ["code_only", "export_info", "rng", "scenarios", "street_branch", "boss_autoclave", "pool_census", "boss_bloom", "boss_triage", "boss_consent"]
## Ops slots each kind's `ops` field may hold (BOpData.validate_slots). Anything else fails.
const OPS_SLOTS: Dictionary = {
	"card": ["base", "up1", "up2"], "status": ["base"], "unique": ["power"], "implant": ["base"], "junk": ["base"],
	"protocol": ["proto", "fire", "passive"], "plan_step": ["base"], "talent": ["base"], "trait": ["base"],
	"weapon": ["base", "star3", "star4"], "mod": ["base"], "device": ["base"], "device_link": ["base"], "unit": ["base"],
	"doctrine": ["base"], "chain": ["base"], "role": ["base"], "trait_synergy": ["base"],
}
## Slots of an emplacement kind's ops (BRaidRulesData.emplacement_ops): the claimed-site asset and the defense slot.
const EMPLACEMENT_SLOTS: Array = ["asset", "slot"]
## Kinds whose every row must carry ops (an empty slot list is fine; a row without an `ops` table is not).
const OPS_REQUIRED: Array[String] = ["card", "status", "unique", "implant", "junk", "protocol", "plan_step", "talent", "trait",
	"weapon", "mod", "device", "device_link", "unit", "doctrine", "chain", "role", "trait_synergy"]
## Levers whose value is a float (everything else numeric is an int: the prototype computes percents and
## multipliers in integers). Decided per lever from default and usage; a value that does not fit fails.
const FLOAT_LEVERS: Array[String] = ["broodHp", "botSlotCostW", "botSlotTie"]
## The levers' config names.
const CONFIGS: Array[String] = ["fight", "street", "campaign", "raid"]
const CONFIG_CLASSES: Dictionary = {"fight": "BFightConfigData", "street": "BStreetConfigData", "campaign": "BCampaignConfigData",
	"raid": "BRaidConfigData"}
const CONFIG_BLURB: Dictionary = {
	"fight": "Takeover (fight) levers: card, status, unique, plan and wheel rules.",
	"street": "Street levers: reward, offer, implant roll and upgrade price rules.",
	"campaign": "Campaign levers: city, Heat, raid timing, HQ integrity, recruit, prices, street generation.",
	"raid": "Raid levers: rounds and ticks, units, weapons, devices, doctrines, claimed-site slots, layouts, bot rules.",
}
const GD_KEYWORDS: Array[String] = ["var", "func", "class", "extends", "signal", "const", "enum", "static", "match", "if", "else",
	"elif", "for", "while", "in", "is", "as", "self", "true", "false", "null", "pass", "return", "break", "continue", "and", "or",
	"not", "await", "yield", "void", "int", "float", "bool", "preload", "assert", "breakpoint", "super", "trait", "namespace",
	"seed", "max", "min", "abs", "round", "floor", "ceil", "str", "print", "range", "sign", "load", "hash", "type", "name"]
const OWN_NAMES: Array[String] = ["id", "proto_id", "kind_name", "validate", "to_canonical", "canonical_value", "PROTO_IDS"]

## One entry per per-row kind. `path` = key of the rows in the file ("" = the file is the row list),
## `dict_rows` = rows are a dictionary id -> value. `rename` maps an export key to a property; every other
## key is snake_cased. `drop` lists export keys that are not imported, each with a reason in the comment.
const KIND_SPECS: Array = [
	{"kind": "card", "file": "cards", "path": "cards", "script": "b_card_data", "klass": "BCardData", "rename": {"name": "display_name"}},
	{"kind": "implant", "file": "implants", "path": "implants", "script": "b_implant_data", "klass": "BImplantData", "rename": {"name": "display_name"}},
	{"kind": "unique", "file": "uniques", "path": "uniques", "script": "b_unique_data", "klass": "BUniqueData", "rename": {"name": "display_name", "class": "class_id"}},
	{"kind": "junk", "file": "junk", "path": "junk", "script": "b_junk_data", "klass": "BJunkData", "rename": {"name": "display_name"}},
	{"kind": "status", "file": "statuses", "path": "statuses", "script": "b_status_data", "klass": "BStatusData", "rename": {"name": "display_name"}},
	{"kind": "build", "file": "builds", "path": "builds", "script": "b_build_data", "klass": "BBuildData", "rename": {"cls": "class_id"}},
	{"kind": "class", "file": "classes", "path": "classes", "script": "b_class_data", "klass": "BClassData", "rename": {"name": "display_name"}},
	{"kind": "talent", "file": "talents", "path": "talents", "script": "b_talent_data", "klass": "BTalentData", "rename": {"n": "display_name", "tx": "text", "c": "class_id"}},
	{"kind": "trait", "file": "traits", "path": "traits", "script": "b_trait_data", "klass": "BTraitData", "rename": {"n": "display_name", "tx": "text"}},
	{"kind": "trait_synergy", "file": "traits", "path": "synergies", "script": "b_trait_synergy_data", "klass": "BTraitSynergyData", "rename": {"g": "weapon_group", "t": "trait_id", "tx": "text"}},
	{"kind": "wheel", "file": "wheels", "path": "wheels", "script": "b_wheel_data", "klass": "BWheelData", "rename": {"nm": "display_name"}},
	{"kind": "plan", "file": "plans", "path": "plans", "dict_rows": true, "script": "b_plan_data", "klass": "BPlanData", "rename": {}},
	{"kind": "plan_step", "file": "plans", "path": "steps", "script": "b_plan_step_data", "klass": "BPlanStepData", "rename": {"nm": "display_name"}},
	# v45 fixed fight plans (SY5): one per wheel x strength row; the hook flattens setup / timelines / enrage rows
	{"kind": "fight_plan", "file": "fight_plans", "path": "plans", "script": "b_fight_plan_data", "klass": "BFightPlanData", "rename": {}},
	{"kind": "protocol", "file": "protocols", "path": "types", "script": "b_protocol_data", "klass": "BProtocolData", "rename": {}},
	{"kind": "strength_row", "file": "strength_table", "path": "rows", "dict_rows": true, "script": "b_strength_row_data", "klass": "BStrengthRowData", "rename": {}},
	{"kind": "ref_deck", "file": "ref_decks", "path": "decks", "script": "b_ref_deck_data", "klass": "BRefDeckData", "rename": {"class": "class_id"}},
	{"kind": "street_sample", "file": "street_gen", "path": "samples", "script": "b_street_sample_data", "klass": "BStreetSampleData", "rename": {"seed": "seed_value"}},
	{"kind": "relic", "file": "campaign", "path": "relics", "dict_rows": true, "script": "b_relic_data", "klass": "BRelicData", "rename": {"n": "display_name", "tx": "text"}},
	# --- the raid kit (slice S1r) ---
	{"kind": "weapon", "file": "weapons", "path": "weapons", "script": "b_weapon_data", "klass": "BWeaponData", "rename": {"name": "display_name"}},
	{"kind": "mod", "file": "mods", "path": "mods", "script": "b_mod_data", "klass": "BModData", "rename": {"n": "display_name"}},
	{"kind": "device", "file": "devices", "path": "devices", "script": "b_device_data", "klass": "BDeviceData",
		"rename": {"n": "display_name", "ab": "abbr", "col": "color", "cost": "cost_lever", "hp": "hp_lever"}},
	{"kind": "device_link", "file": "devices", "path": "link_effects", "dict_rows": true, "script": "b_device_link_data", "klass": "BDeviceLinkData",
		"rename": {"k": "effect_key", "tx": "text"}},
	{"kind": "unit", "file": "units", "path": "units", "script": "b_unit_data", "klass": "BUnitData", "rename": {"n": "display_name", "col": "color", "tx": "text"}},
	{"kind": "doctrine", "file": "doctrines", "path": "doctrines", "script": "b_doctrine_data", "klass": "BDoctrineData",
		"rename": {"n": "display_name", "tx": "text", "ctr": "counter_text", "pun": "punish"}},
	{"kind": "raid_level", "file": "raid_levels", "path": "fights", "dict_rows": true, "script": "b_raid_level_data", "klass": "BRaidLevelData", "rename": {"nm": "display_name"}},
	{"kind": "chain", "file": "chains", "path": "chains", "script": "b_chain_data", "klass": "BChainData", "rename": {}},
	{"kind": "role", "file": "roles", "path": "roles", "dict_rows": true, "script": "b_role_data", "klass": "BRoleData", "rename": {"ic": "icon", "tx": "text"}},
	{"kind": "rbuild", "file": "rbuilds", "path": "rbuilds", "script": "b_rbuild_data", "klass": "BRBuildData",
		"rename": {"cls": "class_id", "nm": "display_name", "wpn": "weapons", "mod": "mods", "dev": "devices", "tal": "talents", "tr": "traits",
			"tr0": "traits_start", "asset": "assets", "ws": "workshop", "syn": "synergies"}},
	{"kind": "layout", "file": "layouts", "path": "layouts", "script": "b_layout_data", "klass": "BLayoutData",
		"rename": {"name": "display_name", "W": "width", "H": "height", "hq": "hq_cell"}},
	{"kind": "layout_sample", "file": "layouts", "path": "generator.samples", "script": "b_layout_sample_data", "klass": "BLayoutSampleData", "rename": {}},
	{"kind": "ref_crew", "file": "ref_crews", "path": "crews", "script": "b_ref_crew_data", "klass": "BRefCrewData",
		"rename": {"name": "display_name", "kind": "crew_kind", "desc": "text"}},
	# --- SY15 (V58d): the per-Heat corp unit mix and the counter chart (data only for now) ---
	{"kind": "raid_mix_set", "file": "raid_mix", "path": "sets", "script": "b_raid_mix_set_data", "klass": "BRaidMixSetData", "rename": {}},
	{"kind": "raid_mix_set", "file": "raid_mix", "path": "sets_c5", "script": "b_raid_mix_set_data", "klass": "BRaidMixSetData", "rename": {}},
	{"kind": "raid_counter", "file": "raid_counter", "path": "counters", "script": "b_raid_counter_data", "klass": "BRaidCounterData", "rename": {}},
	# --- SY18 (TS-A tag schema): the 10 raid units in template words (the id is the unit id of units.json) ---
	{"kind": "enemy", "file": "enemies", "path": "rows", "script": "b_enemy_data", "klass": "BEnemyData", "rename": {"name": "display_name"}},
	# --- SY32 (C8): the offer table and the events as data ---
	{"kind": "offer_row", "file": "offer_table", "path": "rows", "script": "b_offer_row_data", "klass": "BOfferRowData", "rename": {}},
	{"kind": "event", "file": "events", "path": "rows", "script": "b_event_data", "klass": "BEventData", "rename": {"kind": "event_kind"}},
]
## SY18: export keys that are GDScript keywords or taken, by the property that holds them on every schema class (a kind's own
## `rename` wins): the template axis `class` and the row's `hook` ({trigger, filters, verb, scaler}, null = a row with no ops).
const TAG_RENAME: Dictionary = {"class": "tag_class", "hook": "tag_hook"}
## The singleton resources (one per file group): kind, script, class.
const SINGLETONS: Array = [
	{"kind": "takeover_rules", "script": "b_takeover_rules_data", "klass": "BTakeoverRulesData"},
	{"kind": "street_rules", "script": "b_street_rules_data", "klass": "BStreetRulesData"},
	{"kind": "campaign_rules", "script": "b_campaign_rules_data", "klass": "BCampaignRulesData"},
	{"kind": "op_vocabulary", "script": "b_op_vocabulary_data", "klass": "BOpVocabularyData"},
	{"kind": "raid_rules", "script": "b_raid_rules_data", "klass": "BRaidRulesData"},
	{"kind": "tag_vocab", "script": "b_tag_vocab_data", "klass": "BTagVocabData"},
]
## Top-level keys of ops_vocabulary.json; each becomes a field of BOpVocabularyData.
const OP_VOCABULARY_KEYS: Array[String] = ["amt_forms", "cfg_values", "cond_params", "conditions", "count_params", "counts", "flags",
	"hook_doc", "hooks", "internal_statuses", "named_ops", "note", "op_mods", "ops", "raid_fields", "rules", "sel_params", "selectors",
	"template_words"]
## Top-level keys of each imported export file (anything else fails; `note` is prose, not imported).
## campaign.json `stations` (v37 stationed cells, v38 site raids; in the port scope, designer 2026-11-15): the keys the importer
## knows; anything else fails (a `held` marker included: nothing in the block is held any more).
const STATION_KEYS: Array[String] = ["note", "adjacency", "state_fields", "log_records", "levers", "raid_levers", "pin_rules", "reach", "moves", "raid", "site_raids", "flow_code"]
const SITE_RAID_KEYS: Array[String] = ["levers", "raid_levers", "rules", "state_fields", "flow_code"]
const FILE_KEYS: Dictionary = {
	"cards": ["note", "classes", "neutral", "pool", "key_order", "up2_riders", "cards"],
	"implants": ["note", "iupb", "key_order", "implants"],
	"uniques": ["note", "uniques", "roll"],
	"junk": ["note", "junk", "uqJunk"],
	"statuses": ["note", "debuffs", "statuses"],
	"builds": ["builds", "v18b_map", "v18b_neutral", "v18b_imps", "counterK", "newK"],
	"wheels": ["note", "spins", "spin_back", "wheels"],
	"plans": ["note", "steps", "plans", "boss_phases", "boss_notes", "crush_types", "wave_levers", "boss_variants"],
	"strength_table": ["note", "columns", "rows", "selection_levers", "default_row_by_site_tier"],
	"protocols": ["note", "types", "kw", "pointer_levers", "wheel_rows"],
	"street_gen": ["note", "levers", "node_labels", "room_labels", "story_labels", "places_mid", "arch_pool_tier1",
		"arch_pool_tier2plus", "counter_wheels", "asset_keys", "asset_cap", "implant_exclusive", "card_rarity_weights", "implant_rarity_weights", "offer_rules", "samples"],
	"campaign": ["note", "corps", "city", "heat", "heat_thresholds", "raid_schedule", "recruit", "prices", "relics",
		"starter_weapon_bias", "stations", "crew_roll", "raid_side", "flow_code", "merge_anytime", "raid_routes"],
	"classes": ["note", "levels", "classes", "talents_file"],
	"talents": ["note", "talents", "xp_levers"],
	"traits": ["note", "traits", "synergies", "class_signature", "pair_synergies"],
	"ref_decks": ["note", "cell_f", "boss_heat", "bands", "growth", "cells", "general_imps", "neutral_imps", "cores", "decks"],
	"levers": ["note", "levers"],
	"weapons": ["note", "reach_shape_levers", "weapon_levers", "weapons"],
	"mods": ["note", "mods"],
	"devices": ["note", "link_effects", "devices"],
	"emplacements": ["note", "kinds", "asset_text", "slot_kinds", "slot_text", "slot_levers", "turret_sites", "levers", "ops", "asset_rows", "hooks"],
	"units": ["note", "units"],
	"doctrines": ["note", "order", "doctrines", "punish", "doctrine_synergy"],
	"raid_levels": ["note", "levers", "raid_levers", "heat_hp_pct_samples", "fights", "raid_heats"],
	"chains": ["note", "chains"],
	"roles": ["note", "roles", "role_order", "role_tab", "class_roles", "engine_tables"],
	"rbuilds": ["note", "rbuilds", "rb19"],
	"layouts": ["note", "validator_rules", "validator_levers", "order", "layouts", "generator"],
	"site_slots": ["note", "levers", "slot_kinds", "slot_text"],
	"raid_mix": ["note", "levers", "tiers", "sets", "c5_note", "sets_c5"],
	"raid_counter": ["note", "counters"],
	"ref_crews": ["note", "lines", "heats", "budget", "strength", "star", "crews"],
	"sequence_check": ["note", "levers", "start_bonus_v44", "rows", "violations", "check", "enrage_turn_by_turn", "rows_v44", "violations_v44", "check_v44"],
	"fight_plans": ["note", "levers", "step_keys", "plans"],
	"ops_vocabulary": OP_VOCABULARY_KEYS,
	"start_config": ["note", "lever", "rosterRule", "config", "page_levers", "moves", "state"],
	"cell_config": ["note", "lever", "cellRule", "config", "page_levers", "milestone_kinds", "streams", "moves", "state"],
	"cell_doctrine": ["note", "rows"],
	"talent_wheel_config": ["note", "lever", "wheelRule", "config", "page_levers", "rules", "moves", "state"],
	"talent_wheel": ["note", "talents"],
	# SY28 (G1, lever wheel2): the wheel2 sticker rows and the old -> new id map, imported into the wheel config (w2_talents, w2_id_map)
	"talent_wheel2": ["note", "lever", "wheel2", "rows", "id_map"],
	# SY18 (TS-A): the tag vocabulary (one resource, b_tag_vocab), the unit rows in template words, and the two schema-only tables
	"tags": ["note", "template_sha", "template_v13", "families", "axes", "damage_types", "damage_tag_text", "carries", "bounds", "hook_ref", "legacy_map"],
	"hooks": ["note", "template_sha", "triggers", "filters", "scalers", "verbs", "counts"],
	"enemies": ["note", "schema", "rows"],
	"assists": ["note", "schema", "rows", "trainer"],
	"boss_abilities": ["note", "schema", "rows"],
	# SY32 (C8): the reward offer table (20 rows) and the events as data (4 rows); pool_census.json is a non-content report
	# SY34 (BOSS1b): the HQ boss pool (imported into campaign_rules.boss_pool); the page's levers of the drop are in levers.json
	"boss_pool": ["note", "boss_pool", "master_lever", "lever_default", "pick", "bosses", "held_rule", "loss_flow", "levers"],
	"offer_table": ["note", "lever", "lever_default", "rarities", "columns", "fight_types", "tiers", "rows", "roll", "epic_proposal"],
	"events": ["note", "lever", "lever_default", "sublever", "sublever_default", "closed_verbs", "fields", "per_tier", "rows"],
}

## SY9: content/config/b_talent_wheel_config.tres (BTalentWheelConfigData) is generated from talent_wheel_config.json and
## content/talent_wheel/<id>.tres (BTalentData, the game-owned wheel talents) from talent_wheel.json; both schemas stay hand-written.
## The `pool` (generated talent proto id -> {tier, tag}) is a field of the config: the port reads the wheel tier and tag from there.
const WHEEL_FIELDS: Array = [["wheel_on", "bool"], ["offer_n", "int"], ["sheet_minors", "int"], ["ring_counts", "ints"], ["ring_offsets", "floats"],
	["minor_max", "int"], ["chain_max", "int"], ["chain_talent", "str"], ["tags", "strs"],
	["ring_kinds", "strs"], ["major_slots", "ints"], ["minor_slots", "ints"], ["sheet_majors", "int"],
	["w2_talents", "dict"], ["w2_id_map", "dict"], ["pool", "dict"]]
## SY28: the wheel config fields that come from talent_wheel2.json (rows keyed by id, and id_map), not from talent_wheel_config.json.
const WHEEL2_FIELDS: Array[String] = ["w2_talents", "w2_id_map"]
## SY28: talent_wheel_config.json `config` keys that are notes (prose, not imported).
const WHEEL_NOTE_KEYS: Array[String] = ["wheel2_ring_note"]
const WHEEL_CONFIG_FILE := "b_talent_wheel_config.tres"
## PTT8: the port-owned fields of the wheel config, not in the prototype's export (the art pass owns them): the tag -> Palette constant
## name of each sticker colour (validated against `tags` by BTalentWheelConfigData). Written after `tags`, before `pool`.
const WHEEL_PORT_FIELDS: Dictionary = {"tag_colors": {"BLOCK": "INK", "BOMBARD": "NEON_VIOLET", "DAMAGE": "CELL_PINK", "ECON": "TALENT_GREEN",
	"KIT": "INK", "MEND": "TALENT_GREEN", "SHRED": "CELL_PINK", "SLOW": "TALENT_TEAL", "SNIPE": "NEON_VIOLET", "SUPPORT": "TALENT_TEAL"}}
## One wheel talent row's fields, in the .tres property order (id and proto_id last).
const WHEEL_TALENT_FIELDS: Array = [["display_name", "str"], ["text", "str"], ["class_id", "str"], ["ops", "dict"], ["tier", "str"], ["tag", "str"], ["new_1129", "bool"],
	["object_type", "str"], ["scope", "str"], ["family", "strs"], ["tag_hook", "dict"], ["tag_class", "str"], ["grower_tier", "str"],
	["text_old", "str"], ["retired_wheel2", "bool"], ["id", "id"], ["proto_id", "str"]]
## SY28: wheel talent fields a row may leave out (only W_CHAIN carries `retired_wheel2`), with their default.
const WHEEL_TALENT_OPTIONAL: Dictionary = {"retired_wheel2": false, "text_old": ""}
const WHEEL_TALENT_DIR := "talent_wheel"

## SY8: content/config/b_cell_config.tres (BCellConfigData) is generated from cell_config.json, and content/cell_doctrine/<id>.tres
## (BCellDoctrineData) from cell_doctrine.json; both schemas stay hand-written. Field name -> type ("int", "bool", "strs", "dict").
const CELL_FIELDS: Array = [["doctrine_on", "bool"], ["slots_max", "int"], ["pick_n", "int"], ["milestones", "strs"], ["bench_talents", "dict"]]
## Fields of the port alone (J2.12, BLevels); they stand before `bench_talents`, in the schema's order.
const CELL_PORT_FIELDS: Dictionary = {"levels_won": 1, "level_max": 5}
const CELL_CONFIG_FILE := "b_cell_config.tres"
## One doctrine row's fields, in the .tres property order (id and proto_id last, like every per-row kind).
const DOCTRINE_FIELDS: Array = [["display_name", "str"], ["text", "str"], ["tags", "strs"], ["effect", "str"], ["amount", "int"],
	["lever", "str"], ["combo_of", "strs"], ["new_1129", "bool"], ["object_type", "str"], ["scope", "str"], ["family", "strs"],
	["campaign_tag", "str"], ["text_old", "str"], ["effects", "dicts"], ["proposal", "str"], ["replaces_effect", "bool"],
	["page_rule", "str"], ["effect_v53", "str"], ["amount_v53", "int"], ["lever_v53", "str"], ["id", "id"], ["proto_id", "str"]]
## SY20 (C1 + C3): doctrine fields a row may leave out (only SCORCHED EARTH carries `proposal` / `replaces_effect`), with their default.
## SY29 (G2): `page_rule` is on every G2 row; SY35 (PGA2): `effects_old` is gone from the export.
## SY35: `effect_v53` / `amount_v53` / `lever_v53` = the page's CELLDOC row (campaign_auto.html), the sticker's v53 single effect that scope2 0 still
## adds (`cellAddFx`); the export lost `effects_old` in PGA2, the page keeps the table, so it is read from the page (the five G2 stickers have none).
const DOCTRINE_OPTIONAL: Dictionary = {"proposal": "", "replaces_effect": false, "page_rule": "", "effect_v53": "", "amount_v53": 0, "lever_v53": ""}
const CELLDOC_PAGE := "res://tools/proto_web/campaign_auto.html"
const CELL_DOCTRINE_DIR := "cell_doctrine"

## FWB34: the four-wedge keys of an `fw_only` implant row, dropped on import (the four-wedge importer owns them).
const IMPLANT_FW_KEYS: Array[String] = ["fw_id", "fw_family", "fw_hook", "fw_n", "fw_n2"]

## SY7: content/config/b_start_config.tres is generated from start_config.json (the schema BStartConfigData stays hand-written).
## The fields in schema order, each with its type: "int", "str" or "strs" (PackedStringArray).
const START_FIELDS: Array = [["start_offer_n", "int"], ["start_pick_n", "int"], ["reward_offer_n", "int"], ["reward_pools", "strs"],
	["reward_upgrades", "strs"], ["roster_cap", "int"], ["active_max", "int"], ["sell_pct", "int"], ["sell_per_level", "int"],
	["bot_count", "int"], ["bot_level", "int"], ["bot_class", "str"], ["bot_weapons", "strs"], ["bot_weapon_star", "int"],
	["bot_prefix", "str"]]
const START_CONFIG_FILE := "b_start_config.tres"
## SY7: the prototype tags new content rows `new_1129: true`; the importer strips the tag and lists the ids here.
const NEW_FLAG := "new_1129"
const DEFAULT_OUT := "res://tools/import_b/out"
const NEW_LIST_FILE := "new_1129.json"
## SY16: the V59a rows are tagged `new_1130: true` (offered only while the campaign lever gap1130 is 1); their ids go to their own list.
const NEW_FLAG_1130 := "new_1130"
const NEW_LIST_FILE_1130 := "new_1130.json"

var errors: PackedStringArray = PackedStringArray()
var report: PackedStringArray = PackedStringArray()
## file name (no extension) -> parsed, normalized JSON.
var export: Dictionary = {}
## kind -> Array of {"id": String, "klass": String, "script": String, "props": Dictionary}, sorted by id.
var kinds: Dictionary = {}
## config name -> {"klass", "script", "fields": Array of {name, lever, type, group, desc, value}, "props": Dictionary}.
var configs: Dictionary = {}
## SY7: kind ("<file>.<first-level key>") -> ids of the rows tagged new_1129 in the export.
var new_tagged: Dictionary = {}
## SY16: the same for the rows tagged new_1130.
var new_tagged_1130: Dictionary = {}
## SY7: the start config values (field name -> typed value), built from start_config.json.
var start_props: Dictionary = {}
var wheel_props: Dictionary = {}
var wheel_rows: Array = []
## SY8: the cell config values (field name -> typed value) and the doctrine rows (Array of props, sorted by id).
var cell_props: Dictionary = {}
var cell_rows: Array = []
var _info_cache: Dictionary = {}
var _seen_ids: Dictionary = {}
## lever id -> Array of {config, value} over ALL configs (raid too: used only to cross-check grouped tables).
var _lever_values: Dictionary = {}
## op id -> uses at the top level of every ops list (set by build()).
var ops_used: Dictionary = {}
## SY18: rows with a hook dictionary / a null hook over every imported table (the export's tags.hook_rows / tags.hook_null_rows).
var hook_rows: int = 0
var hook_null_rows: int = 0


## Parses every export file under `dir`. Returns false (with errors) when a file is missing or unreadable.
func load_export(dir: String = DEFAULT_EXPORT) -> bool:
	export = {}
	var listing: PackedStringArray = DirAccess.get_files_at(dir)
	var names: Array[String] = []
	for f in listing:
		if f.get_extension() == "json":
			names.append(f.get_basename())
	IdSort.sort_ids(names)
	for n in names:
		var file := FileAccess.open(dir.path_join(n + ".json"), FileAccess.READ)
		if file == null:
			_err("cannot open %s.json" % n)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed == null:
			_err("%s.json is not valid JSON" % n)
			continue
		export[n] = norm(parsed)
		_collect_new(n, export[n], n, 0)
	var known: Array[String] = []
	known.append_array(FILE_KEYS.keys())
	known.append_array(NON_CONTENT_FILES)
	for n in names:
		if not known.has(n):
			_err("export file %s.json is neither imported nor non-content: classify it in b_import_lib.gd" % n)
	for n in FILE_KEYS.keys():
		if not export.has(n):
			_err("export file %s.json is missing" % n)
	return errors.is_empty()


## Strips the new_1129 tag from `node` and records the tagged row ids by kind (file.first-level key).
func _collect_new(kind: String, node: Variant, key: String, depth: int) -> void:
	if node is Array:
		for x in node:
			_collect_new(kind, x, key, depth + 1)
	elif node is Dictionary:
		var d: Dictionary = node
		if d.has(NEW_FLAG):
			if d[NEW_FLAG] == true:
				var ident: String = String(d.get("id", d.get("name", key)))
				if not new_tagged.has(kind):
					new_tagged[kind] = []
				if not (new_tagged[kind] as Array).has(ident):
					(new_tagged[kind] as Array).append(ident)
			d.erase(NEW_FLAG)
		# SY20 (C1 + C3): `new_1201` marks a row that only gained a tag (a family) or a doctrine face; no rule gates on it.
		if not kind.begins_with("events"):  # SY32: in events.json `new_1201` is a rule input (lever eventNew), not a tag-only mark
			d.erase("new_1201")
		if d.has(NEW_FLAG_1130):
			if d[NEW_FLAG_1130] == true:
				var ident30: String = String(d.get("id", d.get("name", key)))
				if not new_tagged_1130.has(kind):
					new_tagged_1130[kind] = []
				if not (new_tagged_1130[kind] as Array).has(ident30):
					(new_tagged_1130[kind] as Array).append(ident30)
			# The flag stays on the row: BImplantData.new_1130 reads it (the lever gap1130 gates the offer).
		for k in d.keys():
			_collect_new(kind if depth > 0 else "%s.%s" % [kind, k], d[k], String(k), depth + 1)


## The new_1129 list as canonical JSON text (kinds sorted, ids sorted).
func new_list_text(tagged: Dictionary = new_tagged) -> String:
	var out: Dictionary = {}
	for k in tagged.keys():
		var ids: Array = (tagged[k] as Array).duplicate()
		IdSort.sort_ids(ids)
		out[k] = ids
	return JSON.stringify(out, " ", true) + "\n"


## Builds start_props from start_config.json (unknown, missing or mistyped field = error).
func _build_start_config() -> void:
	start_props = {}
	var cfg: Dictionary = export["start_config"]["config"]
	var names: Array = []
	for f in START_FIELDS:
		names.append(f[0])
		if not cfg.has(f[0]):
			_err("start_config.json: field %s missing" % f[0])
			continue
		var v: Variant = cfg[f[0]]
		match String(f[1]):
			"int":
				if not (v is int):
					_err("start_config.json: %s must be an integer" % f[0])
				start_props[f[0]] = v
			"str":
				if not (v is String):
					_err("start_config.json: %s must be a string" % f[0])
				start_props[f[0]] = v
			_:
				var a: PackedStringArray = PackedStringArray()
				if not (v is Array):
					_err("start_config.json: %s must be a list" % f[0])
				else:
					for x in v:
						a.append(String(x))
				start_props[f[0]] = a
	for k in cfg.keys():
		if not names.has(k):
			_err("start_config.json: unknown field %s (add it to BStartConfigData and START_FIELDS)" % k)
	if int(export["export_info"]["counts"].get("start_config.json", 1)) != 1:
		_err("export_info start_config.json count is not 1")


## The .tres text of the start config.
func start_config_tres() -> String:
	var s: String = "[gd_resource type=\"Resource\" script_class=\"BStartConfigData\" load_steps=2 format=3]\n\n"
	s += "[ext_resource type=\"Script\" path=\"%s/b_start_config_data.gd\" id=\"1_cfg\"]\n\n[resource]\nscript = ExtResource(\"1_cfg\")\n" % SCHEMA_DIR
	for f in START_FIELDS:
		s += "%s = %s\n" % [f[0], var_to_str(start_props[f[0]])]
	return s


## Reads one typed value of an export row (`what` names it in errors); a mismatch records an error.
func _typed_value(what: String, v: Variant, type: String) -> Variant:
	match type:
		"int":
			if not (v is int):
				_err("%s must be an integer" % what)
		"bool":
			if not (v is bool):
				_err("%s must be a boolean" % what)
		"str", "id":
			if not (v is String):
				_err("%s must be a string" % what)
		"dict":
			if not (v is Dictionary):
				_err("%s must be an object" % what)
		"dicts":
			if not (v is Array):
				_err("%s must be a list" % what)
			else:
				for x in v:
					if not (x is Dictionary):
						_err("%s must hold objects" % what)
		"ints":
			var ia: PackedInt32Array = PackedInt32Array()
			if not (v is Array):
				_err("%s must be a list" % what)
			else:
				for x in v:
					if not (x is int):
						_err("%s must hold integers" % what)
					ia.append(int(x))
			return ia
		"floats":
			var fa: PackedFloat32Array = PackedFloat32Array()
			if not (v is Array):
				_err("%s must be a list" % what)
			else:
				for x in v:
					if not (x is int or x is float):
						_err("%s must hold numbers" % what)
					fa.append(float(x))
			return fa
		_:
			var a: PackedStringArray = PackedStringArray()
			if not (v is Array):
				_err("%s must be a list" % what)
			else:
				for x in v:
					a.append(String(x))
			return a
	return v


## Builds cell_props (cell_config.json `config`) and cell_rows (cell_doctrine.json `rows`): unknown, missing or mistyped field = error.
func _build_cell() -> void:
	cell_props = {}
	cell_rows = []
	var cfg: Dictionary = export["cell_config"]["config"]
	var names: Array = []
	for f in CELL_FIELDS:
		names.append(f[0])
		if not cfg.has(f[0]):
			_err("cell_config.json: field %s missing" % f[0])
			continue
		cell_props[f[0]] = _typed_value("cell_config.json: " + String(f[0]), cfg[f[0]], String(f[1]))
	for k in cfg.keys():
		if not names.has(k):
			_err("cell_config.json: unknown field %s (add it to BCellConfigData and CELL_FIELDS)" % k)
	var rows: Array = export["cell_doctrine"]["rows"]
	var dnames: Array = []
	for f in DOCTRINE_FIELDS:
		dnames.append(f[0])
	var seen: Dictionary = {}
	var v53: Dictionary = _celldoc_v53()
	for r in rows:
		var row: Dictionary = r
		if v53.has(row.get("id", "")):
			row["effect_v53"] = v53[row["id"]][0]
			row["amount_v53"] = v53[row["id"]][1]
			row["lever_v53"] = v53[row["id"]][2]
		row[NEW_FLAG] = (new_tagged.get("cell_doctrine.rows", []) as Array).has(row.get("id", ""))  # SY12: the tag the loader stripped
		var props: Dictionary = {}
		for f in DOCTRINE_FIELDS:
			if not row.has(f[0]) and DOCTRINE_OPTIONAL.has(f[0]):
				row[f[0]] = DOCTRINE_OPTIONAL[f[0]]
			if not row.has(f[0]):
				_err("cell_doctrine.json: row %s: field %s missing" % [row.get("id", "?"), f[0]])
				continue
			props[f[0]] = _typed_value("cell_doctrine.json: %s.%s" % [row.get("id", "?"), f[0]], row[f[0]], String(f[1]))
		for k in row.keys():
			if not dnames.has(k):
				_err("cell_doctrine.json: row %s: unknown field %s (add it to BCellDoctrineData and DOCTRINE_FIELDS)" % [row.get("id", "?"), k])
		if props.has("id"):
			if seen.has(props["id"]):
				_err("cell_doctrine.json: duplicate id %s" % props["id"])
			seen[props["id"]] = true
			cell_rows.append(props)
	cell_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	for r in cell_rows:
		for part in r["combo_of"]:
			if not seen.has(String(part)):
				_err("cell_doctrine.json: %s: combo part %s is not a doctrine id" % [r["id"], part])
	var counts: Dictionary = export["export_info"]["counts"]
	if int(counts.get("cell_config.json", 1)) != 1:
		_err("export_info cell_config.json count is not 1")
	if int(counts.get("cell_doctrine.json", -1)) != cell_rows.size():
		_err("export_info cell_doctrine.json count %s != %d rows" % [counts.get("cell_doctrine.json", -1), cell_rows.size()])


## SY18: the export's key of schema property `name` (TAG_RENAME inverted: tag_class -> class, tag_hook -> hook).
static func export_key(name: String) -> String:
	for k in TAG_RENAME.keys():
		if TAG_RENAME[k] == name:
			return String(k)
	return name


## Builds wheel_props (talent_wheel_config.json `config`) and wheel_rows (talent_wheel.json `talents`): unknown, missing or mistyped field = error.
func _build_wheel() -> void:
	wheel_props = {}
	wheel_rows = []
	var cfg: Dictionary = export["talent_wheel_config"]["config"]
	var names: Array = []
	var w2: Dictionary = export.get("talent_wheel2", {})
	for f in WHEEL_FIELDS:
		names.append(f[0])
		if WHEEL2_FIELDS.has(String(f[0])):
			wheel_props[f[0]] = _wheel2_value(w2, String(f[0]))
			continue
		if not cfg.has(f[0]):
			_err("talent_wheel_config.json: field %s missing" % f[0])
			continue
		wheel_props[f[0]] = _typed_value("talent_wheel_config.json: " + String(f[0]), cfg[f[0]], String(f[1]))
	for k in cfg.keys():
		if not names.has(k) and not WHEEL_NOTE_KEYS.has(String(k)):
			_err("talent_wheel_config.json: unknown field %s (add it to BTalentWheelConfigData and WHEEL_FIELDS)" % k)
	var tags: Array = cfg.get("tags", [])
	for pid in (cfg.get("pool", {}) as Dictionary).keys():
		var e: Dictionary = cfg["pool"][pid]
		if not tags.has(e.get("tag", "")):
			_err("talent_wheel_config.json: pool %s tag %s is not in tags" % [pid, e.get("tag", "")])
	var rows: Array = export["talent_wheel"]["talents"]
	var rnames: Array = []
	for f in WHEEL_TALENT_FIELDS:
		rnames.append(export_key(String(f[0])))
	var seen: Dictionary = {}
	for r in rows:
		var row: Dictionary = r
		row[NEW_FLAG] = (new_tagged.get("talent_wheel.talents", []) as Array).has(row.get("id", ""))  # SY12: the tag the loader stripped
		var props: Dictionary = {}
		for f in WHEEL_TALENT_FIELDS:
			var key: String = export_key(String(f[0]))
			if not row.has(key) and WHEEL_TALENT_OPTIONAL.has(key):
				props[f[0]] = WHEEL_TALENT_OPTIONAL[key]
				continue
			if not row.has(key):
				_err("talent_wheel.json: row %s: field %s missing" % [row.get("id", "?"), key])
				continue
			if key == "hook":
				_count_hook(row[key])
			props[f[0]] = _typed_value("talent_wheel.json: %s.%s" % [row.get("id", "?"), key], row[key] if row[key] != null else {}, String(f[1]))
		for k in row.keys():
			if not rnames.has(k):
				_err("talent_wheel.json: row %s: unknown field %s (add it to WHEEL_TALENT_FIELDS)" % [row.get("id", "?"), k])
		if props.has("id"):
			if seen.has(props["id"]):
				_err("talent_wheel.json: duplicate id %s" % props["id"])
			seen[props["id"]] = true
			if String(props.get("tier", "")) != "" and not BTalentData.TIERS.has(String(props["tier"])):
				_err("talent_wheel.json: %s: tier %s is not a talent tier" % [props["id"], props["tier"]])
			wheel_rows.append(props)
	wheel_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	var generated: Dictionary = {}
	for t in export["talents"]["talents"]:
		generated[String(t["id"])] = true
	for pid in (cfg.get("pool", {}) as Dictionary).keys():
		if not generated.has(String(pid)):
			_err("talent_wheel_config.json: pool talent %s is not a generated talent (talents.json)" % pid)
	if cfg.get("chain_talent", "") != "" and not _wheel_has_proto(String(cfg["chain_talent"])):
		_err("talent_wheel_config.json: chain_talent %s is not a wheel talent" % cfg["chain_talent"])
	var counts: Dictionary = export["export_info"]["counts"]
	if int(counts.get("talent_wheel_config.json", 1)) != 1:
		_err("export_info talent_wheel_config.json count is not 1")
	if int(counts.get("talent_wheel.json", -1)) != wheel_rows.size():
		_err("export_info talent_wheel.json count %s != %d rows" % [counts.get("talent_wheel.json", -1), wheel_rows.size()])


## SY28: w2_talents (talent_wheel2.json rows keyed by id, each row without its id) or w2_id_map (old id -> [new ids], [] = gone).
func _wheel2_value(w2: Dictionary, field: String) -> Dictionary:
	var out: Dictionary = {}
	if field == "w2_id_map":
		for k in (w2.get("id_map", {}) as Dictionary).keys():
			var v: Variant = w2["id_map"][k]
			out[String(k)] = v if v is Array else []
		return out
	var counts: Dictionary = export.get("export_info", {}).get("counts", {})
	var rows: Array = w2.get("rows", [])
	for r in rows:
		var row: Dictionary = (r as Dictionary).duplicate(true)
		var id: String = String(row.get("id", ""))
		row.erase("id")
		if id == "" or out.has(id):
			_err("talent_wheel2.json: row id %s empty or duplicate" % id)
			continue
		if not ["SIGNATURE", "MAJOR", "MINOR"].has(String(row.get("kind", ""))):
			_err("talent_wheel2.json: %s: kind %s is not SIGNATURE / MAJOR / MINOR" % [id, row.get("kind", "")])
		out[id] = row
	if int(counts.get("talent_wheel2.json", -1)) != out.size():
		_err("export_info talent_wheel2.json count %s != %d rows" % [counts.get("talent_wheel2.json", -1), out.size()])
	return out


func _wheel_has_proto(pid: String) -> bool:
	for r in wheel_rows:
		if String(r["proto_id"]) == pid:
			return true
	return false


## The .tres text of the talent wheel config.
func wheel_config_tres() -> String:
	var s: String = "[gd_resource type=\"Resource\" script_class=\"BTalentWheelConfigData\" load_steps=2 format=3]\n\n"
	s += "[ext_resource type=\"Script\" path=\"%s/b_talent_wheel_config_data.gd\" id=\"1_cfg\"]\n\n[resource]\nscript = ExtResource(\"1_cfg\")\n" % SCHEMA_DIR
	for f in WHEEL_FIELDS:
		if f[0] == "pool":
			for k in WHEEL_PORT_FIELDS:
				s += "%s = %s\n" % [k, var_to_str(WHEEL_PORT_FIELDS[k])]
		s += "%s = %s\n" % [f[0], var_to_str(wheel_props[f[0]])]
	return s


## The .tres text of one wheel talent row (props from wheel_rows).
func wheel_talent_tres(props: Dictionary) -> String:
	var s: String = "[gd_resource type=\"Resource\" script_class=\"BTalentData\" load_steps=2 format=3]\n\n"
	s += "[ext_resource type=\"Script\" path=\"%s/b_talent_data.gd\" id=\"1_b\"]\n\n[resource]\nscript = ExtResource(\"1_b\")\n" % SCHEMA_DIR
	for f in WHEEL_TALENT_FIELDS:
		if f[0] == "id":
			s += "id = &%s\n" % JSON.stringify(String(props["id"]))
		else:
			s += "%s = %s\n" % [f[0], var_to_str(props[f[0]])]
	return s


## The .tres text of the cell config.
func cell_config_tres() -> String:
	var s: String = "[gd_resource type=\"Resource\" script_class=\"BCellConfigData\" load_steps=2 format=3]\n\n"
	s += "[ext_resource type=\"Script\" path=\"%s/b_cell_config_data.gd\" id=\"1_cfg\"]\n\n[resource]\nscript = ExtResource(\"1_cfg\")\n" % SCHEMA_DIR
	for f in CELL_FIELDS:
		if f[0] == "bench_talents":
			for k in CELL_PORT_FIELDS:
				s += "%s = %s\n" % [k, var_to_str(CELL_PORT_FIELDS[k])]
		s += "%s = %s\n" % [f[0], var_to_str(cell_props[f[0]])]
	return s


## SY35: the page's CELLDOC rows {id: [effect, amount, lever]} (the v53 single effect of each pick sticker).
func _celldoc_v53() -> Dictionary:
	var out: Dictionary = {}
	var src: String = FileAccess.get_file_as_string(CELLDOC_PAGE)
	var rx := RegEx.new()
	rx.compile("(b_cell_doctrine_[a-z_0-9]+):\\{proto_id:\"[A-Z_]+\",display_name:\"[^\"]*\",text:\"[^\"]*\",tags:\\[[^\\]]*\\],effect:\"([a-z_]+)\",amount:(\\d+),lever:\"([A-Za-z0-9_]*)\"")
	for m in rx.search_all(src):
		out[m.get_string(1)] = [m.get_string(2), int(m.get_string(3)), m.get_string(4)]
	if out.is_empty():
		_err("campaign_auto.html: the CELLDOC rows were not found (SY35)")
	return out


## The .tres text of one doctrine row (props from cell_rows).
func cell_doctrine_tres(props: Dictionary) -> String:
	var s: String = "[gd_resource type=\"Resource\" script_class=\"BCellDoctrineData\" load_steps=2 format=3]\n\n"
	s += "[ext_resource type=\"Script\" path=\"%s/b_cell_doctrine_data.gd\" id=\"1_d\"]\n\n[resource]\nscript = ExtResource(\"1_d\")\n" % SCHEMA_DIR
	for f in DOCTRINE_FIELDS:
		if f[0] == "id":
			s += "id = &%s\n" % JSON.stringify(String(props["id"]))
		else:
			s += "%s = %s\n" % [f[0], var_to_str(props[f[0]])]
	return s


## Builds every resource and config in memory. Returns false when any error was recorded.
func build() -> bool:
	kinds = {}
	configs = {}
	_seen_ids = {}
	_info_cache = {}
	hook_rows = 0
	hook_null_rows = 0
	report = PackedStringArray()
	if not errors.is_empty():
		return false
	for f in FILE_KEYS.keys():
		_expect_keys(f, FILE_KEYS[f])
	if not errors.is_empty():
		return false
	_collect_levers()
	_build_configs()
	_build_start_config()
	_build_cell()
	_build_wheel()
	for spec in KIND_SPECS:
		_build_kind(spec)
	_build_singletons()
	_cross_checks()
	_check_ops()
	for k in kinds.keys():
		kinds[k].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	_report_counts()
	return errors.is_empty()


# ---------------------------------------------------------------------------------------------------------
# Normalization, names, ids
# ---------------------------------------------------------------------------------------------------------

## JSON numbers arrive as floats; an integral float becomes an int, dictionary keys are sorted.
static func norm(v: Variant) -> Variant:
	if v is float:
		var f: float = v
		if f == floorf(f) and absf(f) < 1.0e15:
			return int(f)
		return f
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(norm(x))
		return a
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
		var d: Dictionary = {}
		for k in keys:
			d[String(k)] = norm(v[k])
		return d
	return v


## camelCase / PascalCase export key -> snake_case property name.
static func snake(s: String) -> String:
	var out: String = ""
	for i in s.length():
		var c: String = s[i]
		var is_upper: bool = c != c.to_lower()
		if is_upper and i > 0:
			var p: String = s[i - 1]
			if p == p.to_lower() and p != "_":
				out += "_"
		out += c.to_lower()
	return out


## "b_<kind>_<proto id lowercased, runs of non-alphanumerics as one underscore>".
static func make_id(kind: String, proto: String) -> String:
	var out: String = ""
	var last_us: bool = true
	for i in proto.length():
		var c: String = proto[i].to_lower()
		var ok: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9")
		if ok:
			out += c
			last_us = false
		elif not last_us:
			out += "_"
			last_us = true
	while out.ends_with("_"):
		out = out.left(out.length() - 1)
	return "b_%s_%s" % [kind, out] if out != "" else ""


func _err(msg: String) -> void:
	errors.append(msg)


func _expect_keys(file: String, keys: Array) -> void:
	var j: Variant = export.get(file)
	if not j is Dictionary:
		_err("%s.json: top level is not an object" % file)
		return
	for k in j.keys():
		if not keys.has(k):
			_err("%s.json: unknown top-level key '%s'" % [file, k])
	for k in keys:
		if not j.has(k):
			_err("%s.json: top-level key '%s' is missing" % [file, k])


# ---------------------------------------------------------------------------------------------------------
# Levers -> typed config classes
# ---------------------------------------------------------------------------------------------------------

func _collect_levers() -> void:
	_lever_values = {}
	for lv in export["levers"]["levers"]:
		var lid: String = String(lv["id"])
		if not _lever_values.has(lid):
			_lever_values[lid] = []
		_lever_values[lid].append({"config": String(lv["config"]), "value": lv["default"]})


func _reserved_names() -> Array[String]:
	var out: Array[String] = []
	out.append_array(GD_KEYWORDS)
	out.append_array(OWN_NAMES)
	for p in ClassDB.class_get_property_list("Resource"):
		out.append(String(p["name"]))
	for m in ClassDB.class_get_method_list("Resource"):
		out.append(String(m["name"]))
	return out


func _build_configs() -> void:
	var reserved: Array[String] = _reserved_names()
	var by_cfg: Dictionary = {}
	for c in CONFIGS:
		by_cfg[c] = []
	var seen_cfg_ids: Dictionary = {}
	for lv in export["levers"]["levers"]:
		var cfg: String = String(lv["config"])
		if not by_cfg.has(cfg):
			_err("lever %s: unknown config '%s'" % [lv["id"], cfg])
			continue
		var key: String = cfg + "/" + String(lv["id"])
		if seen_cfg_ids.has(key):
			_err("lever %s appears twice in config %s" % [lv["id"], cfg])
		seen_cfg_ids[key] = true
		by_cfg[cfg].append(lv)
	for cfg in CONFIGS:
		var fields: Array = []
		var names: Dictionary = {}
		var rows: Array = by_cfg[cfg]
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ga: String = String(a["group"]) if a["group"] != null else ""
			var gb: String = String(b["group"]) if b["group"] != null else ""
			if ga != gb:
				return ga < gb
			return String(a["id"]) < String(b["id"]))
		for lv in rows:
			var lid: String = String(lv["id"])
			var fname: String = snake(lid)
			if reserved.has(fname):
				_err("lever %s: field name '%s' is reserved" % [lid, fname])
			if names.has(fname):
				_err("levers %s and %s both map to field '%s' in config %s" % [names[fname], lid, fname, cfg])
			names[fname] = lid
			var v: Variant = lv["default"]
			var t: String = ""
			if v is String:
				t = "String"
			elif v is bool:
				t = "bool"
			elif FLOAT_LEVERS.has(lid):
				t = "float"
				if not (v is int or v is float):
					_err("lever %s: float lever with a non-number value" % lid)
				v = float(v)
			elif v is int:
				t = "int"
			else:
				_err("lever %s: value %s is not an int; list it in FLOAT_LEVERS if it is a float" % [lid, str(v)])
				continue
			var group: String = String(lv["group"]) if lv["group"] != null else "(no group)"
			fields.append({"name": fname, "lever": lid, "type": t, "group": group, "desc": String(lv["description"]), "value": v})
		var props: Dictionary = {"id": "b_%s_config" % cfg, "proto_id": cfg}
		for f in fields:
			props[f["name"]] = f["value"]
		configs[cfg] = {"klass": CONFIG_CLASSES[cfg], "script": "b_%s_config_data" % cfg, "fields": fields, "props": props}


## GDScript text of the generated config schema of `cfg`. It holds names, types, groups and descriptions
## only: tuning a lever changes the .tres, never this file.
func config_script_text(cfg: String) -> String:
	var c: Dictionary = configs[cfg]
	var lines: PackedStringArray = PackedStringArray()
	lines.append("class_name %s" % c["klass"])
	lines.append("extends BContentData")
	lines.append("## GENERATED by tools/import_b/import_b.gd from tools/proto_web/export/data/levers.json. Do not edit.")
	lines.append("## %s Fields are the prototype levers (snake_case of the lever id); PROTO_IDS maps field -> lever id." % CONFIG_BLURB[cfg])
	lines.append("## The values live in content/config/b_%s_config.tres; the defaults below are only the type's zero." % cfg)
	lines.append("## int unless the field says float: percents and multipliers are integers, as in the prototype.")
	lines.append("")
	var mapping: PackedStringArray = PackedStringArray()
	for f in c["fields"]:
		mapping.append("\t%s: %s," % [JSON.stringify(f["name"]), JSON.stringify(f["lever"])])
	lines.append("const PROTO_IDS: Dictionary = {")
	lines.append("\n".join(mapping))
	lines.append("}")
	var group: String = ""
	for f in c["fields"]:
		if f["group"] != group:
			group = f["group"]
			lines.append("")
			lines.append("@export_group(%s)" % JSON.stringify(group))
		var d: String = String(f["desc"]).replace("\r", " ").replace("\n", " ")
		lines.append("## %s" % d)
		var zero: String = "0" if f["type"] == "int" else ("0.0" if f["type"] == "float" else ("false" if f["type"] == "bool" else "\"\""))
		lines.append("@export var %s: %s = %s" % [f["name"], f["type"], zero])
	lines.append("")
	lines.append("")
	lines.append("func kind_name() -> String:")
	lines.append("\treturn \"%s_config\"" % cfg)
	lines.append("")
	lines.append("")
	lines.append("func validate() -> PackedStringArray:")
	lines.append("\tvar errors := super.validate()")
	lines.append("\tfor field in PROTO_IDS.keys():")
	lines.append("\t\tif not (field in self):")
	lines.append("\t\t\terrors.append(\"%s: no field '%%s' for lever '%%s'.\" %% [field, PROTO_IDS[field]])" % c["klass"])
	lines.append("\treturn errors")
	return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------------------------------------
# Schema introspection and coercion
# ---------------------------------------------------------------------------------------------------------

## {"types": name -> TYPE_*, "defaults": name -> default value, "order": [names]} of a schema script.
func _info(script_name: String) -> Dictionary:
	if _info_cache.has(script_name):
		return _info_cache[script_name]
	var path: String = "%s/%s.gd" % [SCHEMA_DIR, script_name]
	var script: Script = load(path)
	var info: Dictionary = {"types": {}, "defaults": {}, "order": []}
	if script == null:
		_err("cannot load schema %s" % path)
		return info
	var inst: Object = script.new()
	for p in inst.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var n: String = String(p["name"])
		info["types"][n] = int(p["type"])
		info["defaults"][n] = BContent.canonical_value(inst.get(n)) if int(p["type"]) in [TYPE_ARRAY, TYPE_DICTIONARY] else inst.get(n)
		info["order"].append(n)
	_info_cache[script_name] = info
	return info


func _coerce(v: Variant, type: int, default_v: Variant, where: String) -> Variant:
	if v == null:
		return default_v
	match type:
		TYPE_INT:
			if (v is int) or (v is float and v == floorf(v)):
				return int(v)
		TYPE_FLOAT:
			if v is int or v is float:
				return float(v)
		TYPE_BOOL:
			if v is bool:
				return v
		TYPE_STRING:
			if v is String:
				return v
		TYPE_PACKED_STRING_ARRAY:
			if v is Array:
				var ps := PackedStringArray()
				for x in v:
					if not x is String:
						_err("%s: list holds a non-string %s" % [where, str(x)])
						return default_v
					ps.append(x)
				return ps
		TYPE_PACKED_INT32_ARRAY:
			if v is Array:
				var pi := PackedInt32Array()
				for x in v:
					if not x is int:
						_err("%s: list holds a non-integer %s" % [where, str(x)])
						return default_v
					pi.append(x)
				return pi
		TYPE_ARRAY:
			if v is Array:
				return norm(v)
		TYPE_DICTIONARY:
			if v is Dictionary:
				return norm(v)
	_err("%s: value %s does not fit field type %d" % [where, str(v).left(60), type])
	return default_v


## SY18: counts one row's `hook` (a dictionary, or null for a row with no ops) for the census against export_info `tags.hook_rows`.
func _count_hook(v: Variant) -> void:
	if v is Dictionary:
		hook_rows += 1
	elif v == null:
		hook_null_rows += 1


## Maps one export row (already shaped by a hook) to a full property dictionary: every schema property
## present (explicit defaults), unknown keys an error.
func _map_row(spec: Dictionary, row: Dictionary, where: String) -> Dictionary:
	var info: Dictionary = _info(String(spec["script"]))
	var props: Dictionary = {}
	for n in info["order"]:
		props[n] = info["defaults"][n]
	var rename: Dictionary = spec.get("rename", {})
	for key in row.keys():
		var k: String = String(key)
		if k == "id":
			continue
		var pname: String = String(rename[k]) if rename.has(k) else (String(TAG_RENAME[k]) if TAG_RENAME.has(k) else snake(k))
		if k == "hook":
			_count_hook(row[k])
		if pname == "id" or pname == "proto_id" or not info["types"].has(pname):
			_err("%s: unknown field '%s' (-> '%s') for %s" % [where, k, pname, spec["klass"]])
			continue
		props[pname] = _coerce(row[k], int(info["types"][pname]), info["defaults"][pname], "%s.%s" % [where, k])
	return props


func _add(kind: String, klass: String, script: String, proto: String, props: Dictionary, where: String) -> void:
	var rid: String = make_id(kind, proto) if not SINGLETONS.any(func(s: Dictionary) -> bool: return s["kind"] == kind) else "b_" + kind
	if rid == "":
		_err("%s: no usable id from '%s'" % [where, proto])
		return
	if _seen_ids.has(rid):
		_err("%s: id %s collides with %s" % [where, rid, _seen_ids[rid]])
		return
	_seen_ids[rid] = where
	props["id"] = rid
	props["proto_id"] = proto
	if not kinds.has(kind):
		kinds[kind] = []
	kinds[kind].append({"id": rid, "klass": klass, "script": script, "props": props})


# ---------------------------------------------------------------------------------------------------------
# Per-row kinds
# ---------------------------------------------------------------------------------------------------------

func _rows_of(spec: Dictionary) -> Array:
	var src: Variant = export[spec["file"]]
	for part in String(spec["path"]).split("."):
		src = src[part]
	var rows: Array = []
	if spec.get("dict_rows", false):
		for k in (src as Dictionary).keys():
			var v: Variant = src[k]
			if spec["kind"] == "plan":
				rows.append({"id": k, "steps": v})
			elif v is Dictionary:
				var d: Dictionary = (v as Dictionary).duplicate(true)
				if spec["kind"] == "device_link":
					d["effect_id"] = d.get("id", "")
				d["id"] = k
				rows.append(d)
			else:
				_err("%s: row %s is not an object" % [spec["kind"], k])
	else:
		for r in (src as Array):
			rows.append(r)
	return rows


func _build_kind(spec: Dictionary) -> void:
	var kind: String = String(spec["kind"])
	var rows: Array = _rows_of(spec)
	var n: int = 0
	for r in rows:
		if not r is Dictionary:
			_err("%s: a row is not an object" % kind)
			continue
		var row: Dictionary = (r as Dictionary).duplicate(true)
		var proto: String = _proto_of(kind, row)
		var where: String = "%s '%s'" % [kind, proto]
		row = _hook(kind, row, where)
		var props: Dictionary = _map_row(spec, row, where)
		_add(kind, spec["klass"], spec["script"], proto, props, where)
		n += 1


func _proto_of(kind: String, row: Dictionary) -> String:
	if kind == "street_sample":
		return "seed%d_tier%d%s" % [int(row.get("seed", -1)), int(row.get("site_tier", -1)), "_hq" if row.get("hq", false) else ""]
	if kind == "layout_sample":
		var sp: Variant = row.get("spec")
		if not sp is Dictionary or not (sp as Dictionary).has("seed") or not (sp as Dictionary).has("np"):
			_err("layout sample: no spec {seed, np}")
			return ""
		return "seed%d_np%d" % [int(sp["seed"]), int(sp["np"])]
	if kind == "raid_counter":
		return String(row.get("unit", ""))
	if kind == "offer_row":
		return "%s_%s" % [String(row.get("type", "")), str(row.get("tier", ""))]
	if not row.has("id"):
		_err("%s: a row has no id" % kind)
		return ""
	return String(row["id"])


## The default of lever `id` in levers.json (0 when absent).
func _lever_default(id: String) -> int:
	for lv in export["levers"]["levers"]:
		if String(lv["id"]) == id:
			return int(lv["default"])
	return 0


## Shapes the rows whose export form is not flat. Never changes a number; unknown keys are caught later.
func _hook(kind: String, row: Dictionary, where: String) -> Dictionary:
	match kind:
		"fight_plan":
			return _hook_fight_plan(row, where)
		"card":
			var code: Variant = row.get("code")
			row.erase("code")
			if not code is Dictionary or (code as Dictionary).keys().size() != 3:
				_err("%s: code is not {fn, tx, ok}" % where)
			else:
				for k in ["fn", "tx", "ok"]:
					var ref: Variant = (code as Dictionary).get(k)
					# ok is null exactly when the card has no ok rule (has_ok_rule false)
					var must: bool = k != "ok" or bool(row.get("has_ok_rule", false))
					if must and not (ref is String and (ref as String).begins_with("$fn:")):
						_err("%s: code.%s is not a $fn: reference" % [where, k])
					elif not must and ref != null:
						_err("%s: code.ok is set but has_ok_rule is false" % where)
			# SY35: TRIAGE is the BOSS3 (THE WARD) fight-only card, rarity "unique", in no pool; BOSS3 is not ported, so its ok rule has no ops.
			var boss_only: bool = String(row.get("rarity", "")) == "unique" and not bool(row.get("in_pool", true))
			if bool(row.get("has_ok_rule", false)) and not bool(row.get("unique", false)) and not boss_only and not (row.get("ops_ok") is Array and (row["ops_ok"] as Array).size() == 3):
				_err("%s: has_ok_rule but no ops_ok for the three tiers" % where)
			for c in ["cost", "cost_up1"]:
				if row.get(c) is String:
					if row[c] != "X":
						_err("%s: %s '%s' is not an int or X" % [where, c, row[c]])
					row["cost_x" if c == "cost" else "cost_x_up1"] = true
					row[c] = -1
		"unique":
			var cd: Variant = row.get("cost_def")
			row.erase("cost_def")
			if not cd is Dictionary:
				_err("%s: no cost_def" % where)
			else:
				for k in (cd as Dictionary).keys():
					if not ["k", "n", "st", "card", "tx"].has(k):
						_err("%s: unknown cost_def key '%s'" % [where, k])
				row["cost_kind"] = cd.get("k")
				row["cost_n"] = cd.get("n")
				row["cost_status"] = cd.get("st")
				row["cost_card"] = cd.get("card")
				row["cost_text"] = cd.get("tx")
			# the power's own operations replace the prototype function: effect_fn is dropped, ops are required
			row.erase("effect_fn")
		"implant":
			# SY29 (G2) / SY35 (PGA2): `price_base` = the price before G2 (the value order of the G2 price table). The export's price_credits_old
			# is that pre-G2 price (the C4 add is gone from the page).
			var pre: int = int(row.get("price_credits_old", 0))
			row["price_base"] = pre if pre > 0 else int(row.get("price_credits", 0))
			# FWB34 (prototype FWPERKS): `fw_only` rows carry the four-wedge row's keys (fw_id, fw_family, fw_hook, fw_n, fw_n2); the four-wedge
			# importer (tools/import_fw) reads them from the same export, Campaign B keeps only the flag.
			for fk in IMPLANT_FW_KEYS:
				row.erase(fk)
		"status":
			row["runner_debuff"] = (export["statuses"]["debuffs"] as Array).has(row["id"])
			row.erase("text_fn")
			var init: Variant = row.get("init")
			row.erase("init")
			if init is Dictionary and (init as Dictionary).keys() == ["lv"]:
				row["init_lever"] = String(init["lv"])
			elif init is String and init == "":
				row["init_text"] = true
			elif init != null and not ((init is int or init is float) and init == 0):
				_err("%s: start value %s is not {lv}, 0 or empty text" % [where, str(init)])
			if init == null and row.get("holder") == "wheel":
				_err("%s: a wheel status has no start value (init)" % where)
		"build":
			var iupb: Dictionary = export["implants"]["iupb"]
			var up: Variant = iupb.get(row["id"])
			if not up is Dictionary or not ((up as Dictionary).has("tx") and (up as Dictionary).get("ops") is Dictionary):
				_err("%s: no implant upgrade rider {tx, ops} in implants.json iupb" % where)
			else:
				row["implant_up_text"] = up["tx"]
				row["implant_up_ops"] = up["ops"]
			var v18: Variant = export["builds"]["v18b_map"].get(row["id"])
			if not v18 is Array:
				_err("%s: no entry in builds.json v18b_map" % where)
			else:
				row["v18b_cards"] = v18
		"class":
			var found: Dictionary = {}
			for c in export["cards"]["classes"]:
				if c["id"] == row["id"]:
					found = c
			if found.is_empty():
				_err("%s: no entry in cards.json classes" % where)
			else:
				if found["pool"] != row["class_pool"]:
					_err("%s: cards.json pool differs from classes.json class_pool" % where)
				row["starter_cards"] = found["starter"]
		"trait":
			var sig: Array = []
			var cs: Dictionary = export["traits"]["class_signature"]
			for c in cs.keys():
				if (cs[c] as Array).has(row["id"]):
					sig.append(c)
			row["signature_for"] = sig
		"trait_synergy":
			var ps: Dictionary = export["traits"]["pair_synergies"]
			if not ps.has(row["id"]):
				_err("%s: no entry in traits.json pair_synergies" % where)
			else:
				row["short_text"] = ps[row["id"]]
		"wheel":
			var wsr: Variant = row.get("wall_seal_rule")
			row.erase("wall_seal_rule")
			if wsr is Dictionary:
				for k in (wsr as Dictionary).keys():
					var target: String = {"w": "wall_rule", "wp": "wall_param", "s": "seal_rule", "sp": "seal_param", "fixed": "rule_fixed"}.get(k, "")
					if target == "":
						_err("%s: unknown wall_seal_rule key '%s'" % [where, k])
					else:
						row[target] = wsr[k]
			row["layout_counts"] = _parse_layout(String(row.get("layout", "")), where)
			if row.get("plan_id") != null:
				var plan: Variant = export["plans"]["plans"].get(row["plan_id"])
				if plan != row.get("plan_steps"):
					_err("%s: plan_steps differ from plans.json plans['%s']" % [where, row["plan_id"]])
		"plan_step":
			var effects: Array = []
			for fx in row["fx"]:
				if not fx is Dictionary or not fx.has("k"):
					_err("%s: an effect has no kind 'k'" % where)
					continue
				var params: Dictionary = (fx as Dictionary).duplicate(true)
				params.erase("k")
				effects.append({"kind": fx["k"], "params": params})
			row.erase("fx")
			row["effects"] = effects
			for e in effects:
				if not BContentPlanKinds.has(String(e["kind"])):
					_err("%s: unknown plan step operation '%s'" % [where, e["kind"]])
		"protocol":
			if not BContentSegmentTypes.has(String(row["id"])):
				_err("%s: unknown segment type" % where)
			row.erase("protocol_fn")
		"strength_row":
			pass
		"ref_deck":
			var known: Dictionary = _card_names()
			for entry in row["deck"]:
				var base: String = String(entry).rstrip("+")
				if not known.has(base):
					_err("%s: deck entry '%s' is no card id or name" % [where, entry])
			for imp in row["implants"]:
				if not _implant_ids().has(String(imp)):
					_err("%s: implant '%s' is unknown" % [where, imp])
		"street_sample":
			row.erase("id")
		"weapon":
			for star in [3, 4]:
				var rk: String = "star%d_rider" % star
				var rider: Variant = row.get(rk)
				row.erase(rk)
				if rider == null:
					continue
				if not rider is Dictionary or (rider as Dictionary).keys().size() != 2 or not (rider as Dictionary).has("id") or not (rider as Dictionary).has("tx"):
					_err("%s: %s is not {id, tx}" % [where, rk])
					continue
				var rsplit: Array = _split_tx(rider["tx"], "%s.%s.tx" % [where, rk])
				row[rk + "_id"] = rider["id"]
				row[rk + "_text"] = rsplit[0]
		"mod", "device":
			var msplit: Array = _split_tx(row.get("tx"), where + ".tx")
			row.erase("tx")
			row["text"] = msplit[0]
			if kind == "device":
				for lk in ["cost", "hp"]:
					if not _lever_values.has(String(row.get(lk, ""))):
						_err("%s: %s lever '%s' is not in levers.json" % [where, lk, row.get(lk)])
		"chain":
			# the page function is replaced by the row's ops; a row's text is the page's rendering of it
			var csplit: Array = _split_tx(row.get("text"), where + ".text")
			row["text"] = csplit[0]
			row.erase("fn")
		"unit":
			if row.get("hp") != row.get("hp_lever"):
				_err("%s: hp '%s' differs from hp_lever '%s'" % [where, row.get("hp"), row.get("hp_lever")])
			row.erase("hp")
			if not _lever_values.has(String(row.get("hp_lever", ""))) or _lever_values[row["hp_lever"]][0]["value"] != row.get("hp_value"):
				_err("%s: hp_value differs from lever %s" % [where, row.get("hp_lever")])
		"rbuild":
			var rb19: Dictionary = export["rbuilds"]["rb19"]
			row["rb19"] = rb19.get(row["id"], {})
		"layout_sample":
			var spec_in: Dictionary = row["spec"]
			row.erase("spec")
			for sk in spec_in.keys():
				if not ["seed", "np", "sites"].has(sk):
					_err("%s: unknown spec key '%s'" % [where, sk])
			row["seed_value"] = spec_in.get("seed")
			row["np"] = spec_in.get("np")
			row["sites"] = spec_in.get("sites", [])
		"offer_row":
			row["tier"] = str(row.get("tier", ""))
			row.erase("measured_old")  # documentation of the old per-card weights, not a rule input
		"layout":
			if not (row.get("validator_errors") as Array).is_empty():
				_err("%s: the export says this layout is illegal: %s" % [where, str(row["validator_errors"])])
	return row


## SY5 (v45 fight plans): one fight_plans.json record flattened to BFightPlanData. The row key becomes "1".."6",
## "e<row>" or "boss" (the page's planKeyOf); a turn {spin, spin2, step, signature} becomes [spin, spin2, step or "",
## 0 / 1]; the setup segments become types / hp. Never changes a number; an unknown key fails.
func _hook_fight_plan(row: Dictionary, where: String) -> Dictionary:
	var out: Dictionary = {}
	var keys_ok: Array[String] = ["id", "wheel", "row", "setup", "open_len", "enrage_turn", "authored_from_seed", "start_bonus_over_base",
		"opening", "loop", "phases", "enrage"]
	for k in row.keys():
		if not keys_ok.has(String(k)):
			_err("%s: unknown key '%s'" % [where, k])
	out["id"] = row["id"]
	out["wheel"] = row["wheel"]
	var rw: Variant = row["row"]
	if rw is Dictionary:
		out["row"] = "e%d" % int((rw as Dictionary)["elite_on_strength_row"])
	elif rw is String:
		out["row"] = rw
	else:
		out["row"] = str(int(rw))
	var su: Dictionary = row["setup"]
	for k in su.keys():
		if not ["segments_1_to_11", "integrity_row_bonus_authored", "start_segment_integrity", "escalation_order", "note"].has(String(k)):
			_err("%s: unknown setup key '%s'" % [where, k])
	var types: Array = []
	var hp: Array = []
	for sg in su["segments_1_to_11"]:
		types.append(sg["type"])
		hp.append(sg["integrity"])
	out["types"] = types
	out["hp"] = hp
	out["hp_bonus0"] = su["integrity_row_bonus_authored"]
	out["start"] = su["start_segment_integrity"]
	out["esc_order"] = su["escalation_order"]
	for k in ["open_len", "enrage_turn", "authored_from_seed", "start_bonus_over_base"]:
		out[k] = row.get(k)
	var turn := func(t: Dictionary) -> Array:
		var st: Variant = t.get("step")
		return [int(t["spin"]), int(t["spin2"]), String(st) if st != null else "", 1 if bool(t["signature"]) else 0]
	var tl := func(d: Dictionary) -> Dictionary:
		return {"opening": (d["opening"] as Array).map(turn), "loop": (d["loop"] as Array).map(turn)}
	var phases: Array = []
	if row.has("phases"):
		for p in row["phases"]:
			phases.append(tl.call(p))
	else:
		phases.append(tl.call(row))
	out["phases"] = phases
	var en: Dictionary = row.get("enrage", {})
	if not en.is_empty():
		var r: Dictionary = en["rows_for_enrage_turn_1_to_n"]
		out["enrage_arm"] = r["armed_types_from_escalation_order"]
		out["enrage_hp"] = r["integrity_added_to_every_corp_segment_so_far"]
		out["enrage_dmg"] = r["damage_ramp_added_to_corp_hits"]
		out["enrage_tail"] = en["then_once_the_caps_lift"]
	return out


## A raid text field in its export forms: a plain string or {"$fn": ref, "text": plain} (the page's rendering of a
## text built by code; the reference itself is not imported). Returns [plain text, fn ref]; a text with no plain
## part is an error for the caller to report ("" text).
func _split_tx(v: Variant, where: String) -> Array:
	if v is String:
		if (v as String).begins_with("$fn:"):
			return ["", v]
		return [v, ""]
	if v is Dictionary:
		var d: Dictionary = v
		if d.keys().size() == 2 and d.get("$fn") is String and (d["$fn"] as String).begins_with("$fn:") and d.get("text") is String:
			return [d["text"], d["$fn"]]
	_err("%s: not a text, a $fn: reference or {$fn, text}" % where)
	return ["", ""]


const BContentPlanKinds: Array[String] = ["aimc", "aimw", "charge", "crush", "inflict", "junk", "purge", "retake", "seal", "shield", "strike", "wall", "wave"]
const BContentSegmentTypes: Array[String] = ["CACHE", "CORE", "FIREWALL", "ICE", "NODE", "RELAY", "SPAWNER", "TURRET"]

var _card_names_cache: Dictionary = {}
var _implant_ids_cache: Dictionary = {}


func _card_names() -> Dictionary:
	if _card_names_cache.is_empty():
		for c in export["cards"]["cards"]:
			_card_names_cache[String(c["id"])] = true
			_card_names_cache[String(c["name"])] = true
	return _card_names_cache


func _implant_ids() -> Dictionary:
	if _implant_ids_cache.is_empty():
		for i in export["implants"]["implants"]:
			_implant_ids_cache[String(i["id"])] = true
	return _implant_ids_cache


func _parse_layout(layout: String, where: String) -> Dictionary:
	var out: Dictionary = {}
	for part in layout.split(","):
		var kv: PackedStringArray = part.split(":")
		if kv.size() != 2 or not BContentSegmentTypes.has(kv[0]) or not kv[1].is_valid_int():
			_err("%s: bad layout part '%s'" % [where, part])
			continue
		out[kv[0]] = int(kv[1])
	return norm(out)


# ---------------------------------------------------------------------------------------------------------
# Singletons and cross checks
# ---------------------------------------------------------------------------------------------------------

func _single(kind: String, fields: Dictionary) -> void:
	var spec: Dictionary = {}
	for s in SINGLETONS:
		if s["kind"] == kind:
			spec = s
	var info: Dictionary = _info(String(spec["script"]))
	var props: Dictionary = {}
	for n in info["order"]:
		props[n] = info["defaults"][n]
	for k in fields.keys():
		if not info["types"].has(k) or k == "id" or k == "proto_id":
			_err("%s: unknown field '%s'" % [kind, k])
			continue
		props[k] = _coerce(fields[k], int(info["types"][k]), info["defaults"][k], "%s.%s" % [kind, k])
	_add(kind, spec["klass"], spec["script"], kind, props, kind)


## SY18 (TS-A): the one tag vocabulary resource from tags.json + hooks.json (+ the schema and rows of assists.json / boss_abilities.json).
## The two files carry the template sha; they must agree. The emplacement hooks count as hooked rows (export_info tags.hook_rows).
func _build_tag_vocab() -> void:
	var t: Dictionary = export["tags"]
	var h: Dictionary = export["hooks"]
	if String(t["template_sha"]) != String(h["template_sha"]):
		_err("tags.json / hooks.json: template sha differs (%s, %s)" % [t["template_sha"], h["template_sha"]])
	var a: Dictionary = export["assists"]
	var b: Dictionary = export["boss_abilities"]
	_single("tag_vocab", {
		"tags_note": t["note"], "hooks_note": h["note"], "template_sha": t["template_sha"], "template_v13": t["template_v13"], "families": t["families"], "axes": t["axes"],
		"damage_types": t["damage_types"], "damage_tag_text": t["damage_tag_text"], "carries": t["carries"], "bounds": t["bounds"],
		"hook_ref": t["hook_ref"], "legacy_map": t["legacy_map"],
		"triggers": h["triggers"], "filters": h["filters"], "scalers": h["scalers"], "verbs": h["verbs"], "counts": h["counts"],
		"assist_schema": a["schema"], "assist_rows": a["rows"], "assist_trainer": a["trainer"], "boss_ability_schema": b["schema"], "boss_ability_rows": b["rows"],
	})
	for k in (export["emplacements"]["hooks"] as Dictionary).keys():
		_count_hook(export["emplacements"]["hooks"][k])


func _build_singletons() -> void:
	var cards: Dictionary = export["cards"]
	var st: Dictionary = export["strength_table"]
	var pl: Dictionary = export["plans"]
	var rd: Dictionary = export["ref_decks"]
	_single("takeover_rules", {
		"strength_columns": st["columns"],
		"default_row_by_site_tier": st["default_row_by_site_tier"],
		"strength_selection_levers": (st["selection_levers"] as Dictionary).keys(),
		"boss_phases": pl["boss_phases"],
		"boss_notes": pl["boss_notes"],
		"crush_types": pl["crush_types"],
		"wave_lever_names": (pl["wave_levers"] as Array).map(func(x: Dictionary) -> String: return String(x["id"])),
		"keyword_glossary": export["protocols"]["kw"],
		"pointer_levers": export["protocols"]["pointer_levers"],
		"up2_rider_texts": cards["up2_riders"],
		"neutral_cards": cards["neutral"],
		"pool_cards": cards["pool"],
		"card_order": cards["key_order"],
		"implant_order": export["implants"]["key_order"],
		"debuff_order": export["statuses"]["debuffs"],
		"build_v18b_neutral": export["builds"]["v18b_neutral"],
		"build_v18b_imps": export["builds"]["v18b_imps"],
		"counter_wheel_keys": export["builds"]["counterK"],
		"new_wheel_keys": export["builds"]["newK"],
		"unique_roll_refs": export["uniques"]["roll"],
		"unique_junk_ref": export["junk"]["uqJunk"],
		"ref_cell_rows": rd["cell_f"],
		"ref_boss_heat": rd["boss_heat"],
		"ref_bands": rd["bands"],
		"ref_cells": rd["cells"],
		"ref_growth": rd["growth"],
		"ref_general_implants": rd["general_imps"],
		"ref_neutral_implants": rd["neutral_imps"],
		"ref_cores": rd["cores"],
		"boss_variants": pl["boss_variants"],
		"corp_spins": export["wheels"]["spins"],
		"spin_back_min": export["wheels"]["spin_back"]["min"],
		"spin_back_max": export["wheels"]["spin_back"]["max"],
		"wheel_row_ops": export["protocols"]["wheel_rows"],
		"open_start": export["sequence_check"]["start_bonus_v44"],
		"open_check_rows": export["sequence_check"]["rows"],
		"open_check": export["sequence_check"]["check"],
		"open_check_rows_v44": export["sequence_check"]["rows_v44"],
		"open_check_v44": export["sequence_check"]["check_v44"],
	})
	# SY17 (V59b): the opening rule binds every row again (t2Ctr / t2Pro do not apply on turn 1): 0 violations. SY35 (CORPACT): the export's
	# rows are computed at corpAllAct 1 (98 violations, the designer is told, not tuned); the port's opening check runs pinned at
	# corpAllAct 0 (TakeoverOpening), so the export's count is only noted here when its lever is 1.
	var sc_lv: Dictionary = export["sequence_check"]["levers"]
	for vk in ["violations", "violations_v44"]:
		if int(sc_lv.get("corpAllAct", 0)) != 0:
			report.append("sequence_check.json: computed at corpAllAct 1: %d %s (reported, not tuned; the port's check runs at corpAllAct 0)" % [int(export["sequence_check"][vk]), vk])
		elif int(export["sequence_check"][vk]) != 0:
			_err("sequence_check.json: the prototype's opening check reports %d %s" % [int(export["sequence_check"][vk]), vk])
	var vocab_fields: Dictionary = {}
	for k in OP_VOCABULARY_KEYS:
		vocab_fields[k] = export["ops_vocabulary"][k]
	_single("op_vocabulary", vocab_fields)
	_build_tag_vocab()
	var weapons: Dictionary = export["weapons"]
	var emp: Dictionary = export["emplacements"]
	var rl: Dictionary = export["raid_levels"]
	var dc: Dictionary = export["doctrines"]
	var ro: Dictionary = export["roles"]
	var lo: Dictionary = export["layouts"]
	var rc: Dictionary = export["ref_crews"]
	_single("raid_rules", {
		"reach_shape_levers": weapons["reach_shape_levers"],
		"weapon_levers": weapons["weapon_levers"],
		"emplacement_kinds": emp["kinds"],
		"asset_text": emp["asset_text"],
		"slot_kinds": emp["slot_kinds"],
		"slot_text": emp["slot_text"],
		"slot_levers": emp["slot_levers"],
		"emplacement_levers": emp["levers"],
		"turret_sites": emp["turret_sites"],
		"emplacement_ops": emp["ops"],
		"site_asset_rows": emp["asset_rows"],
		"emplacement_hooks": emp["hooks"],
		"site_slot_levers": export["site_slots"]["levers"],
		"raid_level_levers": rl["levers"],
		"raid_round_levers": rl["raid_levers"],
		"heat_hp_pct_samples": rl["heat_hp_pct_samples"],
		"raid_heats": rl["raid_heats"],
		"doctrine_order": dc["order"],
		"doctrine_punish": dc["punish"],
		"doctrine_synergy": dc["doctrine_synergy"],
		"role_order": ro["role_order"],
		"role_tab": ro["role_tab"],
		"class_roles": ro["class_roles"],
		"layout_order": lo["order"],
		"layout_validator_rules": lo["validator_rules"],
		"layout_validator_levers": lo["validator_levers"],
		"layout_generator_note": lo["generator"]["note"],
		"ref_crew_lines": rc["lines"],
		"ref_crew_heats": rc["heats"],
		"ref_crew_budget": rc["budget"],
		"ref_crew_strength": rc["strength"],
		"ref_crew_star": rc["star"],
		"weapon_order": ro["engine_tables"]["weapon_order"],
		"device_order": ro["engine_tables"]["device_order"],
		"mod_order": ro["engine_tables"]["mod_order"],
		"trait_order": ro["engine_tables"]["trait_order"],
		"talent_order": ro["engine_tables"]["talent_order"],
		"talent_stack": ro["engine_tables"]["talent_stack"],
		"synergy_order": ro["engine_tables"]["synergy_order"],
		"chain_order": ro["engine_tables"]["chain_order"],
		"unit_tags": ro["engine_tables"]["unit_tags"],
		"strike_rank": ro["engine_tables"]["strike_rank"],
		"class_weapon_syn": ro["engine_tables"]["class_weapon_syn"],
		"link_default": ro["engine_tables"]["link_default"],
		"relic_effects": ro["engine_tables"]["relic_effects"],
		"auction_rule": ro["engine_tables"]["auction"],
		"max_traits": ro["engine_tables"]["max_traits"],
	})
	var sg: Dictionary = export["street_gen"]
	_single("street_rules", {
		"node_labels": sg["node_labels"],
		"room_labels": sg["room_labels"],
		"story_labels": sg["story_labels"],
		"places_mid": sg["places_mid"],
		"arch_pool_tier1": sg["arch_pool_tier1"],
		"arch_pool_tier2plus": sg["arch_pool_tier2plus"],
		"counter_wheels": sg["counter_wheels"],
		"asset_keys": sg["asset_keys"],
		"asset_cap": sg["asset_cap"],
		"implant_exclusive": sg["implant_exclusive"],
		"offer_rules": sg["offer_rules"],
		"generation_note": sg["note"],
	})
	var cp: Dictionary = export["campaign"]
	var city: Dictionary = cp["city"]
	var ht: Dictionary = cp["heat_thresholds"]
	var stn: Dictionary = cp["stations"]
	for k in stn.keys():
		if not STATION_KEYS.has(k):
			_err("campaign.json stations: unknown key '%s'" % k)
	for k in STATION_KEYS:
		if not stn.has(k):
			_err("campaign.json stations: key '%s' is missing" % k)
	var sr: Dictionary = stn.get("site_raids", {})
	for k in sr.keys():
		if not SITE_RAID_KEYS.has(k):
			_err("campaign.json stations.site_raids: unknown key '%s'" % k)
	for k in SITE_RAID_KEYS:
		if not sr.has(k):
			_err("campaign.json stations.site_raids: key '%s' is missing" % k)
	if not errors.is_empty():
		return
	_single("campaign_rules", {
		"corps": cp["corps"],
		"city_chains": city["chains"],
		"avenue_names": city["avenue_names"],
		"cross_street_names": city["cross_street_names"],
		"district_names": city["district_names"],
		"hacks": city["hacks"],
		"heat_mark_levers": ht["levers"],
		"heat_marks": ht["values"],
		"xp_thresholds": export["classes"]["levels"]["xp"],
		"starter_weapon_bias": cp["starter_weapon_bias"],
		"flow_refs": cp["flow_code"],
		"station_pin_rules": stn["pin_rules"],
		"station_moves": stn["moves"],
		"station_reach_rule": stn["reach"]["rule"],
		"station_raid_rule": stn["raid"]["rule"],
		"station_raid_refs": {"roster": stn["raid"]["roster"], "forecast": stn["raid"]["forecast"], "trace_road": stn["raid"]["trace_road"],
			"anchor": stn["raid"]["anchor"], "auto_place": stn["raid"]["auto_place"], "after_raid": stn["raid"]["after_raid"]},
		"station_flow_refs": stn["flow_code"],
		"site_raid_rules": sr["rules"],
		"site_raid_state_fields": sr["state_fields"],
		"site_raid_flow_refs": sr["flow_code"],
		"callsigns": cp["crew_roll"]["callsigns"],
		"op_classes": cp["crew_roll"]["op_classes"],
		"class_order": cp["crew_roll"]["class_order"],
		"starter_core": cp["crew_roll"]["starter_core"],
		"workshop_devices": cp["crew_roll"]["workshop_devices"],
		"relic_order": cp["raid_side"]["relic_order"],
		"carry_relic": cp["raid_side"]["carry_relic"],
		"slot_kinds": cp["raid_side"]["slot_kinds"],
		"slot_default": cp["raid_side"]["slot_default"],
		"raid_tiers": cp["raid_side"]["raid_tiers"],
		"doctrine_shape": cp["raid_side"]["doctrine_shape"],
		"doctrine_counter": cp["raid_side"]["doctrine_counter"],
		"rbuild_order": cp["raid_side"]["rbuild_order"],
		"device_stars": cp["raid_side"]["device_stars"],
		"hack_effects": cp["raid_side"]["hack_effects"],
		"boss_pool": export["boss_pool"]["boss_pool"],
	})


## Every grouped lever table of the export must equal the levers.json defaults (they are copies), and the
## cross references between files must resolve. Anything else fails.
## SY5: every fight plan names a wheel, segment types and plan steps that exist; its step keys equal plans.json steps;
## a boss plan has one timeline per boss phase, every other plan one; every plan key is one the page's planKeyOf makes.
func _cross_checks_fight_plans() -> void:
	var steps: Dictionary = {}
	for st in export["plans"]["steps"]:
		steps[String(st["id"])] = true
	var sk: Array = (export["fight_plans"]["step_keys"] as Dictionary).keys()
	IdSort.sort_ids(sk)
	var have: Array = steps.keys()
	IdSort.sort_ids(have)
	if sk != have:
		_err("fight_plans.json: step_keys differ from plans.json steps")
	var wheels: Dictionary = {}
	for w in export["wheels"]["wheels"]:
		wheels[String(w["id"])] = true
	var boss_phases: int = (export["plans"]["boss_phases"] as Array).size()
	for e in kinds.get("fight_plan", []):
		var p: Dictionary = e["props"]
		var where: String = "fight_plan '%s'" % p["proto_id"]
		if not wheels.has(String(p["wheel"])):
			_err("%s: no wheel %s" % [where, p["wheel"]])
		var rw: String = String(p["row"])
		var row_ok: bool = rw == "boss" or (rw.is_valid_int() and int(rw) >= 1 and int(rw) <= 6) \
			or (rw.begins_with("e") and rw.substr(1).is_valid_int() and int(rw.substr(1)) >= 1 and int(rw.substr(1)) <= 6)
		if not row_ok or (rw == "boss") != (String(p["wheel"]) == "boss"):
			_err("%s: row %s is not 1-6, e1-e6 or boss (boss only on the boss wheel)" % [where, rw])
		for t in p["types"]:
			if not BContentSegmentTypes.has(String(t)):
				_err("%s: segment type %s unknown" % [where, t])
		for t in p["esc_order"]:
			if not BContentSegmentTypes.has(String(t)):
				_err("%s: escalation type %s unknown" % [where, t])
		var want_tl: int = boss_phases if String(p["wheel"]) == "boss" else 1
		if (p["phases"] as Array).size() != want_tl:
			_err("%s: %d timelines, want %d" % [where, (p["phases"] as Array).size(), want_tl])
		for tl in p["phases"]:
			for r in (tl["opening"] as Array) + (tl["loop"] as Array):
				if String(r[2]) != "" and not steps.has(String(r[2])):
					_err("%s: plan step %s unknown" % [where, r[2]])


func _cross_checks() -> void:
	var cp: Dictionary = export["campaign"]
	var city: Dictionary = (cp["city"] as Dictionary).duplicate()
	var grouped: Dictionary = {
		"campaign.heat": cp["heat"], "campaign.raid_schedule": cp["raid_schedule"], "campaign.recruit": cp["recruit"],
		"campaign.prices": cp["prices"], "campaign.city.site_levers": city["site_levers"],
		"campaign.stations.levers": cp["stations"]["levers"], "campaign.stations.raid_levers": cp["stations"]["raid_levers"],
		"campaign.stations.site_raids.levers": cp["stations"]["site_raids"]["levers"],
		"campaign.stations.site_raids.raid_levers": cp["stations"]["site_raids"]["raid_levers"],
		"street_gen.levers": export["street_gen"]["levers"], "street_gen.card_rarity_weights": export["street_gen"]["card_rarity_weights"],
		"street_gen.implant_rarity_weights": export["street_gen"]["implant_rarity_weights"],
		"strength_table.selection_levers": export["strength_table"]["selection_levers"],
		"weapons.reach_shape_levers": export["weapons"]["reach_shape_levers"], "weapons.weapon_levers": export["weapons"]["weapon_levers"],
		"emplacements.slot_levers": export["emplacements"]["slot_levers"], "emplacements.levers": export["emplacements"]["levers"],
		"raid_levels.levers": export["raid_levels"]["levers"], "raid_levels.raid_levers": export["raid_levels"]["raid_levers"],
		"site_slots.levers": export["site_slots"]["levers"], "layouts.validator_levers": export["layouts"]["validator_levers"],
		"sequence_check.levers": export["sequence_check"]["levers"],
		"fight_plans.levers": export["fight_plans"]["levers"],
		"classes.levels.runHpPerLv": {"runHpPerLv": export["classes"]["levels"]["runHpPerLv"]},
		"campaign.city.hack levers": {"hackBossHp": city["hackBossHp"], "hacksNeeded": city["hacksNeeded"]},
	}
	var waves: Dictionary = {}
	for w in export["plans"]["wave_levers"]:
		waves[String(w["id"])] = w["default"]
	grouped["plans.wave_levers"] = waves
	for label in grouped.keys():
		for lid in (grouped[label] as Dictionary).keys():
			if not _lever_values.has(lid):
				_err("%s: lever '%s' is not in levers.json" % [label, lid])
				continue
			var hit: bool = false
			for e in _lever_values[lid]:
				if e["value"] == grouped[label][lid]:
					hit = true
			if not hit:
				_err("%s: lever '%s' = %s differs from levers.json" % [label, lid, str(grouped[label][lid])])
	_cross_checks_fight_plans()
	_cross_checks_mix()
	_cross_checks_c8()
	for lid in export["statuses"]["statuses"].map(func(s: Dictionary) -> Array: return s["levers"]).reduce(func(a: Array, b: Array) -> Array: return a + b, []):
		if not _lever_values.has(lid):
			_err("status lever '%s' is not in levers.json" % lid)
	for st in export["statuses"]["statuses"]:
		var init: Variant = st.get("init")
		if init is Dictionary and not _lever_values.has((init as Dictionary).get("lv")):
			_err("status '%s': start-value lever '%s' is not in levers.json" % [st["id"], str((init as Dictionary).get("lv"))])
	for c in export["cards"]["cards"]:
		# every non-unique POWER card carries its standing-effect rows (maybe empty); no other card does
		var is_power: bool = c["kind"] == "POWER" and not bool(c.get("unique", false))
		if is_power != c.has("ops_power"):
			_err("card '%s': ops_power %s (a non-unique POWER card has it, no other card)" % [c["id"], "missing" if is_power else "present"])
	var ht: Dictionary = cp["heat_thresholds"]
	for i in ht["levers"].size():
		if not _lever_values.has(ht["levers"][i]) or _lever_values[ht["levers"][i]][0]["value"] != ht["values"][i]:
			_err("heat_thresholds: %s differs from the lever" % ht["levers"][i])
	if export["classes"]["levels"]["xp"] != export["talents"]["xp_levers"]:
		_err("classes.json levels.xp differs from talents.json xp_levers")
	if (export["traits"]["pair_synergies"] as Dictionary).size() != (export["traits"]["synergies"] as Array).size():
		_err("traits.json: pair_synergies and synergies differ in size")
	for d in export["statuses"]["debuffs"]:
		if not export["statuses"]["statuses"].any(func(s: Dictionary) -> bool: return s["id"] == d):
			_err("statuses.json: debuff '%s' is not a status" % d)
	for b in export["builds"]["builds"]:
		for key in ["cards", "imps", "setup", "payoff", "scaling", "answers"]:
			for cid in b[key]:
				if key == "imps":
					if not _implant_ids().has(String(cid)):
						_err("build %s: implant '%s' unknown" % [b["id"], cid])
				elif key != "answers" and not _card_names().has(String(cid)):
					_err("build %s: %s card '%s' unknown" % [b["id"], key, cid])
	var wheel_ids: Array = export["wheels"]["wheels"].map(func(w: Dictionary) -> String: return String(w["id"]))
	for k in export["builds"]["counterK"] + export["builds"]["newK"] + export["street_gen"]["counter_wheels"]:
		if not wheel_ids.has(k):
			_err("wheel key '%s' of the build / street tables is not a wheel id" % k)
	for r in export["street_gen"]["arch_pool_tier2plus"]:
		if not wheel_ids.has(r):
			_err("archetype '%s' is not a wheel id" % r)
	for b in export["builds"]["builds"]:
		if not wheel_ids.has(String(b["counter"])):
			_err("build %s: counter wheel '%s' is not a wheel id" % [b["id"], b["counter"]])
	var step_ids: Array = export["plans"]["steps"].map(func(s: Dictionary) -> String: return String(s["id"]))
	for pid in export["plans"]["plans"].keys():
		for s in export["plans"]["plans"][pid]:
			if not step_ids.has(s):
				_err("plan %s: step '%s' unknown" % [pid, s])
	for ph in export["plans"]["boss_phases"]:
		for s in ph:
			if not step_ids.has(s):
				_err("boss phase: step '%s' unknown" % s)
	for dk in export["ref_decks"]["decks"]:
		if not export["strength_table"]["rows"].has(str(dk["strength_row"])):
			_err("reference deck %s: strength row %s unknown" % [dk["id"], dk["strength_row"]])
	_cross_checks_raid()


## The raid kit's references between its own files (and to the classes): every id named must exist.
## SY15: raid_mix.json sets name existing units and tiers; raid_counter.json names existing units and roles.
## SY32 (C8): the closed verb set of events.json equals EventRules.VERBS / NEEDS (a new verb in the export fails here until the rules know it),
## every effect lever is a lever, the offer table has every fight type x tier row once, and the levers.json C8 levers exist.
func _cross_checks_c8() -> void:
	var cv: Dictionary = export["events"]["closed_verbs"]
	for f in ["cost", "loss", "gain"]:
		if canon(cv.get(f)) != canon(Array(EventRules.VERBS[f])):
			_err("events.json closed_verbs.%s differs from EventRules.VERBS" % f)
	if canon(cv.get("needs")) != canon(Array(EventRules.NEEDS)):
		_err("events.json closed_verbs.needs differs from EventRules.NEEDS")
	var lever_ids: Dictionary = {}
	for lv in export["levers"]["levers"]:
		lever_ids[String(lv["id"])] = true
	for id in ["rarity5Rule", "eventData", "eventNew", "epicRetag"]:
		if not lever_ids.has(id):
			_err("levers.json: the C8 lever %s is missing" % id)
	for e in export["events"]["rows"]:
		var effs: Array = []
		for o in e["options"]:
			effs.append(o["cost"])
			effs.append_array(o.get("loss", []))
			effs.append_array(o.get("gain", []))
			effs.append_array(o.get("fallback", []))
			for q in o.get("outcomes", []):
				effs.append_array(q["gain"])
		for f in effs:
			if (f as Dictionary).has("lever") and not lever_ids.has(String(f["lever"])):
				_err("events.json %s: effect lever %s is not a lever" % [e["id"], f["lever"]])
	var seen: Dictionary = {}
	for r in export["offer_table"]["rows"]:
		var key: String = "%s_%s" % [r["type"], r["tier"]]
		if seen.has(key):
			_err("offer_table.json: row %s twice" % key)
		seen[key] = true
	if seen.size() != 20:
		_err("offer_table.json: %d distinct rows, expected 20" % seen.size())


func _cross_checks_mix() -> void:
	var unit_ids: Array = export["units"]["units"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var role_ids: Array = Array(export["roles"]["role_order"]) + ["any"]  # role_order lists every role incl. DECOY; "any" = no counter needed
	var tiers: Array = export["raid_mix"]["tiers"]
	for st in export["raid_mix"]["sets"]:
		if not tiers.has(st.get("heat_tier")):
			_err("raid_mix set %s: heat_tier %s is not in tiers" % [st.get("id"), str(st.get("heat_tier"))])
		if (st["units"] as Array).is_empty():
			_err("raid_mix set %s: no units" % st.get("id"))
		_expect_in(unit_ids, st["units"], "raid_mix set %s units" % st.get("id"))
	for lid in export["raid_mix"]["levers"]:
		if not _lever_values.has(String(lid)):
			_err("raid_mix.json: lever '%s' is not in levers.json" % lid)
	for t in tiers:
		var n: int = 0
		for st in export["raid_mix"]["sets"]:
			if st["heat_tier"] == t:
				n += 1
		if n == 0:
			_err("raid_mix.json: tier %s has no set" % str(t))
	for c in export["raid_counter"]["counters"]:
		_expect_in(unit_ids, [c["unit"]], "raid_counter unit")
		_expect_in(role_ids, [c["counter_role"]], "raid_counter %s counter_role" % c["unit"])
		if c.get("alt_role") != null:
			# the draft chart names a device (DECOY) as an alternative answer: a role or a device id
			_expect_in(role_ids + export["devices"]["devices"].map(func(x: Dictionary) -> String: return String(x["id"])), [c["alt_role"]], "raid_counter %s alt_role" % c["unit"])


func _cross_checks_raid() -> void:
	var weapon_ids: Array = export["weapons"]["weapons"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var mod_ids: Array = export["mods"]["mods"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var device_ids: Array = export["devices"]["devices"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var doctrine_ids: Array = export["doctrines"]["doctrines"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var unit_ids: Array = export["units"]["units"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var role_ids: Array = (export["roles"]["roles"] as Dictionary).keys()
	var layout_ids: Array = export["layouts"]["layouts"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var rbuild_ids: Array = export["rbuilds"]["rbuilds"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var cl: Array = export["classes"]["classes"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var tab: Dictionary = export["roles"]["role_tab"]
	_expect_in(role_ids, export["roles"]["role_order"], "role_order")
	_expect_in(weapon_ids, (tab["W"] as Dictionary).keys(), "role_tab.W")
	_expect_in(device_ids, (tab["D"] as Dictionary).keys(), "role_tab.D")
	_expect_in(mod_ids, (tab["M"] as Dictionary).keys(), "role_tab.M")
	for grp in tab.keys():
		for item in tab[grp].keys():
			_expect_in(role_ids, tab[grp][item], "role_tab.%s.%s" % [grp, item])
	for cls in export["roles"]["class_roles"].keys():
		_expect_in(role_ids, export["roles"]["class_roles"][cls], "class_roles.%s" % cls)
	for w in export["weapons"]["weapons"]:
		_expect_in(role_ids, w["roles"], "weapon %s roles" % w["id"])
	for d in export["devices"]["devices"]:
		_expect_in(role_ids, d["roles"], "device %s roles" % d["id"])
		_expect_in(cl, d["signature_for_classes"], "device %s signature classes" % d["id"])
	for c in export["chains"]["chains"]:
		for group in c["need"]:
			_expect_in(role_ids, group, "chain %s need" % c["id"])
	_expect_in(doctrine_ids, export["doctrines"]["order"], "doctrine order")
	if export["doctrines"]["order"].size() != doctrine_ids.size():
		_err("doctrines.json: order lists %d doctrines, rows %d" % [export["doctrines"]["order"].size(), doctrine_ids.size()])
	for d in export["doctrines"]["doctrines"]:
		if d.has("pun") and export["doctrines"]["punish"].get(d["id"]) != d["pun"]:
			_err("doctrine %s: pun differs from the punish table" % d["id"])
	_expect_in(layout_ids, export["layouts"]["order"], "layout order")
	if export["layouts"]["order"].size() != layout_ids.size():
		_err("layouts.json: order lists %d layouts, rows %d" % [export["layouts"]["order"].size(), layout_ids.size()])
	for rb in export["rbuilds"]["rbuilds"]:
		_expect_in(weapon_ids, rb["wpn"], "rbuild %s weapons" % rb["id"])
		_expect_in(mod_ids, rb["mod"], "rbuild %s mods" % rb["id"])
		_expect_in(device_ids, rb["dev"], "rbuild %s devices" % rb["id"])
		_expect_in(doctrine_ids, [rb["counter"]], "rbuild %s counter" % rb["id"])
		_expect_in(cl, [rb["cls"]], "rbuild %s class" % rb["id"])
	_expect_in(rbuild_ids, (export["rbuilds"]["rb19"] as Dictionary).keys(), "rb19")
	_expect_in(export["emplacements"]["slot_kinds"], export["emplacements"]["kinds"], "emplacement kinds")
	if export["emplacements"]["slot_kinds"] != export["site_slots"]["slot_kinds"] or export["emplacements"]["slot_text"] != export["site_slots"]["slot_text"]:
		_err("site_slots.json: slot kinds / texts differ from emplacements.json")
	for f in export["raid_levels"]["fights"].values():
		for wave in f["waves"]:
			for ch in String(wave):
				if not unit_ids.has(ch):
					_err("raid_levels.json: wave letter '%s' is not a unit id" % ch)
	var crews: Array = export["ref_crews"]["crews"]
	if crews.size() != export["ref_crews"]["lines"].size() * export["ref_crews"]["heats"].size() * export["ref_crews"]["strength"].size():
		_err("ref_crews.json: %d crews, not lines x heats x strength" % crews.size())
	for c in crews:
		var sp: Dictionary = c["spec"]
		_expect_in(layout_ids, [sp["layout"]], "crew %s layout" % c["id"])
		_expect_in(doctrine_ids, [sp["doctrine"]], "crew %s doctrine" % c["id"])
		_expect_in(device_ids, sp["devices"], "crew %s devices" % c["id"])
		for m in sp["crew"]:
			_expect_in(cl, [m["cls"]], "crew %s class" % c["id"])
			for w in m["weapons"]:
				_expect_in(weapon_ids, [w["k"]], "crew %s weapon" % c["id"])
				if w.has("mod"):
					_expect_in(mod_ids, [w["mod"]], "crew %s mod" % c["id"])


## Every entry of `have` must be in `allowed` (error naming `what` otherwise).
func _expect_in(allowed: Array, have: Array, what: String) -> void:
	for h in have:
		if not allowed.has(h):
			_err("%s: '%s' is not a known id" % [what, str(h)])


## Every ops field of every row checked against the vocabulary resource built from ops_vocabulary.json,
## with the export's own levers, cards and statuses as context. Mirrors tools/proto_web/export/ops_merge.js.
func _check_ops() -> void:
	if not errors.is_empty() or not kinds.has("op_vocabulary"):
		return
	var vocab := BOpVocabularyData.new()
	var vprops: Dictionary = kinds["op_vocabulary"][0]["props"]
	for k in OP_VOCABULARY_KEYS:
		vocab.set(k, vprops[k])
	vocab.id = &"b_op_vocabulary"
	vocab.proto_id = "op_vocabulary"
	for e in vocab.validate():
		_err("ops vocabulary: %s" % e)
	var ctx: Dictionary = {"levers": {}, "cards": {}, "statuses": {}}
	for lid in _lever_values.keys():
		ctx["levers"][lid] = true
	for c in export["cards"]["cards"]:
		ctx["cards"][String(c["id"])] = true
	for st in export["statuses"]["statuses"]:
		ctx["statuses"][String(st["id"])] = true
	var used: Dictionary = {}
	for kind in OPS_SLOTS.keys():
		for entry in kinds.get(kind, []):
			var props: Dictionary = entry["props"]
			var where: String = "%s '%s'" % [kind, entry["props"]["proto_id"]]
			var ops: Dictionary = props["ops"]
			if ops.is_empty() and OPS_REQUIRED.has(kind) and not bool(props.get("fw_only", false)):  # FWB34: an fw_only implant has no old-core rule, no ops
				_err("%s: no ops" % where)
			for e in BOpData.validate_slots(ops, OPS_SLOTS[kind], vocab, ctx, where):
				_err(e)
			if kind == "card":
				for e in BOpData.validate_slots({"power": props["ops_power"]}, ["power"], vocab, ctx, where + ".ops_power"):
					_err(e)
				_count_ops({"power": props["ops_power"]}, used)
				for conds in props["ops_ok"]:
					for e in BOpData.validate_cond(conds, vocab, ctx, where + ".ops_ok"):
						_err(e)
				for amt in props["ops_tgt_hp_max"]:
					for e in BOpData.validate_amount(amt, vocab, ctx, where + ".ops_tgt_hp_max"):
						_err(e)
			_count_ops(ops, used)
	var emp_ops: Dictionary = kinds["raid_rules"][0]["props"]["emplacement_ops"]
	var emp_kinds: Array = export["emplacements"]["kinds"]
	for ek in emp_kinds:
		if not emp_ops.has(ek):
			_err("emplacement kind '%s': no ops" % ek)
	for ek in emp_ops.keys():
		if not emp_kinds.has(ek):
			_err("emplacement ops: unknown kind '%s'" % ek)
			continue
		for e in BOpData.validate_slots(emp_ops[ek], EMPLACEMENT_SLOTS, vocab, ctx, "emplacement '%s'" % ek):
			_err(e)
		_count_ops(emp_ops[ek], used)
	for entry in kinds.get("build", []):
		var rider: Dictionary = entry["props"]["implant_up_ops"]
		var bwhere: String = "build '%s' implant rider" % entry["props"]["proto_id"]
		for e in BOpData.validate_slots(rider, ["base"], vocab, ctx, bwhere):
			_err(e)
		_count_ops(rider, used)
	var rules_props: Dictionary = kinds["takeover_rules"][0]["props"]
	for vid in (rules_props["boss_variants"] as Dictionary).keys():
		var variant: Variant = rules_props["boss_variants"][vid]
		if not variant is Dictionary or not (variant as Dictionary).get("ops") is Array:
			_err("boss variant '%s': no ops list" % vid)
			continue
		for e in BOpData.validate_ops(variant["ops"], vocab, ctx, "boss variant '%s'" % vid):
			_err(e)
		if variant.has("if"):
			for e in BOpData.validate_cond(variant["if"], vocab, ctx, "boss variant '%s'.if" % vid):
				_err(e)
		for e in BOpData.validate_amount(variant.get("every"), vocab, ctx, "boss variant '%s'.every" % vid):
			_err(e)
		_count_ops({"v": variant["ops"]}, used)
	for e in BOpData.validate_slots(rules_props["wheel_row_ops"], ["retake"], vocab, ctx, "wheel row ops"):
		_err(e)
	_count_ops(rules_props["wheel_row_ops"], used)
	for op_id in used.keys():
		if not vocab.ops.has(op_id):
			_err("ops: '%s' is used but not in the vocabulary" % op_id)
	ops_used = used


## op id -> times used, over a slot table's lists (nested then / do lists are not walked: top level only).
func _count_ops(ops: Dictionary, used: Dictionary) -> void:
	for slot in ops.keys():
		for o in ops[slot]:
			if o is Dictionary:
				used[String(o["op"])] = int(used.get(String(o["op"]), 0)) + 1


func _report_counts() -> void:
	var lines: PackedStringArray = PackedStringArray()
	var counts: Dictionary = export["export_info"]["counts"]
	var by_file: Dictionary = {}
	for k in kinds.keys():
		by_file[k] = kinds[k].size()
	lines.append("levers.json: %d levers = %d imported (fight %d, street %d, campaign %d, raid %d)" % [
		export["levers"]["levers"].size(), _imported_levers(), configs["fight"]["fields"].size(), configs["street"]["fields"].size(),
		configs["campaign"]["fields"].size(), configs["raid"]["fields"].size()])
	if _imported_levers() != export["levers"]["levers"].size():
		_err("levers.json: %d levers, %d imported" % [export["levers"]["levers"].size(), _imported_levers()])
	if int(counts["levers.json"]) != export["levers"]["levers"].size():
		_err("export_info says %d levers, levers.json has %d" % [counts["levers.json"], export["levers"]["levers"].size()])
	if int(counts["campaign.json"]) != configs["campaign"]["fields"].size():
		_err("export_info says %d campaign levers, config has %d" % [counts["campaign.json"], configs["campaign"]["fields"].size()])
	for pair in [["cards.json", "card"], ["implants.json", "implant"], ["uniques.json", "unique"], ["statuses.json", "status"],
			["builds.json", "build"], ["junk.json", "junk"], ["wheels.json", "wheel"], ["plans.json", "plan_step"],
			["strength_table.json", "strength_row"], ["protocols.json", "protocol"], ["street_gen.json", "street_sample"],
			["classes.json", "class"], ["talents.json", "talent"], ["traits.json", "trait"], ["ref_decks.json", "ref_deck"],
			["weapons.json", "weapon"], ["mods.json", "mod"], ["devices.json", "device"], ["units.json", "unit"],
			["doctrines.json", "doctrine"], ["raid_levels.json", "raid_level"], ["chains.json", "chain"], ["rbuilds.json", "rbuild"],
			["layouts.json", "layout"], ["ref_crews.json", "ref_crew"], ["fight_plans.json", "fight_plan"],
			["raid_mix.json", "raid_mix_set"], ["raid_counter.json", "raid_counter"], ["enemies.json", "enemy"],
			["offer_table.json", "offer_row"], ["events.json", "event"]]:
		var want: int = int(counts[pair[0]])
		if pair[0] == "raid_mix.json":
			want += (export["raid_mix"]["sets_c5"] as Array).size()  # SY23: the C5 sets are imported beside the 15 counted
		var got: int = int(by_file.get(pair[1], 0))
		lines.append("%s: export %d, imported %d (%s)" % [pair[0], want, got, pair[1]])
		if want != got:
			_err("%s: export_info counts %d rows, %d imported" % [pair[0], want, got])
	# SY18 (TS-A): the vocabulary files, the two schema-only tables and the hook census (export_info tags.hook_rows / hook_null_rows)
	var vp: Dictionary = kinds["tag_vocab"][0]["props"] if kinds.has("tag_vocab") else {}
	var n_hooks: int = 0
	for hl in ["triggers", "filters", "scalers", "verbs"]:
		n_hooks += (vp.get(hl, []) as Array).size()
	for tv in [["tags.json", (vp.get("families", {}) as Dictionary).size(), "families"], ["hooks.json", n_hooks, "hook words"],
			["assists.json", (vp.get("assist_rows", []) as Array).size(), "assist rows"],
			["boss_abilities.json", (vp.get("boss_ability_rows", []) as Array).size(), "boss ability rows"],
			["tags.hook_rows", hook_rows, "hooked rows"], ["tags.hook_null_rows", hook_null_rows, "rows with a null hook"]]:
		lines.append("%s: export %d, imported %d (%s)" % [tv[0], int(counts[tv[0]]), tv[1], tv[2]])
		if int(counts[tv[0]]) != int(tv[1]):
			_err("%s: export_info counts %d, %d imported (%s)" % [tv[0], int(counts[tv[0]]), tv[1], tv[2]])
	# export_info counts that are not a row kind of their own: emplacements = asset kinds, roles = role_tab groups
	var emp_kinds: int = (export["emplacements"]["kinds"] as Array).size()
	var role_groups: int = (export["roles"]["role_tab"] as Dictionary).size()
	lines.append("emplacements.json: export %d, imported %d (kinds in raid_rules)" % [counts["emplacements.json"], emp_kinds])
	lines.append("roles.json: export %d (role_tab groups %d), imported %d role rows" % [counts["roles.json"], role_groups, by_file.get("role", 0)])
	if int(counts["emplacements.json"]) != emp_kinds:
		_err("emplacements.json: export_info counts %d, %d kinds" % [counts["emplacements.json"], emp_kinds])
	if int(counts["roles.json"]) != role_groups:
		_err("roles.json: export_info counts %d, role_tab has %d groups" % [counts["roles.json"], role_groups])
	lines.append("site_slots.json: export_info counts %d (not a row count of the file); its levers and slot tables are in raid_rules" % int(counts["site_slots.json"]))
	for extra in [["plan", "plans.json plans"], ["trait_synergy", "traits.json synergies"], ["relic", "campaign.json relics"],
			["device_link", "devices.json link_effects"], ["role", "roles.json roles"], ["layout_sample", "layouts.json generator samples"]]:
		lines.append("%s: imported %d (%s)" % [extra[1], by_file.get(extra[0], 0), extra[0]])
	for s in SINGLETONS:
		lines.append("singleton %s: 1" % s["kind"])
	lines.append("not content (fixtures for later slices): code_only.json (S1b), rng.json (S2), scenarios.json, street_branch.json (parity rows for test_street_generator), golden/")
	report = lines


func _imported_levers() -> int:
	var n: int = 0
	for c in CONFIGS:
		n += configs[c]["fields"].size()
	return n


# ---------------------------------------------------------------------------------------------------------
# Output: .tres text, files, hashes
# ---------------------------------------------------------------------------------------------------------

## The text of one .tres: header, script reference, every property in schema order.
func tres_text(entry: Dictionary) -> String:
	var info: Dictionary = _info(String(entry["script"]))
	var s: String = "[gd_resource type=\"Resource\" script_class=\"%s\" load_steps=2 format=3]\n\n" % entry["klass"]
	s += "[ext_resource type=\"Script\" path=\"%s/%s.gd\" id=\"1_b\"]\n\n[resource]\nscript = ExtResource(\"1_b\")\n" % [SCHEMA_DIR, entry["script"]]
	for n in info["order"]:
		var v: Variant = entry["props"][n]
		if n == "id":
			s += "id = &%s\n" % JSON.stringify(String(v))
		else:
			s += "%s = %s\n" % [n, var_to_str(v)]
	return s


## Every resource to write: {"path": relative path under its root, "root": "content" | "config", "text": ...}.
func outputs() -> Array:
	var out: Array = []
	for cfg in CONFIGS:
		var c: Dictionary = configs[cfg]
		var entry: Dictionary = {"klass": c["klass"], "script": c["script"], "props": c["props"]}
		# the config schema is generated: its property order is the field order, id / proto_id first
		out.append({"root": "config", "path": "b_%s_config.tres" % cfg, "text": _config_tres(cfg, entry)})
	var ks: Array = kinds.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		for e in kinds[k]:
			out.append({"root": "content", "path": "%s/%s.tres" % [k, e["id"]], "text": tres_text(e)})
	return out


func _config_tres(cfg: String, entry: Dictionary) -> String:
	var c: Dictionary = configs[cfg]
	var s: String = "[gd_resource type=\"Resource\" script_class=\"%s\" load_steps=2 format=3]\n\n" % entry["klass"]
	s += "[ext_resource type=\"Script\" path=\"%s/%s.gd\" id=\"1_b\"]\n\n[resource]\nscript = ExtResource(\"1_b\")\n" % [SCHEMA_DIR, entry["script"]]
	s += "id = &%s\nproto_id = %s\n" % [JSON.stringify("b_%s_config" % cfg), JSON.stringify(cfg)]
	for f in c["fields"]:
		s += "%s = %s\n" % [f["name"], var_to_str(f["value"])]
	return s


## Where the wheel talents live: next to the content root (content/talent_wheel beside content/b).
static func wheel_talent_dir(content_dir: String) -> String:
	return content_dir.get_base_dir().path_join(WHEEL_TALENT_DIR)


## Where the doctrine rows live: next to the content root (content/cell_doctrine beside content/b).
static func cell_doctrine_dir(content_dir: String) -> String:
	return content_dir.get_base_dir().path_join(CELL_DOCTRINE_DIR)


## Writes everything. `scripts_dir` receives the generated config schemas. Stale files of a kind are removed.
func write_all(content_dir: String, config_dir: String, scripts_dir: String, out_dir: String = DEFAULT_OUT) -> void:
	_write(config_dir.path_join(START_CONFIG_FILE), start_config_tres())
	_write(config_dir.path_join(CELL_CONFIG_FILE), cell_config_tres())
	var cell_dir: String = cell_doctrine_dir(content_dir)
	var cell_wanted: Dictionary = {}
	for r in cell_rows:
		var cp: String = cell_dir.path_join("%s.tres" % r["id"])
		cell_wanted[cp] = true
		_write(cp, cell_doctrine_tres(r))
	for f in DirAccess.get_files_at(cell_dir):
		if f.get_extension() == "tres" and not cell_wanted.has(cell_dir.path_join(f)):
			DirAccess.remove_absolute(cell_dir.path_join(f))
	_write(config_dir.path_join(WHEEL_CONFIG_FILE), wheel_config_tres())
	var wheel_dir: String = wheel_talent_dir(content_dir)
	var wheel_wanted: Dictionary = {}
	for r in wheel_rows:
		var wp: String = wheel_dir.path_join("%s.tres" % r["id"])
		wheel_wanted[wp] = true
		_write(wp, wheel_talent_tres(r))
	for f in DirAccess.get_files_at(wheel_dir):
		if f.get_extension() == "tres" and not wheel_wanted.has(wheel_dir.path_join(f)):
			DirAccess.remove_absolute(wheel_dir.path_join(f))
	_write(out_dir.path_join(NEW_LIST_FILE), new_list_text())
	_write(out_dir.path_join(NEW_LIST_FILE_1130), new_list_text(new_tagged_1130))
	for cfg in CONFIGS:
		_write(scripts_dir.path_join("b_%s_config_data.gd" % cfg), config_script_text(cfg))
	var wanted: Dictionary = {}
	for o in outputs():
		var root: String = content_dir if o["root"] == "content" else config_dir
		var full: String = root.path_join(String(o["path"]))
		wanted[full] = true
		_write(full, String(o["text"]))
	for k in kinds.keys():
		var dir: String = content_dir.path_join(k)
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "tres" and not wanted.has(dir.path_join(f)):
				DirAccess.remove_absolute(dir.path_join(f))
	for d in DirAccess.get_directories_at(content_dir):
		if not kinds.has(d):
			errors.append("stale kind folder %s/%s (not produced by this export)" % [content_dir, d])


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var existing: FileAccess = FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if existing != null:
		var same: bool = existing.get_as_text() == text
		existing.close()
		if same:
			return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_err("cannot write %s" % path)
		return
	f.store_string(text)
	f.close()


## Canonical JSON text (sorted keys) of one value.
static func canon(v: Variant) -> String:
	return JSON.stringify(BContent.canonical_value(v), "", true)


## Per kind: {"count": n, "hash": sha256 of "id\tcanonical props" lines in id order}, from the in-memory build.
func summary() -> Dictionary:
	var out: Dictionary = {}
	for k in kinds.keys():
		var lines: PackedStringArray = PackedStringArray()
		for e in kinds[k]:
			lines.append("%s\t%s" % [e["id"], canon(e["props"])])
		out[k] = {"count": kinds[k].size(), "hash": "\n".join(lines).sha256_text()}
	for cfg in CONFIGS:
		var lines2: PackedStringArray = PackedStringArray()
		for f in configs[cfg]["fields"]:
			lines2.append("%s\t%s\t%s" % [f["lever"], f["name"], canon(f["value"])])
		out["%s_config" % cfg] = {"count": configs[cfg]["fields"].size(), "hash": "\n".join(lines2).sha256_text()}
	var lines3: PackedStringArray = PackedStringArray()
	for f in START_FIELDS:
		lines3.append("%s\t%s" % [f[0], canon(start_props.get(f[0]))])
	out["start_config"] = {"count": START_FIELDS.size(), "hash": "\n".join(lines3).sha256_text()}
	var lines4: PackedStringArray = PackedStringArray()
	for f in CELL_FIELDS:
		lines4.append("%s\t%s" % [f[0], canon(cell_props.get(f[0]))])
	out["cell_config"] = {"count": CELL_FIELDS.size(), "hash": "\n".join(lines4).sha256_text()}
	var lines5: PackedStringArray = PackedStringArray()
	for r in cell_rows:
		lines5.append("%s\t%s" % [r["id"], canon(r)])
	out["cell_doctrine"] = {"count": cell_rows.size(), "hash": "\n".join(lines5).sha256_text()}
	var lines6: PackedStringArray = PackedStringArray()
	for f in WHEEL_FIELDS:
		lines6.append("%s\t%s" % [f[0], canon(wheel_props.get(f[0]))])
	out["talent_wheel_config"] = {"count": WHEEL_FIELDS.size(), "hash": "\n".join(lines6).sha256_text()}
	var lines7: PackedStringArray = PackedStringArray()
	for r in wheel_rows:
		lines7.append("%s\t%s" % [r["id"], canon(r)])
	out["talent_wheel"] = {"count": wheel_rows.size(), "hash": "\n".join(lines7).sha256_text()}
	return out


## Reads the written resources back (no cache) and returns the same summary shape, plus problems found.
static func summary_of_written(content_dir: String, config_dir: String) -> Dictionary:
	var out: Dictionary = {}
	for k in DirAccess.get_directories_at(content_dir):
		var ids: Array[String] = []
		for f in DirAccess.get_files_at(content_dir.path_join(k)):
			if f.get_extension() == "tres":
				ids.append(f)
		IdSort.sort_ids(ids)
		var lines: PackedStringArray = PackedStringArray()
		for f in ids:
			var res: Resource = ResourceLoader.load(content_dir.path_join(k).path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
			if res == null or not res is BContent:
				lines.append("%s\t<unloadable>" % f)
				continue
			var props: Dictionary = res.to_canonical()
			lines.append("%s\t%s" % [props["id"], canon(props)])
		out[k] = {"count": ids.size(), "hash": "\n".join(lines).sha256_text()}
	for cfg in CONFIGS:
		var path: String = config_dir.path_join("b_%s_config.tres" % cfg)
		var res2: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var lines2: PackedStringArray = PackedStringArray()
		if res2 != null and res2 is BContent:
			var protos: Dictionary = res2.get_script().get_script_constant_map()["PROTO_IDS"]
			for fname in protos.keys():
				lines2.append("%s\t%s\t%s" % [protos[fname], fname, canon(res2.get(String(fname)))])
		out["%s_config" % cfg] = {"count": lines2.size(), "hash": "\n".join(lines2).sha256_text()}
	var res3: Resource = ResourceLoader.load(config_dir.path_join(START_CONFIG_FILE), "", ResourceLoader.CACHE_MODE_IGNORE)
	var lines3: PackedStringArray = PackedStringArray()
	if res3 != null:
		for f in START_FIELDS:
			lines3.append("%s\t%s" % [f[0], canon(res3.get(f[0]))])
	out["start_config"] = {"count": lines3.size(), "hash": "\n".join(lines3).sha256_text()}
	var res4: Resource = ResourceLoader.load(config_dir.path_join(CELL_CONFIG_FILE), "", ResourceLoader.CACHE_MODE_IGNORE)
	var lines4: PackedStringArray = PackedStringArray()
	if res4 != null:
		for f in CELL_FIELDS:
			lines4.append("%s\t%s" % [f[0], canon(res4.get(f[0]))])
	out["cell_config"] = {"count": lines4.size(), "hash": "\n".join(lines4).sha256_text()}
	var cdir: String = cell_doctrine_dir(content_dir)
	var cids: Array[String] = []
	for f in DirAccess.get_files_at(cdir):
		if f.get_extension() == "tres":
			cids.append(f)
	IdSort.sort_ids(cids)
	var lines5: PackedStringArray = PackedStringArray()
	for f in cids:
		var res5: Resource = ResourceLoader.load(cdir.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
		if res5 == null or not res5 is BContent:
			lines5.append("%s\t<unloadable>" % f)
			continue
		var props5: Dictionary = res5.to_canonical()
		lines5.append("%s\t%s" % [props5["id"], canon(props5)])
	out["cell_doctrine"] = {"count": cids.size(), "hash": "\n".join(lines5).sha256_text()}
	var res6: Resource = ResourceLoader.load(config_dir.path_join(WHEEL_CONFIG_FILE), "", ResourceLoader.CACHE_MODE_IGNORE)
	var lines6: PackedStringArray = PackedStringArray()
	if res6 != null:
		for f in WHEEL_FIELDS:
			lines6.append("%s\t%s" % [f[0], canon(res6.get(f[0]))])
	out["talent_wheel_config"] = {"count": lines6.size(), "hash": "\n".join(lines6).sha256_text()}
	var wdir: String = wheel_talent_dir(content_dir)
	var wids: Array[String] = []
	for f in DirAccess.get_files_at(wdir):
		if f.get_extension() == "tres":
			wids.append(f)
	IdSort.sort_ids(wids)
	var lines7: PackedStringArray = PackedStringArray()
	for f in wids:
		var res7: Resource = ResourceLoader.load(wdir.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
		if res7 == null or not res7 is BContent:
			lines7.append("%s\t<unloadable>" % f)
			continue
		var props7: Dictionary = res7.to_canonical()
		lines7.append("%s\t%s" % [props7["id"], canon(props7)])
	out["talent_wheel"] = {"count": wids.size(), "hash": "\n".join(lines7).sha256_text()}
	return out
