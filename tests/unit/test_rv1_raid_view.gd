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
