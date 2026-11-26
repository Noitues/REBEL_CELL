extends Node
## PRP1 capture pack (CB22): pointers act empowered. Seed 7's first fight. Shots: `1_before` (a wheel where no wedge of yours is
## pointed this round), `2_after` (the same wheel after one NUDGE move: a pointed wedge shows the empowered icon big, the normal one
## small and gray, and is outlined), `3_hover` (the pointed wedge hovered: its forecast shows the doubled numbers).
## Windowed only, through `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_prp1_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SETTLE := 24
const MAX_STEPS := 6000
const BODY_TOP := 34.0
const VIEW_SIZE := Vector2(1280, 686)
const NUDGES: Array[int] = [0, 1, -1, 2, -2, 3, -3]

var out_dir: String = "user://b_prp1_capture"
var campaign_seed: int = 7
var gs: BCampaignSession = null
var view: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s.png" % name))
	print("b_prp1_capture: ", name)


func _on_intent(m: String) -> void:
	gs.move(m)
	view.call("refresh", gs)


## The segments of yours the forecast empowers with the wheel nudged by `n`.
func _empowered(n: int) -> Array:
	var fs: TakeoverSession = gs.ss.fs
	var t: TakeoverState = fs.s.copy()
	t.nudge = n
	var fc: Dictionary = TakeoverForecast.of(t, fs.C)
	return Array((fc["ev"] as TakeoverEvent).empowered)


func _run() -> void:
	gs = BCampaignSession.new_campaign(campaign_seed)
	for n in MAX_STEPS:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("b_prp1_capture: no fight reached")
		get_tree().quit(1)
		return
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_STREET
	bg.size = Vector2(1280, 720)
	add_child(bg)
	view = VIEW.new()
	view.position = Vector2(0, BODY_TOP)
	view.size = VIEW_SIZE
	add_child(view)
	view.connect("intent", _on_intent)
	view.call("refresh", gs)
	await _frames(30)
	var fs: TakeoverSession = gs.ss.fs
	var before: int = 0
	var after: int = 0
	for n in NUDGES:
		var e: Array = _empowered(n)
		print("b_prp1_capture: nudge %d empowered %s" % [n, str(e)])
		if e.is_empty():
			before = n
			break
	for n in NUDGES:
		if not _empowered(n).is_empty() and n != before:
			after = n
			break
	fs.s.nudge = before
	view.call("_rebuild")
	await _shot("1_before")
	fs.s.nudge = after
	view.call("_rebuild")
	await _shot("2_after")
	var pointed: Array = _empowered(after)
	if not pointed.is_empty():
		view.call("set_hover", int(pointed[0]))
		await _shot("3_hover")
		var fc: Dictionary = view.get("fc")
		for e in fc["trace"]:
			print("b_prp1_capture: tr %s" % str(e))
	await _frames(5)
	get_tree().quit()
