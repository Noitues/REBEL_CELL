extends GutTest
## Riot foam as one body (RaidBoardFoam): a net over the streets it covers, that something can go through.

const DIR := "res://tools/raid_board_lab/fixtures/"
const LOOK := RaidBoardView.LOOK

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _foam(road: PackedVector2Array) -> RaidBoardFoam:
	var foam := RaidBoardFoam.new(LOOK, road[0], road, func(far: float) -> float: return far * 0.01)
	add_child_autofree(foam)
	return foam


func _street() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 12:
		out.append(Vector2(i * LOOK.foam_step, 0.0))
	return out


func test_it_is_one_body_over_its_street() -> void:
	var foam := _foam(_street())
	var arrays := foam._body.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var when: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	assert_gt(at.size(), 0)
	for i in at.size():
		var p := Vector2(at[i].x, at[i].z) / LOOK.metre
		var far := p.distance_to(Vector2(clampf(p.x, 0.0, 11 * LOOK.foam_step), 0.0))
		assert_almost_eq(uv[i].x, far, 0.05, "every knot knows how far it is from the middle")
		assert_almost_eq(when[i].x, p.length() * 0.01, 0.01, "and when the foam is there")
		if absf(uv[i].x - far) > 0.05:
			return


func test_fire_tells_each_knot_when_it_comes() -> void:
	var foam := _foam(_street())
	var end := Vector2(11 * LOOK.foam_step, 0.0)
	foam.burn(end, func(far: float) -> float: return far * 0.02)
	var arrays := foam._body.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var when: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var last := 0.0
	for i in at.size():
		var far := (Vector2(at[i].x, at[i].z) / LOOK.metre).distance_to(end)
		last = maxf(last, far)
		if absf(when[i].y - far * 0.02) > 0.02:
			fail_test("knot %d burns at %.2f, not at %.2f" % [i, when[i].y, far * 0.02])
			return
	assert_almost_eq(foam.farthest(end), last, 0.05)


func test_something_goes_through_it_and_the_same_way_grows() -> void:
	var foam := _foam(_street())
	foam.carve(&"bike", Vector2(10, 0), Vector2(20, 0), 8.0)
	foam.carve(&"bike", Vector2(10, 0), Vector2(40, 5), 8.0)
	var ways: PackedVector4Array = foam.mats[0].get_shader_parameter(&"ways")
	var wide: PackedFloat32Array = foam.mats[0].get_shader_parameter(&"way_wide")
	assert_eq(ways[0], Vector4(10, 0, 40, 5) * LOOK.metre, "one way, longer now")
	assert_almost_eq(wide[0], 4.0 * LOOK.metre, 0.001, "half of it to either side")
	assert_eq(wide[1], 0.0)
	for i in RaidBoardFoam.WAYS:
		foam.carve(StringName("w%d" % i), Vector2.ZERO, Vector2(i, 0), 2.0)
	assert_eq(foam._ways.size(), RaidBoardFoam.WAYS, "never more than it can show")
	assert_false(foam._ways.has(&"bike"), "the oldest has closed")
	foam.carve_none(&"w0")
	assert_eq((foam.mats[1].get_shader_parameter(&"way_wide") as PackedFloat32Array)[RaidBoardFoam.WAYS - 1], 0.0, "and it closes when told to")


func test_the_board_cuts_whatever_foam_lies_there() -> void:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.event.off = true
	view.open(RaidBoardModel.read(DIR + "raid_turn.json", _city, RaidBoardBook.read(DIR + "book.json")), 11)
	var effects := view.stage.effects
	assert_false(effects._foams.is_empty(), "foam lies there")
	effects.carve(&"bike", Vector2.ZERO, Vector2(30, 0), 9.0)
	for q: Dictionary in effects._foams.values():
		assert_true((q["node"] as RaidBoardFoam)._ways.has(&"bike"))
	effects.carve_none(&"bike")
	for q: Dictionary in effects._foams.values():
		assert_true((q["node"] as RaidBoardFoam)._ways.is_empty())


func test_sparks_shine_on_what_stands_there_and_go() -> void:
	var debris := RaidBoardDebris.new(LOOK)
	add_child_autofree(debris)
	watch_signals(debris)
	debris.sparks(Vector3.UP, 20, Vector3.RIGHT)
	assert_signal_emitted(debris, "lit")
	assert_eq(debris._showers.size(), 1, "one mesh for all of them")
	debris.advance(RaidBoardDebris.SPARKING + 0.01)
	assert_true(debris._showers.is_empty())
	Settings.reduce_effects = true
	debris.sparks(Vector3.UP, 20, Vector3.RIGHT)
	Settings.reduce_effects = false
	assert_true(debris._showers.is_empty(), "none with reduced effects")


func test_foam_is_thrown_up_stands_and_goes() -> void:
	var debris := RaidBoardDebris.new(LOOK)
	add_child_autofree(debris)
	debris.splash(Vector3.ZERO, 0.8, Vector3.RIGHT, 1.0)
	assert_eq(debris._splashes.size(), 1)
	var crown := debris._splashes[0]
	debris.advance(0.9)
	assert_eq(crown._mat.get_shader_parameter(&"up"), 1.0, "it has leapt up")
	assert_eq(crown._mat.get_shader_parameter(&"sunk"), 0.0, "and stands as long as it was told to")
	debris.still = true
	debris.advance(5.0)
	assert_eq(crown._mat.get_shader_parameter(&"sunk"), 0.0, "and as long as a name stands on it")
	debris.still = false
	debris.advance(0.2)
	assert_gt(crown._mat.get_shader_parameter(&"sunk") as float, 0.0)
	debris.advance(LOOK.number(&"SPLASH_SINKS"))
	assert_true(debris._splashes.is_empty(), "then it is gone")
	Settings.reduce_effects = true
	debris.splash(Vector3.ZERO, 0.8)
	Settings.reduce_effects = false
	assert_true(debris._splashes.is_empty(), "none with reduced effects")


func test_a_shot_leaves_a_burned_hole_a_blow_does_not() -> void:
	var view := _board("turn", 10)
	view.event.off = false
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(11)
	simulate(view, 80, 0.02)  # down in the street, where they are seen
	var figures := view.stage.figures
	assert_false(figures._bodies.is_empty())
	var id: int = figures._bodies.keys()[0]
	for burns: bool in [false, true]:
		figures.blows.clear()
		figures.hit(id, (figures._bodies[id] as Node3D).global_position, Vector3.RIGHT, 0.5, false, Vector3.ZERO, burns)
		var mat: ShaderMaterial = figures._states[id]["mat"]
		figures.blows.paint(id, figures._bodies[id].get_node("Model"), mat)
		assert_eq((mat.get_shader_parameter(&"dent_ways") as PackedVector4Array)[0].w > 1.5, burns)


func test_foam_clings_to_who_stands_in_it() -> void:
	var view := _board("turn", 11)
	var effects := view.stage.effects
	effects.set_process(false)
	var at: Vector2 = effects._foams.values()[0]["from"]
	assert_gt(effects.touch(at).x, 0.0, "on who stands there")
	assert_eq(effects.touch(at).y, 0.0, "no soot without a fire")
	assert_eq(effects.touch(at + Vector2(9000, 9000)), Vector2.ZERO, "and on nobody else")
	var had := effects.touch(at).x
	effects.carve(&"bike", at, at, 40.0)
	effects._touches.clear()
	assert_lt(effects.touch(at).x, had, "little of it where a way was cleared")


func _board(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.event.off = true
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view

## The board has the body worked out in another thread while the camera goes down: it is the one that would be made on the spot.
func test_worked_out_ahead_it_is_the_same_body() -> void:
	var road := _street()
	var takes := func(far: float) -> float: return far * 0.01
	var here := RaidBoardFoamShape.new(LOOK, road[0], road, takes)
	here.make()
	var ahead := RaidBoardFoamShape.new(LOOK, road[0], road, takes)
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(ahead.make))
	assert_gt(here.knots.size(), 0)
	assert_eq(ahead.knots, here.knots)
	assert_eq(ahead.faces, here.faces)
	assert_eq(ahead.spots, here.spots)
	assert_eq(ahead.places, here.places)
	assert_eq(ahead.told, here.told)
	assert_eq(ahead.arrays(), here.arrays())
