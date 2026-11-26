extends GutTest
## PCN1 (CY5 / NR14): the jack-in's pulse runs along the path and lands by a quarter of the dive; headless the jack's map side
## runs the switch at once (end state), in and out.

var _switched: int = 0


func _switch_co() -> void:
	_switched += 1


func test_pulse_point_follows_the_path_by_length() -> void:
	var p := BJackPulse.new()
	add_child_autofree(p)
	p.set_path(PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 300)]))
	assert_eq(p.point_at(0.0), Vector2(0, 0))
	assert_eq(p.point_at(0.25), Vector2(100, 0), "100 of 400 px: the corner")
	assert_eq(p.point_at(0.5), Vector2(100, 100))
	assert_eq(p.point_at(1.0), Vector2(100, 300), "the node")


func test_pulse_lands_in_a_quarter_of_the_dive() -> void:
	var share: float = Motion.amplitude(&"pcn1_pulse_share")
	assert_almost_eq(share, 0.25, 0.0001, "a quarter of the zoom")


func test_headless_jack_runs_the_switch_at_once() -> void:
	var jr := BJackRun.new()
	add_child_autofree(jr)
	var host := Control.new()
	add_child_autofree(host)
	_switched = 0
	await jr.jack_in(host, "A1", null, _switch_co)
	assert_eq(_switched, 1, "jack-in: the switch ran")
	assert_false(jr.playing())
	await jr.jack_out(_switch_co, func() -> Control: return null)
	assert_eq(_switched, 2, "jack-out: the switch ran")
	await jr.jack_out(_switch_co, func() -> Control: return null, true)
	assert_eq(_switched, 3, "jack-out skipped: the switch ran at once")


# ---- CY5 beats 8-12 / NR14 beats 1-3: the plate swap (BStreetCine) and the pen trace (NetrunN3dMarks)

var _done: Array[StringName] = []


func _on_done(k: StringName) -> void:
	_done.append(k)


func _cine() -> Array:
	var cine := BStreetCine.new()
	add_child_autofree(cine)
	var pic := TextureRect.new()
	add_child_autofree(pic)
	cine.plate = pic
	cine.rooms_of = func() -> Array[Rect2]: return [Rect2(10, 10, 40, 30)] as Array[Rect2]
	_done.clear()
	cine.done.connect(_on_done)
	return [cine, pic]


func test_beats_come_from_ui_motion() -> void:
	var a: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_ARRIVE)
	var d: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_DEPART)
	assert_eq(a.size(), 4, "hold, dissolve, trace, slap")
	assert_eq(d.size(), 3, "wipe, seal, dissolve")
	for id: StringName in [&"pcn1_land_hold", &"pcn1_land_dissolve", &"pcn1_pen_trace", &"pcn1_sticker_stagger",
			&"pcn1_end_wipe", &"pcn1_end_seal", &"pcn1_end_dissolve"]:
		assert_gt(Motion.entry(id).duration, 0.0, String(id))


func test_headless_swap_lands_at_once() -> void:
	var cp: Array = _cine()
	var cine: BStreetCine = cp[0]
	var pic: TextureRect = cp[1]
	cine.arrive()
	assert_false(cine.playing(), "no animation: the arrival's end state at once")
	assert_eq(_done, [BStreetCine.K_ARRIVE] as Array[StringName])
	assert_eq(pic.modulate.a, 1.0, "the plate shows")
	cine.depart()
	assert_false(cine.playing())
	assert_eq(pic.modulate.a, 0.0, "the plate is off: the 3D city shows for the zoom out")


func test_swap_beats_in_order_and_one_press_lands() -> void:
	Motion.force_live = true
	var cp: Array = _cine()
	var cine: BStreetCine = cp[0]
	var pic: TextureRect = cp[1]
	cine.hold = true
	cine.arrive()
	assert_true(cine.playing())
	var b: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_ARRIVE)
	cine.seek(b[0] * 0.5)
	assert_eq(pic.modulate.a, 0.0, "beat 8: the facades alone, no plate")
	cine.seek(b[0] + b[1] * 0.5)
	assert_not_null(pic.material, "beat 9: the plate comes in through the bits dissolve")
	cine.seek(b[0] + b[1] + b[2] * 0.5)
	assert_null(pic.material, "beat 10: the plate whole while the pen traces")
	cine.complete_motion()
	assert_false(cine.playing())
	assert_true(cine.skipped)
	assert_eq(pic.modulate.a, 1.0)
	assert_eq(_done, [BStreetCine.K_ARRIVE] as Array[StringName])
	cine.depart()
	var d: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_DEPART)
	cine.seek(d[0] + d[1] + d[2] * 0.5)
	assert_not_null(pic.material, "NR14 beat 3: the plate breaks back into the 3D street")
	cine.complete_motion()
	assert_eq(pic.modulate.a, 0.0, "the plate is off")
	assert_null(pic.material)
	Motion.force_live = false


func test_pen_traces_from_start_to_end() -> void:
	var w: float = Motion.amplitude(&"pcn1_pen_trace")
	assert_eq(NetrunN3dMarks.trace_progress(0.0, 0.0, w), 0.0)
	assert_eq(NetrunN3dMarks.trace_progress(1.0, 1.0, w), 1.0, "every mark whole at the end")
	assert_gt(NetrunN3dMarks.trace_progress(0.3, 0.0, w), NetrunN3dMarks.trace_progress(0.3, 1.0, w), "the start first")
	assert_eq(NetrunN3dMarks.trace_progress(1.0 - w, 1.0, w), 0.0, "the last mark starts last")
