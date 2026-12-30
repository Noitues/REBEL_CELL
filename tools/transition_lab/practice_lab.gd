extends Control
## Plays edge A6 of group "firstnight" (docs/storyboards/transitions/A6_tutorial.md): from the start page home to our own room, a turn of the
## stand-in fight (tools/fight_lab, a recorded one) with the first lessons, and back to the start page. The rows of the page are stand-ins.
##   bash tools/cloud/render.sh out.avi 24 res://tools/transition_lab/practice_lab.tscn -- --edge=A6
## `--edge=A6_in`, `--edge=A6_home` only one way; `--stills=<dir>` pictures at STILLS; `--skip=<s>` presses a key so many seconds in.

const IN_STILLS: Array[float] = [0.0, 0.3, 0.6, 0.8, 0.95, 1.1, 1.2, 1.3, 1.4, 1.55, 1.7, 1.95]
const HOME_STILLS: Array[float] = [0.15, 0.3, 0.5, 0.8, 1.2, 1.45]
const ROWS := [["BREACH", VerbSticker.Fill.PINK, -3.0], ["SIMULATE", VerbSticker.Fill.GLITCH, 2.0], ["OVERTHROW", VerbSticker.Fill.BLUE, -2.0]]
const ROW_AT := Vector2(70, 330)
const ROW_STEP := 104.0
const RECORD := "solace_router"

var view := CityView.new()
var flight := PracticeFlight.new()
var house: OurHouse
var title: CityPose
var _rows: Array[VerbSticker] = []
var _ring := FightFace.new()
var _screen := FightScreen.new()
var _take := FightTake.new(FightRecord.new(RECORD, 1))
var _stills := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "A6"
	var skip := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
		elif a.begins_with("--stills="):
			_stills = a.trim_prefix("--stills=")
		elif a.begins_with("--skip="):
			skip = float(a.trim_prefix("--skip="))
	var campaign := CityLabCampaign.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	view.end_motion()
	view.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Control in [view.marks, view.hand, view.line]:
		c.visible = false
	_light_all()
	house = view.stage.put_home()
	house.set_light(1.0)
	house.set_face(_drawn_ring())
	add_child(_screen)
	_screen.visible = false
	for i in ROWS.size():
		var s := VerbSticker.new(ROWS[i][0], ROWS[i][1], 58, ROWS[i][2], String(ROWS[i][0]).to_lower())
		(flight if i == 1 else self).add_child(s)
		s.position = ROW_AT + Vector2(0, i * ROW_STEP)
		_rows.append(s)
	add_child(flight)
	var night := FirstNight.new()
	night._stage = view.stage
	title = night.before_us()
	night.free()
	view.stage.stand_at(title)
	await get_tree().process_frame
	if _stills != "":
		await _take_stills()
		get_tree().quit()
		return
	if edge != "A6_home":
		await _wait(0.8)
	flight.go_in(view.stage, house, title, _rows[1])
	_slide(true)
	if skip >= 0.0:
		get_tree().create_timer(skip).timeout.connect(flight.complete_motion)
	if edge == "A6_home":
		flight.complete_motion()
	else:
		await flight.arrived
	_deal(true)
	if edge == "A6":
		await _fight()
	else:
		await _wait(1.0)
	if edge == "A6_in":
		get_tree().quit()
		return
	_deal(false)
	flight.go_home()
	get_tree().create_timer(1.0).timeout.connect(_slide.bind(false))
	await flight.home
	await _wait(1.4)
	get_tree().quit()


## The start page shows the city with every light on, and their HQ.
func _light_all() -> void:
	var all := {}
	for id: int in view.model.sites:
		all[id] = Vector4(1, 0, 0, 0)
	view.stage.set_ground(all)
	view.stage.set_spots([])
	view.stage.set_fires([])
	view.stage.set_home_light(330.0, 1.0)
	var hq := view.stage.put_hq()
	hq.set_powers([true, true, true, true, true] as Array[bool])
	hq.set_light(9000.0, -1.0)


func _drawn_ring() -> Texture2D:
	var port := SubViewport.new()
	port.size = Vector2i(1000, 1000)
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port.add_child(_ring)
	add_child(port)
	_show_fight(0.0)
	return port.get_texture()


func _show_fight(t: float) -> void:
	_ring.show_it = _take.at(t)
	_screen.show_it = _ring.show_it


func _slide(out: bool) -> void:
	for i: int in [0, 2]:
		var t := _rows[i].create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if out else Tween.EASE_OUT)
		t.tween_property(_rows[i], "position:x", -520.0 if out else ROW_AT.x, 0.25)


## The hand and the papers of the fight come, or go.
func _deal(come: bool) -> void:
	_screen.visible = true
	var t := create_tween()
	t.tween_property(_screen, "modulate:a", 1.0 if come else 0.0, 0.25).from(0.0 if come else 1.0)


## One recorded turn, its first lessons, and won.
func _fight() -> void:
	var t := 0.0
	var said := &""
	flight.lesson(&"goal", Vector2(640, 545))
	await _wait(1.3)
	while t < _take.total():
		_show_fight(t)
		var say := &"card" if t < _take.send - 0.4 else (&"send" if t < _take.send + 0.1 else &"attack")
		if say != said:
			said = say
			flight.lesson(say, {&"card": Vector2(640, 545), &"send": Vector2(1010, 560), &"attack": Vector2(640, 545)}[say])
		await get_tree().process_frame
		t += get_process_delta_time()
	var won := _ring.show_it.duplicate(true)
	for w: Dictionary in won["wedges"]:
		w["us"] = true
		w["turned"] = 0.0
		w["threat"] = 0.0
		w["statuses"] = {}
	won["ours"] = 12
	_ring.show_it = won
	_screen.show_it = won
	flight.lesson(&"turned", Vector2(640, 545))
	await _wait(0.9)


func _take_stills() -> void:
	DirAccess.make_dir_recursive_absolute(_stills)
	flight.set_process(false)
	flight.go_in(view.stage, house, title, _rows[1])
	for i: int in [0, 2]:
		_rows[i].visible = false
	for t: float in IN_STILLS:
		await _still("i%03d" % roundi(t * 100), t)
	flight.complete_motion()
	_screen.visible = true
	flight.lesson(&"goal", Vector2(640, 545))
	await _shot("j_rest")
	_screen.visible = false
	flight.go_home()
	for t: float in HOME_STILLS:
		await _still("k%03d" % roundi(t * 100), t)


func _still(key: String, t: float) -> void:
	flight._t = t
	flight._show()
	await _shot(key)


func _shot(key: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_stills.path_join(key + ".jpg"), 0.92)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
