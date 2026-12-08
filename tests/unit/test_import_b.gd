extends GutTest
## Port S1 (PORT_SPEC 1, 4.2; tier importer): the Campaign B importer is idempotent, the shipped resources equal
## what the export implies (counts and a content hash per kind), ids never collide with old content, the raid
## kit is imported (slice S1r: the hold is lifted), the importer fails loudly, and "tuning is data only" holds at the importer level: three
## levers (one per config) and one card changed in a copy of the export change exactly those generated
## resources and no script. Slice S1b: the card effects are ops data now, so one card's op number (with its
## text) is tuned the same way; the ops are checked against the vocabulary (BOpData) and no content id appears
## as a literal in a port script.

const Lib := preload("res://tools/import_b/b_import_lib.gd")
const Check := preload("res://tools/import_b/check_import.gd")
const WORK := "user://b_import_test"

## Closed enumerations of the rules that happen to spell a content id (a card kind and a card id both "POWER", say):
## script file -> the literals allowed there. Keep this list empty if you can.
## Slice S5 street scripts (the old game has street_*.gd views too, so they are listed by name).
const S5_SCRIPTS: Array[String] = ["street_generator.gd", "street_session.gd", "street_state.gd", "street_node_state.gd", "street_offer_state.gd",
	"reward_rules.gd", "price_rules.gd"]
## Slice S6: the raid core (the v0.9 raid_resolver / raid_outcome / raid_countdown are not port scripts).
const S6_SCRIPTS: Array[String] = ["raid_layout.gd", "raid_layout_validator.gd", "raid_grid.gd", "raid_city_cut.gd", "raid_content.gd",
	"raid_acts.gd", "raid_round_resolver.gd", "raid_rolls.gd", "raid_placement.gd", "raid_digest.gd"]
const PORT_SCRIPT_ENUM_LITERALS: Dictionary = {"takeover_fight_config.gd": ["sig"],  # the page cfg field `sig` (signature plan on), not the step
	"b_cell_doctrine.gd": ["mark"],  # SY29: the next-Heat-mark result key (a plain word, not a content id)
	"b_campaign_raid.gd": ["thr"],  # the page rctx field `thr` (the Heat threshold of the raid), not the step
	"b_campaign_session.gd": ["thr", "cr"],  # `thr` as above; `cr` = the restation pay kind "credits" (page moveCr), not the step
	"b_raid_view.gd": ["thr"],  # S8c: the raid screen's work order reads rctx `thr` (the Heat mark), not the step
	"b_end_screen.gd": ["ARCHIVE"],  # A-136: the D1 memo's department label (tr), not the card
	"b_raid_board.gd": ["REACH"],  # art world r3: the held weapon's REACH chip caption (tr), not the mod
	"b_weapons_screen.gd": ["DMG", "REACH"],  # SC1b: the weapon card's stat-bar captions (tr), not the talent / mod
	"b_hq_screen.gd": ["STAR", "ARCHIVE"],
	"raid_round_resolver.gd": ["sh"],  # SY24: the frame record key of a unit's shield pool (the page frame field), not the plan step "sh"
	"b_street_run.gd": ["sl"],  # a local dictionary key (the under-street slot), not the plan step
	"b_jump_driver.gd": ["cr"],  # the credits pay kind, as in b_campaign_session.gd
	"b_fight_play.gd": ["BLOCK", "BULWARK", "SEALED", "VIRUS"],  # translated words / captions, not the ids
	"b_game.gd": ["ARCHIVE"],  # the department label (tr)
	"b_enemy_data.gd": ["SOLO"],  # SY18: the enemy group axis word SOLO (tags.json enemy_behavior), not the mod
	"b_event_page.gd": ["ECON", "SHRED", "DAMAGE", "MEND", "SUPPORT", "SLOW", "SNIPE", "BLOCK"],  # EV1: the event row's tag chip words (verb -> tag name for the chip colors), not role ids read by a rule; SY33 allowlisted it, EV1 landed it red
	"b_dossier_screen.gd": ["ARCHIVE", "COMBO"]}  # captions (tr)  # HQ A8: the work order's STAR stepper caption (tr), not the talent

var _lib: RefCounted = null


func before_all() -> void:
	_lib = Lib.new()
	assert_true(_lib.load_export() and _lib.build(), "the real export builds: %s" % ", ".join(_lib.errors))


func after_all() -> void:
	_rm_tree(WORK)


func test_shipped_resources_equal_the_export_counts_and_hash() -> void:
	var problems: PackedStringArray = Check.compare(_lib, Lib.DEFAULT_CONTENT, Lib.DEFAULT_CONFIG, Lib.SCHEMA_DIR)
	assert_eq(problems.size(), 0, "check_import finds no difference: %s" % "; ".join(problems))
	var summary: Dictionary = _lib.summary()
	assert_eq(int(summary["card"]["count"]), 182, "SY36 (game-v2 ea3778635): +1 = FORM (BOSS4 card, not ported, lever boss4Proto 0); SY35: +1 = TRIAGE (BOSS3 card, rarity unique, in no pool)")
	assert_eq(int(summary["fight_plan"]["count"]), 337, "v45: one fight plan per wheel x strength row (SY5)")
	assert_eq(int(summary["fight_config"]["count"]) + int(summary["street_config"]["count"]) + int(summary["campaign_config"]["count"]), 767, "767 non-raid levers (SY36: +14 = boss4Proto and 13 boss4 levers; SY35: +48 net of the PGA2 removals and the BOSS2 / BOSS3 / implTrig2 / corpAllAct levers; SY34: +4 = boss1Camp, retryWaveAdd, retryWavePct, retryStack; SY33: +1 = weaponC6b; SY32: +4 = rarity5Rule, eventData, eventNew, epicRetag; SY31: +2 = assistRaid, implFree2; SY30: +11 = assist2 and the ten G3 assist numbers; SY29: +8 = scope2, implPrice2, implPriceLo, implPriceHi, blackBudgetOff, deepBenchAdd, safehouseAdd, earlyWarnRounds; SY28: +1 = wheel2; SY25: +2 = boss1Ruled, tagReads2; SY24: +1 = weaponC6; SY23: +3 = dmgTypeRule, shieldRule, behaviorRule; SY22: +4 = implantRaid, c4Price, c4PriceAdd, c4Val; SY21: +6 = talentBoth, c2Net, c2Raid, benchTalentPct, talentBand, c2StackMax; SY20: +27 = bossProto, 23 boss1 levers (the AUTOCLAVE prototype, not played by the port), gapC1, c1Net, c1Raid; v60: +2 tagHooks, chargeState; v59b: +1 sheetFull; v59a: +11, gap1130, t2Hp, t2Pro, t2Ctr, bossHpAdd, fwHp, gyHp, bkHp, nzHp, cnt3Pct, pilotN; v58d: +2 mixRule, soloSplit; v58c: +2, junkGlitch, stickerFixed; v58: +1 siteShield; v57: +6, gap1129, aimRepair, botBenchOne, botLoseFirst, t3aHp, t3bHp; v56: +1, botLevelStar; v55: +4, streetBranch, gridSource, streetStarts, streetMaxLinks; v54: +1, wheelRule; v53: +5, cellRule, cellSlots, cellPickN, cellMilestones, botCellFirst; v52: +22 over v50, the v51 / v52 levers; v50: supOverride; v47: 13 route levers; v46: mergeAnytime; v45: planRule, openLen, enrageTurn; v44: armoryRule, armoryCityOffers, armoryCityDevices, lockerMax, siteStockMax; v40: 10 campaign dock levers; v41: 5 supporter levers; v42: slotRule, slotShare, remoteReach, 5 opening levers; v43: lockerRule, lockerPackSpare)")
	assert_eq(int(summary["raid_config"]["count"]), 341, "341 raid levers (SY35: -2 net; SY33: +4 = rWeapon6b, podMissiles, beaconDelay, beaconRadius; SY30: +6 = assist2, asJam, asShot, asBank, asMend, asAct; SY28d: +8 = g1OvrDmg, g1FortFloor, g1FortRounds, g1EdgeDmg, g1RelayReach, g1TrainerExtra, g1AcidShred, g1MarkDmg; SY28: +1 = wheel2; SY24: +16 = rWeapon6, disruptTicks, stunTicks, slowTicks, frzTicks, burnTicks, burnDot, corTicks, corDot, corSpreadR, teslaJumps, teslaR, rampStep, rampMax, trapUses, gaussLine; SY23: +16 = rDmgType, rShield, rBehavior, dtStrongPct, dtWeakPct, dtApPct, shEnergyMul, stealthR, stealthSpot, slowEvery, swarmPack, HPA, shA, HPZ, HPK, HPN; SY22: imxPct; SY21: talBenchTenths; v54: wheelRule; v50: supOverride; v44: armoryRule, resupplyOffers, resupplyReroll, resupplyAuction; v40: 11 dock levers incl. dockHq; v41: 5 supporter levers; v42: slotRule, slotShare)")
	assert_eq(int(summary["weapon"]["count"]), 35, "SY33: +2 weapons (C6b: POD, ORBIT); SY24: +8 weapons (C6)")
	assert_eq(int(summary["ref_crew"]["count"]), 60)


func test_import_is_idempotent_and_equals_the_shipped_bytes() -> void:
	var first: Dictionary = _write_to("idem_a", Lib.DEFAULT_EXPORT)
	var second: Dictionary = _write_to("idem_b", Lib.DEFAULT_EXPORT)
	assert_eq(first.keys().size(), second.keys().size())
	var differing: Array[String] = []
	for k in first.keys():
		if first[k] != second.get(k):
			differing.append(k)
	assert_eq(differing.size(), 0, "two runs give identical bytes: %s" % ", ".join(differing))
	# the committed files are exactly what a fresh run writes (nothing hand-edited, nothing stale)
	var shipped: Dictionary = _read_tree(Lib.DEFAULT_CONTENT)
	var fresh_content: Dictionary = {}
	for k in first.keys():
		if String(k).begins_with("content/"):
			fresh_content[String(k).trim_prefix("content/")] = first[k]
	assert_eq(shipped.keys().size(), fresh_content.keys().size(), "same set of files")
	for k in fresh_content.keys():
		assert_eq(shipped.get(k), fresh_content[k], "shipped %s equals a fresh import" % k)


func test_every_id_is_namespaced_and_collides_with_no_old_content() -> void:
	var registry: Node = preload("res://scripts/autoload/content_registry.gd").new()
	var errors: PackedStringArray = registry.scan_directory("res://content")
	assert_eq(errors.size(), 0, "scanning all of content/ finds no duplicate id: %s" % "; ".join(errors))
	var b_ids: int = 0
	for id in registry.all_ids():
		var is_b: bool = String(id).begins_with("b_") and registry.get_content(id) is BContentData
		if is_b:
			b_ids += 1
		else:
			assert_false(String(id).begins_with("b_card_") or String(id).begins_with("b_wheel_"), "old content id %s must not look like Campaign B" % id)
	var expected: int = Lib.CONFIGS.size()
	for k in _lib.kinds.keys():
		expected += _lib.kinds[k].size()
	# port-authored Campaign B content outside the importer's kinds: content/talent_wheel (16) and content/cell_doctrine (12: SY29) are generated (SY8, SY9, SY12) but not kinds
	expected += 28
	assert_eq(b_ids, expected, "every Campaign B resource is registered once")
	registry.free()


## SY16: the V59a rows carry new_1130; the ids are listed apart (new_1130.json) and the flag stays on the row for BImplantData.new_1130.
func test_new_1130_tags_are_listed_apart() -> void:
	var lib: RefCounted = Lib.new()
	var data: Dictionary = {"implants": [{"id": "P", "new_1130": true}, {"id": "Q"}, {"id": "R", "new_1129": true}]}
	lib._collect_new("file", data, "file", 0)
	assert_eq(lib.new_tagged_1130, {"file.implants": ["P"]}, "new_1130 ids by kind")
	assert_eq(lib.new_tagged, {"file.implants": ["R"]}, "new_1129 list unchanged")
	assert_true(JSON.stringify(data).contains("new_1130"), "the flag stays on the row")
	assert_eq(_lib.new_tagged_1130.get("implants.implants", []), ["PILOTLIGHT"], "the export's only new_1130 row")
	assert_true((load("res://content/b/implant/b_implant_pilotlight.tres") as BImplantData).new_1130)


## SY7: the new_1129 tag is stripped from the rows and listed by kind; the start config is generated from start_config.json.
func test_new_1129_tags_are_listed_and_stripped() -> void:
	var lib: RefCounted = Lib.new()
	var data: Dictionary = {"cards": [{"id": "A", "new_1129": true}, {"id": "B", "new_1129": false}, {"id": "C"}],
		"weapons": {"ZED": {"new_1129": true, "x": 1}, "AXE": {"x": 2}}}
	lib._collect_new("file", data, "file", 0)
	assert_eq(lib.new_tagged, {"file.cards": ["A"], "file.weapons": ["ZED"]}, "tagged ids by kind")
	assert_false(JSON.stringify(data).contains("new_1129"), "the tag is stripped before the rows are mapped")
	assert_eq(lib.new_list_text(), JSON.stringify({"file.cards": ["A"], "file.weapons": ["ZED"]}, " ", true) + "\n")
	var shipped: BStartConfigData = load("res://content/config/b_start_config.tres")
	assert_eq(int(_lib.start_props["roster_cap"]), shipped.roster_cap, "b_start_config.tres equals start_config.json")


## SY8: the cell config and the doctrine rows are generated from cell_config.json / cell_doctrine.json and equal the shipped files.
func test_cell_config_and_doctrine_are_generated_and_equal_the_shipped_files() -> void:
	var shipped: BCellConfigData = load("res://content/config/b_cell_config.tres")
	assert_eq(_lib.cell_props["slots_max"], shipped.slots_max)
	assert_eq(_lib.cell_props["pick_n"], shipped.pick_n)
	assert_eq(_lib.cell_props["milestones"], shipped.milestones)
	assert_eq(_lib.cell_props["bench_talents"], shipped.bench_talents)
	assert_eq(_lib.cell_rows.size(), 12, "twelve doctrine rows (SY29: LEAK, EARLY WARNING, SUPPLY LINES, DEEP BENCH, SAFEHOUSE, BLACK BUDGET; V57: ENTRENCH)")
	var dir: String = Lib.cell_doctrine_dir(Lib.DEFAULT_CONTENT)
	for r in _lib.cell_rows:
		var path: String = dir.path_join("%s.tres" % r["id"])
		assert_eq(FileAccess.get_file_as_string(path).replace("\r\n", "\n"), _lib.cell_doctrine_tres(r), "%s.tres is what the importer writes" % r["id"])
	assert_eq(FileAccess.get_file_as_string(Lib.DEFAULT_CONFIG.path_join(Lib.CELL_CONFIG_FILE)).replace("\r\n", "\n"), _lib.cell_config_tres(), "b_cell_config.tres is what the importer writes")


## SY9: the wheel config and the 13 wheel talents are generated from talent_wheel_config.json / talent_wheel.json and equal the shipped files.
func test_talent_wheel_config_and_talents_are_generated_and_equal_the_shipped_files() -> void:
	var shipped: BTalentWheelConfigData = load("res://content/config/b_talent_wheel_config.tres")
	for f in Lib.WHEEL_FIELDS:
		assert_eq(_lib.wheel_props[f[0]], shipped.get(f[0]), "wheel config %s" % f[0])
	assert_eq(_lib.wheel_props["pool"].size(), 32, "32 pool talents")
	assert_eq(FileAccess.get_file_as_string(Lib.DEFAULT_CONFIG.path_join(Lib.WHEEL_CONFIG_FILE)).replace("
", "
"), _lib.wheel_config_tres(), "b_talent_wheel_config.tres is what the importer writes")
	assert_eq(_lib.wheel_rows.size(), 16, "16 wheel talents (V57: TILL, PATCH KIT, RIG)")
	var dir: String = Lib.wheel_talent_dir(Lib.DEFAULT_CONTENT)
	for r in _lib.wheel_rows:
		var path: String = dir.path_join("%s.tres" % r["id"])
		assert_eq(FileAccess.get_file_as_string(path).replace("
", "
"), _lib.wheel_talent_tres(r), "%s.tres is what the importer writes" % r["id"])
		var res: BTalentData = load(path)
		assert_eq(res.tier, String(r["tier"]), "%s tier" % r["id"])
		assert_eq(res.tag, String(r["tag"]), "%s tag" % r["id"])


func test_the_raid_kit_is_imported() -> void:
	var want: Dictionary = {"weapon": 35, "mod": 11, "device": 11, "device_link": 6, "unit": 14, "doctrine": 8, "raid_level": 3, "chain": 7,
		"role": 12, "rbuild": 9, "layout": 16, "layout_sample": 12, "ref_crew": 60, "raid_rules": 1, "raid_mix_set": 23, "raid_counter": 14, "enemy": 14, "tag_vocab": 1, "offer_row": 20, "event": 4}  # SY32: the C8 offer table and events as data
	for kind in want.keys():
		assert_eq(_lib.kinds[kind].size(), int(want[kind]), "%s rows imported" % kind)
		assert_true(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Lib.DEFAULT_CONTENT).path_join(kind)), "content/b/%s exists" % kind)
	var report: String = "
".join(_lib.report)
	assert_false(report.contains("skipped"), "nothing is skipped any more")
	assert_true(report.contains("1108 levers = 1108 imported"), "all 1108 levers are imported (SY36: +14 BOSS4 levers; SY35; SY34: +4 BOSS1b campaign levers; SY33: +1 weaponC6b campaign and +4 C6b raid levers; SY32: +4 C8 campaign levers; SY31: +2 G4 campaign levers; SY30: +11 G3 campaign and +6 raid levers; SY29: +8 G2 campaign levers; SY28d: +8 G1c raid levers; SY28: +2 wheel2 campaign + raid; SY25: +2; SY24: +17; SY23: +19; SY22: +5; SY21: +7; SY20: +27; v60: +2 tagHooks, chargeState; v59b: +1 sheetFull; v59a: +11; v58d: +2 mixRule, soloSplit; v58c: +2 junkGlitch, stickerFixed; v58: +1 siteShield; v57: +6; v56: +1 botLevelStar; v55: +4; v54: +2 wheelRule; v53: +5; v52: +22; v50: +2; v43: +2; v44: +9; v45: +3; v46: +1; v47: +13)")
	assert_eq(_lib.configs["raid"]["fields"].size(), 341, "341 raid levers in BRaidConfigData (SY33: +4 C6b; SY30: +6 G3; SY28d: +8 G1c; SY28: +1 wheel2)")
	var raid: BRaidConfigData = load("res://content/config/b_raid_config.tres")
	assert_eq(typeof(raid.bot_slot_tie), TYPE_FLOAT, "a float raid lever is typed float")
	assert_eq(raid.akimbo_dmg, 1)
	# raid behaviors are operations on the rows
	var barrier: BWeaponData = load("res://content/b/weapon/b_weapon_barrier.tres")
	assert_eq(barrier.ops["star4"][0]["op"], "r_act")
	assert_eq(barrier.ops["star4"][0]["field"], "reflect")
	assert_true(barrier.validate().is_empty(), "a shipped weapon validates")
	# the layout schema takes any street shape: a made-up 4x3 layout with two paths validates, a broken one does not
	var lay := BLayoutData.new()
	lay.id = &"b_layout_x"
	lay.proto_id = "x"
	lay.width = 4
	lay.height = 3
	lay.hq_cell = PackedInt32Array([3, 1])
	lay.paths = [{"cells": [[0, 0], [1, 0], [2, 1], [3, 1]]}, {"cells": [[0, 2], [1, 2], [2, 1], [3, 1]]}]
	lay.sites = [[1, 0], [1, 2]]
	assert_true(lay.validate().is_empty(), "a two-path layout is legal: %s" % str(lay.validate()))
	lay.sites = [[0, 1]]
	lay.paths = [{"cells": [[0, 0], [1, 0], [2, 1], [3, 2]]}]
	assert_eq(lay.validate().size(), 2, "a path that misses the HQ and a site off every path")


func test_the_stationed_cells_are_imported() -> void:
	# SY1 (prototype v37): the stationing levers, the pin table read from the page, the move grammar and the flow references
	var rules: BCampaignRulesData = load("res://content/b/campaign_rules/b_campaign_rules.tres")
	assert_true(rules.validate().is_empty(), "the shipped campaign rules validate: %s" % str(rules.validate()))
	assert_false("station_held" in rules, "nothing is held any more: stationing and site raids are in the port scope (designer 2026-11-15)")
	assert_eq(rules.station_pin_rules.size(), 4, "one pin row per pinRule value")
	var by_id: Dictionary = {}
	for r in rules.station_pin_rules:
		by_id[int(r["id"])] = r
	assert_true(bool(by_id[2]["last_runner_pinned"]) and not bool(by_id[2]["others_pinned"]), "pin rule C holds the last runner only")
	assert_true(bool(by_id[2]["restation_free"]) and not bool(by_id[3]["restation_free"]), "C restations are free, the default rule's have a price")
	assert_true(bool(by_id[0]["others_pinned"]) and bool(by_id[0]["regroup_unpins"]), "pin rule A pins everyone until the regroup")
	assert_false(bool(by_id[1]["last_runner_pinned"]), "pin rule B pins nobody")
	assert_eq(rules.station_moves.size(), 3, "station, advance and evac moves")
	assert_true(rules.station_flow_refs.has("reachInfo") and rules.station_flow_refs.has("rosterOf") and rules.station_flow_refs.has("traceRoad"), "reach, roster and trace road are referenced")
	var camp: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	assert_eq(camp.stationing, 1, "stationing is on in v37")
	assert_eq(camp.pin_rule, 3, "the default pin rule is the last runner plus a price")
	assert_eq(camp.crew_places, 4, "a crew of four")
	assert_eq(camp.restation_heat, 4)
	assert_eq(camp.remote_heat, 4)
	var raid: BRaidConfigData = load("res://content/config/b_raid_config.tres")
	assert_eq(raid.stn_spread, 2, "a stationed operative fights within 2 cells of its site")
	assert_eq(raid.stn_hq_spread, 3)


func test_the_dock_levers_are_imported() -> void:
	# SY3 (prototype v40, designer 2026-11-15: in the port scope): the campaign turns the dock on for site raids and the
	# PURGE; the raid levers default to off (dockRule 0 = v39) and take the campaign's values when a raid docks
	var camp: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	assert_eq(camp.dock_rule, 1, "v40 docks")
	assert_eq(camp.dock_radius, 3)
	assert_eq(camp.dock_radius_hq, 6)
	assert_eq(camp.dock_min, 4)
	assert_eq(camp.dock_max, 0, "v42: no cap")
	assert_eq(camp.dock_per_socket, 1)
	var raid: BRaidConfigData = load("res://content/config/b_raid_config.tres")
	assert_eq(raid.dock_rule, 0, "a raid docks only when the campaign says so")
	assert_eq(raid.dock_hq, 0, "set by the game for the PURGE")


func test_v56_levers_reach_the_campaign_config_and_equal_the_export() -> void:
	# SY11 (V56): bossHpBase 3 -> 10 (the HQ boss's integrity, read by StreetSession through K.lv) and the new botLevelStar 1;
	# the values are the export's defaults (levers.json) and the strength table's selection lever
	var camp: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	var levers: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/levers.json")) as Dictionary).get("levers", [])
	var want: Dictionary = {}
	for l in levers:
		want[String((l as Dictionary)["id"])] = (l as Dictionary)["default"]
	assert_eq(camp.boss_hp_base, 10)
	assert_eq(int(want["bossHpBase"]), camp.boss_hp_base, "the campaign config holds the export's default")
	assert_eq(camp.bot_level_star, 1)
	assert_eq(int(want["botLevelStar"]), camp.bot_level_star)
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/strength_table.json"))
	assert_eq(int((table["selection_levers"] as Dictionary)["bossHpBase"]), camp.boss_hp_base, "the strength table agrees")


func test_the_site_raids_are_imported() -> void:
	# SY2 (prototype v38): the site-raid levers, rules and function references (designer 2026-11-15: in the port scope)
	var rules: BCampaignRulesData = load("res://content/b/campaign_rules/b_campaign_rules.tres")
	assert_eq(rules.site_raid_rules.size(), 7, "target, layout, size, roster, result, PURGE recall and when a raid is a site raid")
	for key in ["siteRaidTarget", "siteRaidRoute", "siteRosterOf", "recallRosterOf", "smallTrim", "smallHp", "smallLv", "smallEvacEnd"]:
		assert_true(String(rules.site_raid_flow_refs.get(key, "")).begins_with("$fn:"), "%s is referenced" % key)
	assert_true(rules.site_raid_state_fields.has("site.claimedAt"), "the claim order is a named state field")
	var camp: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	assert_eq(camp.site_raid, 1, "site raids are on in v38")
	assert_eq(camp.purge_recall, 1, "the PURGE recalls the crew")
	assert_eq(camp.site_raid_radius, 6, "v42")
	assert_eq(camp.site_raid_rounds, 3)
	assert_eq(camp.site_raid_wave_pct50, 90, "v41: 70 -> 74; v58: 90")
	var raid: BRaidConfigData = load("res://content/config/b_raid_config.tres")
	assert_eq(raid.stn_sup_spread, 3, "a supporter stands within 3 cells of the target")


func test_the_importer_fails_loudly() -> void:
	var cases: Array = [
		["unknown card field", "cards", func(j: Dictionary) -> void: j["cards"][0]["mystery"] = 1, "unknown field"],
		["unknown plan operation", "plans", func(j: Dictionary) -> void: j["steps"][0]["fx"][0]["k"] = "teleport", "unknown plan step operation"],
		["unknown top-level key", "wheels", func(j: Dictionary) -> void: j["surprise"] = [], "unknown top-level key"],
		["duplicate id", "cards", func(j: Dictionary) -> void: j["cards"][1]["id"] = j["cards"][0]["id"], "collides"],
		["unknown segment type in a layout", "wheels", func(j: Dictionary) -> void: j["wheels"][0]["layout"] = "LASER:12", "bad layout part"],
		["a grouped lever table that disagrees", "campaign", func(j: Dictionary) -> void: j["prices"]["buyDepot"] = 999, "differs from levers.json"],
		["an unknown key in the stations block", "campaign", func(j: Dictionary) -> void: j["stations"]["surprise"] = 1, "stations: unknown key"],
		["a held marker back in the stations block", "campaign", func(j: Dictionary) -> void: j["stations"]["held"] = "x", "stations: unknown key 'held'"],
		["an unknown key in the site raids block", "campaign", func(j: Dictionary) -> void: j["stations"]["site_raids"]["surprise"] = 1, "site_raids: unknown key"],
		["a station lever that disagrees with levers.json", "campaign", func(j: Dictionary) -> void: j["stations"]["levers"]["restationHeat"] = 99, "differs from levers.json"],
		["an unknown card in a reference deck", "ref_decks", func(j: Dictionary) -> void: j["decks"][0]["deck"][0] = "NOSUCHCARD", "no card id or name"],
		["a float where the schema has an int", "cards", func(j: Dictionary) -> void: j["cards"][0]["price_credits"] = 12.5, "does not fit"],
		["an unknown op in a card", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["base"][0]["op"] = "teleport", "unknown op"],
		["an unknown param of an op", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["up1"][0]["bogus"] = 1, "unknown param bogus"],
		["an unknown selector", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["base"][0]["sel"] = "nowhere", "bad sel value"],
		["a mistyped amount", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["base"][0]["n"] = "many", "bad amt"],
		["an unknown status id in an op", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["base"][0]["st"] = "NOSUCH", "bad st value"],
		["an unknown lever in an amount", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops"]["base"][0]["n"] = {"lv": "noSuchLever"}, "unknown lever"],
		["an unknown enum value", "implants", func(j: Dictionary) -> void: j["implants"][0]["ops"]["base"][0]["on"] = "moon.rises", "bad enum:hooks"],
		["an unknown ops slot", "statuses", func(j: Dictionary) -> void: j["statuses"][0]["ops"]["up9"] = [], "unknown ops slot"],
		["a card without ops", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE").erase("ops"), "no ops"],
		["a boss variant with an unknown op", "plans", func(j: Dictionary) -> void: j["boss_variants"]["a"]["ops"][0]["op"] = "teleport", "unknown op"],
		["an op the vocabulary lacks", "ops_vocabulary", func(j: Dictionary) -> void: j["ops"].erase("status"), "unknown op status"],
		["an unknown weapon field", "weapons", func(j: Dictionary) -> void: j["weapons"][0]["mystery"] = 1, "unknown field"],
		["a weapon rider that is not {id, tx}", "weapons", func(j: Dictionary) -> void: j["weapons"][0]["star4_rider"] = {"id": "x"}, "not {id, tx}"],
		["a raid lever table that disagrees", "raid_levels", func(j: Dictionary) -> void: j["raid_levers"]["CORE"] = 99, "differs from levers.json"],
		["a device naming an unknown lever", "devices", func(j: Dictionary) -> void: j["devices"][0]["hp"] = "noSuchLever", "not in levers.json"],
		["a unit whose hp differs from its lever", "units", func(j: Dictionary) -> void: j["units"][0]["hp_value"] = 99, "hp_value differs"],
		["a reference crew on an unknown layout", "ref_crews", func(j: Dictionary) -> void: j["crews"][0]["spec"]["layout"] = "nowhere", "not a known id"],
		["a raid build countered by an unknown doctrine", "rbuilds", func(j: Dictionary) -> void: j["rbuilds"][0]["counter"] = "NOSUCH", "not a known id"],
		["a POWER card without its standing rows", "cards", func(j: Dictionary) -> void: _card(j, "AEGIS").erase("ops_power"), "ops_power missing"],
		["an unknown op in a power row", "cards", func(j: Dictionary) -> void: _card(j, "AEGIS")["ops_power"][0]["op"] = "teleport", "unknown op"],
		["a non-power card with power rows", "cards", func(j: Dictionary) -> void: _card(j, "ABLATIVE")["ops_power"] = [], "ops_power present"],
		["a status start value that is no lever, 0 or text", "statuses", func(j: Dictionary) -> void: _status(j, "HARDEN")["init"] = 5, "start value"],
		["a status start value naming an unknown lever", "statuses", func(j: Dictionary) -> void: _status(j, "HARDEN")["init"] = {"lv": "noSuchLever"}, "start-value lever"],
		["a wheel status without a start value", "statuses", func(j: Dictionary) -> void: _status(j, "HARDEN").erase("init"), "no start value"],
		["a wave letter that is no unit", "raid_levels", func(j: Dictionary) -> void: j["fights"]["easy"]["waves"][0] = "TTQ", "not a unit id"],
	]
	var n: int = 0
	for c in cases:
		n += 1
		var dir: String = _tuned_copy("loud_%d" % n, [[c[1], c[2]]])
		var lib: RefCounted = Lib.new()
		var ok: bool = lib.load_export(dir) and lib.build()
		assert_false(ok, "%s: must fail" % c[0])
		assert_true(" | ".join(lib.errors).contains(String(c[3])), "%s: message names '%s' (got %s)" % [c[0], c[3], " | ".join(lib.errors).left(200)])
	# an export file nobody classified fails too
	var dir2: String = _tuned_copy("loud_file", [])
	var f := FileAccess.open(dir2.path_join("mystery.json"), FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	var lib2: RefCounted = Lib.new()
	assert_false(lib2.load_export(dir2), "an unclassified export file fails")


func test_tuning_is_data_only_at_the_importer_level() -> void:
	var scripts_before: String = _tree_hash("res://scripts")
	var base: Dictionary = _write_to("tune_base", Lib.DEFAULT_EXPORT)
	var edits: Array = [
		["levers", func(j: Dictionary) -> void:
			_set_lever(j, "fight", "bulwark", 2)
			_set_lever(j, "street", "rwC1", 41)
			_set_lever(j, "campaign", "buyDepot", 19)
			_set_lever(j, "raid", "akimboDmg", 2)],
		["weapons", func(j: Dictionary) -> void:
			for w in j["weapons"]:
				if w["id"] == "BARRIER":
					w["wall"] = 7
					w["text"] = String(w["text"]).replace("6 hp", "7 hp")],
		["campaign", func(j: Dictionary) -> void: j["prices"]["buyDepot"] = 19],
		["street_gen", func(j: Dictionary) -> void: j["card_rarity_weights"]["rwC1"] = 41],
		["cards", func(j: Dictionary) -> void:
			for c in j["cards"]:
				if c["id"] == "ABLATIVE":
					c["cost"] = 2
					c["ops"]["base"][0]["n"] = 3
					c["text_base"] = String(c["text_base"]).replace("PLATING 1", "PLATING 3")],
	]
	var dir: String = _tuned_copy("tune_copy", edits)
	var tuned: Dictionary = _write_to("tune_new", dir)
	var changed: Array[String] = []
	for k in base.keys():
		if base[k] != tuned.get(k):
			changed.append(String(k))
	changed.sort()
	assert_eq(tuned.keys().size(), base.keys().size(), "same set of files")
	assert_eq(changed, [
		"config/b_campaign_config.tres", "config/b_fight_config.tres", "config/b_raid_config.tres", "config/b_street_config.tres",
		"content/card/b_card_ablative.tres", "content/weapon/b_weapon_barrier.tres"], "exactly the four configs, the one card and the one weapon changed")
	# and exactly the tuned lines inside them
	assert_eq(_changed_lines(String(base["config/b_fight_config.tres"]), String(tuned["config/b_fight_config.tres"])), ["bulwark = 1 -> bulwark = 2"])
	assert_eq(_changed_lines(String(base["config/b_street_config.tres"]), String(tuned["config/b_street_config.tres"])), ["rw_c1 = 40 -> rw_c1 = 41"])
	assert_eq(_changed_lines(String(base["config/b_campaign_config.tres"]), String(tuned["config/b_campaign_config.tres"])), ["buy_depot = 18 -> buy_depot = 19"])
	assert_eq(_changed_lines(String(base["config/b_raid_config.tres"]), String(tuned["config/b_raid_config.tres"])), ["akimbo_dmg = 1 -> akimbo_dmg = 2"])
	assert_eq(_changed_lines(String(base["content/weapon/b_weapon_barrier.tres"]), String(tuned["content/weapon/b_weapon_barrier.tres"])),
		["text = \"A 6 hp barricade on its cell.\" -> text = \"A 7 hp barricade on its cell.\"", "wall = 6 -> wall = 7"])
	var card_lines: Array[String] = _changed_lines(String(base["content/card/b_card_ablative.tres"]), String(tuned["content/card/b_card_ablative.tres"]))
	assert_eq(card_lines.size(), 3, "the cost line, the ops line (one number) and the text line")
	assert_true(card_lines.has("\"n\": 1, -> \"n\": 3,"), "the ops number is one of them: %s" % str(card_lines))
	# no script changed: the generated schemas are byte-equal to the shipped ones, and nothing under scripts/ moved
	for cfg in Lib.CONFIGS:
		var name: String = "b_%s_config_data.gd" % cfg
		assert_eq(String(tuned["scripts/" + name]), String(base["scripts/" + name]), "%s does not change when a value is tuned" % name)
		assert_eq(String(tuned["scripts/" + name]), FileAccess.get_file_as_string(Lib.SCHEMA_DIR.path_join(name)), "%s equals the shipped schema" % name)
	assert_eq(_tree_hash("res://scripts"), scripts_before, "the importer wrote nothing under scripts/")


func test_ops_are_validated_against_the_vocabulary() -> void:
	var vocab: BOpVocabularyData = load("res://content/b/op_vocabulary/b_op_vocabulary.tres")
	assert_not_null(vocab, "the vocabulary resource ships")
	assert_eq(vocab.ops.size(), 65, "65 operations")
	assert_eq(vocab.validate().size(), 0, "the vocabulary validates: %s" % "; ".join(vocab.validate()))
	var good: BOpData = BOpData.from_dict({"op": "status", "sel": "runner", "st": "PLATING", "n": 2})
	assert_eq(good.validate(vocab).size(), 0, "a good op: %s" % "; ".join(good.validate(vocab)))
	assert_eq(good.to_dict(), {"op": "status", "sel": "runner", "st": "PLATING", "n": 2}, "round trip")
	for bad in [
		[{"op": "teleport"}, "unknown op"],
		[{"op": "status", "sel": "runner", "st": "PLATING", "n": 2, "color": "red"}, "unknown param color"],
		[{"op": "status", "sel": "moon", "st": "PLATING", "n": 2}, "bad sel"],
		[{"op": "status", "sel": "runner", "st": "PLATING", "n": "two"}, "bad amt"],
		[{"op": "status", "sel": "runner", "st": "PLATING", "n": {"count": "nothing"}}, "unknown count"],
		[{"op": "trigger", "on": "moon.rises", "then": []}, "bad enum:hooks"],
		[{"op": "trigger", "on": "take", "then": [{"op": "teleport"}]}, "unknown op"],
		[{"op": "status", "sel": "runner", "st": "PLATING", "n": 1, "if": {"c": "nonsense"}}, "unknown condition"],
	]:
		var errs: PackedStringArray = BOpData.from_dict(bad[0]).validate(vocab)
		assert_true(" | ".join(errs).contains(String(bad[1])), "%s is rejected with '%s' (got %s)" % [str(bad[0]), bad[1], " | ".join(errs)])
	# the context checks (levers / cards / statuses of the whole export) only run when a context is given
	var amt: Dictionary = {"op": "status", "sel": "runner", "st": "PLATING", "n": {"lv": "noSuchLever"}}
	assert_eq(BOpData.from_dict(amt).validate(vocab).size(), 0, "no context: lever membership unchecked")
	assert_eq(BOpData.from_dict(amt).validate(vocab, {"levers": {"stPlating": true}}).size(), 1, "with a context: unknown lever")
	# every shipped row validates by itself (the rows load the shipped vocabulary)
	var bad_rows: Array[String] = []
	for kind in ["card", "status", "unique", "implant", "junk", "protocol", "plan_step", "talent", "trait", "build", "weapon", "mod", "device",
			"device_link", "unit", "doctrine", "chain", "role", "trait_synergy"]:
		for entry in _lib.kinds[kind]:
			var res: Resource = ResourceLoader.load("%s/%s/%s.tres" % [Lib.DEFAULT_CONTENT, kind, entry["id"]], "", ResourceLoader.CACHE_MODE_IGNORE)
			if res == null or not (res as BContentData).validate().is_empty():
				bad_rows.append(String(entry["id"]))
	assert_eq(bad_rows, [], "every shipped row validates")


## Slice S1b: rule code never names a Campaign B content id. Every id of the card / unique / implant / junk /
## status / plan step / talent / trait kinds and the raid kinds (weapon, mod, device, doctrine, chain, role; not unit: its ids are single letters) (the b_ form and the prototype's own) is searched as a string literal
## in the port-added scripts (scripts/**/b_*.gd, the schemas; scripts/**/takeover_*.gd, the Takeover core of S3; the S5 street scripts
## (S5_SCRIPTS)). Not searched: `const` lines (closed enumerations of
## the rules, e.g. the card kinds), the generated lever schemas (b_*_config_data.gd: lever group labels), and the
## ids of kinds whose names are plain words (wheel, build, class).
func test_no_content_id_in_port_scripts() -> void:
	var ids: Dictionary = {}
	for kind in ["card", "unique", "implant", "junk", "status", "plan_step", "talent", "trait", "weapon", "mod", "device", "doctrine", "chain", "role"]:
		for entry in _lib.kinds[kind]:
			ids[String(entry["id"])] = kind
			ids[String(entry["props"]["proto_id"])] = kind
	var allowed: Dictionary = PORT_SCRIPT_ENUM_LITERALS
	var hits: Array[String] = []
	var scanned: int = 0
	for path in _port_scripts("res://scripts"):
		scanned += 1
		if path.get_file().ends_with("_config_data.gd"):
			continue
		var rx := RegEx.new()
		rx.compile("\"([^\"\n]+)\"")
		for line in FileAccess.get_file_as_string(path).split("
"):
			if line.begins_with("const ") or line.strip_edges().begins_with("##"):
				continue
			for m in rx.search_all(line):
				var lit: String = m.get_string(1)
				if ids.has(lit) and not allowed.get(path.get_file(), []).has(lit):
					hits.append("%s: \"%s\" is a %s id" % [path.get_file(), lit, ids[lit]])
	assert_gt(scanned, 25, "the port scripts were found")
	assert_eq(hits, [], "no content id literal in a port script: %s" % "; ".join(hits))


# --- helpers -------------------------------------------------------------------------------------------

## Imports `export_dir` into WORK/<name>/{content,config,scripts}; returns relative path -> text of every file.
func _write_to(name: String, export_dir: String) -> Dictionary:
	var root: String = WORK.path_join(name)
	_rm_tree(root)
	var lib: RefCounted = Lib.new()
	var ok: bool = lib.load_export(export_dir) and lib.build()
	assert_true(ok, "%s builds: %s" % [name, ", ".join(lib.errors)])
	lib.write_all(root.path_join("content"), root.path_join("config"), root.path_join("scripts"))
	var out: Dictionary = {}
	for sub in ["content", "config", "scripts"]:
		var files: Dictionary = _read_tree(root.path_join(sub))
		for k in files.keys():
			out[sub + "/" + String(k)] = files[k]
	return out


## Copies the export into WORK/<name>/export applying [[file, Callable(json)]...]; returns the folder.
func _tuned_copy(name: String, edits: Array) -> String:
	var dir: String = WORK.path_join(name).path_join("export")
	_rm_tree(WORK.path_join(name))
	DirAccess.make_dir_recursive_absolute(dir)
	var by_file: Dictionary = {}
	for e in edits:
		if not by_file.has(e[0]):
			by_file[e[0]] = []
		by_file[e[0]].append(e[1])
	for f in DirAccess.get_files_at(Lib.DEFAULT_EXPORT):
		if f.get_extension() != "json":
			continue
		var text: String = FileAccess.get_file_as_string(Lib.DEFAULT_EXPORT.path_join(f))
		var key: String = f.get_basename()
		if by_file.has(key):
			var parsed: Variant = JSON.parse_string(text)
			for fn in by_file[key]:
				(fn as Callable).call(parsed)
			text = JSON.stringify(parsed, "", true)
		var out := FileAccess.open(dir.path_join(f), FileAccess.WRITE)
		out.store_string(text)
		out.close()
	return dir


## The export row of status `id` in a parsed statuses.json.
func _status(j: Dictionary, id: String) -> Dictionary:
	for s in j["statuses"]:
		if s["id"] == id:
			return s
	push_error("no status %s" % id)
	return {}


## The export row of card `id` in a parsed cards.json.
func _card(j: Dictionary, id: String) -> Dictionary:
	for c in j["cards"]:
		if c["id"] == id:
			return c
	push_error("no card %s" % id)
	return {}


## Every scripts/**/b_*.gd (the port's schemas and rule scripts carry the b_ prefix).
func _port_scripts(root: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(root):
		if (f.begins_with("b_") or f.begins_with("takeover_") or f in S5_SCRIPTS or f in S6_SCRIPTS) and f.get_extension() == "gd":
			out.append(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		out.append_array(_port_scripts(root.path_join(d)))
	return out


func _set_lever(j: Dictionary, config: String, id: String, value: int) -> void:
	var hit: int = 0
	for lv in j["levers"]:
		if lv["id"] == id and lv["config"] == config:
			lv["default"] = value
			hit += 1
	assert_eq(hit, 1, "lever %s in %s found once" % [id, config])


func _changed_lines(a: String, b: String) -> Array[String]:
	var la: PackedStringArray = a.split("\n")
	var lb: PackedStringArray = b.split("\n")
	var out: Array[String] = []
	assert_eq(la.size(), lb.size(), "same line count")
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			out.append("%s -> %s" % [la[i], lb[i]])
	return out


func _read_tree(root: String) -> Dictionary:
	var out: Dictionary = {}
	for f in DirAccess.get_files_at(root):
		out[f] = FileAccess.get_file_as_string(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		var sub: Dictionary = _read_tree(root.path_join(d))
		for k in sub.keys():
			out[d + "/" + String(k)] = sub[k]
	return out


func _tree_hash(root: String) -> String:
	var tree: Dictionary = _read_tree_hashes(root)
	var keys: Array = tree.keys()
	keys.sort()
	var lines: PackedStringArray = PackedStringArray()
	for k in keys:
		lines.append("%s %s" % [k, tree[k]])
	return "\n".join(lines).sha256_text()


func _read_tree_hashes(root: String) -> Dictionary:
	var out: Dictionary = {}
	for f in DirAccess.get_files_at(root):
		if f.get_extension() == "gd":
			out[root.path_join(f)] = FileAccess.get_sha256(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		out.merge(_read_tree_hashes(root.path_join(d)))
	return out


func _rm_tree(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	for f in DirAccess.get_files_at(root):
		DirAccess.remove_absolute(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		_rm_tree(root.path_join(d))
	DirAccess.remove_absolute(root)


func test_the_boss_pool_and_the_boss1b_levers_are_imported() -> void:
	# SY34 (BOSS1b): data/boss_pool.json is content (campaign_rules.boss_pool), the four levers are in the campaign config with the page's defaults
	var rules: BCampaignRulesData = load("res://content/b/campaign_rules/b_campaign_rules.tres")
	assert_eq(Array(rules.boss_pool), ["boss1"], "the pool of the page")
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
	assert_eq([cc.boss1_camp, cc.retry_wave_add, cc.retry_wave_pct, cc.retry_stack], [1, 1, 125, 0], "boss1Camp 1, retryWaveAdd 1, retryWavePct 125, retryStack 0")
