class_name RunEndStage
extends Control
## The last picture of a netrun, over the street the run went through (storyboards D3, D4). The whole edge is a function of one
## clock (`seek`), so a press, reduce effects and headless all land on the same end state (`complete`). View only: it is told who
## ran, how it ended and what the Heat was, and says when its verb is pressed; it never touches the run.

## The verb was pressed (after the edge is at rest).
signal verb_pressed
## The edge is at rest.
signal rested
## Nothing is left of the lost fight: its page can go.
signal fell
## The photo is about to come out of the wheel: the owner answers with `lay_fight` (the screen still shows the drained fight alone).
signal photo_due

const TAKEN := &"taken"
## Lost in a fight: the photo comes out of the wheel's hub and waits for the player before the fight falls away.
const DOWN := &"down"
## Lost outside a fight (caught, an event, giving up): the street goes dark at once.
const DOWN_STREET := &"down_street"

const WORDS := {TAKEN: "TAKEN", DOWN: "DOWN", DOWN_STREET: "DOWN"} # TR
const VERB := "TO THE CITY" # TR
const VERB_WAIT := "CONTINUE" # TR
## How often the hero pose is corrected (each turn halves what is left of the error at least).
const HERO_TURNS := 10

var edge: StringName = TAKEN
var street: StreetRouteView = null
var house: HousePower = null
var photo: Polaroid = null
var word: VinylSticker = null
var gauge: HeatGauge = null
var verb: VinylButton = null
## The page that leaves first (the loot sheet of the last fight); the stage moves it, its owner frees it.
var sheet: Control = null
## Where the photo comes from (global px): the hub of the runner's own wheel. Empty: it lands from the front.
var hub := Rect2()
## The lost fight as a still picture, over the street and under the photo; falls as bits. Null outside a fight.
var fight: FallingBits = null
## The lost fight itself; it stands until its picture falls.
var fight_page: CanvasItem = null
## The corporation's name, as its signs say it.
var corp := ""
var _look: RunEndLookData = null
var _heat: Dictionary = {}
var _t := 0.0
var _playing := false
var _pose: NetrunPose = null
var _pose_in: NetrunPose = null
var _hero: NetrunPose = null
var _near: Dictionary = {}  # Light3D -> its own energy
var _level := 1.0
var _rest_share := 1.0
var _edge: TextureRect = null
var _lamp: OmniLight3D = null
var _ours: HouseOurs = null
var _corp_sign: ShaderMaterial = null
var _corp_emit := 0.0
var _wet: ShaderMaterial = null
## The lamp heads' materials and how strong they glow while the street lives (ShaderMaterial -> float).
var _heads: Dictionary = {}
## The lamp posts under the word: which one -> how it stands (int -> Transform3D).
var _poles: Dictionary = {}
var _poles_away := false
var _face: FallingBits = null
var _shade: ColorRect = null
var _print: SubViewport = null
var _go: VinylButton = null
var _waiting := false
var _asked := false
var _called := false
var _fell := false
var _late := false
var _expo := 0.0
var _sheet_at := 0.0


## Builds the edge `p_edge` over `p_street` (ready to show, standing at the run's last room). `who`: `class_id`, `id`, `name` of the
## runner. `heat`: `from`, `to`, `max`, `marks` (what the run did to it). `p_corp`: the corporation's name. `loot`: the page that drops away first, or null.
func setup(p_edge: StringName, p_street: StreetRouteView, who: Dictionary, heat: Dictionary, p_corp: String = "", loot: Control = null) -> void:
	name = "RunEndStage"
	edge = p_edge
	street = p_street
	_heat = heat
	sheet = loot
	_sheet_at = loot.position.y if loot != null else 0.0
	corp = p_corp
	if street != null:
		street.set_picture_only(true)
	_look = RunEndLookData.shipped()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MotionSkip.register(self)
	if street == null and edge != TAKEN:
		# No street under this run (an HQ run, or it could not be drawn): the picture behind still goes dark.
		_shade = ColorRect.new()
		_shade.color = Palette.DESK_DARK
		_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shade)
	if street != null and street.rig != null and not street.rig.is_prepared():
		street.ready_to_show.connect(_street_ready, CONNECT_ONE_SHOT)
	else:
		_build_house()
	_build_person(who)
	_build_words()
	resized.connect(_lay)
	_lay()
	seek(0.0)


## The lost fight under the photo: `page` is its live page, `picture` the screen as it stands, `p_hub` the runner's wheel hub
## (global px). Answers `photo_due`.
func lay_fight(page: CanvasItem, picture: Texture2D, p_hub: Rect2) -> void:
	hub = p_hub
	fight_page = page
	fight = FallingBits.new()
	fight.name = "FightFalls"
	add_child(fight)
	move_child(fight, 0)
	if picture == null:
		picture = photo.portrait  # headless: nothing to see, the clock still runs
	fight.setup(picture, Rect2(Vector2.ZERO, size), size.y, _look.fight_cell_px * _px())
	fight.visible = false


## Plays the edge; at once at its end under reduce effects or headless.
func play() -> void:
	if _instant():
		complete_motion()
		return
	_playing = true
	set_process(true)


## True while the edge plays (MotionSkip).
func motion_running() -> bool:
	return _playing


## The end state at once (MotionSkip: any press while it plays).
func complete_motion() -> void:
	if _wait_at() > _t and not _asked:
		_hold()
		return
	_rest()


## True while the lost fight stands behind the photo and the player has not gone on.
func waiting() -> bool:
	return _waiting


## The player goes on from the lost fight (CONTINUE).
func go_on() -> void:
	if not _waiting:
		return
	if street != null and is_instance_valid(street) and street.rig != null and not street.rig.is_prepared():
		_late = true  # the fight stands until there is a street to fall on
		_go.disabled = true
		return
	_waiting = false
	_asked = true
	_go.visible = false
	if _instant():
		_rest()
		return
	_playing = true
	set_process(true)


## Where the edge waits for the player (s); 0 = nowhere.
func _wait_at() -> float:
	var row: Dictionary = _look.times[String(edge)]
	return float(row["wait"][0]) if row.has("wait") else 0.0


## Asks the owner for the picture of the lost fight, once, just before the photo shows.
func _call_photo(next: float) -> void:
	if edge == DOWN and not _called and next >= float(_look.times[String(edge)]["photo"][0]):
		_called = true
		photo_due.emit()


func _street_ready() -> void:
	_build_house()
	_lay()
	seek(_t)
	if _late:
		go_on()


func _hold() -> void:
	_call_photo(_wait_at())
	_playing = false
	_waiting = true
	seek(_wait_at())
	_go.visible = true
	_go.grab_focus()


func _rest() -> void:
	_playing = false
	_asked = true
	seek(_look.length(edge))
	var marks: Array[int] = []
	marks.assign(_heat.get("marks", []))
	gauge.set_heat(_heat_before(), int(_heat.get("max", 100)), marks)  # the game's one Heat memory stays at the old Heat: the city counts it
	gauge.complete_motion()
	verb.grab_focus()
	rested.emit()


## The stage goes with the dive back to the city, 0 .. 1: its photo and words fade, the street gets its own light back.
func leave(k: float) -> void:
	modulate.a = 1.0 - k
	if street != null and is_instance_valid(street) and street.rig != null and _pose != null:
		street.rig.exposure_override = 0.0 if k >= 1.0 else lerpf(_expo * _level, _expo, k)
		if house != null:
			house.set_rest(lerpf(_rest_share, 1.0, k))
		_drop_poles(k < 1.0 and _poles_away)
		for m: ShaderMaterial in _heads:
			m.set_shader_parameter(&"emit", float(_heads[m]) * lerpf(_look.dead_heads, 1.0, k))
		for l: Light3D in _near:
			l.light_energy = lerpf(float(_near[l]) * _look.near_lamps, float(_near[l]), k)


## Shows the edge at `t` seconds.
func seek(t: float) -> void:
	_t = t
	_seek_house()
	_seek_dark()
	_seek_person()
	_seek_words()


## Seconds into the edge.
func clock() -> float:
	return _t


func _ready() -> void:
	set_process(_playing)


func _process(delta: float) -> void:
	if not _playing:
		return
	var next := _t + delta
	_call_photo(next)
	if not _asked and _wait_at() > 0.0 and next >= _wait_at():
		_hold()
	elif next >= _look.length(edge):
		_rest()
	else:
		seek(next)


func _input(event: InputEvent) -> void:
	if _playing:
		MotionSkip.handle(event, self)


func _instant() -> bool:
	return not Motion.animating()


func _k(part: StringName) -> float:
	return _look.part(edge, part, _t)


## Screen px of the 1080-line board.
func _px() -> float:
	return size.y / 1080.0


# --- The house --------------------------------------------------------------------------------

func _build_house() -> void:
	if street == null or street.rig == null:
		return
	var rig := street.rig
	_pose = rig.pose
	_expo = rig.view.aaa_exposure()
	_pose_in = _closer(_pose)
	var room := _last_room()
	if room.is_empty():
		return
	house = HousePower.of(rig, String(room["bld"]), _look, StreetRoomKit.frame_of(room))
	if edge != TAKEN:
		_find_corp_sign(room)
	var fr := StreetRoomKit.frame_of(_door_room(String(room["bld"])))
	if house == null or fr.is_empty() or edge != TAKEN:
		return
	_hero = _frame_on(_house_corners(), _look.hero_high, _look.hero_at)
	_pose_in = _closer(_hero)
	_build_edge()
	_find_lamps(Vector3(house.plan.get_center().x, 0.0, -house.plan.get_center().y))
	var at: Vector2 = (fr["origin"] as Vector2) - (fr["t"] as Vector2) * _look.door_out
	_lamp = OmniLight3D.new()
	_lamp.name = "OurDoor"
	_lamp.position = Vector3(at.x, house.ground + _look.door_up, -at.y)
	_lamp.light_color = _look.door_color
	_lamp.omni_range = _look.door_range
	_lamp.shadow_enabled = false
	_lamp.light_energy = 0.0
	rig.view.add_to_layer(&"props", _lamp)
	_ours = HouseOurs.new()
	_ours.build(rig, String(room["bld"]), fr, house, _look)
	rig.view.add_to_layer(&"props", _ours)


## `p` a little nearer: the creep of a picture at rest.
func _closer(p: NetrunPose) -> NetrunPose:
	return NetrunPose.make(p.F, p.yaw, p.pitch, p.dist * (1.0 - _look.creep), p.lens, p.sx, p.sy)


## The corners of our house, door to roof line.
func _house_corners() -> Array:
	var out: Array = []
	for i in 8:
		var q := house.plan.position + house.plan.size * Vector2(i & 1, (i >> 1) & 1)
		out.append([q.x, q.y, house.ground if i < 4 else house.roof])
	return out


## The street's own view, so close that `points` fill the share `high` of the picture's height with their middle on `spot` (shares).
func _frame_on(points: Array, high: float, spot: Vector2) -> NetrunPose:
	var rg: Dictionary = NetrunArtConfigData.shipped().rig
	var w: float = rg["ref_w"]
	var h: float = rg["ref_h"]
	var p := NetrunPose.make(_pose.F, _pose.yaw, _pose.pitch, _pose.dist, _pose.lens, _pose.sx, _pose.sy)
	for turn in HERO_TURNS:
		var box := Rect2()
		for i in points.size():
			var at: Array = p.proj(points[i])
			if at.is_empty():
				return _pose
			box = Rect2(Vector2(at[0], at[1]), Vector2.ZERO) if i == 0 else box.expand(Vector2(at[0], at[1]))
		# Slide the focus so that the house stands on its spot, then come nearer.
		var off := box.get_center() - Vector2(w, h) * spot
		var per := p.dist * float(rg["sensor_mm"]) / (p.lens * w)
		var f := p.dir()
		var right := NetrunArtUnits.norm3(NetrunArtUnits.cross3(f, [0.0, 0.0, 1.0]))
		var up := NetrunArtUnits.cross3(right, f)
		for k in 3:
			p.F[k] += (float(right[k]) * off.x - float(up[k]) * off.y) * per
		p.dist *= box.size.y / (h * high)
	return p


## The dark that lies on the left edge while the camera is far.
func _build_edge() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Palette.DESK_DARK)
	fade.set_color(1, Color(Palette.DESK_DARK, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	_edge = TextureRect.new()
	_edge.texture = tex
	_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.modulate.a = 0.0
	add_child(_edge)
	move_child(_edge, 0)


## The street's lamps round the house: they shine on their walls, so they go down with their lights.
func _find_lamps(mid: Vector3) -> void:
	if street.rig.lights == null:
		return
	for n in street.rig.lights.root.get_children():
		var l := n as Light3D
		if l != null and Vector2(l.position.x - mid.x, l.position.z - mid.z).length() < _look.near_bu:
			_near[l] = l.light_energy


## The corporation's own name on the street, the sign nearest to the room the run ended in: the last light. Without one, the
## largest sign there is.
func _find_corp_sign(room: Dictionary) -> void:
	var front := street.rig.frontage
	if front == null:
		return
	var q: Array = room["front"][0]
	var best := INF
	var pick := ""
	for s: Dictionary in front.plan["signs"]:
		var c: Array = s["centre"]
		var at := street.rig.to_screen([float(c[0]), float(c[1]), float(c[2])])
		if not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var far := Vector2(float(c[0]) - float(q[0]), float(c[1]) - float(q[1])).length()
		var named := false
		for w: String in s.get("words", []):
			named = named or (corp != "" and corp.to_upper().contains(w.to_upper()))
		var cost := far if named else 10000.0 - float(s["u1"]) + float(s["u0"])
		if cost < best:
			best = cost
			pick = String(s["id"])
	var node := front.root.get_node_or_null(NodePath(("sign_" + pick).validate_node_name())) as MeshInstance3D
	if node == null and pick != "":
		push_warning("RunEndStage: no node for sign %s" % pick)
	if node != null:
		_corp_sign = node.mesh.surface_get_material(0) as ShaderMaterial
		_corp_sign.set_shader_parameter(HousePower.PARAM, Vector4())  # also when it hangs on this very house
		_corp_emit = float(_corp_sign.get_shader_parameter(&"emit"))
		_shine(node)
		var at := node.global_transform * node.mesh.get_aabb()
		var c := at.get_center()
		_only_its_name("tex_" + pick)
		_find_heads()
		_hero = _frame_on([[c.x, -c.z, at.position.y], [c.x, -c.z, at.end.y]], _look.sign_high, _look.sign_at)
		_pose_in = _closer(_hero)
		_find_lamps(c)
		_find_poles(_pose_in)


## The last sign says who, nothing else: its small line (a shop's word) comes off the board.
func _only_its_name(tex: String) -> void:
	var vp := street.rig.frontage.root.get_node_or_null(NodePath(tex.validate_node_name())) as SubViewport
	var canvas := vp.get_child(0) as StreetR2SignCanvas if vp != null and vp.get_child_count() > 0 else null
	if canvas == null:
		return
	var spec := canvas.spec.duplicate()
	spec["ops"] = (spec.get("ops", []) as Array).filter(func(op: Dictionary) -> bool: return String(op["op"]) != "text" or String(op["font"]) != "mono")
	canvas.spec = spec
	canvas.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The street's kerb lamps as they are drawn (null without them).
func _posts() -> MultiMeshInstance3D:
	var file := String(StreetR2RenderConfigData.shipped().props["lamp"])
	return street.rig.frontage.root.get_node_or_null(NodePath("kit_" + file)) as MultiMeshInstance3D


## The glowing heads of the kerb lamps: they go out with their light.
func _find_heads() -> void:
	var posts := _posts()
	if posts == null:
		return
	for i in posts.multimesh.mesh.get_surface_count():
		var m := posts.multimesh.mesh.surface_get_material(i) as ShaderMaterial
		if m != null and float(m.get_shader_parameter(&"emit")) > 0.0:
			_heads[m] = float(m.get_shader_parameter(&"emit"))


## The lamp posts that, seen from `pose`, come out from under the photo's word: it would read as a sign on a pole.
func _find_poles(pose: NetrunPose) -> void:
	var posts := _posts()
	if posts == null:
		return
	var rg: Dictionary = NetrunArtConfigData.shipped().rig
	var half := _look.photo_px.x * _px() * _look.post_clear / maxf(1.0, size.x)
	for i in posts.multimesh.instance_count:
		var stands := posts.multimesh.get_instance_transform(i)
		var foot := (posts.global_transform * stands).origin
		var seen: Array = pose.proj([foot.x, -foot.z, foot.y])
		if not seen.is_empty() and absf(float(seen[0]) / float(rg["ref_w"]) - 0.5) < half and float(seen[1]) / float(rg["ref_h"]) > _look.down_photo_at:
			_poles[i] = stands


## Takes those posts off the street (`away`), or puts them back.
func _drop_poles(away: bool) -> void:
	if away == _poles_away or _poles.is_empty():
		return
	_poles_away = away
	var posts := _posts()
	for i: int in _poles:
		var stands: Transform3D = _poles[i]
		posts.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), stands.origin) if away else stands)


## What the last sign does to the street: its light on the wall and the road before it, and its picture upside down in the wet.
func _shine(node: MeshInstance3D) -> void:
	var at := node.global_transform * node.mesh.get_aabb()
	var board := _corp_sign.get_shader_parameter(&"board") as Texture2D
	var room := StreetRoomKit.frame_of(_last_room())
	if board == null or room.is_empty():
		return
	var ground := house.ground if house != null else 0.0
	var low := MeshInstance3D.new()
	low.mesh = node.mesh
	low.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wet = ShaderMaterial.new()
	_wet.shader = preload("res://shaders/run_end/sign_wet.gdshader")
	_wet.set_shader_parameter(&"board", board)
	low.material_override = _wet
	# Longer in the road than on the wall: rain smears it towards us.
	var long := _look.wet_smear
	low.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.DOWN * long, Vector3.BACK), Vector3(0.0, ground + long * at.position.y - (at.position.y - ground) * _look.wet_near, 0.0)) * node.global_transform
	street.rig.view.add_to_layer(&"props", low)
	var img := board.get_image()
	var hue := Palette.HARM
	if img != null:
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		hue = img.get_pixel(0, 0)
	hue.s = minf(1.0, hue.s * 1.6)
	hue.v = 1.0
	var out := -(room["t"] as Vector2) * _look.sign_lamp_out
	_lamp = OmniLight3D.new()
	_lamp.name = "TheirSign"
	_lamp.position = at.get_center() + Vector3(out.x, 0.0, -out.y)
	_lamp.light_color = hue
	_lamp.omni_range = _look.door_range
	_lamp.shadow_enabled = false
	_lamp.light_energy = 0.0
	street.rig.view.add_to_layer(&"props", _lamp)


## The room the run stands in (the last one, or where it ended).
func _last_room() -> Dictionary:
	return street.data.rooms().get(String(street.run_state().get("current", "")), {})


## The lowest room of building `bid`: its door side.
func _door_room(bid: String) -> Dictionary:
	var best := {}
	var low := INF
	for id: String in street.rig.room_ids():
		var r: Dictionary = street.data.rooms()[id]
		var fr := StreetRoomKit.frame_of(r)
		if String(r["bld"]) == bid and not fr.is_empty() and float(fr["z0"]) < low:
			low = float(fr["z0"])
			best = r
	return best


func _seek_house() -> void:
	if house == null:
		return
	var theirs := 1.0 - _k(&"theirs_off")
	var ours := _k(&"ours_on")
	house.set_shares(theirs, HouseOurs.climbed(ours, _look))
	_rest_share = lerpf(1.0, _look.rest_windows, HouseOurs.climbed(ours, _look)) if edge == TAKEN else lerpf(1.0, _look.rest_windows_down, _k(&"dark"))
	house.set_rest(_rest_share)
	if _lamp != null and edge == TAKEN:
		_lamp.light_energy = _look.door_energy * HouseOurs.climbed(ours, _look)
	if _ours != null:
		var w: Array = _look.times[String(edge)]["ours_on"]
		_ours.set_height(ours, float(w[1]) - float(w[0]))
	for l: Light3D in _near:
		l.light_energy = float(_near[l]) * lerpf(1.0, _look.near_lamps, 1.0 - theirs if edge == TAKEN else _k(&"dark"))
	if street.overlay != null:
		street.overlay.modulate.a = theirs
	# Behind a lost fight the street already stands as it will be seen.
	var near := 1.0 if edge == DOWN else smoothstep(0.0, 1.0, _k(&"push"))
	var from := _pose if _hero == null else _pose.mix(_hero, near)
	street.rig.set_pose(from.mix(_pose_in, smoothstep(0.0, 1.0, _k(&"creep"))))
	if _edge != null:
		_edge.size = Vector2(size.x * _look.edge_wide, size.y)
		_edge.modulate.a = _look.edge_dark * smoothstep(0.0, 0.08, _k(&"push")) * (1.0 - smoothstep(0.5, 1.0, _k(&"push")))
	if edge != TAKEN:
		_drop_poles(_k(&"word") > 0.0)
		for m: ShaderMaterial in _heads:
			m.set_shader_parameter(&"emit", float(_heads[m]) * lerpf(1.0, _look.dead_heads, _k(&"dark")))
		# The last thing that burns on the dark street, and its light on the wet road.
		if _corp_sign != null:
			var on := _flicker(_k(&"sign"))
			_corp_sign.set_shader_parameter(&"emit", _corp_emit * lerpf(1.0 - _k(&"dim"), _look.sign_gain, on))
			if _wet != null:
				_wet.set_shader_parameter(&"emit", _look.sign_wet * on)
				_lamp.light_energy = _look.sign_energy * on
	if sheet != null and is_instance_valid(sheet):
		var s := _k(&"sheet")
		sheet.position.y = _sheet_at + size.y * 1.1 * s * s
		sheet.rotation_degrees = 5.0 * s
		sheet.visible = s < 1.0


## The street goes dark behind a lost runner, in one breath; the exposure takes the fog and the reflections with it.
func _seek_dark() -> void:
	if _shade != null:
		_shade.modulate.a = 1.0 - lerpf(1.0, _look.dark_first, _k(&"dim")) * lerpf(1.0, _look.dark_last / _look.dark_first, _k(&"dark"))
	if street == null or street.rig == null or _pose == null:
		return
	if edge == TAKEN:
		_level = lerpf(lerpf(1.0, _look.taken_dark, _k(&"theirs_off")), _look.taken_rest, HouseOurs.climbed(_k(&"ours_on"), _look))
	else:
		_level = lerpf(1.0, _look.dark_first, _k(&"dim")) * lerpf(1.0, _look.dark_last / _look.dark_first, _k(&"dark"))
	street.rig.exposure_override = _expo * _level
	street.rig.set_pose(street.rig.pose)


## A tube that comes back on: two short tries, then it holds.
static func _flicker(k: float) -> float:
	if k <= 0.0 or k >= 1.0:
		return clampf(k, 0.0, 1.0)
	return 1.0 if (k > 0.1 and k < 0.2) or (k > 0.38 and k < 0.52) or k > 0.7 else 0.12


# --- The person -------------------------------------------------------------------------------

func _build_person(who: Dictionary) -> void:
	photo = Polaroid.new(String(who.get("name", "")), "[PORTRAIT]", _look.photo_tilt)
	photo.name = "RunnerPhoto"
	photo.set_operative(StringName(who.get("class_id", &"")), StringName(who.get("id", &"")))
	add_child(photo)
	word = VinylSticker.new()
	word.name = "RunEndWord"
	word.text = tr(WORDS[edge])
	word.fill = VinylSticker.Fill.YELLOW if edge == TAKEN else VinylSticker.Fill.RED
	word.font_step = roundi(_look.word_px)
	word.tilt_deg = _look.word_tilt
	add_child(word)
	if edge != TAKEN:
		_build_face()


## The face as a picture of its own: it runs out of the photo, which stays, empty.
func _build_face() -> void:
	_print = SubViewport.new()
	_print.size = Vector2i.ONE * _look.face_px
	_print.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_print)
	var pic := Control.new()
	pic.size = _print.size
	pic.draw.connect(func() -> void: PortraitArt.draw(pic, Rect2(Vector2.ZERO, pic.size), photo.subject))
	_print.add_child(pic)
	photo.portrait = PeopleRow.empty_print(_look)
	_face = FallingBits.new()
	_face.name = "FaceRunsOut"
	photo.add_child(_face)


## True once the runner's face has run out and only the blank print is left in the frame: how a lost runner differs from one who came home.
func print_is_empty() -> bool:
	return _face != null and photo.portrait != null and _k(&"face") >= 1.0


## A landing: big and clear, then flat on the wall. `k` 0 .. 1.
func _slap(node: Control, k: float, tilt: float, from: float) -> void:
	node.visible = k > 0.0
	var fall := k * k
	node.scale = Vector2.ONE * lerpf(from, 1.0, fall)
	node.rotation_degrees = tilt * lerpf(2.2, 1.0, fall)
	node.modulate.a = clampf(k * 3.0, 0.0, 1.0)


func _seek_person() -> void:
	if edge == DOWN and hub.has_area():
		_rise(_k(&"photo"))
	else:
		_slap(photo, _k(&"photo"), _look.photo_tilt, _look.drop_from)
	if _face != null:
		_face.set_k(_k(&"face"))
	if fight != null:
		var gone := _k(&"fall")
		fight.set_k(gone)
		fight.visible = gone > 0.0 and gone < 1.0
		if fight_page != null and is_instance_valid(fight_page):
			fight_page.visible = gone <= 0.0
		if gone > 0.0 and not _fell:
			_fell = true
			fell.emit()
	_slap(word, _k(&"word"), _look.word_tilt, _look.drop_from)
	var shift := _knock(&"photo") + _knock(&"word")
	position = shift
	if street != null:
		street.position = shift


## The photo out of the hub of the runner's own wheel to its place.
func _rise(k: float) -> void:
	photo.visible = k > 0.0
	var e := 1.0 - pow(1.0 - k, 3.0)
	var rest := _photo_at(photo.size, _px())
	var from := hub.get_center() - photo.size * 0.5
	photo.position = from.lerp(rest, e)
	photo.scale = Vector2.ONE * lerpf(hub.size.y / photo.size.y, 1.0, e)
	photo.rotation_degrees = _look.photo_tilt * e
	photo.modulate.a = clampf(k * 6.0, 0.0, 1.0)


## The knock of the landing of `part`: down, then back.
func _knock(part: StringName) -> Vector2:
	var row: Dictionary = _look.times[String(edge)]
	if not row.has(String(part)):
		return Vector2.ZERO
	var since := (_t - float(row[String(part)][1])) / _look.knock_s
	if since < 0.0 or since >= 1.0:
		return Vector2.ZERO
	return Vector2(0.0, _look.knock_px * _px() * cos(since * PI * 1.5) * (1.0 - since))


# --- The words round it -----------------------------------------------------------------------

func _build_words() -> void:
	gauge = HeatGauge.new()
	add_child(gauge)
	verb = VinylButton.new(VERB, VinylSticker.Fill.PINK, UiTheme.TITLE)
	verb.name = "ToTheCity"
	verb.pressed.connect(func() -> void: verb_pressed.emit())
	add_child(verb)
	verb.sticker.fit_fold_room(verb.sticker.text)  # (in the tree only) its corner lifts under the focus: never over a letter
	_go = VinylButton.new(VERB_WAIT, VinylSticker.Fill.WHITE, UiTheme.HEADING)
	_go.name = "GoOn"
	_go.visible = false
	_go.pressed.connect(go_on)
	add_child(_go)
	_go.sticker.fit_fold_room(_go.sticker.text)


func _seek_words() -> void:
	var h := _k(&"heat")
	gauge.visible = h > 0.0
	gauge.modulate.a = h
	if h > 0.0:
		# It does not count here: this run's part hangs on it hatched, and the city fills it.
		gauge.heat = _heat_before()
		gauge.heat_max = int(_heat.get("max", 100))
		gauge.shown_heat = gauge.heat
		gauge.owed = int(_heat.get("to", 0)) - gauge.heat
		gauge.queue_redraw()
	var v := _k(&"verb")
	verb.visible = v > 0.0
	verb.modulate.a = v
	verb.disabled = v < 1.0


## The Heat the city last showed (a run that cooled us shows the new one: there is nothing to pay).
func _heat_before() -> int:
	return mini(int(_heat.get("from", 0)), int(_heat.get("to", 0)))


func _lay() -> void:
	if photo == null or verb == null:
		return
	var px := _px()
	photo.size = _look.photo_px * px
	photo.pivot_offset = photo.size * 0.5
	photo.position = _photo_at(photo.size, px)
	word.place_center(photo.position + Vector2(photo.size.x * 0.5, photo.size.y + _look.word_under_px * px))
	gauge.position = _look.heat_at_px * px
	if _face != null:
		var side: float = photo.caption_layout()["image"]
		var at := Rect2(Vector2((photo.size.x - side) * 0.5, Polaroid.CAPTION_INSET), Vector2.ONE * side)
		_face.setup(_print.get_texture(), at, size.y * _look.road_at - photo.position.y, _look.face_cell_px * px)
	_go.position = Vector2(photo.position.x + (photo.size.x - _go.size.x) * 0.5, size.y - _look.verb_margin_px.y * px - _go.size.y)
	verb.position = size - _look.verb_margin_px * px - verb.size


## Beside our door, on the side with more room.
func _photo_at(ps: Vector2, px: float) -> Vector2:
	if edge != TAKEN:
		return Vector2((size.x - ps.x) * 0.5, size.y * _look.down_photo_at - ps.y * 0.5)
	var box := Rect2(size * 0.5, Vector2.ZERO)
	if street != null and street.rig != null and not _last_room().is_empty():
		var bid := String(_last_room()["bld"])
		for id: String in street.rig.room_ids():
			if String(street.data.rooms()[id]["bld"]) == bid:
				var r := street.rig.room_box_px(id, _pose_in)
				if r.has_area():
					box = r if box.size == Vector2.ZERO else box.merge(r)
	if not box.has_area():
		return Vector2((size.x - ps.x) * 0.5, size.y * _look.down_photo_at - ps.y * 0.5)  # no house to stand beside
	var gap := _look.photo_gap_px * px
	var x := box.end.x + gap if box.get_center().x < size.x * 0.55 else box.position.x - gap - ps.x
	return Vector2(clampf(x, gap, size.x - gap - ps.x), clampf(box.end.y - ps.y * 1.25, size.y * 0.12, size.y - ps.y * 1.4))
