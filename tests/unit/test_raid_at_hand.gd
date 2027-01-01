extends GutTest
## A raid comes to hand over the city (F1, F7; docs/storyboards/transitions): its plan, its line and one flow through the view. Tier fast.

const LOOK: RaidAtHandLook = preload("res://content/config/raid_at_hand_look.tres")
const START := Vector2(1800, 2100)
const PLACE := Vector2(2380, 1100)


func after_each() -> void:
	Settings.by_mouse = false


func test_the_order_of_the_beats_and_the_end() -> void:
	assert_eq(Array(LOOK.validate()), [])
	for first: bool in [true, false]:
		for n: int in [1, 3]:
			for run: bool in [false, true]:
				var plan := RaidAtHandPlan.new(LOOK, first, n, run)
				var seen := {}
				for i in 290:
					var t := i / 60.0
					var s := plan.at(t)
					for key: String in ["won", "heat", "dark", "room"]:
						if s[key] >= 1.0 and not seen.has(key):
							seen[key] = t
					if s["lines"][0] > 0.0 and not seen.has("line"):
						seen["line"] = t
					if s["aims"][n - 1] >= 1.0 and not seen.has("aim"):
						seen["aim"] = t
					if s["order"] > 0.0 and not seen.has("order"):
						seen["order"] = t
				assert_lt(seen["heat"], seen["line"], "why they come before where they come")
				assert_lte(seen["won"], seen["heat"], "what was won before what it cost")
				assert_lt(seen["aim"], seen["order"], "all places are named before the order lies there")
				var end := plan.at(plan.seconds())
				assert_eq([end["won"], end["heat"], end["dark"], end["room"], end["knock"], end["order"], end["verb"], end["stamp"]], [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, true])
				assert_eq(end["lines"].count(1.0) + end["aims"].count(1.0), 2 * n)
	assert_almost_eq(RaidAtHandPlan.new(LOOK, true).seconds(), 3.0, 0.001)
	assert_almost_eq(RaidAtHandPlan.new(LOOK, true, 1, true).seconds(), 4.1, 0.001)
	assert_almost_eq(RaidAtHandPlan.new(LOOK, false, 1, true).seconds(), 2.2, 0.001)


func test_the_line_keeps_its_ends_and_ends_in_the_streets() -> void:
	var way := PackedVector2Array([START, Vector2(1800, 1500), Vector2(2380, 1500), PLACE])
	var line := RaidLine.new(START, PLACE, way)
	for laid: float in [0.0, 0.3, 0.7, 1.0]:
		var pts := line.at(laid)
		assert_lt(pts[0].distance_to(START), 0.1)
		assert_lt(pts[-1].distance_to(PLACE), 0.1)
	for p in line.at(1.0):
		var off := INF
		for i in way.size() - 1:
			off = minf(off, p.distance_to(Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])))
		assert_lt(off, 0.1, "every point is in a street")
	var px := line.at(0.0)
	assert_true(RaidLine.dashes(px, 0.0, LOOK.clear, LOOK.thin_dash, LOOK.thin_head).is_empty())
	var all := RaidLine.dashes(px, 1.0, LOOK.clear, LOOK.thin_dash, LOOK.thin_head)
	assert_gt(all.size(), 3, "one place or three: thin dashes")
	assert_gt(all[-1].size(), all[0].size(), "the last has the head")


func _view() -> RaidAtHandView:
	var v := RaidAtHandView.new()
	v.size = Vector2(1280, 720)
	v.pixel = func(p: Vector2) -> Vector2: return p * 0.25
	add_child_autofree(v)
	var targets: Array[Dictionary] = [{"at": PLACE, "name": "CHROME GARAGE"}]
	v.set_raid(START, targets, RaidPaper.new(load("res://content/config/raid_board_look.tres").corporation, "CHROME GARAGE"))
	return v


func test_headless_shows_the_end_and_the_verb_goes_on() -> void:
	var v := _view()
	watch_signals(v)
	v.play(true)
	assert_signal_emit_count(v, "ready_to_go", 1)
	assert_true(v.order.visible and v.verb.visible)
	assert_eq(v.order.stamp_word, RaidPaper.STAMP_INTERCEPTED)
	assert_true(v._pencil._used.has("thin3_0"), "one place: the same thin line as of three")
	assert_false(v._pencil._used.has("come_0"))
	assert_false(v.motion_running())
	v.verb.pressed.emit()
	assert_signal_emit_count(v, "to_the_posts", 1)


func test_a_press_ends_it_and_is_not_the_verbs() -> void:
	Motion.force_live = true
	var v := _view()
	watch_signals(v)
	v.play(false, true)
	assert_true(v.motion_running())
	assert_false(v.verb.visible)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = LOOK.verb_at - Vector2(60, 0)
	v._input(press)
	Motion.force_live = false
	assert_false(v.motion_running())
	assert_true(v.verb.visible)
	assert_signal_emit_count(v, "ready_to_go", 1)
	assert_signal_not_emitted(v, "to_the_posts")
