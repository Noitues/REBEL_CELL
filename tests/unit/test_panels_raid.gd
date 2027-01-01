extends GutTest
## The panels always within reach over the raid board: opened in the middle of a walk, the board stands and goes on from the same moment;
## the pages say what the shown frame says.

const DIR := "res://tools/raid_board_lab/fixtures/"
const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
## A frame of the raid "middle" in planning, with traps lying and one blackout gone.
const AT := 20
## A frame in which many walk one step.
const WALK := 33

var _host: Control
var _board: RaidBoardView
var _raid: RaidPanels


func before_each() -> void:
	AudioDirector.muted = true
	_host = Control.new()
	add_child_autofree(_host)
	_board = RaidBoardView.new()
	_host.add_child(_board)
	_board.size = Vector2(1280, 720)
	_board.open(RaidBoardModel.read(DIR + "raid_middle.json", RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), AT)
	_raid = RaidPanels.mount(_host, _board, FIXTURE.read)


func after_each() -> void:
	_raid.panels.close_now()
	assert_false(get_tree().paused, "nothing leaves the tree standing")
	Motion.force_live = false
	AudioDirector.muted = false


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## How far the walk of the shown frame is (0 to 1), and the marks' own clock.
func _moment() -> Array:
	return [_board.marks.get("_walked"), _board.marks.get("_t")]


func test_the_board_is_held_under_a_panel_and_goes_on_from_the_same_moment() -> void:
	Motion.force_live = true
	var before := hash(_board.model.data)
	_board.show_frame(WALK - 1, true)
	await _frames()
	_board.show_frame(WALK)
	await _frames()
	_key(KEY_C)
	assert_eq(_raid.panels.current, &"crew", "C opens CREW over a walk")
	assert_true(_board.held, "the board is held")
	var at := _moment()
	assert_between(float(at[0]), 0.001, 0.999, "in the middle of the walk")
	await _frames(20)
	_key(KEY_H)
	await _frames(20)
	assert_eq(_raid.panels.current, &"hq", "H turns over")
	assert_true(_board.held, "and the board is held on")
	assert_eq(_moment(), at, "nobody walked, its clock stood")
	_raid.panels.close_now()
	assert_false(_board.held, "closed: it goes on")
	assert_eq(_moment(), at, "from the same moment")
	await _frames()
	assert_gt(float(_moment()[0]), float(at[0]), "and they walk on")
	assert_eq(hash(_board.model.data), before, "the raid is unchanged")


func test_the_page_of_combos_keeps_the_board_held_when_a_panel_over_it_closes() -> void:
	_board.open_page()
	_key(KEY_H)
	assert_eq(_raid.panels.current, &"hq")
	_raid.panels.close_now()
	assert_true(_board.held, "the page of combos is still open")
	_key(KEY_ESCAPE)
	assert_eq(_raid.panels.current, &"", "Esc closes that page first")
	assert_false(_board.held)
	_key(KEY_ESCAPE)
	assert_eq(_raid.panels.current, &"pause", "then it asks for PAUSE")


func test_the_pages_say_what_the_shown_frame_says() -> void:
	var f := _raid.facts(&"raid")
	var left: Dictionary = {}
	for t in f.traps:
		left[t["sign"]["id"]] = t["left"]
	assert_eq(left, {"WALL": 2, "JAM": 3, "FOAM": 3, "ORDERS": 2, "FIRE": 1, "DARK": 0}, "what is left to lay")
	assert_eq(f.combos, [] as Array[String], "no combo has landed yet")
	assert_eq(f.carried.size(), 4, "the upgrades of this raid")
	var posts: Dictionary = {}
	for q in f.people:
		posts[q["name"]] = q["post"]["name"]
		assert_eq(q["post"]["hit"], q["name"] == "FLINT", "%s: the raid comes to COPPER YARD" % q["name"])
	assert_eq(posts, {"CINDER": "TAR HARBOR", "FLINT": "COPPER YARD", "DRIFT": "FURNACE STATION", "LATCH": "HILLTOP MAST"})
	var end := _board.model.frames.size() - 1
	_board.show_frame(end, true)
	assert_gt(_raid.facts(&"raid").combos.size(), 0, "at the end those that landed are there")
