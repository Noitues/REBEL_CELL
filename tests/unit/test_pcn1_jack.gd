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
