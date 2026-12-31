class_name BLootOver
extends Node
## What a won run brings, over the street it was won in (storyboard D4): photo and word step aside, the street goes darker, the two papers slide in from
## below; after the choice all of it goes back the same way, but what was taken goes with the runner (`TakenPiece`). Any press ends either way at once.

## How far it is, 0: only the street, 1: the papers lie there. For what comes and goes with the page (the top bar).
signal moved(k: float)
## The papers are gone and the end stands as it did.
signal gone

var page: BNetrunRewardView = null
var stage: RunEndStage = null
var _look := RunEndLookData.shipped()
var _k := 0.0
var _goal := 1.0
var _moves := false
const TAKE := "nr:take:"
## The offer the player asked for last; when the papers go it is theirs. -1: none.
var _chosen := -1
var _taken: TakenPiece = null
var _tuck := 0.0


func _init(p_page: BNetrunRewardView, p_stage: RunEndStage) -> void:
	name = "LootOver"
	page = p_page
	stage = p_stage
	page.over_street = true
	page.slide(0.0)
	page.intent.connect(func(move: String) -> void: _chosen = int(move.trim_prefix(TAKE)) if move.begins_with(TAKE) else -1)


func _ready() -> void:
	MotionSkip.register(self)
	_go(1.0)


## The choice is made: the papers go.
func leave() -> void:
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var piece := page.piece_of(_chosen) if _chosen >= 0 and Motion.animating() else null
	if piece != null:
		_taken = TakenPiece.new(piece, page.get_parent_control(), stage, _look)
	_go(0.0)


func motion_running() -> bool:
	return _moves


func complete_motion() -> void:
	_show(_goal)
	if _taken != null:
		_taken.tuck(1.0)
	_stop()


func _go(goal: float) -> void:
	_goal = goal
	_moves = true
	if not Motion.animating():
		complete_motion()


func _process(delta: float) -> void:
	if not _moves:
		return
	if _k != _goal:
		_show(move_toward(_k, _goal, delta / (_look.aside_again_s if stage.again else _look.aside_s)))
	elif _taken != null and _tuck < 1.0:
		_tuck = minf(1.0, _tuck + delta / (_look.tuck_again_s if stage.again else _look.tuck_s))
		_taken.tuck(_tuck)
	if _k == _goal and (_taken == null or _tuck >= 1.0):
		_stop()


func _input(event: InputEvent) -> void:
	if _moves:
		MotionSkip.handle(event, self)


func _show(k: float) -> void:
	_k = k
	if is_instance_valid(stage) and is_instance_valid(page):
		stage.step_aside(k)
		page.slide(k)
		if _taken != null:
			_taken.fly(1.0 - k)
	moved.emit(k)


func _stop() -> void:
	if not _moves:
		return
	_moves = false
	if _goal == 0.0:
		gone.emit()
