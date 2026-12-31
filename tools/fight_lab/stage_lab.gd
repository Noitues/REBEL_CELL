extends Control
## Lab: a run of the real game on the World (`BStage`), pressed by itself: the street, a room, its fight, what it gives, the street again.
##   bash tools/cloud/render.sh <out.avi> 40 res://tools/fight_lab/stage_lab.tscn -- [--seed=2] [--rooms=2] [--turns=1] [--run=0]
## `--turns`: how many turns of a fight are played before it is won by the dev move. `--run`: how many runs are passed over first.
## `--want=<kind>`: goes into such a room wherever there is one.
## `--want=new`: goes where it has not been, and looks at the whole street before the first choice (the sheet of all states of a run).
## `--hq`: the run at their HQ, at its last fight.  `--hq=street`: at its first choice.
## `--lose`: the first fight is lost instead.
## `--out=<dir>`: pictures of the moments instead, `--short`: only the last of each way in; `--boss`: straight to the last room of a tier 3 street.

const GAME := preload("res://scenes/b/b_game.tscn")
const LOOKS := 0.8
## Seconds of the ways that are kept as pictures.
const WAY_IN: Array[float] = [0.3, 0.55, 0.75, 0.95, 1.35, 1.5, 1.6, 1.68, 1.78]
const OPENS: Array[float] = [0.05, 0.3, 0.6, 0.72, 0.85, 1.05]
const DRAINS: Array[float] = [0.05, 0.15, 0.3, 0.45]
## The last picture of a way in, this long before its end (s).
const JUST_BEFORE := 0.02
const WAY_OUT: Array[float] = [0.05, 0.2, 0.35, 0.5, 0.65]

const TITLE_MS := 90000

var _args := {}
var _game: BGame
var _pilot: BJumpDriver
var _out := ""
var _been: Dictionary = {}
var _n := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_out = String(_args.get("out", ""))
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	AudioDirector.muted = true
	BJumpDriver.enable()
	FrameWatch.start(get_tree())
	FrameWatch.part("the title")
	await get_tree().process_frame
	_game = GAME.instantiate()
	_game.autosave = false
	add_child(_game)
	if FrameWatch.is_on() or _args.has("title"):
		await _title_stands()
	_pilot = BJumpDriver.new()
	var to := BJumpDriver.CAMPAIGN_BOSS if _args.has("hq") else BJumpDriver.NETRUN_BOSS if _args.has("boss") else ""
	_pilot.gs = BJumpDriver.reach(to) if to != "" else BCampaignSession.new_campaign(int(_args.get("seed", "2")), null, null, Callable(), true)
	if _args.get("hq", "") == "street":
		_pilot.gs = _hq_street()
	_pass_over(int(_args.get("run", "0")), to != "")
	await get_tree().process_frame  # what came before is not the game's
	FrameWatch.part("the game comes")
	_game.gs = _pilot.gs
	_game.refresh()
	while _game.stage.view == null or not _game.stage.view.rig.is_prepared() or _game.stage.moving():
		await get_tree().process_frame
	await _look("street" if to == "" else "again")
	if _args.get("want", "") == "new":
		_game.stage.view.set_base_view(StreetRouteRules.View.OVERVIEW)
		await _wait(LOOKS * 3.0)  # the TARGET is written by then
		await _look("overview")
		_game.stage.view.set_base_view(StreetRouteRules.View.DECISION)
		await _wait(LOOKS)
		_game.stage.view.select(_game.stage.run.options[0])
		await _look("picked")
	for i in int(_args.get("rooms", "2")):
		if _game.gs.c.screen == BCampaignState.SCREEN_NETRUN:
			await _choose()
		await _room()
		if _game.stage.view == null:
			break
	await _look("end")
	print("STAGE DONE")
	_done()


func _done() -> void:
	get_tree().quit()


## As long as a player needs to read the title: what is prepared under it gets done (`RunWorld.prepare`).
func _title_stands() -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < TITLE_MS and not World.of_session().is_open():
		await get_tree().process_frame
	print("TITLE stood %.1f s, the World is open: %s" % [(Time.get_ticks_msec() - from) / 1000.0, World.of_session().is_open()])


## The run at their HQ, before its first choice.
func _hq_street() -> BCampaignSession:
	_pilot.gs = BJumpDriver.reach(BJumpDriver.HQ_READY)
	while _pilot.gs.c.screen != BCampaignState.SCREEN_NETRUN:
		_pilot.gs.move(_pilot.next_move(BJumpDriver.CAMPAIGN_BOSS))
	return _pilot.gs


## Plays on without pictures to the street of run `n`.
func _pass_over(n: int, there: bool) -> void:
	var gone := 0
	while not there:
		if _pilot.gs.c.screen == BCampaignState.SCREEN_NETRUN and _pilot.gs.c.street.path.is_empty():
			if gone == n:
				return
			gone += 1
		_pilot.gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))


func _choose() -> void:
	var id := _pilot.next_move(BJumpDriver.NETRUN_BOSS).trim_prefix("go:")
	for other: String in _game.stage.run.options:
		var kind := _game.stage.view.overlay.kind_name(other)
		if kind == String(_args.get("want", "")) or _args.get("want", "") == "new" and not _been.has(kind):
			id = other
	_been[_game.stage.view.overlay.kind_name(id)] = true
	_game.stage.view.select(id)
	await _look("chosen")
	_game.stage.view.select(id)
	await _way(WAY_IN, "in")


## Everything of a room, until the street or the end of the run.
func _room() -> void:
	var turns := 0
	while _game.gs.c.screen in BCampaignSession.STREET_SCREENS and _game.gs.c.screen != BCampaignState.SCREEN_NETRUN:
		await _look(_game.gs.c.screen)
		var fight := _game.view as FwFightScreen
		if fight != null and fight.controller.outcome() == "" and turns < int(_args.get("turns", "1")):
			turns += 1
			fight._on_send_it()
			await _wait(0.6)
			await _still("acts")
			while fight.view.is_playing():
				await get_tree().process_frame
			await _look("turn")
			continue
		if fight != null and fight.controller.outcome() != "":
			await _wait(LOOKS)
			await _still("over")
		var lose := fight != null and fight.controller.outcome() == "" and _args.has("lose")
		_game.apply_intent(BJumpDriver.DEV_LOSE if lose else _pilot.next_move(BJumpDriver.NETRUN_BOSS))
		await _moves()
	await _way(WAY_OUT, "out")


## The lock of a won fight breaks; that of a lost one becomes all theirs.
func _moves() -> void:
	FrameWatch.part("after a move")
	var o: LockMove = _game.stage.opening if _game.stage.opening != null else _game.stage.losing
	if o == null or not o.playing:
		return
	if _out != "":
		var at := OPENS if o is LockOpening else DRAINS
		o.set_process(false)
		for t in at.slice(0, 0 if _args.has("short") else at.size()):
			o._process(t - o._t)
			await _still("%s_%03d" % ["opens" if o is LockOpening else "drains", int(t * 100.0)])
		o.set_process(true)
	while is_instance_valid(o) and o.playing:
		await get_tree().process_frame


## The camera's way, with its pictures.
func _way(moments: Array[float], what: String) -> void:
	FrameWatch.part("way " + what)
	var at := moments.duplicate()
	var p := _game.stage.passage
	if p == null:
		return
	if _out != "":
		p.set_process(false)
		if _args.has("short"):
			at.assign([p.total_seconds() - JUST_BEFORE] if what == "in" else [])
		for t in at:
			if is_instance_valid(p) and t < p.total_seconds():
				p._process(t - p.elapsed())
				await _still("%s_%02d" % [what, int(t * 100.0)])
		if is_instance_valid(p):
			p.set_process(true)
	while is_instance_valid(p) and p.playing:
		await get_tree().process_frame


func _look(what: String) -> void:
	FrameWatch.part("at " + what)
	await _wait(LOOKS)
	await _still(what)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _still(what: String) -> void:
	if _out == "":
		return
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [_out, _n, what], 0.9)
	_n += 1
