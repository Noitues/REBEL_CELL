extends GutTest
## FALSE ORDERS of a GHOST on the board: the side streets of their corner light up, and a press on one sends them down there.

const RAID := "res://tests/fixtures/raid_b/raids/alone_96_0.json"
const BOARD := "res://tools/raid_board_lab/fixtures/"
const RULES := preload("res://content/config/raid_b.tres")
const PATIENCE := 120.0

var _view: RaidBoardView
var _live: RaidLive
var _refused: PackedStringArray = []


## A raid of the board whose crew stands at its posts, everybody with `talents`, and FALSE ORDERS in the hand.
func _open(talents: PackedStringArray) -> void:
	var judge := RaidBJudge.new()
	var order := judge.order_of(JSON.parse_string(FileAccess.get_file_as_string(RAID)))
	for q in order.crew:
		order.talents[q.sign] = talents
	order.bought_traps = PackedStringArray(["ORDERS", "ORDERS"])
	_view = add_child_autofree(RaidBoardView.new())
	_view.size = Vector2(1920, 1080)
	_live = add_child_autofree(RaidLive.new())
	_refused = []
	_live.refused.connect(func(why: String) -> void: _refused.append(why))
	_live.open(RaidB.open(order, judge.ground, RULES), _view, RaidBoardCity.read(BOARD + "city.json"), RaidBoardBook.read(BOARD + "book.json"))
	while _live.raid.state.phase == RaidBState.Phase.CREW:
		await _play(RaidLivePlayer.next(_live))


func _play(move: Dictionary) -> void:
	_live.play(move)
	await _settled()


func _settled() -> void:
	await BoundedWait.until(get_tree(), func() -> bool:
		_view.finish()
		return not _live.is_busy(), PATIENCE)


func _told() -> Array:
	return _view.marks.frame().get("side_streets", [])


## Lays FALSE ORDERS where they have more than one side street.
func _lay() -> int:
	for n: float in RaidBoardHands.trap_corners(_view.marks.frame(), "ORDERS"):
		var s := _live.raid.state.copy()
		if RaidBLaying.trap(s, int(n), "ORDERS") == "" and RaidBShapes.sides(s, int(n)).size() > 1:
			await _play({"do": "trap", "corner": int(n), "kind": "ORDERS"})
			return int(n)
	return -1


func test_a_press_on_a_side_street_sends_them_there() -> void:
	await _open(PackedStringArray(["W_GHOST"]))
	assert_eq(_told(), [], "nothing is laid yet")
	var n := await _lay()
	assert_gt(n, -1)
	assert_eq(_told().size(), 1)
	assert_eq(int(_told()[0][0]), n)
	assert_eq(int(_told()[0][1]), int(_told()[0][2][0]), "the first one, until somebody chooses")
	var marks := _view.marks
	marks.hands.hold("")
	var shown := marks.sides.of(marks.frame())
	assert_eq(shown.filter(func(q: Dictionary) -> bool: return q["on"]).size(), 1)
	for q in shown:
		var at: Vector2 = (q["line"] as PackedVector2Array)[-1]
		assert_gt(at.distance_to(marks.spot_of(RaidBoardHands.target("corner", n))), marks.look.trap_px * marks.k(), "clear of the trap itself")
		assert_eq(marks.spot_of(RaidBoardHands.target("side", q["street"])), at)
	var other: Dictionary = shown.filter(func(q: Dictionary) -> bool: return not q["on"])[0]
	var at: Vector2 = (other["line"] as PackedVector2Array)[-1]
	assert_eq(marks.hands.move(marks.hands.aim(at)), {"do": "aim", "corner": n, "to": other["to"]})
	assert_true(_view.press(at))
	await _settled()
	assert_eq(_refused, PackedStringArray())
	assert_eq(int(_told()[0][1]), other["to"], "the light is on that one now")
	assert_true(RaidBInput.is_whole(_live.raid, _live.moves[-1]), "a save can hold it")
	var kept := RaidBFought.moves_of(JSON.stringify(_live.moves))
	var again := RaidB.open(_live.raid.state.order, RaidBJudge.new().ground, RULES)
	assert_eq(RaidBInput.replay(again, kept), "")
	assert_eq(RaidBHand.side_streets(again.state), RaidBHand.side_streets(_live.raid.state), "a raid left in the middle and taken up again has it")
	marks.hands.hold(RaidBoardHands.WALL)
	assert_eq(marks.sides.of(marks.frame()), [] as Array[Dictionary], "with a roadblock in hand a press is about the street")
	marks.hands.hold("ORDERS")
	assert_false(marks.sides.of(marks.frame()).is_empty(), "the next trap in hand hides nothing")


func test_the_signs_of_every_corner_are_clear_of_each_other_and_point_down_their_street() -> void:
	await _open(PackedStringArray(["W_GHOST"]))
	var marks := _view.marks
	marks.hands.hold("")
	var trap := marks.look.trap_px * marks.k()
	var seen := 0
	for n: float in RaidBoardHands.trap_corners(marks.frame(), "ORDERS"):
		var laid := _live.raid.state.copy()
		if RaidBLaying.trap(laid, int(n), "ORDERS") != "":
			continue
		var f := marks.frame().duplicate()
		f["side_streets"] = RaidBHand.side_streets(laid)
		var places: Array[Vector2] = []
		var middle := marks.stage.pixel(marks.model.corners[int(n)])
		for q in marks.sides.of(f):
			var line: PackedVector2Array = q["line"]
			assert_gt(line[-1].distance_to(middle), trap * 2.2, "corner %d: clear of the trap" % n)
			for other in places:
				assert_gt(line[-1].distance_to(other), trap * 1.8, "corner %d: clear of each other" % n)
			places.append(line[-1])
			assert_almost_eq(Vector2.UP.rotated(RaidBoardSides.sign_turn(line)), line[-2].direction_to(line[-1]), Vector2.ONE * 0.001)
			seen += 1
	assert_gt(seen, 20)


func test_nobody_else_can_choose() -> void:
	await _open(PackedStringArray())
	var state := _live.raid.state
	for n: float in RaidBoardHands.trap_corners(_view.marks.frame(), "ORDERS"):
		if RaidBLaying.trap(state.copy(), int(n), "ORDERS") == "":
			await _play({"do": "trap", "corner": int(n), "kind": "ORDERS"})
			break
	assert_true((_view.marks.frame()["traps"] as Array).any(func(t: Dictionary) -> bool: return t["kind"] == "ORDERS"))
	assert_eq(_told(), [])
	assert_eq(_view.marks.sides.of(_view.marks.frame()), [] as Array[Dictionary])
