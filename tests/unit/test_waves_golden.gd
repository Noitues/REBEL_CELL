extends GutTest
## S1a golden parity: every END TURN and turn-start fixture exported from the adopted sim
## (docs/design/v2/waves_port/export_goldens.py, FIXTURES.md) resolves to the exported post-state and events exactly,
## every card-play fixture (S1b) is legal and resolves to its post-state and Trigger log, and every fixture's pre-state
## survives from_dict / to_dict unchanged.

const DIR := "res://tests/fixtures/waves_golden/"

var _rules: WavesRules


func before_all() -> void:
	_rules = WavesRules.load_default()


## The fixtures, by file name order.
func _fixtures() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files := DirAccess.get_files_at(DIR)
	var names: Array[String] = []
	for f in files:
		if f.ends_with(".json"):
			names.append(f)
	names.sort()
	for f in names:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + f))
		if data is Dictionary:
			out.append(_norm(data))
	return out


## JSON numbers come back as floats: integral floats become ints, recursively.
static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _norm(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v


## The first path where `a` and `b` differ ("" when equal).
static func _diff(a: Variant, b: Variant, path: String = "") -> String:
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				return "%s.%s missing on the right" % [path, k]
			var r := _diff(a[k], b[k], "%s.%s" % [path, k])
			if r != "":
				return r
		for k in b:
			if not a.has(k):
				return "%s.%s missing on the left" % [path, k]
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s size %d != %d" % [path, a.size(), b.size()]
		for i in a.size():
			var r := _diff(a[i], b[i], "%s[%d]" % [path, i])
			if r != "":
				return r
		return ""
	if typeof(a) != typeof(b) or a != b:
		return "%s: %s != %s" % [path, str(a), str(b)]
	return ""


func _soak(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for x in a:
		out.append(int(x))
	return out


func test_fixture_count_and_kinds() -> void:
	var n := {"end_turn": 0, "begin_turn": 0, "play": 0}
	for f in _fixtures():
		n[f["action"]["type"]] += 1
	gut.p("waves fixtures: %s" % str(n))
	assert_eq(n["end_turn"] + n["begin_turn"] + n["play"], 300, "300 fixtures")
	assert_gt(n["end_turn"], 0)
	assert_gt(n["begin_turn"], 0)


func test_every_pre_state_round_trips() -> void:
	var bad := 0
	for f in _fixtures():
		for side in ["pre", "post"]:
			var back := WavesState.from_dict(f[side]).to_dict()
			var d := _diff(_norm(back), f[side])
			if d != "":
				bad += 1
				gut.p("%s %s: %s" % [f["name"], side, d])
	assert_eq(bad, 0, "from_dict / to_dict is the identity on every fixture state")


func test_end_turn_and_begin_turn_parity() -> void:
	var passed := 0
	var failed := 0
	for f in _fixtures():
		var act: Dictionary = f["action"]
		if act["type"] == "play":
			continue
		var st := WavesState.from_dict(f["pre"])
		var events: Array = []
		if act["type"] == "end_turn":
			events = WavesResolver.end_turn(st, _rules, _soak(act["soak"]), int(act["set"]))
		else:
			var draws: Array[StringName] = []
			for c in act["draws"]:
				draws.append(StringName(c))
			WavesResolver.begin_turn_with_draws(st, _rules, draws)
		var d := _diff(_norm(st.to_dict()), f["post"], "post")
		if d == "":
			d = _diff(_norm(events), f["events"], "events")
		if d == "":
			passed += 1
		else:
			failed += 1
			if failed <= 10:
				gut.p("%s: %s" % [f["name"], d])
	gut.p("waves golden parity: %d passed, %d failed" % [passed, failed])
	assert_eq(failed, 0, "every END TURN / turn-start fixture matches the sim")
	assert_gt(passed, 150)


func test_card_play_parity() -> void:
	var passed := 0
	var failed := 0
	for f in _fixtures():
		var act: Dictionary = f["action"]
		if act["type"] != "play":
			continue
		var st := WavesState.from_dict(f["pre"])
		var a := WavesAction.from_dict(act)
		var legal := WavesResolver.is_legal(st, _rules, a)
		var events := WavesResolver.apply(st, _rules, a)
		var d := "" if legal else "not in legal_plays"
		if d == "":
			d = _diff(_norm(st.to_dict()), f["post"], "post")
		if d == "":
			d = _diff(_norm(events), f["events"], "events")
		if d == "":
			passed += 1
		else:
			failed += 1
			if failed <= 10:
				gut.p("%s: %s" % [f["name"], d])
	gut.p("waves golden card-play parity: %d passed, %d failed" % [passed, failed])
	assert_eq(failed, 0, "every card-play fixture matches the sim")
	assert_eq(passed, 110, "110 card-play fixtures")


func test_all_fixtures_parity_count() -> void:
	var passed := 0
	for f in _fixtures():
		var act: Dictionary = f["action"]
		var st := WavesState.from_dict(f["pre"])
		var events: Array = []
		match String(act["type"]):
			"end_turn":
				events = WavesResolver.end_turn(st, _rules, _soak(act["soak"]), int(act["set"]))
			"begin_turn":
				var draws: Array[StringName] = []
				for c in act["draws"]:
					draws.append(StringName(c))
				WavesResolver.begin_turn_with_draws(st, _rules, draws)
			"play":
				events = WavesResolver.apply(st, _rules, WavesAction.from_dict(act))
		if _diff(_norm(st.to_dict()), f["post"]) == "" and _diff(_norm(events), f["events"]) == "":
			passed += 1
	gut.p("waves golden parity, all fixtures: %d / 300" % passed)
	assert_eq(passed, 300, "300 / 300")
