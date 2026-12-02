extends GutTest
## RV1: the raid view's catch-up with C5 / C6 / G1c: the unit legend (four C5 units, six C6 states with tick counts, numbers from the
## raid config, every line fits the unfolded order), the six state rings wired from the frame letters, a beam colour per weapon from
## the look config (PRISM = Palette.SIGN_RED, every other weapon unchanged), the CHAIN RUNNER / OVERRIDE notices, and no implant
## chips on a raid card (implants are netrun-only at scope2 1).

const FIX := "res://tests/fixtures/b_raid_v51/raids.json"

var K: RaidContent = null
var _start: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	_start = (raids[0] as Dictionary)["start"]


func _lv(c6: int = 1) -> BRaidConfigData:
	var lv: BRaidConfigData = K.cfg.duplicate() as BRaidConfigData
	lv.r_weapon6 = c6
	return lv


func _rows(kinds: Array) -> Array:
	var m: Dictionary = {}
	for kd in kinds:
		m[String(kd)] = 1
	return [{"round": 1, "lanes": {1: m}}]


func test_legend_lists_only_the_c5_kinds_that_come_in_id_order() -> void:
	assert_eq(RaidLegend.kinds_in(_rows(["Z", "T", "A"])), ["A", "Z"] as Array[String])
	assert_eq(RaidLegend.kinds_in(_rows(["T", "B"])), [] as Array[String], "no C5 unit, no units block")
	assert_eq(RaidLegend.kinds_in(_rows(["N", "K", "Z", "A"])), ["A", "K", "N", "Z"] as Array[String])


func test_legend_numbers_are_the_configs() -> void:
	var lv: BRaidConfigData = _lv()
	lv.stealth_r = 5
	lv.swarm_pack = 4
	assert_string_contains(RaidLegend.unit_line("Z", lv), "5", "the rover's reveal range")
	assert_string_contains(RaidLegend.unit_line("N", lv), "4", "the swarm's bodies")
	assert_ne(RaidLegend.unit_line("A", lv), "")
	assert_ne(RaidLegend.unit_line("K", lv), "")
	assert_eq(RaidLegend.unit_line("T", lv), "", "a kind with no legend line")


func test_six_states_carry_their_tick_counts_and_follow_the_lever() -> void:
	var lv: BRaidConfigData = _lv()
	var rows: Array[Dictionary] = RaidLegend.state_rows(lv)
	assert_eq(rows.size(), 6)
	var ticks: Dictionary = {"D": lv.disrupt_ticks, "U": lv.stun_ticks, "L": lv.slow_ticks, "F": lv.frz_ticks, "B": lv.burn_ticks, "C": lv.cor_ticks}
	for r in rows:
		assert_string_contains(String(r["line"]), str(ticks[String(r["letter"])]), "%s names its ticks" % r["letter"])
	assert_true(RaidLegend.states_on(lv))
	assert_false(RaidLegend.states_on(_lv(0)), "no C6 weapons, no states block")
	assert_eq(RaidLegend.line_count(_rows(["A", "Z"]), _lv(0)), 3, "units block only: head and two rows")
	assert_eq(RaidLegend.line_count(_rows(["A", "Z"]), lv), 3 + 7, "units block and the states block")
	assert_eq(RaidLegend.line_count(_rows(["T"]), null), 0, "no config, no legend")


func test_every_legend_line_fits_the_unfolded_order() -> void:
	var look: RaidLook = RaidLook.shared()
	var f: Font = Palette.mono()
	var lines: Array[String] = []
	for kd in RaidLegend.KINDS:
		lines.append(RaidLegend.unit_line(kd, _lv()))
	for r in RaidLegend.state_rows(_lv()):
		lines.append(String(r["line"]))
	var room: float = look.doc_width - look.doc_pad * 2.0 - look.legend_line * look.legend_icon_share * 2.6
	for t in lines:
		assert_lte(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.legend_px).x, room, "'%s' fits" % t)
	assert_gte(look.cap_1080(float(look.legend_px), true), look.min_cap_1080, "the legend's text is 16 px cap too")


func test_the_document_grows_with_the_legend() -> void:
	var o := RaidWorkOrderLook.new()
	o.rows = _rows(["A", "Z"])
	o.size = Vector2(1920, 1080)
	var h0: float = o.doc_rect().size.y
	o.lv = _lv()
	var h1: float = o.doc_rect().size.y
	assert_almost_eq(h1 - h0, o.look.legend_line * 10.0, 0.01, "ten legend lines")
	o.free()


func test_the_six_states_each_have_a_ring_and_a_baked_icon() -> void:
	var look: RaidLook = RaidLook.shared()
	var st: Dictionary = RaidLookMarks.unit_statuses(look, "DULFBC")
	assert_eq((st["pips"] as Array).size(), 0, "no state falls back to a lettered pip")
	var seen: Dictionary = {}
	for s in (st["ring"] as Array):
		seen[String(s)] = true
		assert_true(RaidVehicle.STATUSES.has(String(s)), "%s is a baked status" % s)
	assert_eq(seen.size(), 6, "six distinct rings")
	assert_eq(RaidLookMarks.unit_statuses(look, "HSJ")["pips"], ["J"], "the old jam keeps its pip")
	for pair in RaidLegend.STATES:
		var ring: Array = RaidLookMarks.unit_statuses(look, String(pair[0]))["ring"]
		assert_eq(ring, [String(pair[1])], "%s draws its own ring" % pair[0])


func test_the_live_feed_shows_a_pip_per_state_and_never_red() -> void:
	var look: RaidLook = RaidLook.shared()
	var pips: Array[Dictionary] = RaidLookMarks.status_pips(look, "HDUFLBCJ")
	assert_eq(pips.size(), 6, "the six states, not the old hold or the jam")
	var letters: Array[String] = []
	for p in pips:
		letters.append(String(p["letter"]))
		var c: Color = p["color"]
		assert_false(c.r > 0.9 and c.g < 0.4 and c.b < 0.4, "%s is not a red pip (red is reserved)" % p["letter"])
	assert_eq(letters, ["D", "U", "F", "L", "B", "C"] as Array[String], "the frame's order")
	assert_eq(RaidLookMarks.status_pips(look, "").size(), 0)


func test_the_resolver_frame_letters_reach_the_rings() -> void:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.r_weapon6 = 1
	s.d["corp"] = []
	s.d["waves"][int(s.d["round"]) - 1] = [{"k": "T", "lane": 1}]
	for o in s.d["ops"]:
		o["spot"] = null
	var ev: Variant = RaidRoundResolver.new().run(s, K)
	assert_not_null(ev)
	var look: RaidLook = RaidLook.shared()
	for f in (ev as Dictionary)["frames"]:
		for u in f["units"]:
			var stt: Dictionary = RaidLookMarks.unit_statuses(look, String(u.get("st", "")))
			assert_eq((stt["pips"] as Array).size(), 0, "a letter the resolver emits always has a ring or none (no stray pip)")


func test_only_prism_has_a_beam_colour_and_it_is_the_palette_red() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_eq(look.beam_colors.keys(), ["PRISM"])
	assert_true(Color(look.beam_colors["PRISM"]).is_equal_approx(Palette.SIGN_RED), "PRISM is Palette.SIGN_RED")
	assert_true(RaidLookMarks.beam_color(look, "PRISM", Palette.WHITE_HOT).is_equal_approx(Palette.SIGN_RED))
	for key in ["EMP", "WORMP", "GAUSS", "SONIC", "CRYO", "THERM", "TESLA"]:
		assert_eq(RaidLookMarks.beam_color(look, key, Palette.WHITE_HOT), Palette.WHITE_HOT, "%s beam unchanged" % key)
	assert_eq(RaidLookMarks.beam_color(look, "", Palette.WHITE_HOT), Palette.WHITE_HOT, "a shot with no docked weapon")


func test_the_shooter_cell_names_its_docked_weapon() -> void:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.dock_rule = 1
	var m: BRaidPlaceModel = BRaidPlaceModel.make(s, K)
	assert_eq(RaidLookMarks.weapon_key_at(m, -1), "")
	assert_eq(RaidLookMarks.weapon_key_at(null, 3), "")
	if not m.dock_on():
		pending("the fixture raid has no dock sockets")
		return
	var found: int = 0
	for p in m.pieces():
		if String(p["kind"]) == BRaidPlaceModel.WEAPON and int(p["at"]) >= 0:
			assert_eq(RaidLookMarks.weapon_key_at(m, int(p["at"])), String(p["key"]))
			found += 1
	if found == 0:
		for o in s.d["ops"]:
			for w in o.get("weapons", []):
				if w.get("sock") == null:
					w["sock"] = 7
					assert_eq(RaidLookMarks.weapon_key_at(BRaidPlaceModel.make(s, K), 7), String(w["k"]), "a weapon docked on cell 7")
					return


func test_chain_runner_and_override_are_the_raid_notices() -> void:
	assert_eq(RaidLookMarks.NOTICE_PROCS, [RaidRoundResolver.P_CHAIN_RUNNER, RaidRoundResolver.P_OVERRIDE] as Array[String])


func test_a_raid_card_shows_no_implant_chips_at_scope2() -> void:
	var tc: TakeoverContent = TakeoverContent.shared()
	var all: Array = tc.implants.keys()
	for lvs in [{"scope2": 1, "implantRaid": 1}, {"scope2": 1, "implantRaid": 0}]:
		assert_eq(BImplantRaid.roster_fields(all, tc.with_levers(lvs)), {}, "scope2 1: no implant fields on the raid roster entry %s" % [lvs])
	# the raid view itself draws no implant chip from a roster entry (implants are netrun-only)
	for path in ["res://scripts/ui/raid/b_raid_roster.gd", "res://scripts/ui/raid/b_raid_view.gd", "res://scripts/ui/raid/b_raid_shelf.gd",
			"res://scripts/ui/raid/look/raid_crew_look.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		assert_false(src.contains("ImplantChip") or src.contains("imxI"), "%s draws no implant chips" % path)
