extends GutTest
## Art lane B batch 4 (B-107 raid plates a-f, A-159): the raid route's stop marks (RaidStopMarks: TARGET / THEN / END
## rings by state, FELL / HELD, "route called off", the lost sites) and the crew states (RaidCrewStates: HERE / HELPS /
## AT HQ / OFF / FELL BACK / DEFENDS, +XP / LEVEL UP, salvage kept) as pure data, their screen-space geometry under
## the raid camera, the layer's stamp landing (MotionSkip lands it) and RaidCrewLook's seams (crew_rect's sticker box).

const EPS := 0.001

var _cfg: CityConfig = null


func before_all() -> void:
	_cfg = CityView3D.CONFIG


func after_each() -> void:
	Motion.force_live = false


func _banner(stop: int, fell: Array) -> Dictionary:
	return {"stop": stop, "of": 3, "stops": ["D4", "A3", "HQ"], "fell": fell, "hq_stop": stop == 3}


func _states(st: Array) -> Array:
	return st.map(func(s: Dictionary) -> String: return String(s["state"]))


func test_every_word_is_at_least_the_looks_cap() -> void:
	var look: RaidLook = RaidLook.shared()
	for f in ["stop_chip_px", "crew_state_px", "level_up_px"]:
		assert_gte(look.cap_1080(float(look.get(f))), look.min_cap_1080, "%s is at least 16 px cap at 1080 p" % f)
	for f in ["map_pencil_px", "salvage_px"]:
		assert_gte(look.cap_1080(float(look.get(f)), true), look.min_cap_1080, "%s (pencil) too" % f)
	for s in RaidCrewStates.ALL:
		assert_true(look.crew_state_fills.has(s) and look.crew_state_inks.has(s), "state %s has its chip colours" % s)


# ---------------------------------------------------------------- stops and legs

func test_roles_follow_the_route_target_then_end() -> void:
	var st: Array[Dictionary] = RaidStopMarks.stops(_banner(1, []), "brief", false)
	assert_eq(st.map(func(s: Dictionary) -> String: return String(s["role"])), [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END])
	assert_eq(_states(st), [RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], "raid_a: TARGET current, THEN to come, END our HQ")
	assert_true(bool(st[2]["hq"]), "the last stop is our HQ")
	assert_eq(st.map(func(s: Dictionary) -> String: return RaidStopMarks.label(s)), ["target", "then", "end"], "labels by role")


func test_a_fallen_stop_is_struck_and_the_raid_moves_on() -> void:
	var st: Array[Dictionary] = RaidStopMarks.stops(_banner(2, ["D4"]), "brief", false)
	assert_eq(_states(st), [RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.HQ_END], "raid_d: D4 FELL, A3 fought now")
	assert_eq(RaidStopMarks.label(st[0]), RaidStopMarks.FELL, "the FELL sticker replaces TARGET")
	assert_eq(RaidStopMarks.label(st[1]), "then", "the stop fought now keeps its role's label (the plate's THEN)")
	st = RaidStopMarks.stops(_banner(3, ["D4", "A3"]), "plan", false)
	assert_eq(_states(st), [RaidStopMarks.FELL, RaidStopMarks.FELL, RaidStopMarks.CUR], "raid_e: both struck, the HQ fought")


func test_a_hold_calls_the_rest_of_the_route_off() -> void:
	var st: Array[Dictionary] = RaidStopMarks.stops(_banner(1, []), "after", true)
	assert_eq(_states(st), [RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF, RaidStopMarks.CALLED_OFF], "raid_f held: D4 HELD, the rest called off")
	assert_eq(RaidStopMarks.label(st[0]), RaidStopMarks.HELD)
	var lg: Array[Dictionary] = RaidStopMarks.legs(st)
	assert_eq(lg.size(), 2, "one leg per pair of stops")
	assert_true(bool(lg[0]["off"]) and bool(lg[1]["off"]), "every leg past the hold greys")
	var lg2: Array[Dictionary] = RaidStopMarks.legs(RaidStopMarks.stops(_banner(1, []), "brief", false))
	assert_false(bool(lg2[0]["off"]) or bool(lg2[1]["off"]), "no hold: the route stands")


func test_a_lost_raid_marks_the_corps_sites_taken() -> void:
	var a: Dictionary = {"fell": ["D4", "A3"], "taken": null, "retaken": null}
	var st: Array[Dictionary] = RaidStopMarks.stops(_banner(3, ["D4", "A3"]), "after", false, RaidStopMarks.lost_of(a))
	assert_eq(_states(st), [RaidStopMarks.TAKEN, RaidStopMarks.TAKEN, RaidStopMarks.HQ_END], "raid_f lost: both sites taken, our HQ stays ours")
	assert_eq(RaidStopMarks.label(st[0]), RaidStopMarks.FELL, "a taken site reads FELL")
	assert_eq(RaidStopMarks.lost_of({"fell": ["D4"], "taken": "B2", "retaken": "D4"}), ["D4", "B2"], "each lost site once, fallen first")


# ---------------------------------------------------------------- on screen

func _cam() -> CityIsoCamera:
	var cam := CityIsoCamera.for_view(_cfg, BRaidStage.VIEW, Vector2(640, 480))
	cam.target = CityIsoCamera.lot_to_world(_cfg, Vector2(100, 100))
	return cam


## B-108: the city's stop seam maps its camera's px onto the host's picture rect (offset and stretch), floats the stop
## at the B-106 rings' height over the city's ground, and projects a route the same way.
func test_the_city_stop_seam_projects_onto_its_picture() -> void:
	var cam := _cam()
	var ground := func(_lot: Vector2) -> float: return 3.0
	var pic := Rect2(Vector2(250, 10), cam.viewport * 2.0)
	var seam := CityStopSeam.make(_cfg, cam, ground, pic)
	assert_eq(seam.px_scale(), Vector2(2, 2), "the picture is drawn at twice the city's viewport")
	var cell := Rect2i(98, 98, 4, 4)
	var lift: float = CityStopSeam.stop_lift(_cfg)
	assert_eq(lift, _cfg.zr_mm_lift_bu + _cfg.zr_mm_stop_float_bu + _cfg.zr_mm_over_lift_bu, "the B-106 stop rings' float")
	var raw: Vector2 = cam.project(CityIsoCamera.lot_to_world(_cfg, Vector2(100, 100), 3.0 + lift))
	assert_almost_eq(seam.stop_pos(cell).distance_to(pic.position + raw * 2.0), 0.0, EPS, "the cell's centre, floated, projected, on the picture")
	var r: PackedVector2Array = seam.route(PackedVector2Array([Vector2(100, 100), Vector2(104, 100)]))
	assert_eq(r.size(), 2)
	assert_almost_eq(r[0].distance_to(seam.stop_pos(cell)), 0.0, EPS, "the route floats as the stops do")
	assert_eq(seam.to_host(Vector2.INF), Vector2.INF, "unseen stays unseen")
	assert_almost_eq(seam.bpp(), cam.ortho / pic.size.x, EPS)


func test_a_ring_sits_on_its_building_over_the_roofs() -> void:
	var cam := _cam()
	var cell := Rect2i(98, 98, 4, 4)
	var off := Vector2(250, 0)
	var lift: float = 12.0
	var ground := func(_lot: Vector2) -> float: return 3.0
	var m: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, ground, lift, 0.5, RaidStopMarks.TARGET, RaidStopMarks.CUR, off)
	var want: Vector2 = cam.project(CityIsoCamera.lot_to_world(_cfg, Vector2(100, 100), 3.0 + lift)) - off
	assert_almost_eq(Vector2(m["c"]).distance_to(want), 0.0, EPS, "the ring's centre: the building's centre, lifted, projected, less the offset")
	assert_eq((m["parts"] as Array).size(), 5, "TARGET: the ring and four crosshair hairs")
	assert_gt(float(m["r_px"]), 0.0, "a ring with a screen radius")
	var lo: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.TARGET, RaidStopMarks.CUR, off)
	assert_lt(Vector2(m["c"]).y, Vector2(lo["c"]).y, "lifted over the ground: higher on screen")


func test_ring_kinds_per_state() -> void:
	var cam := _cam()
	var cell := Rect2i(98, 98, 4, 4)
	var then_next: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.THEN, RaidStopMarks.NEXT, Vector2.ZERO)
	assert_gt((then_next["parts"] as Array).size(), 5, "THEN to come: a dashed ring")
	var end: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.END, RaidStopMarks.HQ_END, Vector2.ZERO)
	assert_eq((end["parts"] as Array).size(), 1, "END: one plain ring")
	var fell: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.TARGET, RaidStopMarks.FELL, Vector2.ZERO)
	assert_eq((fell["parts"] as Array).size(), 7, "FELL: the crosshair struck with an X")
	var held: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.TARGET, RaidStopMarks.HELD, Vector2.ZERO)
	assert_eq((held["parts"] as Array).size(), 1, "HELD: a plain ring (the layer adds the tick)")
	var now_then: Dictionary = RaidStopMarks.project_stop(_cfg, cam, cell, Callable(), 0.0, 0.5, RaidStopMarks.THEN, RaidStopMarks.CUR, Vector2.ZERO)
	assert_eq((now_then["parts"] as Array).size(), 5, "the stop fought now is a crosshair whatever its role (raid_d's A3)")
	var bpp: float = 100.0  # so far out the minimum rules both
	var tiny: Dictionary = RaidStopMarks.project_stop(_cfg, cam, Rect2i(100, 100, 1, 1), Callable(), 0.0, bpp, RaidStopMarks.END, RaidStopMarks.HQ_END, Vector2.ZERO)
	var two: Dictionary = RaidStopMarks.project_stop(_cfg, cam, Rect2i(100, 100, 2, 2), Callable(), 0.0, bpp, RaidStopMarks.END, RaidStopMarks.HQ_END, Vector2.ZERO)
	assert_almost_eq(float(tiny["r_px"]), float(two["r_px"]), EPS, "a small stop keeps the map's minimum ring (zr_mm_ring_min_px)")
	assert_gt(float(two["r_px"]), float(end["r_px"]), "the minimum is in screen px: wider than a 4-lot ring at the near framing")


func test_route_dots_are_evenly_spaced_with_their_heading() -> void:
	var d: Array[Dictionary] = RaidStopMarks.dots(PackedVector2Array([Vector2.ZERO, Vector2(30, 0), Vector2(30, 25)]), 10.0)
	assert_eq(d.size(), 6, "55 px at 10 px: the start and five more")
	assert_true(Vector2(d[4]["p"]).is_equal_approx(Vector2(30, 10)), "spacing carries round the corner")
	assert_true(Vector2(d[0]["d"]).is_equal_approx(Vector2.RIGHT) and Vector2(d[5]["d"]).is_equal_approx(Vector2.DOWN), "each dot knows its heading")
	assert_eq(RaidStopMarks.dots(PackedVector2Array([Vector2.ZERO]), 10.0).size(), 0, "one point: no route")


func test_an_off_board_stop_pins_to_the_edge() -> void:
	var r := Rect2(250, 0, 660, 600)
	var inside: Dictionary = RaidStopMarks.clamp_in(Vector2(500, 300), r, 30.0)
	assert_false(bool(inside["moved"]), "on the board: stays")
	var out: Dictionary = RaidStopMarks.clamp_in(Vector2(-400, 300), r, 30.0)
	assert_true(bool(out["moved"]))
	assert_true(Vector2(out["p"]).is_equal_approx(Vector2(280, 300)), "pinned inside the left edge")
	assert_true(r.has_point(RaidStopMarks.clamp_in(Vector2.INF, r, 30.0)["p"]), "not projected: the board's middle")


func test_a_stop_station_is_its_site_or_our_hq() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(7)
	var s: Dictionary = gs.c.sites[0]
	assert_eq(RaidStopMarks.station(gs.c, String(s["id"])), [int(s["col"]), int(s["row"])])
	assert_eq(RaidStopMarks.station(gs.c, RaidRoute.HQ), [0, gs.c.our_row])
	assert_eq(RaidStopMarks.station(gs.c, "Z9"), [], "no such site")


# ---------------------------------------------------------------- the layer's stamp

func test_the_stamp_lands_and_motion_skip_lands_it_at_once() -> void:
	var layer := RaidStopMarksLayer.new()
	add_child_autofree(layer)
	assert_true(layer.is_in_group(MotionSkip.GROUP), "the layer joins MotionSkip's group")
	Motion.force_live = true
	if Settings.reduce_effects:
		Motion.force_live = false
	layer.land_in()
	if Motion.live(layer.look.stop_land_motion):
		assert_true(layer.motion_running(), "the stamp lands over the entry's time")
		assert_lt(layer.land, 1.0, "not landed yet")
	layer.complete_motion()
	assert_false(layer.motion_running(), "MotionSkip: nothing runs")
	assert_eq(layer.land, 1.0, "MotionSkip: the stamp at rest")
	Motion.force_live = false
	layer.land_in()
	assert_eq(layer.land, 1.0, "motion off: at rest at once")
	assert_eq(layer.anchor(0), Vector2.INF, "no stop: INF")


# ---------------------------------------------------------------- crew states

func test_crew_state_per_roster_entry() -> void:
	var fell: Array = ["D4"]
	assert_eq(RaidCrewStates.of_entry({"kind": "site", "site": "A3"}, fell), RaidCrewStates.HERE)
	assert_eq(RaidCrewStates.of_entry({"kind": "support", "site": "A3", "from": "A2"}, fell), RaidCrewStates.HELPS)
	assert_eq(RaidCrewStates.of_entry({"kind": "hq"}, fell), RaidCrewStates.DEFENDS)
	assert_eq(RaidCrewStates.of_entry({"kind": "out", "at": "HQ"}, fell), RaidCrewStates.AT_HQ)
	assert_eq(RaidCrewStates.of_entry({"kind": "out", "at": "D4"}, fell), RaidCrewStates.FELL_BACK, "stationed at a stop the raid took")
	assert_eq(RaidCrewStates.of_entry({"kind": "out", "at": "B2"}, fell), RaidCrewStates.OFF)
	assert_eq(RaidCrewStates.of_entry({"kind": "away"}, fell), RaidCrewStates.OFF)
	assert_eq(RaidCrewStates.of_entry({}, fell), RaidCrewStates.OFF, "not in the roster")


func test_crew_states_during_a_raid() -> void:
	var where: Dictionary = {"1": {"kind": "site"}, "2": {"kind": "support"}, "3": {"kind": "out", "at": "HQ"}, "4": {"kind": "out", "at": "C1"}}
	var got: Dictionary = RaidCrewStates.during([1, 2, 3, 4], where, [])
	assert_eq(got, {1: RaidCrewStates.HERE, 2: RaidCrewStates.HELPS, 3: RaidCrewStates.AT_HQ, 4: RaidCrewStates.OFF}, "raid_a's HERE / HELPS / AT HQ / OFF")
	got = RaidCrewStates.during([1, 2, 3, 4], where, ["C1"])
	assert_eq(got[4], RaidCrewStates.FELL_BACK, "stationed at a site in rctx.fell: FELL BACK, derived in the view")


func test_crew_states_on_the_result() -> void:
	var crew: Array = [{"id": 1, "cs": "Ursa", "station": "C1"}, {"id": 2, "cs": "Mako", "station": "A2"}, {"id": 3, "cs": "Ozzy", "station": "HQ"},
		{"id": 4, "cs": "Nyx", "station": "HQ"}]
	var lost: Dictionary = {"grade": "overrun", "fell": ["A3", "C1"], "stops": [{"kind": "site"}, {"kind": "site"}, {"kind": "hq"}],
		"crewStats": [{"k": "Ozzy", "up": 1}, {"k": "Nyx", "up": 1}]}
	var fell: Array = ["A3", "C1"]
	assert_eq(RaidCrewStates.after(lost, crew, "", {}, fell), {1: RaidCrewStates.FELL_BACK, 2: RaidCrewStates.OFF, 3: RaidCrewStates.DEFENDS,
		4: RaidCrewStates.DEFENDS}, "raid_f lost: the HQ crew DEFENDS, the fallen site's defender FELL BACK, the rest OFF")
	assert_eq(RaidCrewStates.after(lost, crew, "Mako", {}, fell)[2], RaidCrewStates.OFF, "the operative away is OFF")
	crew[0]["station"] = "HQ"
	assert_eq(RaidCrewStates.after(lost, crew, "", {}, fell)[1], RaidCrewStates.AT_HQ,
		"once its station is home (stnAfterRaid) and it did not fight the last stop: AT HQ (no inference)")
	var held: Dictionary = {"grade": BCampaignRaid.GRADE_HELD, "fell": [], "stops": [{"kind": "site"}], "crewStats": [{"k": "Mako"}, {"k": "Ozzy"}]}
	var where: Dictionary = {"1": {"kind": "out", "at": "HQ"}, "2": {"kind": "site"}, "3": {"kind": "support"}, "4": {"kind": "out", "at": "B1"}}
	crew[3]["station"] = "B1"
	assert_eq(RaidCrewStates.after(held, crew, "", where, []), {1: RaidCrewStates.AT_HQ, 2: RaidCrewStates.HERE, 3: RaidCrewStates.HELPS, 4: RaidCrewStates.OFF},
		"raid_f held: who fought HERE / HELPS, the rest AT HQ / OFF")


func test_level_up_and_salvage_from_the_record() -> void:
	var a: Dictionary = {"crewStats": [{"k": "Mako", "cls": "GUNNER", "kills": 4, "lv": 3, "up": 1}, {"k": "Nyx", "cls": "FIXER", "kills": 0, "lv": 2, "up": 0}]}
	assert_eq(RaidCrewStates.levels_up(a, "Mako"), 1, "LEVEL UP: crewStats up > 0")
	assert_eq(RaidCrewStates.levels_up(a, "Nyx"), 0, "no level gained: no chip")
	assert_eq(RaidCrewStates.levels_up(a, "Ursa"), 0, "did not fight: no chip")
	var op := BOperativeState.new()
	op.cs = "Mako"
	op.keep = [{"k": "RAIL", "st": 2}]
	var op2 := BOperativeState.new()
	op2.cs = "Nyx"
	assert_eq(RaidCrewStates.salvage(a, [op, op2]), [{"cs": "Mako", "k": "RAIL", "st": 2}] as Array[Dictionary], "the kept weapons")
	assert_eq(RaidCrewStates.salvage({}, [op]).size(), 0, "no record: no salvage")


func test_the_crew_look_draws_states_and_answers_crew_rect() -> void:
	var cl := RaidCrewLook.new()
	add_child_autofree(cl)
	var roster: Array[Dictionary] = []
	for i in 4:
		roster.append({"id": i + 1, "cs": "OP%d" % i, "cls": "", "lv": 1, "state": RaidLookMarks.BENCH, "cell": -1, "site": "",
			"weapons": [] as Array[Dictionary]})
	cl.show_roster(roster)
	var h0: float = cl.custom_minimum_size.y
	var r0: Rect2 = cl.sticker_rect(cl.index_of(3))
	cl.show_states({1: RaidCrewStates.HERE, 2: RaidCrewStates.HELPS, 3: RaidCrewStates.FELL_BACK, 4: RaidCrewStates.OFF}, {1: 1})
	assert_eq(cl.state_word(0), tr("HERE"))
	assert_eq(cl.state_word(2), tr("FELL BACK"))
	assert_true(cl.is_grey(2) and cl.is_grey(3), "FELL BACK and OFF are grey vinyl")
	assert_false(cl.is_grey(0) or cl.is_grey(1))
	assert_gt(cl.state_chip_size(0).x, 0.0)
	assert_almost_eq(cl.sticker_rect(cl.index_of(3)).position.y - r0.position.y, cl.look.result_band_px * 2.0, EPS,
		"LEVEL UP takes a band over each row (the second row moves down by two)")
	assert_almost_eq(cl.custom_minimum_size.y - h0, cl.look.result_band_px * 2.0, EPS, "and the roster grows by them")
	assert_eq(cl.index_of(99), -1)
	for i in roster.size():
		assert_true(Rect2(Vector2.ZERO, cl.custom_minimum_size).encloses(cl.sticker_rect(i)), "sticker %d inside the roster" % i)
