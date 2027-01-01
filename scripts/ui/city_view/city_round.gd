class_name CityRound
extends Control
## The campaign's round as one place (storyboards B2 to B4, E1, E2, F6): from the city down into the street of a run and up again with what it brought, and
## back from a raid's board. One camera, one World, no cut. It works out no rule and changes no state: who owns the campaign listens to `sent`, `bought`
## and `pulled_out` of `view`, plays run and raid, and answers with a `CityTurn` or with the city after the raid.
##
## What it hands on: `in_street` (the run is played over the World, whose camera is the run's) until `run_over`; the board of a raid until it is left.

## Somebody goes: from now on the way down runs.
signal sent(site: int, person: int)
## The camera stands before the run's first houses.
signal in_street(site: int, person: int)
## The city is the player's again, with all told. A raid may be at hand (`view.model.raid`): it belongs to `RaidAtHandCity`.
signal free
## The raid took our HQ: board and city stay as they are until the campaign answers with `close_file`.
signal hq_fell(record: RaidOverRecord)

const MARKS: Dictionary[RaidOverRecord.Mark, RaidOver.Mark] = {RaidOverRecord.Mark.NONE: RaidOver.Mark.NONE, RaidOverRecord.Mark.CROSS: RaidOver.Mark.CROSS,
	RaidOverRecord.Mark.LOOP: RaidOver.Mark.LOOP}

var view := AnswerView.new()
var way: CityRunWay
var over: RaidOver
## Asked before anybody goes, `func(site: int, person: int) -> bool`; not set: they go.
var may_go := Callable()
## Where the run's own page has its camera, asked once they go, `func() -> WorldPose`; not set or null: before the first rooms.
var stand_of := Callable()
var _person := CityView.NOBODY
var _fell_on: RaidBoardView
var _fell_raid := ""


## `seed_of`: the seed a site's street is drawn with, `func(site: int) -> int`.
func _init(seed_of: Callable) -> void:
	name = "CityRound"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	way = CityRunWay.new(view, view.world(), seed_of)
	view.jack_in.connect(_go)
	view.answered.connect(free.emit)
	way.arrived.connect(_arrived)
	add_child(view)
	add_child(way)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _go(site: int, person: int, _photo: Rect2, _coin: Vector2) -> void:
	if may_go.is_valid() and not may_go.call(site, person):
		return
	_person = person
	sent.emit(site, person)
	way.down(site, stand_of.call() if stand_of.is_valid() else null)


## Down into the street of the run that is open at `site` already.
func resume(site: int) -> void:
	_person = CityView.NOBODY
	sent.emit(site, _person)
	way.down(site, stand_of.call() if stand_of.is_valid() else null)


func _arrived() -> void:
	way.hand_over()
	view.sleep()
	in_street.emit(way.site, _person)


## The run is over and shows its last picture, `end`: its verb leads up to the city, which tells `turn`.
func run_over(turn: CityTurn, end: RunEndStage) -> void:
	end.verb_pressed.connect(func() -> void:
		view.answer(turn)
		view.take_over(end)
		view.play(), CONNECT_ONE_SHOT)


## Our HQ has fallen (`hq_fell`): from its black house up over the city (`HqLost`), and there `file` comes down (H6). The same `World` all the way.
## `file` has its facts (`with_file`) and says when it is over (`rested`) and what is pressed; it stays the round's child.
func close_file(facts: HqFacts, file: HqCaseFile) -> void:
	rise_from_hq(facts.ours, func() -> void:
		add_child(file)
		file.setup(view.world(), facts)
		file.play()
		WorldPanels.left(view))  # PAUSE, HQ and CREW are the file's now, and go with it


## Whether our HQ has fallen and the campaign has not answered yet.
func waits_at_hq() -> bool:
	return _fell_on != null


## From the black house of our fallen HQ up over the city (`HqLost`), whose last light goes out; `ours`: the districts that were still ours. `there`: called
## once the camera is up, before the board goes.
func rise_from_hq(ours: Array[int], there: Callable) -> void:
	if _fell_on == null:
		push_error("CityRound: no HQ has fallen")
		return
	var board := _fell_on
	_fell_on = null
	view.sleep()  # nothing of the map comes back
	var up := HqLost.new()
	add_child(up)
	up.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	up.ended.connect(func() -> void:
		there.call()
		_fell_raid = ""
		board.queue_free()
		up.queue_free(), CONNECT_ONE_SHOT)
	up.play(view.world(), board, _fell_raid, ours)


## The raid on `board` belongs to this round: when it is left the way back plays. `raid`: the id its houses were prepared under
## (`CityMeshes.prepare_near`). `after_of`: the city after it, `func(record: RaidOverRecord) -> CityViewModel`. `again`: the campaign has had a raid before.
func raid_on(board: RaidBoardView, raid: String, after_of: Callable, again: bool = false) -> void:
	board.go_pressed.connect(func() -> void:
		if not board.at_end():
			return
		var record := RaidOverRecord.of(board.model, {})
		if fallen(record):  # the board is not left: the camera is at the black door, and goes on from there
			_hq_falls(record, board, raid)
		else:
			board.leave_board())
	board.left.connect(_raid_left.bind(board, raid, after_of, again), CONNECT_ONE_SHOT)


func _raid_left(record: RaidOverRecord, board: RaidBoardView, raid: String, after_of: Callable, again: bool) -> void:
	if fallen(record):
		_hq_falls(record, board, raid)
		return
	var ends: Dictionary[int, RaidOver.Mark] = {}
	for m in record.marks:
		if view.model.sites.has(int(m["id"])):
			ends[int(m["id"])] = MARKS[m["kind"]]
	var after: CityViewModel = after_of.call(record)
	if ends.is_empty():  # nowhere to look from
		board.queue_free()
		view.show_model(after)
		free.emit()
		return
	over = RaidOver.new()
	add_child(over)
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.ended.connect(func() -> void:
		board.queue_free()
		over.queue_free()
		over = null
		free.emit(), CONNECT_ONE_SHOT)
	over.again = again
	over.play(view, board, raid, view.model, after, ends, record.marks)


func _hq_falls(record: RaidOverRecord, board: RaidBoardView, raid: String) -> void:
	if _fell_raid != "":
		return
	_fell_on = board
	_fell_raid = raid
	hq_fell.emit(record)


## Whether the raid of `record` took our HQ.
static func fallen(record: RaidOverRecord) -> bool:
	return not record.hq.is_empty() and int(record.hq["after"]) <= 0
