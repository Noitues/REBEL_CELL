class_name RaidLive
extends Node
## Plays a raid by its rules (RaidB) on the raid board: what the player does there goes to the rules, and the board shows
## what came of it. Looking ahead and the board's next frame are worked out beside the picture, one after the other;
## until the answer is in, one more move waits. STEP is one step; the board asks for one after the other while it is held down,
## until something is worth a stop. {"do": "go"} walks to there by itself (labs).

## The rules said no, and why.
signal refused(why: String)
## They stopped walking: what there is to see or to do.
signal stopped(list: Array[RaidBStop])
## An act of ours, in words.
signal reported(report: RaidBReport)
## The player did something, or they walk on.
signal moved
## Nothing more can happen; the raid's result is in its state.
signal finished
## The player goes on from the raid's last picture: the board may be left.
signal left

const Phase := RaidBState.Phase
const When := RaidBOutlook.When

## The few words on the board.
var hud: RaidLiveHud
## What the raid does to the campaign, and which plays stay; null: the raid stands for itself.
var after: RaidLiveAfter
var raid: RaidB
## What the player did, in order, as plain data: with the raid's order it gives the same raid again. {"do": "start"}, {"do": "step"}, the moves of
## RaidBoardHands, then {"do": "keep", "work": ...} for each play that stays and {"do": "nothing"} for no more of them.
var moves: Array[Dictionary] = []
var view: RaidBoardView
var model: RaidBoardModel

var _round: RaidBoardRound
var _picture := RaidBPicture.new()
var _aside := RaidBAside.new()
var _runs := false
var _waits: Dictionary = {}
## Something was done since they last walked: what cannot wait is told before they walk on.
var _acted := false
## The next step, worked out while they still walk this one: its question, 0 when there is none; its answer.
var _early_ticket := 0
var _early: Shown = null
## The number of the question the board waits for, 0: none.
var _awaited := 0
## NEXT was pressed and it is not known yet which plays may stay.
var _asks_on := false
var _has_left := false


## What is worked out beside the picture for one frame.
class Shown:
	extends RefCounted
	var frame: Dictionary = {}
	var outlook: RaidBOutlook = null


## Shows `p_raid` on the board. `known`: the named combos this campaign has seen.
func open(p_raid: RaidB, p_view: RaidBoardView, city: RaidBoardCity, book: RaidBoardBook, known: PackedStringArray = []) -> void:
	prepare(p_raid, city, book, known)
	show_on(p_view)


## Makes `model` of the raid, before there is a board.
func prepare(p_raid: RaidB, city: RaidBoardCity, book: RaidBoardBook, known: PackedStringArray = []) -> void:
	raid = p_raid
	moves = []
	_has_left = false
	var data := _picture.ground(raid.state, raid.hold(), known)
	data["frames"] = [_picture.frame(raid.state)]
	model = RaidBoardModel.of(as_read(data), city, book)


## The prepared raid is played on `p_view` from here on; `near`: its houses, if they are built already.
func show_on(p_view: RaidBoardView, near: CityNear = null) -> void:
	view = p_view
	view.open(model, 0, false, [], near)
	for p in view.parts():
		if p is RaidBoardRound:
			_round = p
			_round.ruled = true
	view.played.connect(play)
	view.go_pressed.connect(_step_pressed)
	view.played_out.connect(_on_played_out)
	hud = RaidLiveHud.new(self, view)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(hud)


## The board is somebody else's from here on.
func let_go() -> void:
	view.played.disconnect(play)
	view.go_pressed.disconnect(_step_pressed)
	view.played_out.disconnect(_on_played_out)
	hud.hide()


func _step_pressed() -> void:
	play({"do": "step"})


## The same as a recorded raid gives it to the board: every number with a point, every key a text.
static func as_read(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


## Does what the player did (RaidBoardHands, {"do": "step"} for START and STEP). While a frame is being made, the newest move waits.
func play(move: Dictionary) -> void:
	if raid.state.phase == Phase.DONE:
		_go_on(move)
		return
	if move["do"] in ["go", "step"] and _runs:  # they stop, however far the next frame is
		_runs = false
		return
	if is_busy():
		_waits = move
		return
	moved.emit()
	if move["do"] in ["go", "step"]:
		_go(move["do"] == "go")
		return
	_runs = false
	_forget()
	var had := raid.state.combos.size()
	var events: Array[Dictionary] = []
	raid.state.report = null
	var q := _act(move, events)
	if q.is_empty():
		return
	if q[1] != "":
		refused.emit(q[1])
		return
	moves.append(move)
	if move["do"] != "stay":
		for c in raid.state.combos.slice(had):
			events.append({"type": "combo", "combo": c})
	_acted = true
	if raid.state.report != null:
		reported.emit(raid.state.report)
	_show(events, q[0], When.STEP if move["do"] == "stay" else When.NEVER)


## Whether the board does not yet show how the raid stands.
func is_busy() -> bool:
	return _awaited > 0


## Whether they walk on by themselves.
func is_running() -> bool:
	return _runs


func _process(_delta: float) -> void:
	if _asks_on and after.is_ready():
		_asks_on = false
		_offer()
	var a := _aside.take()
	if a == null:
		return
	if a.ticket == _early_ticket:
		_early = a.value
	elif a.ticket == _awaited:
		_awaited = 0
		_put(a.value)


## The board shows `shown`.
func _put(shown: Shown) -> void:
	raid.take(shown.outlook)
	var stops := shown.outlook.stops
	if raid.state.phase != Phase.RUN or not stops.is_empty():
		_runs = false
	if not shown.frame.is_empty():
		if raid.state.phase == Phase.DONE and after != null:
			(shown.frame["result"] as Dictionary).merge(as_read(after.close(raid.state)), true)
		model.frames.append(shown.frame)
		_round.decide(not stops.is_empty())
		view.show_frame(model.frames.size() - 1)
	elif _runs:
		_step()
		return
	if (_runs or view.go.button_pressed and stops.is_empty() and raid.state.phase == Phase.RUN) and _waits.is_empty():
		_look_early()
	if not stops.is_empty():
		stopped.emit(stops)
	if raid.state.phase == Phase.DONE:
		finished.emit()
	if not _waits.is_empty():
		var move := _waits
		_waits = {}
		play(move)


## The raid is over: NEXT leads to the plays that may stay, one after the other, then away from the board.
func _go_on(move: Dictionary) -> void:
	if _has_left:
		return
	var phase: String = model.frames[-1]["phase"]
	if move["do"] == "keep" and phase == "keep":
		var built := after.keep(raid.state, int(move["play"]))
		if built.has("why"):
			refused.emit(built["why"])
			return
		moves.append({"do": "keep", "work": built["work"]})
		built.erase("work")
		moved.emit()
		_show_after("kept", {"built": built, "more": not after.offers(raid.state).is_empty()})
	elif move["do"] == "step" and not is_busy():
		moved.emit()
		if after == null:
			_go_away()
			return
		if phase == "keep":
			after.nothing()
			moves.append({"do": "nothing"})
			_show_after("kept", {"more": false})  # the stickers go, then the board asks to go on
		else:
			_asks_on = true


func _go_away() -> void:
	_has_left = true
	left.emit()


func _offer() -> void:
	var plays := after.offers(raid.state)
	if plays.is_empty():
		_go_away()
	else:
		_show_after("keep", {"keep": plays})


## A frame of the empty streets after the raid, with `more` in it.
func _show_after(phase: String, more: Dictionary) -> void:
	var s := raid.state
	var frame := _picture.frame(s, [], phase)
	frame.merge({"phase": phase, "units": [], "routes": [], "traps": [], "reaches": [],
		"roadblocks": Array(s.blocks).filter(func(e: int) -> bool: return s.map.steel[e] > 0), "result": model.frames[-1]["result"]}, true)
	frame.merge(more, true)
	model.frames.append(as_read(frame))
	view.show_frame(model.frames.size() - 1)


## They start to walk, or walk on: one step, or with `on` until something is worth a stop.
func _go(on: bool) -> void:
	match raid.state.phase:
		Phase.PLAN:
			var no := raid.start()
			if no != "":
				refused.emit(no)
				return
			moves.append({"do": "start"})
			_acted = false
			_show([], "start", When.START)
		Phase.RUN:
			_runs = on
			if _acted and on:
				_acted = false
				_look_first()
			else:
				_acted = false
				_step()


func _look_first() -> void:
	_forget()
	var beside := raid.beside()
	_awaited = _aside.ask(func() -> Shown:
		var out := Shown.new()
		out.outlook = beside.outlook(When.RUN)
		return out)


func _step() -> void:
	var events := raid.step()
	moves.append({"do": "step"})
	if _early_ticket == 0:
		_show(events, "step", When.STEP)
	elif _early == null:
		_awaited = _early_ticket
		_early_ticket = 0
	else:
		var shown := _early
		_forget()
		_put(shown)


## Works the next step out while they still walk this one. What is done meanwhile makes it void.
func _look_early() -> void:
	var beside := raid.beside()
	beside.state.quiet = false  # its combos are told
	var picture := _picture
	_early = null
	_early_ticket = _aside.ask(func() -> Shown:
		return _shown(beside, picture, beside.step(), "step", When.STEP))


func _forget() -> void:
	_early_ticket = 0
	_early = null


func _on_played_out() -> void:
	if _runs and not is_busy():
		_step()


## Has the frame and what RUN stops for made beside the picture.
func _show(events: Array[Dictionary], did: String, when: RaidBOutlook.When) -> void:
	var beside := raid.beside()
	var picture := _picture
	_awaited = _aside.ask(func() -> Shown: return _shown(beside, picture, events, did, when))


static func _shown(beside: RaidB, picture: RaidBPicture, events: Array[Dictionary], did: String, when: RaidBOutlook.When) -> Shown:
	var out := Shown.new()
	out.frame = as_read(picture.frame(beside.state, events, did))
	out.outlook = beside.outlook(when, events)
	return out


## Does `move`: [what was done in the board's words, why not or ""]; empty: nothing the raid knows.
func _act(move: Dictionary, events: Array[Dictionary]) -> Array:
	var s := raid.state
	match move["do"]:
		"post":
			var ours := PackedInt32Array([s.order.world.home])
			ours.append_array(s.order.held)
			return ["post", raid.post(ours[int(move["site"])], move["sign"])]
		"wall":
			return ["roadblock", raid.block(int(move["street"]))]
		"trap":
			return ["trap", raid.trap(int(move["corner"]), move["kind"])]
		"take_back":
			if move.has("street"):
				return ["taken_back", raid.block(int(move["street"]))]
			return ["taken_back", raid.trap(int(move["corner"]), "")]
		"drive":
			return ["moved", raid.drive(int(move["from"]), int(move["to"]))]
		"double":
			return ["doubled", raid.twin(int(move["corner"]))]
		"wire":
			return ["wired", raid.wire(int(move["corner"]))]
		"gate":
			return ["gate", raid.gate(int(move["street"]))]
		"again":
			return ["again", raid.rearm(int(move["corner"]))]
		"reroute":
			return ["rerouted", raid.rewire(int(move["from"]), int(move["to"]))]
		"burn":
			return ["burned", raid.burn(move["card"])]
		"container":
			return ["container", raid.fire(RaidBUse.yard(int(move["street"]), int(move["off"])))]
		"spring":
			if move.has("trap"):
				return ["trap_sprung", raid.fire(RaidBUse.trap(int(move["trap"])))]
			return ["feature", raid.fire(RaidBUse.span(int(move["feature"])))]
		"stay":
			return ["stay", raid.stay(move["yes"], events)]
	return []
