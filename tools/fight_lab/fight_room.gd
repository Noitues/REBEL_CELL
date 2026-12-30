extends "res://tools/transition_lab/rooms_lab.gd"
## The whole fight in the run's own room, on recorded fights: street, in at the window, the lock on the door, turns, won (the ring breaks,
## the store, loot, out by the window) or lost (dark, a photo out of the ring's middle). Real street, passages and `RoomLock`; the ring,
## papers and hand are the PLACEHOLDER of this lab, in the place where the real fight screen goes.
## User args: --fight=router|elite|server_rack|lost|boss   --from=<first turn, default the last but one>   --seed=<n>
## --out=<dir>: writes stills of the named moments (fast without a GPU) and quits; without it the fight plays once in real time.
## --only=<part of a name>: only those stills.

const FIGHTS := {"router": "solace_router", "elite": "solace_elite", "server_rack": "solace_server_rack", "lost": "solace_lost", "boss": "solace_boss"}
const ROOM_OF := {"router": "router", "elite": "elite", "server_rack": "server_rack", "lost": "router", "boss": "elite"}
const PHASE_AT: Array[int] = [6, 3]  ## RULES.md, AUTOCLAVE: phase 2 at 6 corp wedges or fewer, phase 3 at 3 or fewer
const PICK_WAIT := 0.9
const LOOT: Array[String] = ["RANGE", "AMP", "VIRUS"]
const PAY := 60

var _view: StreetRouteView
var _lock: RoomLock
var _glass: LockGlass
var _face: FightFace
var _screen: FightScreen
var _over: Control
var _loot := 0.0
var _picked := -1
var _photo := 0.0
var _room := ""
var _stills := ""
var _red := 0.0
var _held := 0.0


func _play() -> void:
	var fight := String(_args.get("fight", "router"))
	_stills = String(_args.get("out", ""))
	if _stills != "":
		DirAccess.make_dir_recursive_absolute(_stills)
	if not await _street(String(ROOM_OF[fight])):
		get_tree().quit(1)
		return
	_hide_the_rest()
	var elite := fight == "elite" or fight == "boss"
	var plan := "in_lock_elite" if elite else "in_lock"
	_lock = RoomLock.hang(_view, _room, StreetRouteConfigData.shipped().passages[plan], fight == "boss")
	_mount_stand_in()
	var last := _turns(String(FIGHTS[fight]))
	var from := int(_args.get("from", str(maxi(1, last - 1))))
	var take := FightTake.new(FightRecord.new(String(FIGHTS[fight]), from))
	_show(take.at(0.0))
	await _still("s0_street")
	await _in(plan)
	for n in range(from, last + 1):
		take = FightTake.new(FightRecord.new(String(FIGHTS[fight]), n))
		await _turn(take, n)
		if fight == "boss" and n < last:
			await _boss_phase(FightTake.new(FightRecord.new(String(FIGHTS[fight]), n + 1)))
	var end := take.at(take.send + FightTake.PRESS + take.acting_s() + FightTake.REST * 0.9)
	end["gone"] = 1.0
	if fight in ["lost", "boss"]:
		await _lost(end)
	else:
		await _won(_ours_all(end))
		await _out()
	_mark("end")
	RunManager.delete_save()
	get_tree().quit()


## The real netrun, one block before a room of `kind`, its street drawn.
func _street(kind: String) -> bool:
	_net = load(SCENE).instantiate()
	add_child(_net)
	for i in 40:
		_net.new_campaign(int(_args.get("seed", "1")) + i)
		if RunManager.start_run() != null:
			_room = String(_stand_before(RunManager.netrun, kind))
		if _room != "":
			break
	if _room == "":
		return false
	_net._show_current()
	_view = _net.street_view
	while not _view.rig.is_prepared():
		await get_tree().process_frame
	_view.select(_room)
	await _frames(3)
	_view.rig.complete_move()
	return true


## The old game's windows go: what is left is the street.
func _hide_the_rest() -> void:
	var n: Node = _view
	while n != self:
		for s in n.get_parent().get_children():
			if s != n and (s is CanvasItem or s is CanvasLayer):
				s.visible = false
		n = n.get_parent()


func _mount_stand_in() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(1000, 1000)
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_face = FightFace.new()
	port.add_child(_face)
	add_child(port)
	var layer := CanvasLayer.new()
	add_child(layer)
	_glass = LockGlass.new()
	_glass.lock = _lock
	layer.add_child(_glass)
	_screen = FightScreen.new()
	_screen.visible = false
	layer.add_child(_screen)
	_over = Control.new()
	_over.draw.connect(_draw_over)
	layer.add_child(_over)
	_lock.face = port.get_texture()


func _show(d: Dictionary) -> void:
	_face.show_it = d
	_screen.show_it = d


func _in(plan: String) -> void:
	_mark("press")
	var p := RoomPassage.new()
	add_child(p)
	p.elite_stands.connect(func(foe: float, level: float) -> void:
		_glass.grown = foe
		_glass.level = lerpf(0.55, 1.0, level))
	p.start(_view, _room, plan)
	var needles := float(StreetRouteConfigData.shipped().passages[plan]["hand"])
	_screen.visible = true
	_screen.shown = 0.0
	_screen.needles = 0.0
	if _stills == "":
		while is_instance_valid(p) and p.playing:
			_settle_in(p.elapsed(), needles)
			await get_tree().process_frame
	else:
		p.set_process(false)
		for at: float in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
			p._process(at - p.elapsed())
			_settle_in(at, needles)
			await _still("s1_in_%03d" % int(at * 100.0))
		p._process(5.0)
	_lock.on_glass = true
	_level(float(StreetRouteConfigData.shipped().rooms["lock"]["take"]["rest_level"]))
	_glass.grown = 1.0
	_glass.level = 1.0
	_screen.needles = 1.0
	if _stills == "":
		await _run(0.25, func(t: float) -> void: _screen.shown = t / 0.25)
	_screen.shown = 1.0
	await _still("s2_rest")


## The ring goes from the door to the glass when the camera stands; needles bite just before the hand comes.
func _settle_in(t: float, needles: float) -> void:
	_lock.on_glass = t >= 0.6
	# The street's light falls to the fight's in two steps as the camera comes to stand.
	if t >= 0.5:
		if _held == 0.0:
			_held = 1.0
			_lock.hold_light()
		var rest := float(StreetRouteConfigData.shipped().rooms["lock"]["take"]["rest_level"])
		_level(lerpf(1.0, rest, 0.5) if t < needles - 0.12 else rest)
	_screen.needles = clampf((t - needles + 0.15) / 0.15, 0.0, 1.0)


func _level(k: float) -> void:
	var s := LockTake.rest(StreetRouteConfigData.shipped().rooms["lock"]["take"])
	s["level"] = k
	_lock.put(s)


func _turn(take: FightTake, n: int) -> void:
	var full := take.total() if not take.rec.next.is_empty() else take.send + FightTake.PRESS + take.acting_s()
	if _stills == "":
		await _run(full, func(t: float) -> void: _show(take.at(t)))
		return
	for m: Array in [["plan", 0.3], ["held", take.send - 0.9], ["act", take.send + FightTake.PRESS + take.acting_s() * 0.5]]:
		_show(take.at(m[1]))
		await _still("t%d_%s" % [n, m[0]])


## The corp has so few wedges now that its boss changes: one bar of the door falls for each step.
func _boss_phase(next: FightTake) -> void:
	var corp := 12 - int(next.at(0.0)["ours"])
	var was := roundi(_red * 2.0)
	var now := (1 if corp <= PHASE_AT[0] else 0) + (1 if corp <= PHASE_AT[1] else 0)
	if now <= was:
		return
	_show(next.at(0.0))
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	var red := _red
	_red = now / 2.0
	var step := func(t: float) -> void:
		var s := LockTake.phase(cfg, t, red, _red)
		_lock.put(s)
		_lock.set_bars(RoomLock.BARS - was, float(s["bar"]))
	if _stills == "":
		await _run(LockTake.phase_seconds(cfg), step)
	else:
		for at: float in [0.12, 0.18, LockTake.phase_seconds(cfg)]:
			step.call(at)
			await _still("p%d_%03d" % [now + 1, int(at * 100.0)])
	step.call(LockTake.phase_seconds(cfg))


func _won(end: Dictionary) -> void:
	_show(end)
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	var step := func(t: float) -> void:
		var s := LockTake.won(cfg, t)
		_lock.put(s)
		_screen.shown = s["glass"]
		_screen.needles = s["glass"]
		_loot = s["loot"]
		_over.queue_redraw()
	if _stills == "":
		await _run(LockTake.won_seconds(cfg), step)
		await _wait(PICK_WAIT)
	else:
		for at: float in [0.1, 0.4, 0.62, 0.72, 0.85, LockTake.won_seconds(cfg)]:
			step.call(at)
			await _still("w_%03d" % int(at * 100.0))
	step.call(LockTake.won_seconds(cfg))
	_picked = 1
	_over.queue_redraw()
	if _stills == "":
		await _wait(0.35)
	_loot = 0.0
	_over.queue_redraw()


func _lost(end: Dictionary) -> void:
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	var step := func(t: float) -> void:
		var s := LockTake.lost(cfg, t)
		_lock.put(s)
		_screen.shown = s["glass"]
		_screen.needles = s["glass"]
		_show(_drained(end, s["drain"]))
		_glass.level = lerpf(1.0, 0.5, s["drain"])
		_photo = clampf((t - LockTake.lost_seconds(cfg)) / 0.25, 0.0, 1.0)
		_over.queue_redraw()
	if _stills == "":
		await _run(LockTake.lost_seconds(cfg) + 0.25, step)
		step.call(LockTake.lost_seconds(cfg) + 0.25)
		await _wait(1.0)
		return
	for at: float in [0.1, 0.3, 0.5, 0.6, 0.75]:
		step.call(at)
		await _still("l_%03d" % int(at * 100.0))


func _out() -> void:
	var visited: Array = []
	for id in RunManager.netrun.run.visited:
		visited.append(String(id))
	visited.append(_room)
	var next: Array = []
	for n in RunManager.netrun.run.map.all_nodes():
		if String(n["id"]) == _room:
			for id in n["next"]:
				next.append(String(id))
	var p := RoomPassage.new()
	add_child(p)
	_screen.visible = false
	_lock.on_glass = false
	p.page_due.connect(func() -> void: _view.set_run_state(_room, visited, next, false))
	p.start(_view, _room, "out")
	if _stills == "":
		await p.ended
		await _wait(0.8)
		return
	p.set_process(false)
	for at: float in [0.1, 0.25, 0.4, 0.6]:
		p._process(at - p.elapsed())
		await _still("x_out_%03d" % int(at * 100.0))
	p._process(5.0)
	await _still("x_street")


func _run(seconds: float, step: Callable) -> void:
	var t0 := _t
	while _t - t0 < seconds:
		step.call(_t - t0)
		await get_tree().process_frame
	step.call(seconds)


func _still(as_name: String) -> void:
	if _stills == "" or _args.has("only") and not as_name.contains(String(_args["only"])):
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_stills, as_name])
	_mark("still " + as_name)


static func _turns(file: String) -> int:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/fight_lab/fixtures/%s.json" % file))
	return (all["turns"] as Array).size()


## The recording's end: all twelve ours.
static func _ours_all(end: Dictionary) -> Dictionary:
	var d := end.duplicate(true)
	for w: Dictionary in d["wedges"]:
		w["us"] = FightTake.shown_ours(w)
		w["turned"] = 0.0
		for key: String in ["hot", "dim", "hit", "threat"]:
			w[key] = 0.0
	d["lines"] = []
	return d


## The ring as it dies: from the top down what was ours is theirs.
static func _drained(end: Dictionary, k: float) -> Dictionary:
	var d := _ours_all(end)
	for i in 12:
		var w: Dictionary = d["wedges"][i]
		var from_top := absf(float(i if i <= 6 else 12 - i)) / 6.0
		if bool(w["us"]):
			w["turned"] = clampf(k * 1.6 - from_top * 0.6, 0.0, 1.0)
	return d


func _draw_over() -> void:
	if _loot > 0.0:
		var slots := _lock.loot_px(LOOT.size())
		for i in slots.size():
			if _picked >= 0 and i != _picked:
				continue
			var at := slots[i].get_center() + Vector2(0.0, 46.0 * (1.0 - _loot))
			var k := slots[i].size.x / 140.0
			_over.modulate.a = _loot
			FightParts.card(_over, at, (i - 1) * 0.03, k, LOOT[i], ["loot %d" % (i + 1)], 1, 0.0)
		var top: Vector2 = _lock.ring_px()["center"]
		FightParts.text(_over, top + Vector2(0, -176), "+%d" % roundi(PAY * _loot), 54, Palette.CELL_ACID, Palette.INK)
	if _photo > 0.0:
		_over.modulate.a = 1.0
		var c: Vector2 = _lock.ring_px()["center"]
		var k := lerpf(0.35, 1.0, _photo)
		_over.draw_set_transform(c, -0.05 * _photo, Vector2(k, k))
		_over.draw_rect(Rect2(-92, -112, 184, 224), Palette.PAPER)
		_over.draw_rect(Rect2(-78, -98, 156, 156), Palette.DESK_METAL)
		FightParts.text(_over, Vector2(0, -20), "RUNNER", 34, Palette.DISABLED)
		_over.draw_line(Vector2(-66, -86), Vector2(66, 46), Palette.HARM, 12.0)
		_over.draw_line(Vector2(66, -86), Vector2(-66, 46), Palette.HARM, 12.0)
		_over.draw_set_transform(Vector2.ZERO)
