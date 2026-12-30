class_name EndStreet
extends EndPlace
## The street the run is played in today (`StreetRouteView`) as the place its end is seen in (storyboards D3, D4). It goes when the run's screens
## have moved to the World.

## How often the hero pose is corrected (each turn halves what is left of the error at least).
const HERO_TURNS := 10

var street: StreetRouteView = null
var house: HousePower = null
var _expo := 0.0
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


## `p_street` stands at the run's last room, or will soon.
func _init(p_street: StreetRouteView) -> void:
	street = p_street
	street.set_picture_only(true)
	if not stands():
		street.ready_to_show.connect(func() -> void: came.emit(), CONNECT_ONE_SHOT)


func stands() -> bool:
	return not is_instance_valid(street) or street.rig == null or street.rig.is_prepared()


func shift(by: Vector2) -> void:
	street.position = by


func home_box() -> Rect2:
	if street.rig == null or _last_room().is_empty():
		return Rect2()
	var box := Rect2()
	var bid := String(_last_room()["bld"])
	for id: String in street.rig.room_ids():
		if String(street.data.rooms()[id]["bld"]) == bid:
			var r := street.rig.room_box_px(id, _pose_in)
			if r.has_area():
				box = r if not box.has_area() else box.merge(r)
	return box


func _show() -> void:
	if not is_instance_valid(street):
		return
	_seek_house()
	_seek_dark()


func leave(k: float) -> void:
	if is_instance_valid(street) and street.rig != null and _pose != null:
		street.rig.exposure_override = 0.0 if k >= 1.0 else lerpf(_expo * _level, _expo, k)
		if house != null:
			house.set_rest(lerpf(_rest_share, 1.0, k))
		_drop_poles(k < 1.0 and _poles_away)
		for m: ShaderMaterial in _heads:
			m.set_shader_parameter(&"emit", float(_heads[m]) * lerpf(_look.dead_heads, 1.0, k))
		for l: Light3D in _near:
			l.light_energy = lerpf(float(_near[l]) * _look.near_lamps, float(_near[l]), k)


func build() -> void:
	if street.rig == null:
		return
	var rig := street.rig
	_pose = rig.pose
	_expo = rig.view.aaa_exposure()
	_pose_in = _closer(_pose)
	var room := _last_room()
	if room.is_empty():
		return
	house = HousePower.of(rig, String(room["bld"]), _look, StreetRoomKit.frame_of(room))
	if edge != RunEndStage.TAKEN:
		_find_corp_sign(room)
	var fr := StreetRoomKit.frame_of(_door_room(String(room["bld"])))
	if house == null or fr.is_empty() or edge != RunEndStage.TAKEN:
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
	board.add_child(_edge)
	board.move_child(_edge, 0)


## The street's lamps round the house: they shine on their walls, so they go down with their lights.
func _find_lamps(mid: Vector3) -> void:
	if street.rig.lights == null:
		return
	for n in street.rig.lights.root.get_children():
		var l := n as Light3D
		if l != null and Vector2(l.position.x - mid.x, l.position.z - mid.z).length() < _look.near_bu:
			_near[l] = l.light_energy


## The corporation's own name on the street, the sign nearest to the room the run ended in, wherever it hangs: the last light, and
## the camera goes to it. Without one, the largest sign in the picture that is no shop's window.
func _find_corp_sign(room: Dictionary) -> void:
	var front := street.rig.frontage
	if front == null:
		return
	var q: Array = room["front"][0]
	var best := INF
	var pick := ""
	for s: Dictionary in front.plan["signs"]:
		var c: Array = s["centre"]
		var far := Vector2(float(c[0]) - float(q[0]), float(c[1]) - float(q[1])).length()
		var named := false
		for w: String in s.get("words", []):
			named = named or (corp != "" and corp.to_upper().contains(w.to_upper()))
		if not named and (s["kind"] == "shopfront" or not Rect2(Vector2.ZERO, board.size).has_point(street.rig.to_screen([float(c[0]), float(c[1]), float(c[2])]))):
			continue
		var cost := far if named else 10000.0 - float(s["u1"]) + float(s["u0"])
		if cost < best:
			best = cost
			pick = String(s["id"])
	var node := front.root.get_node_or_null(NodePath(("sign_" + pick).validate_node_name())) as MeshInstance3D
	if node == null and pick != "":
		push_warning("EndStreet: no node for sign %s" % pick)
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
	var half := _look.photo_px.x * board.size.y / 1080.0 * _look.post_clear / maxf(1.0, board.size.x)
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
	if street.overlay != null:
		street.overlay.modulate.a = 1.0 - _k(&"theirs_off")  # the route's marks, also when no house is there to take
	if house == null:
		return
	var theirs := 1.0 - _k(&"theirs_off")
	var ours := _k(&"ours_on")
	house.set_shares(theirs, HouseOurs.climbed(ours, _look))
	_rest_share = lerpf(1.0, _look.rest_windows, HouseOurs.climbed(ours, _look)) if edge == RunEndStage.TAKEN else lerpf(1.0, _look.rest_windows_down, _k(&"dark"))
	house.set_rest(_rest_share)
	if _lamp != null and edge == RunEndStage.TAKEN:
		_lamp.light_energy = _look.door_energy * HouseOurs.climbed(ours, _look)
	if _ours != null:
		var w: Array = _look.times[String(edge)]["ours_on"]
		_ours.set_height(ours, float(w[1]) - float(w[0]))
	for l: Light3D in _near:
		l.light_energy = float(_near[l]) * lerpf(1.0, _look.near_lamps, 1.0 - theirs if edge == RunEndStage.TAKEN else _k(&"dark"))
	# Behind a lost fight the street already stands as it will be seen.
	var near := 1.0 if edge == RunEndStage.DOWN else smoothstep(0.0, 1.0, _k(&"push"))
	var from := _pose if _hero == null else _pose.mix(_hero, near)
	street.rig.set_pose(from.mix(_pose_in, smoothstep(0.0, 1.0, _k(&"creep"))))
	if _edge != null:
		_edge.size = Vector2(board.size.x * _look.edge_wide, board.size.y)
		_edge.modulate.a = _look.edge_dark * smoothstep(0.0, 0.08, _k(&"push")) * (1.0 - smoothstep(0.5, 1.0, _k(&"push")))
	if edge != RunEndStage.TAKEN:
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


## The street goes dark behind a lost runner, in one breath; the exposure takes the fog and the reflections with it.
func _seek_dark() -> void:
	if street.rig == null or _pose == null:
		return
	if edge == RunEndStage.TAKEN:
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
