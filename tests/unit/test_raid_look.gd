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


func _rows() -> Array:
	return [{"round": 1, "lanes": {1: {"T": 3, "B": 2}, 2: {"T": 1}}}, {"round": 2, "lanes": {1: {"H": 1}}},
		{"round": 3, "lanes": {2: {"D": 4}}}]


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


func test_work_order_corner_and_rows() -> void:
	var rows: Array = _rows()
	var c: Dictionary = RaidLookMarks.corner(rows, 0)
	assert_eq(int(c["round"]), 1, "at the briefing the corner shows round 1")
	assert_eq(int(c["units"]), 6, "ROUND 1 · 6 (every lane)")
	assert_eq(int(c["next_round"]), 2)
	assert_eq(c["next"], [{"k": "H", "n": 1}] as Array[Dictionary], "the next round's units, printed small")
	c = RaidLookMarks.corner(rows, 3)
	assert_eq(int(c["next_round"]), 0, "the last round has no next")
	assert_eq(RaidLookMarks.round_units(rows[0]), [{"k": "B", "n": 2}, {"k": "T", "n": 4}] as Array[Dictionary], "kinds in id order, lanes summed")
	var d: Array[Dictionary] = RaidLookMarks.doc_rows(rows, 2)
	assert_eq(d.map(func(r: Dictionary) -> String: return String(r["state"])), [RaidLookMarks.ROW_DONE, RaidLookMarks.ROW_NOW, RaidLookMarks.ROW_TO_COME])
	assert_eq((d[0]["lanes"] as Array).map(func(l: Dictionary) -> String: return String(l["lane"])), ["A", "B"], "route letters")
	var units: int = 0
	for r in d:
		units += int(r["units"])
	assert_eq(units, BRaidWorkOrder.unit_count(rows), "the unfolded order shows every unit")


func test_work_order_folds_and_unfolds() -> void:
	var o: RaidWorkOrderLook = autofree(RaidWorkOrderLook.new())
	o.size = Vector2(370, 230)
	o.rows = _rows()
	assert_false(o.open, "folded at rest")
	assert_eq(o.z_index, 0)
	o.open = true
	assert_eq(o.z_index, RaidLook.shared().open_z, "unfolded over the shop")
	assert_gt(o.doc_rect().size.y, o.corner_rect().size.y, "the document is bigger than its corner")
	o.open = false
	assert_eq(o.z_index, 0, "folds back")


func test_strip_cells_and_rounds() -> void:
	assert_eq(RaidLookMarks.core_cells(6, 8), [true, true, true, true, true, true, false, false] as Array[bool])
	assert_eq(RaidLookMarks.round_marks(2, 4), [RaidLookMarks.ROUND_DONE, RaidLookMarks.ROUND_NOW, RaidLookMarks.ROUND_TO_COME,
		RaidLookMarks.ROUND_TO_COME] as Array[String])


func test_roster_is_the_whole_crew() -> void:
	var look: RaidLook = RaidLook.shared()
	var k: RaidContent = RaidContent.shared()
	var crew: Array = []
	for i in 4:
		var o := BOperativeState.new()
		o.id = i + 1
		o.cs = ["KAI", "VEX", "MOTH", "RUNE"][i]
		o.cls = ["GUNNER", "HACKER", "FIXER", "SAPPER"][i]
		o.lv = i + 1
		o.starters = PackedStringArray(["SMG"])
		crew.append(o)
	var s := BRaidState.new()
	# The raid numbers its ops itself (RaidSetup): op 7 is KAI (crew id 1), op 8 is VEX (crew id 2).
	s.d = {"ops": [{"id": 7, "cs": "KAI", "lv": 2, "spot": 5}, {"id": 8, "cs": "VEX", "lv": 1, "spot": null}],
		"wpns": [{"id": 9, "k": "LONG", "st": 2, "hold": 7}, {"id": 3, "k": "SMG", "st": 1, "hold": 7}, {"id": 4, "k": "RAIL", "st": 1, "hold": null},
			{"id": 5, "k": "SMG", "st": 3, "hold": 1}]}
	var r: Array[Dictionary] = RaidLookMarks.roster(crew, s, k, look, {3: "A1"})
	assert_eq(r.size(), crew.size(), "option B: every operative, fielded or not")
	assert_eq(r.map(func(e: Dictionary) -> String: return String(e["state"])), [RaidLookMarks.PLACED, RaidLookMarks.BENCH, RaidLookMarks.AWAY,
		RaidLookMarks.AWAY])
	assert_eq(int(r[0]["lv"]), 2, "the raid's level")
	var g: Array = r[0]["weapons"]
	assert_eq(g.map(func(w: Dictionary) -> String: return String(w["key"])), ["SMG", "LONG"], "held weapons in id order; the armory's not")
	assert_eq(String(g[0]["glyph"]), "raid_smg", "SMG has its glyph")
	assert_eq(String(g[1]["glyph"]), "raid_long", "LONG has its glyph")
	assert_eq(String(g[1]["abbr"]), "LNG", "and keeps its abbreviation")
	assert_eq(RaidLookMarks.weapon_glyph(look, k, "NOPE"), "", "a weapon with no glyph in the set shows its abbreviation")
	assert_eq(RaidLookMarks.weapon_abbr(k, "NOPE"), "NOP")
	assert_eq(int(g[1]["st"]), 2, "stars")
	assert_eq(String(r[2]["site"]), "A1", "an away operative's site, for the red pencil")
	assert_eq((r[3]["weapons"] as Array).size(), 1, "an away operative shows its starters")
	var cl := RaidCrewLook.new()
	cl.show_roster(r)
	assert_eq(cl.roster.size(), crew.size())
	assert_gt(cl.custom_minimum_size.y, look.sticker_size.y, "two rows of stickers")
	cl.free()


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


func test_report_pencil_maps_onto_the_facts() -> void:
	var a: Dictionary = {"grade": BCampaignRaid.GRADE_HELD, "killed": 30, "leaked": 0, "hqDmg": 0, "core": 8, "coreMax": 8}
	var labels: Array = BRaidFacts.rows(a, []).map(func(r: Array) -> String: return String(r[0]))
	var marks: Array[Dictionary] = RaidLookMarks.report_marks(a)
	assert_eq(marks.map(func(m: Dictionary) -> String: return String(m["kind"])), [RaidLookMarks.MARK_CIRCLE, RaidLookMarks.MARK_TICK,
		RaidLookMarks.MARK_HEART_TICK])
	for m in marks:
		assert_true(labels.has(String(m["row"])), "the %s mark sits on a facts row" % m["row"])
	assert_true(RaidLookMarks.held(a), "HELD sticker")
	assert_eq(RaidLookMarks.report_marks({"killed": 0, "leaked": 2, "hqDmg": 3}).size(), 0, "no pencil praise for a bad raid")
	assert_false(RaidLookMarks.held({"grade": "overrun"}))


func test_the_skin_dresses_the_raid_screen() -> void:
	var at: int = int(Golden.raids_of(FILE)[0]["brief"]["at"])
	var r: Dictionary = Golden.replay(FILE, [], at + 1)
	var gs: BCampaignSession = r["session"]
	assert_eq(gs.c.screen, BCampaignState.SCREEN_BRIEF)
	var v := BRaidView.new()
	v.size = BRaidView.REF_SIZE
	add_child_autofree(v)
	v.refresh(gs)
	var sk: RaidLookSkin = v.skin
	assert_not_null(sk, "the view dresses its seams")
	assert_not_null(v.find_child(RaidWorkOrderLook.NODE_NAME, true, false), "WorkOrder")
	assert_true(v.order.look_on, "the placeholder order is off")
	assert_eq(sk.order_look.rows, v.order.rows, "the look shows the seam's rows")
	assert_not_null(v.find_child(RaidStripLook.NODE_NAME, true, false), "RaidStrip")
	assert_eq(sk.strip_look.core_max, v.shown_state().lv.core)
	assert_not_null(v.find_child(RaidBoardLook.NODE_NAME, true, false), "RaidBoard")
	assert_true(v.board.look_on)
	assert_eq(sk.crew_look.roster.size(), gs.c.crew.size(), "CREW: the full roster")
	var fielded: Array = sk.crew_look.roster.filter(func(e: Dictionary) -> bool: return String(e["state"]) != RaidLookMarks.AWAY)
	var got: Array = fielded.map(func(e: Dictionary) -> String: return String(e["cs"]))
	var want: Array = (v.shown_state().d["ops"] as Array).map(func(o: Dictionary) -> String: return String(o["cs"]))
	got.sort()
	want.sort()
	assert_eq(got, want, "the raid's ops are the fielded stickers")
	assert_eq(sk.board_look.beacons().size(), v.model.posts().filter(func(p: Dictionary) -> bool: return int(p["cell"]) >= 0).size(),
		"a beacon per post")
	# Tab unfolds the order and keeps it unfolded across a rebuild; release folds it.
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	v._input(tab)
	assert_true(sk.order_look.open, "Tab held: unfolded")
	v.refresh(gs)
	assert_true(sk.order_look.open, "still unfolded after a rebuild")
	tab.pressed = false
	v._input(tab)
	assert_false(sk.order_look.open, "released: folded")
	# One pencil layer, kept across rebuilds.
	var host: Control = sk.pencil_host
	v.refresh(gs)
	assert_eq(sk.pencil_host, host, "the pencil layer stays")
	assert_eq(v.get_children().filter(func(n: Node) -> bool: return n.name == RaidLookSkin.PENCIL_NAME).size(), 1)
	sk.flush()
	# Deploy, send the first round: the playback frames draw as v4 units.
	assert_true(bool(gs.move(String(v.buttons["Primary"].get_meta("move")))["ok"]), "DEPLOY")
	v.refresh(gs)
	assert_true(bool(gs.move("round")["ok"]), "SEND IT")
	v.refresh(gs)
	assert_eq(v.step(), BRaidView.STEP_PLAYBACK)
	var frames: Array = gs.c.rev["frames"]
	for t in frames.size():
		v.set_tick(t)
		var shown: Array[Dictionary] = sk.board_look.units()
		assert_eq(shown.size(), (frames[t]["units"] as Array).size(), "tick %d: every unit drawn" % t)
		for u in shown:
			assert_eq(String(u["type"]), RaidLookMarks.unit_type(sk.look, String(u["k"])))
		sk.flush()
	assert_eq(sk.tally(), RaidLookMarks.kill_tally(gs.c.rev, int(frames[frames.size() - 1]["t"])), "the roster's tallies at the last tick")


## A-219: the execute tokens carry the right meaning by default (nothing leans on an override): the foe's lane chip and
## badge in HARM, our device plates and device event pops neutral (never the foe's HARM nor the net's cyan), a broken
## barricade a loss in HARM, and no spot grade (warm pool) on execute. RaidLook names the plan step itself (so a `-s`
## tool loading it never compiles the view and the autoloads it names) and it is the view's.
func test_execute_tokens_default_to_their_meaning() -> void:
	var look: RaidLook = RaidLook.shared()
	var nl: RaidNoirStageLook = RaidNoirStageLook.shared()
	assert_eq(look.lane_chip_edge, Palette.HARM, "the foe's lane chip edge")
	assert_eq(look.lane_chip_letter, Palette.HARM, "the foe's lane chip letter")
	assert_eq(nl.lane_badge_ink, Palette.HARM, "the foe's lane badge")
	for c: Color in [nl.device_tag_ink, nl.event_pop_ink]:
		assert_ne(c, Palette.HARM, "ours is never the foe's ink")
		assert_ne(c, Palette.NOIR_NODE_CYAN, "ours is a neutral chip, not the net's cyan")
	assert_eq(nl.event_pop_loss_ink, Palette.HARM, "a broken barricade is a loss")
	assert_false(look.raid_grade_execute_on, "no spot grade (warm pool) on execute")
	assert_eq(RaidLook.STEP_PLAN, BRaidView.STEP_PLAN, "RaidLook's plan step is the view's")


## A-220: our crew posts (shield and plate) and the HELD verdict default to PROTECT, and the feed draws none of its own
## marks in the noir stage's node cyan.
func test_posts_and_held_verdict_are_protect() -> void:
	var nl: RaidNoirStageLook = RaidNoirStageLook.shared()
	assert_eq(nl.feed_post_ink, Palette.PROTECT, "the crew post shield / plate")
	assert_eq(nl.verdict_held_ink, Palette.PROTECT, "the HELD verdict")
	assert_eq(nl.post_ink, Palette.PROTECT, "the crew post on the planning board (A-220b)")
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/raid/noir/raid_feed_layer.gd")
	assert_false(src.contains("NOIR_NODE_CYAN"), "raid_feed_layer names no noir node cyan (its inks are look tokens)")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
