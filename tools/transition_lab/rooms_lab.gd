extends "res://tools/transition_lab/rooms_today.gd"
## Plays one room edge of the storyboard group "rooms" from its start state, in the real netrun scene (stage 2).
## User args: --edge=C1|C1e|C1r|C3|C5|C5w|C6|C8|D2   --seed=<n>   --after=<seconds after the edge, default 0.8>
## --stills=0.1,0.3,...  --out=<dir>: instead of playing, a picture at each of these times of the edge (three frames each, so it is
## quick on a machine without a GPU). `won`: the door opening after a won fight, --bare=1 without the fight's page before it. --back=0.1,...: then the way out of the same room, its pictures as <edge>_back_<time>.png.
## --world=1: the run stands on the World, not on the old city.
## --gap=<layers>: THE BLOOM's front so far behind us at the start; --creep=<layers>: it comes so much nearer once the edge is over; --show=<seconds>: so long in the street before the edge begins.
## C4 (an event): --event=<id> gives it that story; --choice=<n from 0>: after --read=<seconds> on its page that answer is given (--fight=<enemy id>: it is a fight), and what follows is played.
## grid: GRID VIEW up to the city and back, a room chosen before; --read=<seconds> over the city.
## --measure=1: what the kept street costs: memory with and without it, frame time on a room's page with it asleep. Dev tool.

const EDGES := {"C1": ["router", "in"], "C1e": ["elite", "in"], "C1r": ["server_rack", "in"], "C3": ["mainframe", "in"],
	"C5": ["rest", "in"], "C5w": ["workshop", "in"], "C8": ["cache", "in"], "C4": ["terminal", "in"], "C6": ["rest", "out"], "D2": ["router", "out"], "won": ["router", "won"], "grid": ["router", "grid"]}
const MEASURE_FRAMES := 20


func _play() -> void:
	RunWorld.forced = _args.has("world")
	var edge: Array = EDGES.get(String(_args.get("edge", "C1")), EDGES["C1"])
	_net = load(SCENE).instantiate()
	add_child(_net)
	var target := &""
	for i in 40:
		_net.new_campaign(int(_args.get("seed", "1")) + i)
		if RunManager.start_run() == null:
			continue
		target = _stand_before(RunManager.netrun, String(edge[0]))
		if target != &"":
			_mark("seed %d room %s" % [int(_args.get("seed", "1")) + i, target])
			break
	if target == &"":
		_mark("no such room")
		get_tree().quit(1)
		return
	if _args.has("gap"):
		var b: BloomState = RunManager.netrun.run.corp_theme.solace
		b.front_milli = b.layer_milli - int(float(_args["gap"]) * 1000.0)
	_net._show_current()
	var view: StreetRouteView = _net.street_view
	while not view.rig.is_prepared():
		await get_tree().process_frame
	_mark("street stands")
	await _wait(float(_args.get("show", "0")))
	view.select(String(target))
	await _frames(3)
	view.rig.complete_move()
	await _wait(0.4)
	if String(edge[1]) == "grid":
		await _city_and_back(String(_args.get("stills", "")))
		RunManager.delete_save()
		get_tree().quit()
		return
	if String(edge[1]) != "in" or _args.has("measure"):
		await _go_in_at_once()
	if _args.has("measure"):
		await _measure()
	elif String(edge[1]) == "won":
		await _won(String(_args.get("stills", "")))
	else:
		if String(edge[1]) == "in":
			_mark("press")
			_net.confirm_route_node()
			if _args.has("event"):
				RunManager.netrun.run.event_id = StringName(_args["event"])
			await _edge(String(_args.get("edge", "C1")), String(_args.get("stills", "")))
			if _args.has("choice"):
				await _answer()
		if String(edge[1]) == "out" or _args.has("back") and not _args.has("choice"):
			await _wait(0.4)
			_mark("press")
			_leave()
			if RunManager.netrun.run.phase == RunState.Phase.REWARD:
				await _wait(0.6)
				_net.proceed_rewards(true)
			await _edge(String(_args["edge"]) + ("_back" if _args.has("back") else ""), String(_args.get("back", _args.get("stills", ""))))
	RunManager.delete_save()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## GRID VIEW and back; pictures at the seconds `stills` after the press, and the same after the press back ("down_").
func _city_and_back(stills: String) -> void:
	_mark("press")
	_net.look_at_city()
	await _pictures("up", stills)
	if _net.city_look._going:
		await _net.city_look.arrived
	_mark("over the city")
	await _wait(float(_args.get("read", "1.5")))
	await _pictures("city", "0" if stills != "" else "")
	_mark("back")
	_net.city_look.go_back()
	await _pictures("down", stills)
	while _net.city_look != null:
		await get_tree().process_frame
	_mark("edge over")
	await _wait(0.8)
	await _pictures("street", "0" if stills != "" else "")
	_mark("end")


func _pictures(as_name: String, times: String) -> void:
	var gone := 0.0
	for at in times.split(",", false):
		await _wait(float(at) - gone)
		gone = float(at)
		await RenderingServer.frame_post_draw
		var dir := String(_args.get("out", "user://rooms_lab"))
		DirAccess.make_dir_recursive_absolute(dir)
		get_viewport().get_texture().get_image().save_png("%s/grid_%s_%03d.png" % [dir, as_name, int(gone * 100.0)])


## Into the room without its way in.
func _go_in_at_once() -> void:
	_net.confirm_route_node()
	if _net.passage != null:
		_net.passage.complete_motion()
	await _frames(3)


## The answer to an event, and the way that follows it.
func _answer() -> void:
	await _wait(float(_args.get("read", "1.0")))
	_mark("answer")
	if _args.has("fight"):
		var fight := EventFightData.new()
		fight.enemy_id = StringName(_args["fight"])
		RunManager.netrun._start_event_fight(fight)
		_net._show_current()
	else:
		_net.choose_event(int(_args["choice"]))
	while _net.passage == null:
		await get_tree().process_frame
	_mark("on")
	await _edge("C4_on", String(_args.get("back", "")))


## Plays the passage that has just started, or takes pictures of it at `stills`.
func _edge(as_name: String, stills: String) -> void:
	var p: RoomPassage = _net.passage
	if p == null:
		_mark("nothing plays")
		return
	if stills == "":
		await p.ended
		_mark("edge over")
		if _args.has("creep"):
			RunManager.netrun.run.corp_theme.solace.front_milli += int(float(_args["creep"]) * 1000.0)
			_net._sync_bloom()
		await _wait(float(_args.get("after", "0.8")))
		_mark("end")
		return
	var dir := String(_args.get("out", "user://rooms_lab"))
	DirAccess.make_dir_recursive_absolute(dir)
	p.set_process(false)
	for at in stills.split(","):
		if is_instance_valid(p) and p.playing:
			p._process(maxf(0.0, float(at) - p.elapsed()))
			await _frames(2)
			if is_instance_valid(p) and p.playing:
				p._process(0.0)
		await _frames(1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [dir, as_name, int(round(float(at) * 100.0))])
		_mark("still " + at)


## The room of a won fight: the lock gives.
func _won(stills: String) -> void:
	var v: StreetRouteView = _net.street_alive()
	if _args.has("bare"):
		_net._panel_host.visible = false
	await _wait(0.4)
	_mark("won")
	v.win_room()
	if stills == "":
		await _wait(Motion.seconds(&"room_won") + float(_args.get("after", "0.8")))
		return
	var tw := v._win_tween
	tw.pause()
	var dir := String(_args.get("out", "user://rooms_lab"))
	DirAccess.make_dir_recursive_absolute(dir)
	for at in stills.split(","):
		v._show_won(clampf(float(at) / Motion.seconds(&"room_won"), 0.0, 1.0))
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/won_%03d.png" % [dir, int(round(float(at) * 100.0))])
		_mark("still " + at)


func _measure() -> void:
	var a: float = await _ms_per_frame()
	var held := _memory()
	_net._drop_kept_street()
	await _frames(6)
	var without := _memory()
	var b: float = await _ms_per_frame()
	print("ROOMS measure: asleep %.1f ms a frame, without %.1f ms; video %.1f MB with, %.1f MB without; objects %.1f MB with, %.1f MB without" % [
		a, b, held.x, without.x, held.y, without.y])


func _ms_per_frame() -> float:
	await _frames(3)
	var t0 := Time.get_ticks_usec()
	await _frames(MEASURE_FRAMES)
	return float(Time.get_ticks_usec() - t0) / 1000.0 / float(MEASURE_FRAMES)


## Video memory and static memory now (MB).
func _memory() -> Vector2:
	return Vector2(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)), float(OS.get_static_memory_usage())) / 1048576.0
