extends GutTest
## What the raid board makes an event of (RaidBoardEvent), and what a cue list may say (RaidBoardCues): the camera goes down for named combos, and for
## one thing without a name a turn; the first time is long, later is shorter, again in the same raid stays on the map.

const DIR := "res://tools/raid_board_lab/fixtures/"
const LOOK := RaidBoardView.LOOK

static var _model: RaidBoardModel


func before_all() -> void:
	_model = RaidBoardModel.read(DIR + "raid_turn.json", RaidBoardCity.read(DIR + "city.json"))


func after_all() -> void:
	_model = null


func _event(seen: Array = []) -> RaidBoardEvent:
	var out := RaidBoardEvent.new(LOOK)
	out.open(_model, func(p: Vector2, _n: int) -> Vector2: return p, seen)
	return out


## The frames before and at the first trap that goes off in the recorded raid, in turn `round`, with combos called `words`.
func _sprung(round: int, words: Array = []) -> Array[Dictionary]:
	for i in range(1, _model.frames.size()):
		if RaidBoardEvent.sprung_corner(_model.frames[i - 1], _model.frames[i]) >= 0:
			var now: Dictionary = (_model.frames[i] as Dictionary).duplicate(true)
			now["round"] = round
			now["combos"] = words.map(func(w: String) -> Dictionary: return {"kind": w, "word": w, "corner": 5, "street": -1, "us": []})
			return [_model.frames[i - 1], now]
	return []


func test_one_thing_without_a_name_a_turn_has_the_camera_and_none_after_a_name() -> void:
	var e := _event()
	var one := _sprung(1)
	var q := e.of(one[0], one[1])
	assert_eq(q["what"], RaidBoardEvent.TRAP)
	assert_true(q["dives"], "the first of the turn")
	assert_eq(e.of(one[0], one[1]), q, "asking changes nothing")
	e.took(q, one[1])
	assert_false(e.of(one[0], one[1])["dives"], "the next one of that turn")
	assert_true(e.of(one[0], _sprung(1, ["FLASHOVER"])[1])["dives"], "a name always")
	assert_true(e.of(one[0], _sprung(2)[1])["dives"], "a new turn")
	var named := _sprung(3, ["CRUSH"])
	e.took(e.of(named[0], named[1]), named[1])
	assert_false(e.of(one[0], _sprung(3)[1])["dives"], "nothing without a name after one that has it")
	assert_true(e.of(one[1], one[1]).is_empty(), "a plain step is no event")


func test_a_combo_without_a_name_is_what_made_it() -> void:
	var q := _event().of(_sprung(1)[0], _sprung(1, [""])[1])
	assert_eq(q["what"], RaidBoardEvent.TRAP)


func test_the_name_that_says_most_goes_first() -> void:
	for pair: Array in [["BLIND PANIC", "MUTINY"], ["ROADBLOCK FOR GOOD", "CRUSH"], ["NEW ONE", "BACKFIRE"]]:
		var two := _sprung(1, pair)
		assert_eq(_event().of(two[0], two[1])["name"], StringName(pair[1]))
		assert_eq(RaidBoardEvent.names(LOOK, two[1]).size(), 2, "the other one is still there")


func test_the_first_time_is_long_later_shorter_and_again_stays_on_the_map() -> void:
	var two := _sprung(1, ["FLASHOVER"])
	var e := _event()
	var q := e.of(two[0], two[1])
	assert_eq([q["length"], q["list"], q["dives"]], [RaidBoardEvent.Length.FIRST, &"FLASHOVER", true])
	e.took(q, two[1])
	q = e.of(two[0], two[1])
	assert_eq([q["length"], q["list"], q["dives"]], [RaidBoardEvent.Length.AGAIN, &"AGAIN", false], "the same name in one raid")
	assert_true(e.seen.has("FLASHOVER"), "what goes into the save")
	q = _event(e.seen).of(two[0], two[1])
	assert_eq([q["length"], q["list"], q["dives"]], [RaidBoardEvent.Length.LATER, &"FLASHOVER_LATER", true], "in the next raid")
	var trap := _sprung(1)
	e = _event()
	e.took(e.of(trap[0], trap[1]), trap[1])
	assert_eq(_event(e.seen).of(trap[0], trap[1])["length"], RaidBoardEvent.Length.LATER, "a trap too is long once")
	e.force = RaidBoardEvent.Length.FIRST
	assert_eq(e.of(two[0], two[1])["length"], RaidBoardEvent.Length.FIRST, "a lab says which")


func test_what_was_seen_is_not_changed_for_whoever_told_it() -> void:
	var seen := ["CRUSH"]
	var two := _sprung(1, ["FLASHOVER"])
	var e := _event(seen)
	e.took(e.of(two[0], two[1]), two[1])
	assert_eq(seen, ["CRUSH"])


func test_a_cue_list_has_one_name_after_the_movement() -> void:
	var out := {"on": "last", "do": "out"}
	assert_eq(RaidBoardCues.faults({&"A": [{"on": "contact", "do": "name"}, out]}).size(), 1, "not as it hits")
	assert_eq(RaidBoardCues.faults({&"A": [{"on": "settled", "do": "name"}, {"on": "last", "do": "name"}, out]}).size(), 1, "one name")
	assert_eq(RaidBoardCues.faults({&"A": [{"on": "settled", "do": "name"}, {"on": "called", "do": "look", "look": "cause+held"}, out]}), [] as Array[String])
	assert_eq(RaidBoardCues.faults({&"A": [{"on": "called", "do": "look", "look": "cause+moon"}, out]}).size(), 1)
	for key: StringName in [&"FLASHOVER", &"FLASHOVER_LATER"]:
		assert_true(LOOK.list(key).any(func(q: Dictionary) -> bool: return q["do"] == "name"), key)


func test_a_name_shown_before_the_raid_was_left_stays_on_the_map_after_it() -> void:
	var two := _sprung(1, ["FLASHOVER"])
	var e := _event(["FLASHOVER"])
	e.tell_again(two)
	assert_eq(e.of(two[0], two[1])["length"], RaidBoardEvent.Length.AGAIN)
	watch_signals(e)
	e.learn("FLASHOVER")
	assert_signal_not_emitted(e, "learned", "it is known")
	e.learn("CRUSH")
	assert_signal_emitted_with_parameters(e, "learned", [["FLASHOVER", "CRUSH"] as Array[String]])
