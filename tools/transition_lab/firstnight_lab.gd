extends Control
## Plays the edges of group "firstnight" from their start state. A3_first, A3_later: from the start page's place before their tower (group
## "doors", A2) to the city, with the real upgrade page in the middle; the pick is made by the film itself, without `--edge` by hand.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/firstnight_lab.tscn -- --edge=A3_first
## `--stills=<dir>` writes the picture at each of STILLS instead; `--skip=<s>` presses a key so many seconds in.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const STILLS := {&"night": [0.0, 0.7, 1.35, 1.6, 2.1, 2.4, 2.9, 3.2, 3.5, 4.0, 4.6, 5.0, 5.35, 5.95], &"morning": [0.2, 0.36, 0.6, 0.8, 1.0, 1.25, 1.7, 2.1, 2.7]}
## Where A2 ends: the eye, what it looks at (metres: east, up, south) and where that stands on the screen (takes_lab.gd).
const EYE := Vector3(-1000, 330, -500)
const CORE := Vector3(-3141, 420, -950)
const ON := Vector2(0.73, 0.49)
const LENS := 50.0
const READ := 1.6
## Where the first card's sign lies on the upgrade page, and the way to the next (px).
const CARD := Vector2(170, 440)
const CARD_STEP := 208.0

var world := World.of_session()
var view := CityView.new(world)
var night := FirstNight.new()
var campaign := CityLabCampaign.new()
var panels: PanelLayer
var _start := VerbSticker.new("START", VerbSticker.Fill.PINK, 40, -3.0, "start")
var _stills := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := ""
	var skip := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
		elif a.begins_with("--stills="):
			_stills = a.trim_prefix("--stills=")
		elif a.begins_with("--skip="):
			skip = float(a.trim_prefix("--skip="))
	campaign.ours.assign([0, 2, 8, 12])
	campaign.free.assign([3, 11])
	campaign.tier_open = 1
	campaign.crew.assign([{"sign": "DRIFT", "cls": "GUNNER", "site": CityViewModel.NOWHERE}, {"sign": "HEX", "cls": "HACKER", "site": CityViewModel.NOWHERE}, {"sign": "ROOK", "cls": "SAPPER", "site": CityViewModel.NOWHERE}])
	campaign.heat = 0
	campaign.hq = CityLabCampaign.HQ_MOST
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(night)
	add_child(_start)
	_start.position = Vector2(430, 590)
	panels = PanelLayer.mount(self, func() -> StringName: return &"city")
	panels.facts_of = _facts
	panels.picked.connect(_picked)
	await get_tree().process_frame
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	night.asks.connect(_ask.bind(edge != ""))
	night.begin(view, start_pose(), edge != "A3_later")
	if _stills != "":
		await _take_stills()
		get_tree().quit()
		return
	night.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.8)
	night.process_mode = Node.PROCESS_MODE_INHERIT
	var fall := _start.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_start, "position:y", 800.0, 0.35)
	if skip >= 0.0:
		get_tree().create_timer(skip).timeout.connect(night.complete_motion)
	if edge == "":
		return
	await night.ended
	await _wait(1.2)
	view.pick_site(11)
	await _wait(1.3)
	get_tree().quit()


## The pose A2 ends in.
func start_pose() -> WorldPose:
	var m := view.stage.look.metre
	var d := CORE - EYE
	var k := tan(deg_to_rad(LENS) * 0.5)
	var yaw := atan2(-d.z, d.x) + atan((ON.x - 0.5) * 2.0 * k)
	var pitch := asin(-d.y / d.length()) + atan((0.5 - ON.y) * 2.0 * k * size.y / size.x)
	var way := Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch))
	return WorldPose.new((EYE + way * d.length()) * m, rad_to_deg(yaw), rad_to_deg(pitch), 2.0 * d.length() * k * m, LENS)


func _facts(_mode: StringName) -> PanelFacts:
	FIXTURE.waits = &"upgrade" if night.part == FirstNight.Part.CHOICE else &""
	var f := FIXTURE.read(&"city") as PanelFacts
	f.carried.clear()
	f.combos.clear()
	f.heat = 0
	f.health = 100
	if not f.choice.is_empty():
		f.choice["skip"] = false
	return f


func _ask(by_itself: bool) -> void:
	if _stills != "":
		return
	if by_itself:
		await _wait(0.2)
	panels.open(&"hq", &"upgrade")
	if by_itself:
		await _wait(READ)
		_picked(&"upgrade", null, FIXTURE.OFFERS[&"upgrade"][1])


func _picked(_of: StringName, _at: Variant, id: String) -> void:
	panels.close()
	await panels.closed
	night.chosen({"of": "upgrade", "id": id}, CARD + Vector2(CARD_STEP * maxi(FIXTURE.OFFERS[&"upgrade"].find(id), 0), 0))


func _take_stills() -> void:
	DirAccess.make_dir_recursive_absolute(_stills)
	_start.visible = false
	night.set_process(false)
	for t: float in STILLS[&"night"]:
		await _still("n%03d" % roundi(t * 100), t)
	night.complete_motion()
	night.chosen({"of": "upgrade", "id": "WIRES"}, Vector2(640, 330))
	for t: float in STILLS[&"morning"]:
		await _still("w%03d" % roundi(t * 100), t)
	night.complete_motion()
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_stills.path_join("z_live.jpg"), 0.92)


func _still(key: String, t: float) -> void:
	night._t = t
	night._show()
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_stills.path_join(key + ".jpg"), 0.92)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
