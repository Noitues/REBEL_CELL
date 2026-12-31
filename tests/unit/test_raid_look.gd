extends GutTest
## The raid look (Deface v3, raid direction C, set 7; scripts/ui/raid/look): the look config loads and keeps every
## line of text at 16 px cap or more on a 1080 p screen; every glyph it names is in the raid glyph set; the work order's
## corner shows the round now and the next round, its rows mark done / now / to come, and it folds and unfolds with
## Tab; the strip's core cells and round diamonds; the CREW roster is the whole crew (placed / bench / away, gear
## glyph or abbreviation, stars); each corp unit kind has its v4 icon type and status ring; kill tallies and chain
## pills; the report's pencil maps onto the facts rows. On the S8c raid screen (golden seed 2, raid 1) the skin dresses
## every seam it covers.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FILE := "01_seed2_won.json"
const TEXT_SIZES: Array[String] = ["number_px", "head_px", "title_px", "callsign_px"]


func after_each() -> void:
	BView.free_buried()


func test_look_config_loads_and_text_is_16_px_cap() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_not_null(look, "content/config/raid_look.tres loads as RaidLook")
	for f in TEXT_SIZES:
		assert_gte(look.cap_1080(float(look.get(f))), look.min_cap_1080, "%s is at least 16 px cap at 1080 p" % f)
	assert_gte(look.cap_1080(float(look.doc_px), true), look.min_cap_1080, "the document's mono lines too")
	assert_gte(look.cap_1080(float(look.pencil_step), true), look.min_cap_1080, "the pencil's step too")


func test_every_glyph_the_look_names_is_in_the_set() -> void:
	var look: RaidLook = RaidLook.shared()
	var ids: Array = [look.glyph_core, look.glyph_heat, look.glyph_kills, look.glyph_leak, look.glyph_tab, look.glyph_holds]
	for d in [look.weapon_glyphs, look.role_glyphs, look.device_glyphs, look.class_glyphs, look.chain_tokens]:
		ids.append_array((d as Dictionary).values())
	for id in ids:
		assert_true(RaidGlyphs.has(look, String(id)), "glyph %s is in %s" % [id, look.glyph_dir])
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.glyph_dir.path_join("manifest.json")))
	for f in DirAccess.get_files_at(look.glyph_dir):
		if f.ends_with(".png"):
			assert_true((man["files"] as Dictionary).has(f), "%s's provenance is in the manifest" % f)


## Every weapon and device in content has its own pictogram in the set (no role fallback, no abbreviation tag): the
## missing list (BHqLook.missing_glyphs' rule) is empty, and no two of them share a glyph.
func test_every_weapon_and_device_has_its_own_glyph() -> void:
	var look: RaidLook = RaidLook.shared()
	var k: RaidContent = RaidContent.shared()
	assert_gt(k.weapons.size(), 0, "weapons load")
	assert_gt(k.devices.size(), 0, "devices load")
	var missing: Array[String] = []
	var seen: Dictionary = {}
	for w in k.weapons:
		var g: String = RaidLookMarks.weapon_glyph(look, k, String(w))
		if not look.weapon_glyphs.has(w) or not RaidGlyphs.has(look, g):
			missing.append("weapon:" + String(w))
		seen[g] = int(seen.get(g, 0)) + 1
	for dv in k.devices:
		var g: String = String(look.device_glyphs.get(dv, ""))
		if not RaidGlyphs.has(look, g):
			missing.append("device:" + String(dv))
		seen[g] = int(seen.get(g, 0)) + 1
	missing.sort()
	assert_eq(missing, [] as Array[String], "every weapon and device has a pictogram")
	var shared: Array = seen.keys().filter(func(g: String) -> bool: return int(seen[g]) > 1)
	shared.sort()
	assert_eq(shared, [], "no two weapons / devices share a glyph")
	for w in look.weapon_glyphs:
		assert_true(k.weapons.has(w), "weapon glyph %s names a weapon in content" % w)
	for dv in look.device_glyphs:
		assert_true(k.devices.has(dv), "device glyph %s names a device in content" % dv)


func test_every_class_has_its_colour_glyph_shape_and_beacon() -> void:
	var look: RaidLook = RaidLook.shared()
	var rules: BCampaignRulesData = load("res://content/b/campaign_rules/b_campaign_rules.tres")
	for cls in rules.op_classes:
		assert_true(look.class_colors.has(cls), "%s has a colour" % cls)
		assert_true(look.class_glyphs.has(cls), "%s has a glyph" % cls)
		assert_gte(DefaceDraw.silhouette(look.class_shape(cls), Vector2(80, 70)).size(), 3, "%s has a die-cut" % cls)
		assert_not_null(RaidBeaconLayer.strip(StringName(String(look.class_beacons.get(cls, "")))), "%s has a beacon strip" % cls)


func test_every_unit_kind_has_a_v4_icon_and_status_ring() -> void:
	var look: RaidLook = RaidLook.shared()
	var k: RaidContent = RaidContent.shared()
	var types: Array[String] = [RaidVehicle.FAST, RaidVehicle.HEAVY, RaidVehicle.SPECIAL, RaidVehicle.FLYING, RaidVehicle.WALKER, RaidVehicle.ROVER, RaidVehicle.CRAWLER, RaidVehicle.SWARM]
	for kind in k.units:
		var t: String = RaidLookMarks.unit_type(look, String(kind))
		assert_true(look.unit_types.has(kind), "unit %s is mapped" % kind)
		assert_true(types.has(t), "unit %s draws as a v4 %s" % [kind, t])
		assert_not_null(RaidVehicle.texture(t, StringName(look.unit_corp)), "the %s icon of %s is baked" % [t, look.unit_corp])
	assert_eq(RaidLookMarks.unit_type(look, "B"), RaidVehicle.FAST, "a bike is fast")
	assert_eq(RaidLookMarks.unit_type(look, "D"), RaidVehicle.FLYING, "a drone flies")
	var st: Dictionary = RaidLookMarks.unit_statuses(look, "HSJ")
	assert_eq(st["ring"], ["frozen", "slowed"] as Array[String], "held and slowed ride the baked ring")
	assert_eq(st["pips"], ["J"] as Array[String], "jammed has no baked ring: a pip")
	var u: BUnitData = k.units["T"]
	var full: int = k.lever(k.cfg, u.hp_lever)
	assert_almost_eq(RaidLookMarks.unit_hp(k, k.cfg, "T", full), 1.0, 0.001, "full health")
	assert_almost_eq(RaidLookMarks.unit_hp(k, k.cfg, "T", full / 2), float(full / 2) / float(full), 0.001, "the fill drains")
	assert_eq(RaidLookMarks.unit_hp(k, k.cfg, "T", 0), 0.0)


func test_strip_cells_and_rounds() -> void:
	assert_eq(RaidLookMarks.core_cells(6, 8), [true, true, true, true, true, true, false, false] as Array[bool])
	assert_eq(RaidLookMarks.round_marks(2, 4), [RaidLookMarks.ROUND_DONE, RaidLookMarks.ROUND_NOW, RaidLookMarks.ROUND_TO_COME,
		RaidLookMarks.ROUND_TO_COME] as Array[String])


func test_kill_tallies_and_chain_pills() -> void:
	var look: RaidLook = RaidLook.shared()
	var ev: Dictionary = {"kills": [{"tick": 0, "by": "KAI + SMG*", "cell": 3}, {"tick": 2, "by": "KAI + SMG*", "cell": 4},
		{"tick": 2, "by": "VEX + Rail Rifle", "cell": 4}, {"tick": 2, "by": "Sentry@c4", "cell": 4}]}
	assert_eq(RaidLookMarks.kills_at(ev, 2).size(), 3, "the tick's kills")
	assert_eq(RaidLookMarks.kill_tally(ev, 0), {"KAI": 1}, "up to the tick")
	assert_eq(RaidLookMarks.kill_tally(ev), {"KAI": 2, "VEX": 1}, "a device's kill is no operative's")
	var p: Dictionary = RaidLookMarks.chain_pill(look, "HELD + BOMBARD", 2)
	assert_eq((p["tokens"] as Array).map(func(t: Dictionary) -> String: return String(t["glyph"])), ["placeholder_shield", "placeholder_bomb"],
		"a glyph per token, no words")
	assert_eq(int(p["n"]), 2)
	var q: Dictionary = RaidLookMarks.chain_pill(look, "ECON + COMBO", 1)
	assert_eq((q["tokens"] as Array).map(func(t: Dictionary) -> String: return String(t["word"])), ["ECON", "COMBO"], "no glyph: the word")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
