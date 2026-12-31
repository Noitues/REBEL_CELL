extends GutTest
## The acts of the raid's machines: they end in a pose that stays, the same moment is the same pose, reduce motion shows the end at once, and limbs hold together.

const KINDS: Array[String] = ["SCOUT", "TROOPER", "BIKE", "TRUCK", "COMMANDER"]
const AT := Vector2(500, 500)

var _reduce_motion: bool


func before_each() -> void:
	_reduce_motion = Settings.reduce_motion


func after_each() -> void:
	Settings.reduce_motion = _reduce_motion


func test_every_kind_has_an_act_for_every_hold_and_it_ends_in_a_pose_that_stays() -> void:
	for kind in KINDS:
		for by: String in ["FOAM", "FIRE", "HELD"]:
			var key := RaidBoardActs.named(kind, by)
			assert_ne(key, "", "%s %s" % [kind, by])
			var end := RaidBoardActs.end_pose(key, 4)
			var got := RaidBoardActs.pose(key, RaidBoardActs.ends(key, 4), {"hip": Vector3.ONE, "spin": 3.0}, 4)
			assert_eq(got.get("spin"), 0.0, "%s keeps nothing of what it began in" % key)
			for c: String in end:
				assert_eq(got[c], end[c], "%s ends as it should: %s" % [key, c])
			assert_almost_eq(float(end.get("shake", 0.0)) + float(end.get("spin", 0.0)) + float(end.get("loose", 0.0)), 0.0, 0.001, "%s comes to rest" % key)


func test_the_same_moment_is_the_same_pose_and_nothing_jumps() -> void:
	for key: String in RaidBoardActsHold.ACTS:
		var was := {}
		var t := RaidBoardActs.begins(key)
		while t < RaidBoardActs.ends(key, 3) + 6.0:
			var now := RaidBoardActs.pose(key, t, {}, 3)
			assert_eq(RaidBoardActs.pose(key, t, {}, 3), now)
			if not was.is_empty():
				var hip: Vector3 = now.get("hip", Vector3.ZERO)
				assert_lt(hip.distance_to(was.get("hip", Vector3.ZERO)), 0.2, "%s at %.2f" % [key, t])
			was = now
			t += 0.02


func test_limbs_hold_together_and_feet_stay_on_the_street() -> void:
	for kind: String in RaidBoardRig.FEET:
		var rest := _built(kind)
		for by: String in ["FOAM", "FIRE"]:
			var key := RaidBoardActs.named(kind, by)
			for n in 40:
				var pose := RaidBoardActs.pose(key, n * 0.1 - 0.8, {}, 1)
				var s := RaidBoardPoses.rest().merged({"act": 1.0, "t": n * 0.1}, true)
				var at := RaidBoardRig.solve(kind, rest, s, pose, 0.6, 1)
				for i in (RaidBoardRig.FEET[kind] as Array).size():
					var thigh: Transform3D = at["leg%d" % i]
					var shin: Transform3D = at["shin%d" % i]
					var knee: Vector3 = rest["shin%d" % i]
					assert_almost_eq((thigh * (knee - (rest["leg%d" % i] as Vector3))).distance_to(shin.origin), 0.0, 0.001, "%s %s leg %d" % [kind, by, i])
					if float(pose.get("loose", 0.0)) <= 0.0:
						assert_gt((shin * ((RaidBoardRig.FEET[kind][i] as Vector3) - knee)).y, -0.03, "%s %s foot %d at %d" % [kind, by, i, n])


func test_the_scouts_hull_stays_level_and_shows_its_symbol() -> void:
	var rest := _built("SCOUT")
	for by: String in ["STOP", "FOAM", "FIRE"]:
		for turn in 8:
			var eye := Vector3(0, sin(deg_to_rad(44.0)), cos(deg_to_rad(44.0))).rotated(Vector3.UP, turn * PI * 0.25)
			for n in 80:
				var pose := RaidBoardActs.pose(RaidBoardActs.named("SCOUT", by), n * 0.06 - 0.9, {}, 1)
				var up: Vector3 = (RaidBoardRig.solve("SCOUT", rest, RaidBoardPoses.rest().merged({"act": 1.0}, true), pose, 0.8, 1, eye)["body"] as Transform3D).basis.y
				if up.angle_to(Vector3.UP) > deg_to_rad(25.0) or up.angle_to(eye) > deg_to_rad(45.0):
					fail_test("%s at %d, seen from %d: %.0f, %.0f degrees" % [by, n, turn, rad_to_deg(up.angle_to(Vector3.UP)), rad_to_deg(up.angle_to(eye))])
	pass_test("level")


func test_three_troopers_are_thrown_from_the_fire_and_do_three_things() -> void:
	var seen := {}
	for id in [4, 5, 6]:
		var key := RaidBoardActs.named("TROOPER", "FIRE", id)
		seen[key] = true
		assert_gt(float(RaidBoardActs.pose(key, -0.1, {}, id)["look"]), 0.9, "%s looks up at it before it is there" % key)
		for t: float in [0.08, 0.16, 0.24]:
			var pose := RaidBoardActs.pose(key, t, {}, id)
			assert_between(rad_to_deg(float(pose["lean"])), 25.0, 35.0, "%s is thrown, and that is held (%.2f s)" % [key, t])
			assert_gt(float(pose["slide"]) + float(pose["retreat"]), 0.25, "and a foot slides")
		assert_lt(rad_to_deg(float(RaidBoardActs.end_pose(key, id)["lean"])), 10.0, "then it is over its feet again")
	assert_eq(seen.size(), 3)


func test_no_trooper_crosses_its_legs_in_the_fire() -> void:
	var rest := _built("TROOPER")
	for id in 3:
		var key := RaidBoardActs.named("TROOPER", "FIRE", id)
		for n in 60:
			var places := RaidBoardRig.solve("TROOPER", rest, RaidBoardPoses.rest().merged({"act": 1.0}, true), RaidBoardActs.pose(key, n * 0.05 - 0.5, {}, id), 0.8, 0)
			var gap := (places["shin1"] as Transform3D).origin.x - (places["shin0"] as Transform3D).origin.x
			if gap < 0.1:
				fail_test("%s at %.2f s: %.2f between its knees" % [key, n * 0.05 - 0.5, gap])
	pass_test("feet planted")


func test_the_scout_lies_where_it_was_thrown_and_one_leg_kicks() -> void:
	var low := INF
	var high := -INF
	for n in 60:
		var pose := RaidBoardActs.pose("SCOUT_FIRE", 1.0 + n * 0.05, {}, 1)
		assert_lt((pose["hip"] as Vector3).y, -0.25, "its hull stays on the street")
		low = minf(low, (pose["rear"] as Vector3).y)
		high = maxf(high, (pose["rear"] as Vector3).y)
	assert_gt(high - low, 0.2)


func test_a_unit_sees_the_fire_come_and_stays_low_when_it_has() -> void:
	Settings.reduce_motion = false
	var f := _figures()
	_place(f, "FOAM", 0.0)
	var st: Dictionary = f._states[1]
	assert_eq(st["name"], "SCOUT_FOAM", "who is held when they are first seen has been for a while")
	assert_eq(float(st["since"]), RaidBoardActs.ALL)
	f.knock(1, 1.2, "FIRE", AT + Vector2(300, 0))
	_place(f, "FIRE", 0.1)
	assert_eq(st["name"], "SCOUT_FOAM", "nothing to see yet")
	for i in 4:
		_place(f, "FIRE", 0.1)
	assert_eq(st["name"], "SCOUT_FIRE", "it sees it before it is there")
	assert_almost_eq(float(st["since"]), -0.7, 0.01)
	assert_gt(float(st["pose"]["look"]), 0.9)
	assert_eq(f.settles(9.0), 0.48, "a name waits until it lies still")
	assert_eq(float(st["soot"]), 0.0, "and is not burnt yet")
	var low := 0
	for i in 40:
		_place(f, "FIRE", 0.1)
		low += int((st["pose"]["hip"] as Vector3).y < -0.05)
	assert_gt(low, 16, "it is down most of the time, whatever it tries")
	assert_eq(float(st["soot"]), 1.0)


func test_reduce_motion_shows_the_end_at_once() -> void:
	Settings.reduce_motion = true
	var f := _figures()
	_place(f, "FIRE", 0.0)
	var st: Dictionary = f._states[1]
	assert_eq(st["pose"], f._mirrored(RaidBoardActs.end_pose("SCOUT_FIRE", 1), st["lead"]))
	_place(f, "FIRE", 1.0)
	assert_eq(st["pose"], f._mirrored(RaidBoardActs.end_pose("SCOUT_FIRE", 1), st["lead"]), "and stays in it")


func _figures() -> RaidBoardFigures:
	var f := RaidBoardFigures.new(RaidBoardView.LOOK)
	f.low = 1.0
	add_child_autofree(f)
	return f


func _place(f: RaidBoardFigures, by: String, delta: float) -> void:
	var u := {"id": 1, "kind": "SCOUT", "hold": 2, "by": by, "dark": false, "back": 0}
	f.place({1: {"unit": u, "at": AT, "tint": f.look.enemy, "look": Vector2.RIGHT}}, 1.0, delta)


func _built(kind: String) -> Dictionary:
	var model: Node3D = autofree((RaidBoardFigures.MODELS[kind] as PackedScene).instantiate())
	var out := {}
	for part: Node3D in model.get_children():
		out[String(part.name)] = part.position
	return out


func test_what_a_part_asks_of_troopers_no_two_of_three_do_alike() -> void:
	for does: String in ["ABOUT", "LISTENS", "LOOKS", "DAZZLED", "STUMBLES", "STUCK", "KNEELS", "THROWN", "JAM"]:
		var seen := {}
		for id in 3:
			var key := RaidBoardActs.named("TROOPER", does, id)
			seen[key] = true
			assert_eq(RaidBoardActs.pose(key, 0.3, {}, id), RaidBoardActs.pose(key, 0.3, {}, id), "the same moment, the same pose")
		assert_eq(seen.size(), 3, does)
	for kind in KINDS:
		for does: String in ["ABOUT", "LOOKS", "DAZZLED", "STUMBLES", "THROWN", "PUSHES"]:
			assert_ne(RaidBoardActs.named(kind, does), "", "%s has a way to do %s" % [kind, does])


func test_limbs_hold_together_in_whatever_a_part_asks() -> void:
	var rest := _built("TROOPER")
	for key: String in RaidBoardActsPlay.ACTS:
		if not key.begins_with("TROOPER"):
			continue
		for n in 30:
			var at := RaidBoardRig.solve("TROOPER", rest, RaidBoardPoses.rest().merged({"plays": 1.0, "t": n * 0.1}, true), RaidBoardActs.pose(key, n * 0.1, {}, 1), 0.4, 1)
			for i in 2:
				var knee: Vector3 = rest["shin%d" % i]
				assert_almost_eq(((at["leg%d" % i] as Transform3D) * (knee - (rest["leg%d" % i] as Vector3))).distance_to((at["shin%d" % i] as Transform3D).origin), 0.0, 0.001, "%s leg %d" % [key, i])
				assert_gt(((at["shin%d" % i] as Transform3D) * ((RaidBoardRig.FEET["TROOPER"][i] as Vector3) - knee)).y, -0.03, "%s foot %d at %d" % [key, i, n])


func test_what_a_part_asks_is_done_and_a_hold_goes_first() -> void:
	Settings.reduce_motion = false
	var f := _figures()
	var q := {"unit": {"id": 1, "kind": "TROOPER", "hold": 0, "by": "", "dark": false, "back": 0}, "at": AT, "tint": Color.RED, "look": Vector2.RIGHT, "does": "KNEELS", "since": 1.0}
	for i in 20:
		f.place({1: q}, 1.0, 0.05)
	assert_lt((f._states[1]["play"]["hip"] as Vector3).y, -0.3, "it is down on a knee")
	q["unit"]["hold"] = 2
	q["unit"]["by"] = "FOAM"
	for i in 20:
		f.place({1: q}, 1.0, 0.05)
	assert_eq(f._states[1]["does"], "", "the foam has it now")
	assert_eq(f._states[1]["play"], {})
