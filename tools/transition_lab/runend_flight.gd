extends "res://tools/fight_lab/fight_room.gd"
## Lab: a run's end as one flight, on the real pieces: the last turn of a recorded fight on the ring on the room's door (group fight), the
## end in that room and before its house (`RunEndStage`, `EndWorld`), up to the city and what it tells (group answer, E1 and E2).
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/runend_flight.tscn -- --fight=lost     (D3)
##   ... --fight=lost --net   (the safety net catches them)
##   ... --fight=server_rack   (D4: the ring breaks, the loot, TAKEN)
## Prints "RUNEND <what> frame <n>" at every joint.

const READ := 0.8
const TAIL := 1.6
## Only the end of the fight's last turn is played (s before SEND IT).
const BEFORE_SEND := 0.6
## Whoever ran: ROOK, a place of `CityLabCampaign.crew`.
const RUNNER := 2
const HUB := 0.56  # the ring's empty middle, of its radius

var _view_up := AnswerView.new()
var _stage: RunEndStage
var _under := CanvasLayer.new()


func _play() -> void:
	_under.layer = 2
	add_child(_under)
	_view_up.visible = false
	_under.add_child(_view_up)
	_view_up.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await super()


## In the room at once.
func _in(plan: String) -> void:
	var p := RoomPassage.new()
	add_child(p)
	p.start(_view, _room, plan)
	if p.playing:
		p.complete_motion()
	_lock.on_glass = true
	_lock.hold_light()
	_glass.level = 1.0
	_screen.visible = true
	_screen.shown = 1.0
	_screen.needles = 1.0
	await _frames(2)


func _turn(take: FightTake, _n: int) -> void:
	if not take.rec.next.is_empty():
		return
	var from := maxf(0.0, take.send - BEFORE_SEND)
	_say("SEND IT")
	await _run(take.send + FightTake.PRESS + take.acting_s() - from, func(t: float) -> void: _show(take.at(from + t)))


func _lost(end: Dictionary) -> void:
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	var step := func(t: float) -> void:
		var s := LockTake.lost(cfg, t)
		_lock.put(s)
		_screen.shown = s["glass"]
		_screen.needles = s["glass"]
		_show(_drained(end, s["drain"]))
		_glass.level = lerpf(1.0, 0.5, s["drain"])
	_say("the last hit")
	await _run(LockTake.lost_seconds(cfg), step)
	await _frames(1)
	var page := Control.new()  # the fight's own screen, as the stage knows one
	_glass.get_parent().add_child(page)
	page.visibility_changed.connect(func() -> void: (_glass.get_parent() as CanvasLayer).visible = page.visible)
	_make_stage(RunEndStage.NET if _net_caught() else RunEndStage.DOWN)
	_stage.photo_due.connect(func() -> void:
		var ring := _lock.ring_px()
		var hub := Vector2.ONE * float(ring["radius"]) * HUB
		_stage.lay_fight(page, ImageTexture.create_from_image(get_viewport().get_texture().get_image()), Rect2((ring["center"] as Vector2) - hub * 0.5, hub)))
	_stage.seek(LockTake.lost_seconds(cfg) - 0.001)
	_stage.play()
	while not _stage.waiting():
		await get_tree().process_frame
	await _wait(READ)
	_say("CONTINUE")
	_stage.go_on()
	await _home(true)


func _net_caught() -> bool:
	return "--net" in OS.get_cmdline_user_args()


func _out() -> void:
	_screen.visible = false
	_glass.visible = false
	_lock.on_glass = false
	_make_stage(RunEndStage.TAKEN)
	_say("taken")
	_stage.play()
	await _home(false)


func _make_stage(edge: StringName) -> void:
	var over := CanvasLayer.new()
	over.layer = 3
	add_child(over)
	_stage = RunEndStage.new()
	over.add_child(_stage)
	var view := _view as WorldRouteView
	var place := EndWorld.new(view.ground().world, String((view.data.rooms()[_room] as Dictionary)["bay"]), view.room_now)
	place.lift = EndWorld.fight_lifts(view)
	var before := _case(edge != RunEndStage.TAKEN).before
	var who := before.crew[RUNNER]
	_stage.setup(edge, place, {"class_id": CityHandPhoto.FACES[who["cls"]], "id": &"rook", "name": who["sign"]},
		{"from": before.heat, "to": _case(edge != RunEndStage.TAKEN).after.heat, "max": 100, "marks": before.lines}, tr(RunManager.corporation.display_name))


## The city before and after this run, which stands at the street's own place.
func _case(lost: bool) -> AnswerCases:
	var site := (_view.data as WorldRouteData).site
	var c := AnswerCases.new()
	var ours: Array[int] = []
	ours.assign(AnswerCases.FIRST.filter(func(id: int) -> bool: return id != site))
	var caught := lost and _net_caught()
	c._run(site, RUNNER, ours, [site], 7, 14, [site] if lost else [1, 4, 6].filter(func(id: int) -> bool: return id != site), lost and not caught, 0, caught)
	return c


## TO THE CITY: the camera goes on from where it stands, the city view has the photo and the Heat line from the first frame.
func _home(lost: bool) -> void:
	if _stage.motion_running():
		await _stage.rested
	await _wait(READ)
	_say("TO THE CITY")
	_stage.verb.pressed.emit()
	var world := World.of_session()
	var stands := world.shown()
	_case(lost).open_in(_view_up)
	world.show_from(stands)
	_view_up.take_over(_stage)
	_under.visible = true  # the old screens were hidden, this with them
	_net.visible = false
	_view_up.play()
	await _wait(_view_up.way_seconds())
	_say("the news")
	await _wait(_view_up.seconds() - _view_up.way_seconds() + TAIL)
	_say("end")


func _say(what: String) -> void:
	print("RUNEND %s frame %d" % [what, Engine.get_process_frames()])
