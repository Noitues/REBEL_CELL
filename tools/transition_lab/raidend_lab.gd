extends Control
## Lab of the group "raidend": how a raid ends, each sequence from its start state.
##   godot --path . res://tools/transition_lab/raidend_lab.tscn -- --edge=house|hq|report|keep|gain|choice [--raid=found] [--wide=160] [--stills=<dir>] [--light=amber|cold|fire|off]
## `--edge=report`: `--lost=<upgrade>`, `--again` a lost upgrade, a later raid; `--press=<seconds>` presses then.
## `--edge=keep`: `--none` keeps none, `--quick` as the player knows it; `--edge=gain`: `--room` for a raid with room for it.
## `--stills`: only pictures, one per state, instead of playing it.

const DIR := "res://tools/raid_board_lab/fixtures/"

var _view := RaidBoardView.new()
var _args := {}
var _house: RaidBoardHouse
var _lot: RaidBoardLot
var _ours: Array[int] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		_args[q[0]] = q[1] if q.size() > 1 else "1"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	match String(_args.get("edge", "house")):
		"hq":
			await _play_house(_args.get("raid", "last"), int(_args.get("wide", "240")))
		"keep":
			await _play_keep(_args.get("raid", "burned"))
		"gain":
			await _play_gain("burned" if _args.has("room") else "spoils")
		"choice":
			await _play_choice()
		"fell":
			await _play_fell()
		"end":
			await _play_end(_args.get("raid", "found"))
		"report":
			await _play_report(_args.get("raid", "found"), int(_args.get("wide", "160")))
		_:
			await _play_house(_args.get("raid", "found"), int(_args.get("wide", "160")))
	print("MOCK DONE")
	get_tree().quit()


## Opens raid `called` with the house of its last site standing, at frame `at` (-1: the last before it ends).
func _open(called: String, at: int = -1) -> void:
	var model := RaidBoardModel.read(DIR + "raid_%s.json" % called, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	var site: Dictionary = (model.data["targets"] as Array).back()
	var kind: String = _args.get("kind", site["kind"])
	var look := _view.look
	_lot = RaidBoardLot.find(model, int(site["corner"]), look, RaidBoardHouse.ground_of(kind), RaidBoardHouse.LOOK.set_back)
	if _lot == null:
		push_error("no lot for %s" % site["name"])
		return
	model.lots = [_lot.free]
	if at < 0:
		for i in model.frames.size():
			if model.frames[i]["phase"] in ["stay", "done"]:
				break
			at = i
	var came := 0
	for u: Dictionary in model.frames[at]["units"]:  # they stand at the door
		if not u["out"] and int(u["corner"]) >= 0 and came < int(_args.get("units", "4")):
			came += 1
			u["corner"] = site["corner"]
	_view.open(model, at)
	_house = RaidBoardHouse.new()
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	_house.build(kind, site["name"], signf(Vector2(_lot.out.y, -_lot.out.x).dot(Vector2(-cos(yaw), sin(yaw)))))
	_house.transform = _lot.place(look.metre)
	_view.stage._view.add_child(_house)
	for m: ShaderMaterial in _house._skins() + ([_house.ground_light] as Array[ShaderMaterial]):
		_view.stage._mats["house%d" % m.get_instance_id()] = m
	_view.stage.set_light(model.frames[at])


func _process(_delta: float) -> void:
	if _house != null:
		_house.shine_on(_view.stage.figures)


func _look_at_door(wide: float) -> void:
	_view._door = true
	_view.stage.safe = _view.look.event_safe
	_view._go_close(_view.stage.area_with(_lot.middle(), wide, 0.66))
	_view._stay = INF
	_view._in = 1.0
	_view._pan = 1.0
	_view.stage.push(_view._close, 1.0)
	_view.stage.quiet(_lot.middle(), 34.0, 1000.0)
	_view.marks.modulate.a = 0.0
	_view._hud.modulate.a = 0.0


func _play_house(called: String, wide: float) -> void:
	_open(called)
	_look_at_door(wide)
	await _wait(0.7)
	var lights := {"amber": RaidBoardHouse.Light.AMBER, "cold": RaidBoardHouse.Light.COLD, "fire": RaidBoardHouse.Light.FIRE, "off": RaidBoardHouse.Light.OFF}
	if _args.has("stills"):
		for l: String in (String(_args["light"]).split(",") if _args.has("light") else lights.keys()):
			if l.is_valid_float():
				_house.turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.COLD, l.to_float())
			else:
				_house.light(lights[l])
			_house.blow(l == "fire")
			await _wait(0.1)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(String(_args["stills"]).path_join("%s_%s.png" % [_args.get("tag", called), l]))
		return
	await _wait(0.8)
	await _turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.COLD, 0.6 if _house.kind != RaidBoardHouse.HQ else 1.0, 1.0 if _house.kind != RaidBoardHouse.HQ else _house.floor_share(0.83))
	await _wait(1.4)
	_house.light(RaidBoardHouse.Light.AMBER)
	await _wait(0.6)
	await _turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.OFF, 0.5, 1.0)
	await _wait(0.4)
	_house.blow(true)
	await _turn(RaidBoardHouse.Light.OFF, RaidBoardHouse.Light.FIRE, 0.3, 1.0)
	await _wait(1.6)


## From the last beat of an ending to NEXT.
func _play_report(called: String, wide: float) -> void:
	_open(called)
	_look_at_door(wide)
	var last: Dictionary = {}
	for f: Dictionary in _view.model.frames:
		if f["phase"] == "done":
			last = f["result"].duplicate()
	var clean: bool = last["clean"]
	var burns: bool = clean and not last["holds"]
	_house.end_dark(true)
	_house.light(RaidBoardHouse.Light.FIRE if burns else (RaidBoardHouse.Light.AMBER if clean else RaidBoardHouse.Light.COLD))
	_house.blow(burns)
	_view._hud.modulate.a = 1.0
	for c: Control in _view._hud.get_children():
		c.visible = c == _view.fuse
	_view.fuse.show_evidence(int(last["left"]), 100, [])
	var targets := (_view.model.data["targets"] as Array).map(func(g: Dictionary) -> String: return g["name"])
	if last["holds"] and not clean:
		_house.turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.COLD, _house.floor_share(last["share"] / 100.0))
	await _wait(0.8)
	var report := RaidBoardReport.new()
	add_child(report)
	report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	report.again = _args.has("again")
	report.lit = _view.stage.pixel(_lot.middle())
	var seen: Array = Array(_house.corners()).map(func(p: Vector3) -> Vector2: return _view.stage.camera.project(p))
	report.house = Rect2(seen[0], Vector2.ZERO)
	for p: Vector2 in seen:
		report.house = report.house.expand(p)
	for q: Dictionary in _view.model.data["crew"]:
		report.faces[q["sign"]] = _view.look.beacon_hue[StringName(q["cls"])]
	var next := RaidSticker.new("NEXT", UiTheme.DISPLAY) # TR
	add_child(next)
	next.reset_size()
	next.position = size - next.size - Vector2(60, 34)
	next.hide()
	report.told_all.connect(func() -> void:
		next.show()
		next.slap())
	report.open(_view.look.corporation, (_view.model.data["targets"] as Array).back()["name"], last, Vector2(size.x * 0.25, size.y * 0.52), false, targets.filter(func(n: String) -> bool: return n != "HQ") if targets.size() > 1 else [])
	if _args.has("lost"):
		report.lose(RaidUpgradeSticker.new(_view.look, _view.model.book, _args["lost"], 1), Vector2(size.x - 120.0, size.y * 0.8))
	if _args.has("press"):
		await _wait(float(_args["press"]))
		var press := InputEventKey.new()
		press.keycode = KEY_SPACE
		press.pressed = true
		Input.parse_input_event(press)
	await _wait(3.2)


func _raid(called: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % called, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))


func _frame_of(model: RaidBoardModel, phase: String) -> int:
	for i in model.frames.size():
		if model.frames[i]["phase"] == phase:
			return i
	return -1


func _next_sticker(word: String) -> RaidSticker:
	var b := RaidSticker.new(word, UiTheme.DISPLAY)
	add_child(b)
	b.reset_size()
	b.position = size - b.size - Vector2(60, 34)
	b.hide()
	return b


## The plays come back on the map, one is pointed at, one is kept (its places are drawn by the board's own marks).
func _play_keep(called: String) -> void:
	var model := _raid(called)
	var at := _frame_of(model, "keep")
	var plays: Array = model.frames[at]["keep"]
	model.frames[at]["keep"] = []
	_view.open(model, 0)
	_view.show_frame(at, true)
	_view.go.hide()
	var spoils := RaidBoardSpoils.new(_view.look)
	add_child(spoils)
	spoils.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var none := _next_sticker("KEEP NOTHING") # TR
	spoils.dealt.connect(func() -> void:
		none.show()
		none.slap())
	var show_work := func(q: Variant) -> void:
		if q == null:
			_view.marks._now.erase("built")
		else:
			_view.marks._now["built"] = q
		_view.marks.queue_redraw()
		_view.marks._under.queue_redraw()
	spoils.pointed_at.connect(func(i: int) -> void: show_work.call(plays[i] if i >= 0 else null))
	await _wait(0.6)
	spoils.open(plays, func(kind: String, id: int) -> Vector2: return _view.stage.pixel(model.corners[id] if kind == "GRID" else model.middle(id)[0]), false, _args.has("quick"))
	await _wait(1.3)
	for i in plays.size():
		spoils.point(i)
		await _wait(1.0)
	none.peel()
	if _args.has("none"):
		spoils.keep_none()
	else:
		spoils.keep(plays.size() - 1)
		show_work.call(plays.back())
	await _wait(1.5)


## An upgrade: with room one press; without, the pick and what goes for it.
func _play_gain(called: String) -> void:
	var model := _raid(called)
	var at := _frame_of(model, "gain")
	_view.open(model, 0)
	_view.pick.leaves = true
	_view.show_frame(at)
	await _wait(1.0)
	var took: Dictionary = model.frames[at + 1]["took"]
	if String(took["drop"]) != "":
		(_view.pick.offers[took["id"]] as Button).pressed.emit()
		await _wait(0.6)
		_view.pick._weigh(_view.pick.carried[took["drop"]], true)
		await _wait(0.7)
	_view.show_frame(at + 1)
	_view.go.hide()
	await _wait(2.4)


## The whole end of a recorded raid on the real board, from the step before it to its last frame; whoever plays reads for a moment and presses
## on. `--press=<seconds>`: a press so long after it is over. Prints when what begins.
func _play_end(called: String) -> void:
	var model := _raid(called)
	var at := _frame_of(model, "stay")
	at = (at if at >= 0 else _frame_of(model, "done")) - 1
	if _args.has("file"):
		_open_world(model)
		at = model.frames.size() - 3
	_view.open(model, at)
	await _wait(0.6)
	var began := Time.get_ticks_msec()
	var frames := [at]
	var next := func() -> void: frames[0] += 1
	_view.go_pressed.connect(next)
	_view.played.connect(func(_move: Dictionary) -> void: frames[0] += 1)
	frames[0] += 1
	var shown := at
	var t := 0.0
	var waited := 0.0
	var pointed := -1
	var phase := &""
	var pressed := not _args.has("press")
	while frames[0] < model.frames.size() and t < 40.0:
		if frames[0] != shown:
			shown = frames[0]
			waited = 0.0
			pointed = -1
			_view.show_frame(shown)
		if _view.phase != phase:
			phase = _view.phase
			print("%5.2f %s" % [t, phase])
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		if not pressed and t >= float(_args["press"]):
			pressed = true
			var press := InputEventKey.new()
			press.keycode = KEY_SPACE
			press.pressed = true
			Input.parse_input_event(press)
		var spoils: RaidBoardSpoils = _view.find_child("Spoils", true, false)
		var ready_ := _view.go.visible or _view.choice.stay != null and _view.choice.stay.visible
		waited = waited + d if ready_ and not spoils.motion_running() else 0.0
		match String(model.frames[shown]["phase"]):
			"stay":
				if waited > 0.8:
					var yes: bool = model.frames[shown + 1]["result"].get("stayed", false)
					(_view.choice.stay if yes else _view.choice.leave).pressed.emit()
			"keep":
				if waited > 0.7 * (pointed + 1) and pointed + 1 < spoils.plays.size():
					pointed += 1
					spoils.point(pointed)
				elif waited > 0.7 * (spoils.plays.size() + 1):
					spoils.chosen.emit(0)
			"gained", "kept":
				pass
			_:
				if waited > 1.2:
					frames[0] += 1
	print("%5.2f over" % t)
	var end: Dictionary = model.frames.filter(func(f: Dictionary) -> bool: return not (f["result"] as Dictionary).is_empty()).front()["result"]
	if RaidBoardEndings.hq_gone(end) and _args.has("file"):
		await _play_file()
	elif not RaidBoardEndings.hq_gone(end):
		_view.left.connect(func(record: RaidOverRecord) -> void: print("LEFT ", record.pose, record.marks, record.places, record.people, record.works.size()))
		_view.leave_board()
		await _view.left
	await _wait(0.8)


## `--file`: our HQ has fallen, and it goes on into the case file (H6), over the one World. Facts as in end_lab.
func _play_file() -> void:
	var world := World.of_session()
	var lost := HqLost.new()
	add_child(lost)
	lost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lost.play(world, _view, "hqfalls", _ours)
	await lost.ended
	print("up")
	var file := HqCaseFile.new()
	var d := DossierFacts.new()
	d.corporation_id = &"solace"
	d.corporation_name = "Solace Biosystems"
	d.boss_name = "THE BLOOM"
	d.cell_number = 3
	d.runs_started = 24
	d.runs_completed = 21
	d.raids_won = 5
	d.raids_lost = 2
	d.exploits_total = 5
	d.down = 1
	d.taken = 13
	d.home_max = 50
	d.heat = 97
	d.heat_max = 100
	d.heat_marks.assign([25, 50, 75])
	d.heat_levels.assign([25, 50, 75])
	for who: String in ["Relay", "Fuse", "Rook", "Hex"]:
		d.crew.append({"id": StringName(who), "name": who, "class_id": &"ghost", "class_name": "GUNNER", "rank": 3, "alive": who != "Rook", "runs": 5, "post": ""})
	d.deaths = 1
	d.most_troublesome = d.crew[1]
	file.with_file(HqCaseFile.End.LOST, d, [] as Array[Dictionary])
	var facts := HqFacts.new()
	facts.corp_name = "Solace"
	facts.ours = _ours
	for i in 5:
		facts.powers.append({"name": CityLabCampaign.POWERS[i], "out": false})
	add_child(file)
	file.setup(world, facts)
	file.play()
	await file.rested
	await _wait(1.2)


## The World as the campaign has it before this raid's end; for the film: the recording's HQ stands in another district than campaign 1's.
func _open_world(model: RaidBoardModel) -> void:
	var world := World.of_session()
	var campaign := CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	var home := model.target_at((model.data["targets"] as Array).size() - 1)
	var ground := {}
	for id: int in campaign.sites:
		if world.at(id).distance_to(home) < 2600.0:
			_ours.append(id)
	for id in range(1, 25):
		ground[id] = Vector4(1.0 if id in _ours else 0.0, 0, 0, 0)
	world.set_ground(ground)
	world.set_spots([])
	world.set_fires([])
	world.core.set_powers([true, true, true, true, true])
	CityMeshes.of_session().prepare_near("hqfalls", model)
	print("ours ", _ours)


## A place falls and the last raid goes on: from the step before it.
func _play_fell() -> void:
	var model := _raid("fell")
	_view.open(model, 3)
	await _wait(0.6)
	_view.show_frame(4)
	await _wait(2.2)
	_view.choice.leave.pressed.emit()
	for i in range(5, 7):
		_view.show_frame(i)
		await _wait(2.6)


## GET OUT, then STAY, before the house.
func _play_choice() -> void:
	_open("stay")
	_look_at_door(160.0)
	await _wait(0.8)
	var choice := RaidBoardChoice.new()
	add_child(choice)
	choice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	choice.open(_view.stage.pixel(_lot.middle()) - Vector2(170, 0))
	await _wait(1.5)


func _turn(was: RaidBoardHouse.Light, now: RaidBoardHouse.Light, seconds: float, most: float) -> void:
	var t := 0.0
	while t < seconds:
		_house.turn(was, now, most * t / seconds)
		await get_tree().process_frame
		t += get_process_delta_time()
	_house.turn(was, now, most)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
