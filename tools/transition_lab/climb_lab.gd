extends Control
## The run at their HQ on THE GENOME CORE (storyboard H1b) in the real game (`BGame`, `BStage`). User args: --at=<steps,...>: a picture of the choice after so
## many rooms (0: the first); --hover=1: with its first room picked, too; --ov=1: then the overview; --stills=<s,...>: the way into the first room of the last
## choice at these seconds; --want=<kind> or elite: into such a room instead, if there is one; --map=1: prints its rooms and ways; --from=<steps>: where the film begins; --film=1 (for Movie Maker): the choice, in, out again, the overview, then
## the last choice and in; --time=<frames>: what each picture costs (ms, the middle of so many); --powers=<i,...>: these of the boss's powers are out (as the campaign has it without). --out=<dir>. Dev tool.

const GAME := preload("res://scenes/b/b_game.tscn")
const FILM_AT := 3

var _args := {}
var _game: BGame
var _pilot := BJumpDriver.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	AudioDirector.muted = true
	BJumpDriver.enable()
	RunWorld.forced = true
	_game = GAME.instantiate()
	_game.autosave = false
	add_child(_game)
	_game.gs = ClimbStand.campaign()
	_pilot.gs = _game.gs
	if _args.has("film"):
		await _film()
	else:
		await _stills()
	print("ROOMS done")
	get_tree().quit()


func _stills() -> void:
	var at := PackedStringArray(String(_args.get("at", "3")).split(","))
	for step in at:
		await _stand(int(step))
		await _wait(0.6)
		await _picture("at_" + step)
		await _time("at_" + step)
		if _args.has("hover"):
			_view().select(_next())
			await _wait(1.0)
			await _picture("hover_" + step)
			_view()._escape()
			await _wait(0.5)
	if _args.has("ov"):
		_view().set_base_view(StreetRouteRules.View.OVERVIEW)
		await _wait(2.4)
		await _picture("ov")
		await _time("ov")
		_view().set_base_view(StreetRouteRules.View.DECISION)
		await _wait(2.4)
	if _args.has("stills"):
		var id := _next()
		_view().select(id)
		await _wait(0.5)
		_view().select(id)
		var gone := 0.0
		for t in String(_args["stills"]).split(","):
			await _wait(float(t) - gone)
			gone = float(t)
			await _picture("in_%03d" % roundi(gone * 100.0))


## The middle time of a frame here, everything finished before the clock stops.
func _time(what: String) -> void:
	var took: Array[float] = []
	for i in int(_args.get("time", "0")):
		RenderingServer.force_sync()
		var from := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		await get_tree().process_frame
	if not took.is_empty():
		took.sort()
		print("ROOMS cost %s %.0f ms, %d draws, %d triangles" % [what, took[took.size() / 2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _film() -> void:
	await _stand(int(_args.get("from", str(FILM_AT))))
	_mark("film")
	await _wait(1.6)
	await _go()
	await _wait(1.2)
	while _game.gs.c.screen != BCampaignState.SCREEN_NETRUN:
		_game.apply_intent(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
		await _still_camera()
	await _wait(1.2)
	_view().set_base_view(StreetRouteRules.View.OVERVIEW)
	await _wait(2.6)
	_mark("cut")
	await _stand(_game.gs.c.street.depth - 1)
	_mark("on")
	await _wait(1.2)
	await _go()
	await _wait(1.2)
	_mark("end")


func _go() -> void:
	var id := _next()
	_view().select(id)
	await _wait(0.7)
	_view().select(id)
	await _still_camera()


## Before the choice after `steps` rooms.
func _stand(steps: int) -> void:
	ClimbStand.put(_game.gs, steps)
	_game.stage.leave()
	_game.refresh()
	while _view() == null or not _view().rig.is_prepared():
		await get_tree().process_frame
	if _args.has("powers"):
		var facts := _game.stage.run.facts()
		var gone := String(_args["powers"]).split(",")
		for i in facts.powers.size():
			facts.powers[i]["out"] = str(i) in gone
		(_view() as HelixRouteView).tell(facts)
	_view().rig.complete_move()
	await _still_camera()
	var g := _game.stage.run.graph
	if _args.has("map"):
		for id: String in _view().data.rooms():
			var r: Dictionary = _view().data.rooms()[id]
			_mark("%s %s%s" % [id, r["kind"], " elite" if r["elite"] else ""])
		_mark(str(g["edges"]) if (g as Dictionary).has("edges") else str((g as Dictionary).keys()))
	_mark("%s step %d of %d, %s, options %s" % [_view().get_script().get_global_name(), steps, g["layers"], _view().data.error, _game.stage.run.options])


func _next() -> String:
	for o: String in _game.stage.run.options:
		var r: Dictionary = _view().data.rooms()[o]
		var want := String(_args.get("want", ""))
		if String(r["kind"]) == want and not r["elite"] or want == "elite" and r["elite"]:
			return o
	return _game.stage.run.options[0]


func _view() -> WorldRouteView:
	return _game.stage.view


## Until no way into a room or out of it is running.
func _still_camera() -> void:
	for i in 3:
		await get_tree().process_frame
	while _game.stage.moving() or _game.stage.opening != null and _game.stage.opening.playing:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _picture(as_name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := String(_args.get("out", "user://climb"))
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, as_name])


func _mark(what: String) -> void:
	print("ROOMS %s frame %d" % [what, Engine.get_process_frames()])
