class_name RaidBoardCase
extends GutTest
## What the tests of the raid board's screen share: a recorded raid of the browser build on the board, the pointer, and time that runs on.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SCREEN := Vector2(1280, 720)
## With a unit this near (metres) a trap's close look has the trap in it as well; else it is with whom it caught.
const NEAR_TRAP := 235.0

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")))
	return view


func _frame_with(m: RaidBoardModel, ok: Callable) -> int:
	for i in m.frames.size():
		if ok.call(m.frames[i]):
			return i
	return -1


func _click(view: RaidBoardView, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = view.stage.pixel(at)
		view._gui_input(e)


# --- the cue list ---------------------------------------------------------------------------

## Lets everything on the board run on for `seconds`, or until `ok`; the seconds that took.
func _run_on(view: RaidBoardView, seconds: float, ok: Callable = Callable()) -> float:
	var t := 0.0
	while t < seconds and not (ok.is_valid() and ok.call()):
		view._process(0.02)
		view.stage._process(0.02)
		view.stage.effects._process(0.02)
		view.marks._process(0.02)
		t += 0.02
	return t


func _held_by(view: RaidBoardView, id: int) -> String:
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["id"]) == id:
			return String(view.marks.held(u)["by"])
	return ""
