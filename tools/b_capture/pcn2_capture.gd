extends Node
## PCN2 capture (NR13 room to combat, CB27 win): films the real game on a fixed clock, one jpg per FRAME_STEP frames. `enter/` is the
## street room picked (the camera into the room, the room sticker's bits, the wheel un-dissolving, the rim and the cascade, the
## notebook, SEND IT); `win/` is the fight's winning move (the TAKEN slap, the shake, the pause, the reward page rising). Each frame
## logs one line to <out>/frames.csv (step, frame, time, motion kind, fx jobs, cine phase). Windowed only, `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/b_capture/pcn2_capture.tscn -- --out=<dir> [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const MAP_SETTLE := 240
const IDLE_FRAMES := 45
const STEP_CAP := 900
const FRAME_STEP := 2
const LOAD_FRAMES := 3600
const TRIGGER_FRAME := 6

var out_dir: String = "user://pcn2_capture"
var campaign_seed: int = 7
var game: BGame = null
var _csv: PackedStringArray = PackedStringArray()
var _n: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _cine() -> BFightCine:
	var v: Control = game.view
	return v.get_node_or_null("FightCine") as BFightCine if v != null and is_instance_valid(v) else null


func _busy() -> bool:
	if game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()) or _cine() != null:
		return true
	var v: Control = game.street_bg if game.street_bg != null else game.view
	if v is StreetView:
		var sv := v as StreetView
		return sv.zooming() or (sv.motion != null and sv.motion.playing()) or sv.cine_playing()
	return false


func _line(step: String, i: int) -> String:
	var c: BFightCine = _cine()
	var v: Control = game.street_bg if game.street_bg != null else game.view
	var kind: String = ""
	if v is StreetView and (v as StreetView).motion != null:
		var m: BStreetMotion = (v as StreetView).motion
		kind = "%s/%d" % [String(m.kind), int(m.mode)]
	var fxk: String = "+".join(PackedStringArray(game.fx.kinds())) if game.fx != null else ""
	return "%s,%d,%.3f,%s,%s,%s,%d" % [step, i, float(_n) / 30.0, kind, fxk, BFightCine.Phase.keys()[c.phase] if c != null else "", 1 if c != null else 0]


## Films `step` until nothing has played for IDLE_FRAMES (after it first played), capped; `trigger` runs at frame TRIGGER_FRAME.
func _film(step: String, trigger: Callable) -> void:
	var dir: String = out_dir.path_join(step)
	DirAccess.make_dir_recursive_absolute(dir)
	var idle: int = 0
	var started: bool = false
	for i in STEP_CAP:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i == TRIGGER_FRAME:
			trigger.call()
		if i % FRAME_STEP == 0:
			get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
			_csv.append(_line(step, i))
		_n += 1
		if i > TRIGGER_FRAME and _busy():
			started = true
			idle = 0
		elif started:
			idle += 1
			if idle >= IDLE_FRAMES:
				break
	_flush()


func _flush() -> void:
	var f := FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
	f.store_string("step,i,t,motion,fx,phase,cine\n" + "\n".join(_csv) + "\n")
	f.close()


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


func _skip_replay() -> void:
	var v: Control = game.view
	if v != null and is_instance_valid(v) and v.get("replay") != null and v.has_method("_end_replay"):
		v.call("_end_replay")


## True when `m` (a fight move) wins the fight now.
func _wins(gs: BCampaignSession, m: String) -> bool:
	var fs: TakeoverSession = TakeoverSession.make(gs.ss.fs.s.copy(), gs.ss.fs.C)
	return fs.apply_move(m) and fs.s.outcome == "won"


func _run() -> void:
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	var pick: Dictionary = _first_launchable(gs)
	if pick.is_empty():
		print("pcn2_capture: no launchable site")
		get_tree().quit()
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	for i in 900:  # the jack-in plays unfilmed
		await get_tree().process_frame
		if i > 20 and not _busy():
			break
	await _frames(90)
	print("pcn2_capture: street ", game.view.get_class(), " screen ", gs.c.screen)
	# NR13: the street's first room opens its fight
	var go: String = Driver.next_move(gs)
	print("pcn2_capture: room move ", go)
	var sv0: StreetView = game.view as StreetView
	if sv0 != null and sv0.motion != null:
		print("pcn2_capture: motion mode ", sv0.motion.mode, " natural ", sv0.motion.natural)
	await _film("enter", func() -> void: game.apply_intent(go))
	await _frames(30)
	print("pcn2_capture: screen ", gs.c.screen, " view ", game.view)
	# CB27: the fight is played to its last move, which is filmed
	for i in 400:
		if gs.c.screen != BCampaignState.SCREEN_FIGHT:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or m == "continue":
			break
		if _wins(gs, m):
			await _film("win", func() -> void: game.apply_intent(m))
			break
		game.apply_intent(m)
		await _frames(2)
		_skip_replay()
	print("pcn2_capture: done, screen ", gs.c.screen)
	await _frames(5)
	get_tree().quit()
