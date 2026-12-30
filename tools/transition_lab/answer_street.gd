class_name AnswerStreet
extends Control
## Lab: E1's first half: from the last picture of a run (group runend) up out of the live street, the lit house held on one spot,
## until nothing is left but its light and the photo. The run's end page is asked for by its path: it is on its group's branch.

const RUN_END := "res://scripts/ui/run_end/run_end_stage.gd"
const SETTLE := 14
## The way up towards the page the dive began on, and how much of the street's light is left there.
const FAR := 0.86
const LEFT := 0.12
const SENSOR_W := 1920.0
## The light is at least this large when the city's own block takes over (px).
const BLOCK := 96.0

signal ready_to_leave

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var street: StreetRouteView
var page: Control
var carries := EdgeCarryView.new()
var _black := ColorRect.new()
var _from: NetrunPose
var _to: NetrunPose
var _house: Array = []
var _lands := Vector2.ZERO
var _light: EdgeCarry
var _photo: EdgeCarry
var _lost := false
var _expo := 0.0


static func there() -> bool:
	return ResourceLoader.exists(RUN_END)


## Shows the end of `who`'s run; `heat` as the page wants it. `lands`: where the place's light stands when the city opens (px).
func open(who: Dictionary, heat: Dictionary, lost: bool, lands: Vector2) -> void:
	_lost = lost
	_lands = lands
	RunManager.save_slot = "lab_answer"
	RunManager.new_campaign(1)
	var s := RunManager.start_run()
	var data := StreetRouteView.build_data(s, RunManager.corporation)
	var walked := []
	var at := ""
	while not NetrunPoseBuilder.successors(data.run_graph, at).is_empty():
		at = String(NetrunPoseBuilder.successors(data.run_graph, at)[0])
		walked.append(at)
	street = StreetRouteView.new()
	add_child(street)
	street.setup(data, CityModel.shared(CityView3D.CONFIG, CityPlan.current_seed()), walked[-1], walked, [])
	await street.ready_to_show
	for i in SETTLE:
		await get_tree().process_frame
	page = (load(RUN_END) as GDScript).new()
	add_child(page)
	var kind: Dictionary = (page.get_script() as GDScript).get_script_constant_map()
	page.call(&"setup", kind["DOWN_STREET" if lost else "TAKEN"], street, who, heat, tr(RunManager.corporation.display_name), null)
	page.call(&"play")
	for i in SETTLE:
		await get_tree().process_frame
	page.call(&"complete_motion")
	for c: Control in [_black, carries]:
		add_child(c)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(Color.BLACK, 0.0)
	for i in 3:
		await get_tree().process_frame
	ready_to_leave.emit()


## The press: takes the photo and the house's light off the page.
func leave() -> void:
	_from = street.rig.pose
	var hq := street.data.hq_pose()
	_to = NetrunPose.make(hq.F, NetrunCameraRig.unwrap_yaw(hq.yaw, _from.yaw), hq.pitch, hq.dist, hq.lens)
	_expo = street.rig.exposure_override
	var h: Object = page.get(&"house")
	var mid: Vector2 = (h.get(&"plan") as Rect2).get_center()
	_house = [mid.x, mid.y, lerpf(h.get(&"ground"), h.get(&"roof"), 0.5)]
	_light = EdgeCarry.place(&"place", _house_box())
	var photo: Control = page.get(&"photo")
	_photo = EdgeCarry.picture(&"person", photo)
	photo.visible = false
	var list: Array[EdgeCarry] = [_photo]
	if not _lost:
		list.append(_light)
		_light.seen = 0.0
	carries.carry(list)


func seconds() -> float:
	return tell.peel + tell.fall


## `t` seconds after the press.
func show_at(t: float) -> void:
	var up := CameraPath.eased(&"fall", clampf(t / seconds(), 0.0, 1.0))
	page.call(&"leave", up)
	page.modulate.a = 1.0 - clampf(t / tell.peel, 0.0, 1.0)
	var p := _from.mix(_to, up * FAR)
	p.pitch = NetrunArtUnits.lerp_f(_from.pitch, _to.pitch, FAR * CameraPath.eased(&"answer", minf(1.0, t / seconds())))  # over the roofs first
	var now := p.proj(_house)
	var start := _from.proj(_house)
	var want := Vector2(start[0], start[1]).lerp(_lands * SENSOR_W / size.x, up)
	p.sx += (float(now[0]) - want.x) / SENSOR_W
	p.sy -= (float(now[1]) - want.y) / SENSOR_W
	street.rig.set_pose(p)
	var dark := floorf(clampf((t / seconds() - 0.55) / 0.4, 0.0, 1.0) * 3.0) / 3.0
	_black.color.a = dark
	carries.lifted = up
	_light.seen = clampf((up - 0.5) / 0.2, 0.0, 1.0)
	var box := _house_box(p)
	box.size = box.size.max(Vector2.ONE * BLOCK * up)
	_light.now = Rect2(want * size.x / SENSOR_W - box.size * 0.5, box.size)
	var goal := Rect2(Vector2.ZERO, _photo.from.size.normalized() * (_card() * tell.photo_size).length())
	goal.position = _lands + AnswerView.BESIDE - goal.size * 0.5
	_photo.now = Rect2(_photo.from.position.lerp(goal.position, up), _photo.from.size.lerp(goal.size, up))
	carries.refresh()


func _card() -> Vector2:
	return (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).card_size


## The house on the screen from `p` (none: from where the page left it), as high as it is wide.
func _house_box(p: NetrunPose = null) -> Rect2:
	var from := p if p != null else _from
	var h: Object = page.get(&"house")
	var a := from.proj([_house[0], _house[1], h.get(&"ground")])
	var b := from.proj([_house[0], _house[1], h.get(&"roof")])
	var high := absf(float(b[1]) - float(a[1])) * size.x / SENSOR_W
	var mid := Vector2(a[0], (float(a[1]) + float(b[1])) * 0.5) * size.x / SENSOR_W
	return Rect2(mid - Vector2.ONE * high * 0.35, Vector2.ONE * high * 0.7)
