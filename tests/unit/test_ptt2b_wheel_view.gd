extends GutTest
## PTT2b (designer 2026-11-29): the talent wheel on screen. Its hit geometry is the rules' geometry (every segment is found at its middle, every
## seam the rules report has a line to draw); a level-up is picked on the wheel (a signature goes on the core, a sheet's three stickers are
## laid one by one and the seams of the finished wheel show before CONFIRM; the move sent is the one the rules accept); at HQ a sticker is
## dragged onto another segment (the core stays put, nothing moves while an offer waits); every sticker carries its ARCHIVE look-up tag.

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _rec(cls: String = "GUNNER") -> Dictionary:
	return {"id": 1, "cs": "T-1", "cls": cls, "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}


func _syn_wheel() -> Dictionary:
	var w: Dictionary = TalentWheel.empty()
	w["core"] = "W_DEADSHOT"
	w["seg"][0] = "SCOPE"
	w["seg"][1] = "W_TRACER"
	w["seg"][2] = "SIGNAL"
	return w


func _host() -> Control:
	var h := Control.new()
	h.size = Vector2(1280.0, 720.0)
	add_child_autofree(h)
	return h


func _view(rec: Dictionary, mode: TalentWheelView.Mode) -> TalentWheelView:
	var v := TalentWheelView.new()
	v.size = Vector2(520.0, 560.0)
	add_child_autofree(v)
	v.setup(K, rec, mode)
	return v


func test_the_hit_geometry_finds_every_segment_and_every_seam_has_a_line() -> void:
	var n: int = TalentWheel.cfg().segments()
	for c in n:
		var ri: Vector2i = TalentWheelGeom.ring_idx(c)
		var mid: float = deg_to_rad(TalentWheelGeom.mid_deg(ri.x, ri.y))
		var r: float = (TalentWheelGeom.RING_R0[ri.x] + TalentWheelGeom.RING_R1[ri.x]) * 0.5
		assert_eq(TalentWheelGeom.cell_at(Vector2(sin(mid), -cos(mid)) * r), c, "the middle of segment %d is segment %d" % [c, c])
	assert_eq(TalentWheelGeom.cell_at(Vector2.ZERO), TalentWheel.CORE)
	assert_eq(TalentWheelGeom.cell_at(Vector2(0.0, -1000.0)), TalentWheelGeom.NONE, "outside the wheel is nothing")
	for a in range(-1, n):
		for b in TalentWheel.touches(a):
			assert_gte(TalentWheelGeom.seam(Vector2.ZERO, 1.0, a, b).size(), 2, "cells %d and %d touch: a seam line" % [a, b])


func test_the_view_draws_the_seams_the_rules_report() -> void:
	var rec: Dictionary = _rec()
	rec["wheel"] = _syn_wheel()
	var v: TalentWheelView = _view(rec, TalentWheelView.Mode.VIEW)
	assert_eq(v.seams(), TalentWheel.synergies(rec["wheel"], K), "the one function")
	assert_gte(v.seams().size(), 2, "the sample wheel holds two synergies")


func test_a_signature_is_picked_on_the_core_and_a_sheet_is_placed_with_a_seam_preview() -> void:
	var rec: Dictionary = _rec()
	rec["offers"] = [[{"k": "W_DEADSHOT", "core": true}, {"k": "W_WRECK", "core": true}]]
	var p: TalentPickPanel = TalentPickPanel.new().setup(K, rec)
	_host().add_child(p)
	assert_eq(p.choice, 0, "the first entry is chosen")
	assert_eq(p.move_text(), "talent:1@0", "a signature needs no placement")
	p.select(1)
	assert_eq(p.move_text(), "talent:1@1")
	# a sheet for ring 0: MAJOR SCOPE + MINORs W_TRACER, SIGNAL(any), placed by hand
	var rec2: Dictionary = _rec()
	rec2["wheel"] = {"core": "W_DEADSHOT", "seg": ["", "", "", "", "", "", "", "", ""]}
	rec2["tal"] = ["W_DEADSHOT"]
	rec2["offers"] = [[{"k": "SCOPE", "m": ["W_TRACER", "SIGNAL"], "ring": 0}]]
	var p2: TalentPickPanel = TalentPickPanel.new().setup(K, rec2)
	_host().add_child(p2)
	var w: TalentWheelView = p2.wheel
	assert_eq(p2.move_text(), "", "nothing placed: nothing to confirm")
	assert_eq(w.seams().size(), 0)
	w._drop(TalentWheelHit.TRAY + 0, 1)  # SCOPE on segment 1
	w._drop(TalentWheelHit.TRAY + 1, 2)  # W_TRACER on segment 2
	assert_eq(p2.move_text(), "", "two of three")
	assert_gte(w.seams().size(), 1, "the seam of the half-placed wheel already shows")
	w._drop(TalentWheelHit.TRAY + 2, 0)  # SIGNAL on segment 0
	assert_eq(w.placement_text(), "120")
	assert_eq(p2.move_text(), "talent:1@0@120")
	assert_eq(w.seams(), TalentWheel.synergies(w.preview_wheel(), K), "the preview is the rules' own")
	# the preview equals the result: the rules accept exactly this placement and produce the previewed wheel
	var e: Dictionary = rec2["offers"][0][0]
	assert_true(TalentWheel.why_pick(rec2, e, w.placement_text()).is_empty())
	var before: Dictionary = w.preview_wheel()
	TalentWheel.pick(rec2, e, w.placement_text())
	assert_eq(rec2["wheel"], before, "preview == result")


func test_a_laid_sticker_goes_back_to_the_tray_or_swaps() -> void:
	var rec: Dictionary = _rec()
	rec["wheel"] = {"core": "W_DEADSHOT", "seg": ["", "", "", "", "", "", "", "", ""]}
	rec["offers"] = [[{"k": "SCOPE", "m": ["W_TRACER", "SIGNAL"], "ring": 0}]]
	var w: TalentWheelView = _view(rec, TalentWheelView.Mode.VIEW)
	w.begin_place(rec["offers"][0][0])
	w._drop(TalentWheelHit.TRAY + 0, 0)
	w._drop(TalentWheelHit.TRAY + 1, 1)
	w._drop(0, 1)  # a laid sticker onto a laid one: they swap
	assert_eq(w.placed[0], 1)
	assert_eq(w.placed[1], 0)
	w._drop(1, TalentWheelHit.TRAY)  # onto the tray: lifted off the wheel
	assert_eq(w.placed[0], TalentWheelGeom.NONE)
	w._drop(TalentWheelHit.TRAY + 0, 4)  # a ring-1 segment is not this sheet's ring
	assert_eq(w.placed[0], TalentWheelGeom.NONE, "only the sheet's ring takes it")
	w.place_in_order()
	assert_eq(w.placement_text(), "012")


func test_at_hq_a_sticker_is_dragged_onto_another_segment() -> void:
	var rec: Dictionary = _rec()
	rec["wheel"] = _syn_wheel()
	rec["tal"] = ["W_DEADSHOT", "SCOPE", "W_TRACER", "SIGNAL"]
	var v: TalentWheelView = _view(rec, TalentWheelView.Mode.MOVE)
	var sent: Array[String] = []
	v.move_requested.connect(func(m: String) -> void: sent.append(m))
	v._drop(0, 4)  # SCOPE to an empty ring-1 segment: ring 1 is not earned yet
	assert_eq(sent, [] as Array[String], "an unearned ring refuses")
	v._drop(0, 1)  # a swap inside the ring
	assert_eq(sent, ["tal:1@0@1"] as Array[String])
	assert_false(v._can_lift(TalentWheel.CORE), "the core is fixed")
	assert_true(v._can_lift(0))
	assert_false(v._can_lift(2 + 3), "an empty segment has nothing to lift")
	rec["offers"] = [[{"k": "W_GHOST", "core": true}]]
	sent.clear()
	v._drop(0, 1)
	assert_eq(sent, [] as Array[String], "nothing moves while an offer waits")


func test_every_sticker_has_its_archive_tag() -> void:
	var rec: Dictionary = _rec()
	rec["wheel"] = _syn_wheel()
	var v: TalentWheelView = _view(rec, TalentWheelView.Mode.VIEW)
	var tagged: Dictionary = {}
	for ch in v.get_children():
		if ch is TalentWheelHit:
			var f: PackedStringArray = ArchiveLookup.find(ch)
			if f.size() == 2:
				tagged[(ch as TalentWheelHit).cell] = f
	assert_eq(tagged.size(), 4, "the core and three segments carry a tag")
	assert_eq(tagged[TalentWheel.CORE], PackedStringArray([ArchiveLookup.TALENTS, "W_DEADSHOT"]))
	assert_eq(tagged[0], PackedStringArray([ArchiveLookup.TALENTS, "SCOPE"]))
