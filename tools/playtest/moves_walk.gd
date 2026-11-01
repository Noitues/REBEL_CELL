class_name MovesWalk
extends Node
## GA1: plays the v2 game from the title through a whole netrun (and the queued raid, when one waits at the HQ after it) using ONLY
## the game-move API (PlaytestBridge.moves / act, GameMoves), seeded. Shared by the GA1 flow test (tests/unit/test_ga1_game_moves.gd)
## and tools/playtest/check_moves.py (through tools/playtest/check_moves.gd). Scene switching is off: a requested scene is mounted
## here, as the game would switch to it. The choice of move is this walker's (a plain policy: the fight's WavesBot line, rooms not
## seen yet first); every action it takes is an `act`. Not game code.

const TITLE := "res://scenes/menu/title_scene.tscn"
const TITLE_SCRIPT := GameMoves.TITLE_SCRIPT
const SCREEN := Vector2(1280, 720)
## Frames waited on a screen that says it is waiting before the walk gives up on it.
const WAIT_CAP := 600
## Fight turns after which the walk stops looking for a SET / soak END TURN to try.
const TRY_TURNS := 6

var bridge: PlaytestBridge
var holder: Control
var current: Node = null
## Every step: {step, screen, moves, id, ok, changed, reason}.
var steps: Array[Dictionary] = []
## Per screen kind: {listed (max moves), acted, changed, dead, waiting}.
var table: Dictionary = {}
## What the walk has done (coverage).
var did: Dictionary = {"play": 0, "end_set": 0, "end_soak": 0, "end": 0, "loot": 0, "event": 0, "rest": 0, "route": 0,
	"run_end": 0, "back_at_hq": 0, "raid": 0, "pause": 0, "dialog": 0}
var failures: PackedStringArray = PackedStringArray()
var _bot: WavesBot = null
var _slots_before: Dictionary = {}
var _pending_scene: String = ""
var _turns: int = 0
var _run_done: bool = false
## What ends the walk: "run" (back at the HQ after a netrun) or "raid" (back at the HQ after the tide raid's moves).
var goal: String = "run"


func _ready() -> void:
	holder = Control.new()
	holder.name = "MovesWalkHolder"
	holder.size = SCREEN
	add_child(holder)
	bridge = PlaytestBridge.new()
	bridge.name = "MovesWalkBridge"
	add_child(bridge)
	SignalBus.scene_change_requested.connect(func(path: String) -> void: _pending_scene = path)


## Starts at the title (the slots it fills are deleted again in `finish`).
func start() -> void:
	for slot in (load(TITLE_SCRIPT) as Script).get_script_constant_map().get("SLOTS", []):
		_slots_before[slot] = not RunManager.slot_summary(String(slot)).is_empty()
	mount(TITLE)
	await _frames(3)


## Mounts the scene at `path` as the screen (the game's scene change, with scene changes off).
func mount(path: String) -> void:
	if current != null and is_instance_valid(current):
		holder.remove_child(current)
		current.queue_free()
	current = (load(path) as PackedScene).instantiate()
	holder.add_child(current)
	if current is Control:
		(current as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Walks until the netrun is over and the HQ is back (with its queued raid played, if one waits), or `max_steps`.
func walk(max_steps: int) -> void:
	var waited := 0
	for i in max_steps:
		if _pending_scene != "":
			var p := _pending_scene
			_pending_scene = ""
			mount(p)
			await _frames(4)
		var listing := GameMoves.read(get_tree().root)
		var screen := String(listing.get("screen", ""))
		var row: Dictionary = table.get(screen, {"listed": 0, "acted": 0, "changed": 0, "dead": 0, "waiting": 0})
		table[screen] = row
		if listing.has("waiting"):
			row["waiting"] = int(row["waiting"]) + 1
			waited += 1
			if waited > WAIT_CAP:
				failures.append("stuck waiting on %s: %s" % [screen, listing["waiting"]])
				return
			await _frames(2)
			continue
		waited = 0
		var moves: Array = listing.get("moves", [])
		row["listed"] = maxi(int(row["listed"]), moves.size())
		if moves.is_empty():
			row["dead"] = int(row["dead"]) + 1
			failures.append("dead end: %s lists no move and is not waiting" % screen)
			return
		if _finished(screen):
			return
		var pick := _choose(screen, listing)
		var res: Dictionary = await bridge.act(String(pick["id"]), pick.get("args", {}))
		row["acted"] = int(row["acted"]) + 1
		if bool(res.get("changed", false)):
			row["changed"] = int(row["changed"]) + 1
		var names := PackedStringArray()
		if screen == "route":
			for m: Dictionary in moves:
				names.append(String(m["name"]))
		steps.append({"step": i, "screen": screen, "moves": moves.size(), "id": pick["id"], "ok": res["ok"], "changed": res["changed"],
			"reason": res.get("reason", ""), "names": names})
		if not bool(res["ok"]):
			failures.append("act %s on %s refused: %s" % [pick["id"], screen, res.get("reason", "")])
			return
		if not bool(res["changed"]):
			failures.append("act %s on %s changed nothing" % [pick["id"], screen])
		_count(screen, String(pick["id"]))
	failures.append("the walk did not finish in %d steps" % max_steps)


## The walk ends on the HQ after the run (once its queued raid, if any, has been played).
func _finished(screen: String) -> bool:
	if screen != "hq" or not (_run_done if goal == "run" else int(did["raid"]) > 0):
		return false
	did["back_at_hq"] = 1
	return true


func _count(screen: String, id: String) -> void:
	if id.begins_with("play:"):
		did["play"] += 1
	elif id.begins_with("end:"):
		did["end"] += 1
		var parts := id.split(":")
		if parts.size() >= 3 and parts[1] != "":
			did["end_soak"] += 1
		if parts.size() >= 3 and parts[2] != "-1":
			did["end_set"] += 1
	elif id.begins_with("take:") or (screen == "loot" and id == "skip"):
		did["loot"] += 1
	elif id.begins_with("choose:"):
		did["event"] += 1
	elif screen == "rest" and id != "pause":
		did["rest"] += 1
	elif id.begins_with("go:"):
		did["route"] += 1
	elif screen == "run_end" and id == "continue":
		did["run_end"] += 1
		_run_done = true
	elif screen == "raid_tide":
		did["raid"] += 1
	elif screen == "pause":
		did["pause"] += 1
	elif screen == "dialog":
		did["dialog"] += 1


func _ids(listing: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in listing["moves"]:
		out.append(String(m["id"]))
	return out


func _first(ids: Array[String], prefix: String) -> String:
	for id in ids:
		if id.begins_with(prefix):
			return id
	return ""


## The walker's policy (a plain player): see the class notes.
func _choose(screen: String, listing: Dictionary) -> Dictionary:
	var ids := _ids(listing)
	match screen:
		"title":
			return {"id": "new_campaign"}
		"title_slots":
			var n := _first(ids, "new:")
			return {"id": n if n != "" else "back"}
		"start":
			return {"id": "start", "args": {"corporation": String(RunManager.DEFAULT_CORPORATION)}}
		"dialog":
			# the pause check's quit dialog is answered no (KEEP GOING); every other confirm yes
			return {"id": "no" if int(did["pause"]) == 1 else "yes"}
		"pause":
			return {"id": "quit" if int(did["pause"]) == 0 else "resume"}
		"hq":
			if int(did["pause"]) == 0 and goal == "run":
				return {"id": "pause"}  # the pause menu and its quit dialog, once
			var r := _first(ids, "resume")
			if r != "":
				return {"id": r}
			var j := _first(ids, "jack_in:")
			if j != "":
				return {"id": j}
			var rec := _first(ids, "recover:")
			return {"id": rec if rec != "" else ids[0]}
		"rank_pick":
			return {"id": ids[0]}
		"fight":
			return {"id": _fight_move(ids)}
		"route":
			return {"id": _route_move(listing, ids)}
		"rewards":
			var o := _first(ids, "open:")
			return {"id": o if o != "" else "proceed"}
		"loot":
			var t := _first(ids, "take:")
			return {"id": t if t != "" else "skip"}
		"event":
			return {"id": _first(ids, "choose:")}
		"rest":
			if ids.has("patch"):
				return {"id": "patch"}
			return {"id": "leave"}
		"workshop", "mainframe":
			return {"id": "leave"}
		"run_end":
			return {"id": "continue"}
		"raid_tide":
			return {"id": _tide_move(ids)}
	for want in ["continue", "commit", "yes"]:
		if ids.has(want):
			return {"id": want}
	return {"id": ids[0]}


## Rooms not seen yet first (an event, a REST), then fights; the Rack last.
func _route_move(listing: Dictionary, ids: Array[String]) -> String:
	var want: Array[String] = []
	if int(did["event"]) == 0:
		want.append("Event")
	if int(did["rest"]) == 0:
		want.append("Rest")
	want.append("Fight")
	for w in want:
		for m: Dictionary in listing["moves"]:
			if String(m["id"]).begins_with("go:") and String(m["name"]).contains(w):
				return String(m["id"])
	var g := _first(ids, "go:")
	return g if g != "" else ids[0]


## The fight: the WavesBot's line (its next play, else its END TURN); in the first turns an END TURN with a SET or a soak that
## does not lose is tried when the bot's would not use one (so both are walked).
func _fight_move(ids: Array[String]) -> String:
	var s := RunManager.netrun.waves if RunManager.netrun != null else null
	if s == null:
		return ids[0]
	if ids.has("continue"):
		return "continue"
	if _bot == null:
		var stream := RandomNumberGenerator.new()
		stream.seed = 1
		_bot = WavesBot.make(s.rules, WavesBot.Policy.GREEDY, stream)
	var line := _bot.best_line(s)
	var plan: Array = line.get("plan", [])
	if plan.is_empty():
		return _first(ids, "end:")
	var a: WavesAction = plan[0]
	if not a.is_end() and ids.has(a.key()):
		return a.key()
	_turns += 1
	if _turns <= TRY_TURNS and (int(did["end_set"]) == 0 or int(did["end_soak"]) == 0):
		for o in s.end_options():
			var try_set := int(did["end_set"]) == 0 and o.set_step >= 0
			var try_soak := int(did["end_soak"]) == 0 and not o.soak.is_empty()
			if (try_set or try_soak) and (s.preview(o)["state"] as WavesState).run_hp > 0 and ids.has(o.key()):
				return o.key()
	return a.key() if ids.has(a.key()) else _first(ids, "end:")


## The tide raid: CONTINUE through its beats; on PLAN the first card on the first district, then FORECAST and LAUNCH; the first
## response, COMMIT; the HQ step's first plan.
func _tide_move(ids: Array[String]) -> String:
	for want in ["continue", "city_falls", "launch", "commit"]:
		if ids.has(want):
			return want
	if ids.has("forecast"):
		return "forecast"
	var p := _first(ids, "place:")
	if p != "":
		return p
	var n := _first(ids, "name:")
	if n != "":
		return n
	var c := _first(ids, "card:")
	if c != "":
		return c
	var r := _first(ids, "respond:")
	if r != "":
		return r
	var h := _first(ids, "hq:")
	return h if h != "" else ids[0]


## Deletes the campaign slots the walk filled (the title's new campaign took the first empty one).
func finish() -> void:
	for slot in _slots_before:
		if not bool(_slots_before[slot]) and not RunManager.slot_summary(String(slot)).is_empty():
			RunManager.delete_slot(String(slot))


## The coverage table as text: screen -> moves -> acted -> changed -> dead.
func table_text() -> String:
	var keys: Array = table.keys()
	IdSort.sort_ids(keys)
	var lines := PackedStringArray(["%-14s %6s %6s %8s %5s %8s" % ["screen", "moves", "acted", "changed", "dead", "waiting"]])
	for k in keys:
		var r: Dictionary = table[k]
		lines.append("%-14s %6d %6d %8d %5d %8d" % [k, r["listed"], r["acted"], r["changed"], r["dead"], r["waiting"]])
	return "\n".join(lines)
