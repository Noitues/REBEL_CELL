class_name BStreetMotion
extends Node
## Art lane B (transitions v6, B-107): plays the netrun street's moves (CityZoomMotion) on the real netrun screen, view only: the
## node zoom (the street wide <-> a close framing of the current node, and back); T2 (the camera alone moves into the chosen
## room's combat pose while the other walls come down and the room takes the warm recessed look); the fight's end on the room (won:
## our colour; lost: the flicker); T4 (the move reversed back to the street; won: the walls redissolve; lost: the others redissolve
## and, held on the lost room, its wall goes up in the loss colour); the jack-in's REVEAL / MARK / ZOOM after the dive lands
## (K_ENTRY) and the jack-out's street side backwards up to the city pose (K_EXIT). It lives under the street's CityView3D, points
## the city's camera (`CityView3D.set_iso`), rolls the city's picture, moves the walls on the rooms' cut (CityZoomWallCut), tints
## the chosen room's kit, raises the lost room's shutter, and tells the street view the chrome's alpha (`chrome_changed`) and when
## a move has landed (`settled`): Signal Up, it never touches game state. One press (MotionSkip) lands the end state. Reduce motion:
## a move is a zr_mo_fade_s cross-fade to its end state; no animation at all (headless, reduce effects): it lands at once. Every
## duration and curve is CityConfig zr_mo_* (the jack beats ui_motion's entry_*).

## A move ended (played, skipped or landed at once): its kind.
signal finished(kind: StringName)
## A move landed: the street view lays its rooms out on the new framing.
signal settled
## The street chrome's alpha (top bar, tags, legend, the room web) changed.
signal chrome_changed(alpha: float)
## The jack's REVEAL (K_ENTRY) or its reverse (K_EXIT): room `id`'s wall passed half way (`closing`: going shut).
signal front_turned(id: int, closing: bool)
## The jack-out's street side (K_EXIT) began its dive back to the city pose.
signal dive_back

const SHUTTER := "LostShutter"
## The metadata key a room lamp keeps its own energy under while the jack dims it.
const LAMP_META := &"lane_b_lamp_energy"

var cfg: CityConfig = null
var city: CityView3D = null
## The city's picture (rolled in the combat pose).
var picture: Control = null
var rooms: CityStreetRooms = null
var cut: CityZoomWallCut = null
## The framing shown and the playing move (&"" = none).
var mode: CityZoomMotion.Mode = CityZoomMotion.Mode.WIDE
var kind: StringName = &""
var from_mode: CityZoomMotion.Mode = CityZoomMotion.Mode.WIDE
## The room the framing is on (the node, the chosen or the lost room; -1 = none) and whether it was lost.
var room: int = -1
var lost: bool = false
## Seconds into the playing move at 1x.
var t: float = 0.0
## Captures: the clock stands still (`seek` drives it).
var hold: bool = false
## The street's own state of each room (id -> open; CityZoomWallCut.natural, or set by a test).
var natural: Dictionary = {}
## The last state laid (CityZoomMotion.static_state's keys; tests, captures).
var last: Dictionary = {}
## PZ1: the map's camera the jack's dive starts from and its dive back lands on (null: the lot's city pose).
var map_cam: CityIsoCamera = null
var _wide: CityIsoCamera = null
var _start: CityIsoCamera = null
var _shown: CityIsoCamera = null
var _centres: Dictionary = {}
var _rank: Dictionary = {}
var _order: Dictionary = {}
var _fade: TextureRect = null
var _fade_t: float = 0.0
## The jack's walls last laid (id -> open), to tell when each passes half way.
var _jack_open: Dictionary = {}
var _dove: bool = false
## PZ2D: the netrun lot frames the street (BStreetView.lot_active): its own overview / focus glide holds the city's camera,
## so the moves play everything but the camera (the walls, look, chrome and beats still run).
var lot_cam: bool = false


func _init() -> void:
	MotionSkip.register(self)


## Binds the street's city, its picture and its rooms (null rooms: no walls to move).
func setup(p_cfg: CityConfig, p_city: CityView3D, p_picture: Control, p_rooms: CityStreetRooms) -> void:
	cfg = p_cfg
	city = p_city
	picture = p_picture
	rooms = p_rooms
	cut = CityZoomWallCut.new(p_rooms, p_city) if p_rooms != null else null


## The camera to show for the street's wide pose `wide` (the street view's layout calls it; `recs` the room records with
## their boxes, id -> {box: {centre ...}}): the static framing, or the playing move's camera now.
func framed(wide: CityIsoCamera, recs: Dictionary) -> CityIsoCamera:
	_wide = wide.copy()
	_centres.clear()
	for id: Variant in recs.keys():
		var box: Dictionary = (recs[id] as Dictionary).get("box", {})
		if not box.is_empty():
			_centres[int(id)] = box["centre"]
	var c: CityIsoCamera = CityZoomMotion.state_at(cfg, kind, t, from_mode, _ctx())["cam"] if playing() \
		else CityZoomMotion.static_cam(cfg, mode, _wide, centre(room), map_cam)
	_shown = c
	return c


## The world centre of room `id`'s box (the wide pose's target when it has none).
func centre(id: int) -> Vector3:
	if _centres.has(id):
		return _centres[id]
	return _wide.target if _wide != null else Vector3.ZERO


## Room `id`'s centre in px of a view `view_size` big under the camera shown, the picture's roll included (Vector2.INF when
## unknown or behind the eye).
func room_px(id: int, view_size: Vector2) -> Vector2:
	if _shown == null or not _centres.has(id):
		return Vector2.INF
	var c: CityIsoCamera = _shown.copy()
	c.viewport = view_size
	var p: Vector2 = c.project(centre(id))
	if not p.is_finite():
		return Vector2.INF
	var roll: float = float(last.get("roll", 0.0))
	return view_size * 0.5 + (p - view_size * 0.5).rotated(deg_to_rad(roll)) * CityZoomMotion.roll_cover(view_size, roll)


## True while a move plays.
func playing() -> bool:
	return kind != &""


## The jack-in's dive has started on this street: the street stands LANDED (walls shut, no chrome) until K_ENTRY.
func land() -> void:
	if playing():
		complete_motion()
	mode = CityZoomMotion.Mode.LANDED
	room = -1
	lost = false
	last = {}
	chrome_changed.emit(0.0)


## Plays move `p_kind` (CityZoomMotion.K_*) on room `id` (-1: the room of the framing shown). A move that cannot start from the
## framing shown is ignored; a playing move lands first. Reduce motion: a cross-fade to the end state; no animation: it lands at
## once (`finished` still comes).
func play(p_kind: StringName, id: int = -1) -> void:
	if playing():
		complete_motion()
	if not CityZoomMotion.from_modes(p_kind).has(mode):
		return
	from_mode = mode
	if id >= 0:
		room = id
	if p_kind == CityZoomMotion.K_T2 or p_kind == CityZoomMotion.K_ENTRY:
		lost = false
	elif p_kind == CityZoomMotion.K_T4_LOST:
		lost = true
	kind = p_kind
	t = 0.0
	_jack_open = {}
	_dove = false
	_rank = CityZoomMotion.ranks(_centres, room)
	_order = CityZoomMotion.order_lr(_wide, _centres)
	if _wide == null:
		_finish()
		return
	_start = _shown.copy() if _shown != null else CityZoomMotion.static_cam(cfg, from_mode, _wide, centre(room), map_cam)
	if not animates():
		if fades():
			_cross_fade()
		_finish()
		return
	_lay()


## True when moves animate now (effects on, a real display or Motion.force_live, camera moves allowed).
static func animates() -> bool:
	return Motion.animating() and Motion.camera_moves_allowed()


## True when a move is a cross-fade (v6 reduce motion: "0.25 s cross-fade everywhere"): effects on, camera moves not allowed.
static func fades() -> bool:
	return Motion.animating() and not Motion.camera_moves_allowed()


## The playing move's length (1x seconds).
func length() -> float:
	return CityZoomMotion.duration(cfg, kind) if playing() else 0.0


## Captures: the playing move at `sec` seconds (1x).
func seek(sec: float) -> void:
	if not playing():
		return
	t = clampf(sec, 0.0, length())
	_lay()


func _process(delta: float) -> void:
	if _fade != null:
		_fade_t += delta * maxf(Motion.speed, Motion.SPEED_MIN)
		_fade.modulate.a = 1.0 - clampf(_fade_t / maxf(cfg.zr_mo_fade_s, 0.001), 0.0, 1.0)
		if _fade_t >= cfg.zr_mo_fade_s:
			_end_fade()
	if not playing() or hold:
		return
	t += delta * maxf(Motion.speed, Motion.SPEED_MIN)
	if t >= length():
		_finish()
	else:
		_lay()


func _input(event: InputEvent) -> void:
	if playing() and not hold:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing()


## MotionSkip: a press lands the move's end state.
func complete_motion() -> void:
	if playing():
		_finish()


## The street view showed its rooms again (CityStreetRooms.show_street): read the street's own state and lay the walls and the
## chosen room's look of the framing (or the move) on it.
func walls_shown() -> void:
	if cut == null:
		return
	cut.capture()
	natural = cut.natural()
	var s: Dictionary = _state_now()
	_lay_walls(s["walls"])
	_lay_look(s)


func _ctx() -> Dictionary:
	return {"wide": _wide, "centre": centre(room), "room": room, "natural": natural, "lost": lost, "start": _start,
		"rank": _rank, "order": _order, "map_cam": map_cam}


## PZ1: where the jack-out's dive back is on the jack-in's zoom path (CityZoomTo.cam_at's share: 1 on the street pose as it
## starts, 0 on the map's camera where it lands); -1 before it.
func dive_back_share() -> float:
	if not playing():
		return 1.0 - cfg.zr_mo_exit_rise_k if mode == CityZoomMotion.Mode.CITY or mode == CityZoomMotion.Mode.AWAY else -1.0
	if kind != CityZoomMotion.K_EXIT:
		return -1.0
	var x: PackedFloat32Array = CityZoomMotion.exit_beats(cfg)
	var from: float = x[0] + x[1] + x[2]
	if t < from:
		return -1.0
	return 1.0 - clampf((t - from) / maxf(x[3], 0.001), 0.0, 1.0) * cfg.zr_mo_exit_rise_k


func _state_now() -> Dictionary:
	if _wide == null:
		return {"walls": CityZoomMotion.static_walls(mode, room, natural, lost), "tint": CityZoomMotion.NO_TINT, "energy_k": 1.0, "shutter": 0.0}
	if playing():
		return CityZoomMotion.state_at(cfg, kind, t, from_mode, _ctx())
	return CityZoomMotion.static_state(cfg, mode, _ctx())


func _finish() -> void:
	var k: StringName = kind
	mode = CityZoomMotion.to_mode(k)
	kind = &""
	t = 0.0
	if _wide != null:
		var s: Dictionary = CityZoomMotion.static_state(cfg, mode, _ctx())
		_shown = s["cam"]
		_lay_state(s)
	finished.emit(k)
	settled.emit()


func _lay() -> void:
	var s: Dictionary = CityZoomMotion.state_at(cfg, kind, t, from_mode, _ctx())
	_shown = s["cam"]
	_lay_state(s)


func _lay_state(s: Dictionary) -> void:
	last = s
	_jack_beats(s)
	var roll: float = float(s["roll"])
	if city != null and s["cam"] != null and not lot_cam:
		city.set_iso(s["cam"])
	if picture != null:
		picture.pivot_offset = picture.size * 0.5
		picture.rotation = deg_to_rad(roll)
		picture.scale = Vector2.ONE * CityZoomMotion.roll_cover(picture.size, roll)
	chrome_changed.emit(float(s["chrome"]))
	_lay_walls(s["walls"])
	_lay_look(s)


func _lay_walls(walls: Dictionary) -> void:
	if cut != null:
		cut.apply(walls, Color(Palette.PENCIL_THREAT * cfg.zr_mo_lost_ring_gain, 1.0))


## The chosen room's look on its kit (the room's material: energy and tint) and the loss shutter over its front.
func _lay_look(s: Dictionary) -> void:
	if rooms == null:
		return
	# the jack (v6 T1 K9 / T5 K3): a room lights as its wall breaks open and goes dark as it shuts
	var jack: bool = kind == CityZoomMotion.K_ENTRY or kind == CityZoomMotion.K_EXIT or (kind == &"" and (mode == CityZoomMotion.Mode.LANDED
		or mode == CityZoomMotion.Mode.AWAY))
	var walls: Dictionary = s.get("walls", {})
	for ch in rooms.get_children():
		var mi := ch as MeshInstance3D
		if mi == null or not (String(mi.name).begins_with("Room_") or String(mi.name).begins_with("Shaft_")):
			continue
		var mat := mi.material_override as ShaderMaterial
		if mat == null:
			continue
		var id: int = int(String(mi.name).get_slice("_", 1))
		var rec: Dictionary = rooms.shown.get(id, {})
		var base: float = float(rec.get("energy", 1.0)) if String(mi.name).begins_with("Room_") else 1.0
		var on: bool = id == room
		var lit: float = 1.0
		if jack and walls.has(id):
			lit = CityZoomMotion.jack_light(cfg, float((walls[id] as Dictionary).get("open", 0.0)), float(natural.get(id, 0.0)))
		mat.set_shader_parameter(&"tint", s.get("tint", CityZoomMotion.NO_TINT) if on else CityZoomMotion.NO_TINT)
		mat.set_shader_parameter(&"energy", base * lit * (float(s.get("energy_k", 1.0)) if on else 1.0))
	_lay_lamps(jack, walls)
	_lay_shutter(float(s.get("shutter", 0.0)))


## The loss shutter (review fix a): a pane in the loss colour over the lost room's front, risen `share` from the bottom with a bright
## top edge, so the closed wall reads as the loss at any size.
func _lay_shutter(share: float) -> void:
	var old: Node = rooms.get_node_or_null(SHUTTER) if rooms != null else null
	if old != null:
		rooms.remove_child(old)
		old.queue_free()
	if share <= 0.0 or rooms == null or not rooms.shown.has(room):
		return
	var box: Dictionary = (rooms.shown[room] as Dictionary).get("box", {})
	if box.is_empty():
		return
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var sd: Vector2 = box["s"]
	var td: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - td * (h.z + cfg.zr_walk_off_bu * 0.25)
	var y0: float = c.y - h.y
	var y1: float = y0 + 2.0 * h.y * clampf(share, 0.0, 1.0)
	var hw: Vector2 = sd * h.x
	var node := Node3D.new()
	node.name = SHUTTER
	node.add_child(_quad(f - hw, f + hw, y0, y1, Color(Palette.PENCIL_THREAT, cfg.zr_mo_lost_shutter_alpha), 1.0))
	node.add_child(_quad(f - hw, f + hw, maxf(y1 - cfg.zr_mo_lost_edge_bu, y0), y1, Color(Palette.PENCIL_THREAT, 1.0), cfg.zr_mo_lost_edge_gain))
	rooms.add_child(node)


static func _quad(a: Vector2, b: Vector2, y0: float, y1: float, col: Color, gain: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector3] = [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if col.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	m.emission_enabled = gain > 1.0
	m.emission = Color(col, 1.0)
	m.emission_energy_multiplier = gain
	mi.material_override = m
	return mi


## Reduce motion: the frame shown now over the screen, fading out over zr_mo_fade_s while the end state shows under it.
func _cross_fade() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	_end_fade()
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		return
	var layer := CanvasLayer.new()
	layer.name = "StreetFade"
	layer.layer = 100
	add_child(layer)
	_fade = TextureRect.new()
	_fade.texture = ImageTexture.create_from_image(img)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(_fade)
	_fade_t = 0.0


func _end_fade() -> void:
	if _fade != null:
		var layer: Node = _fade.get_parent()
		if layer != null:
			layer.queue_free()
	_fade = null


## True while a reduce-motion cross-fade shows.
func fading() -> bool:
	return _fade != null


## The jack's beats a view shows on top (Signal Up): each room's wall passing half way in the REVEAL or its reverse, and the
## jack-out's dive back starting.
func _jack_beats(s: Dictionary) -> void:
	if kind != CityZoomMotion.K_ENTRY and kind != CityZoomMotion.K_EXIT:
		return
	var walls: Dictionary = s["walls"]
	var ids: Array = walls.keys()
	IdSort.sort_ids(ids)
	for id: int in ids:
		var o: float = float((walls[id] as Dictionary).get("open", 0.0))
		if _jack_open.has(id):
			var p: float = float(_jack_open[id])
			if (p - CityZoomMotion.HALF) * (o - CityZoomMotion.HALF) < 0.0:
				front_turned.emit(id, o < p)
		_jack_open[id] = o
	if kind == CityZoomMotion.K_EXIT and not _dove:
		var x: PackedFloat32Array = CityZoomMotion.exit_beats(cfg)
		if t >= x[0] + x[1] + x[2]:
			_dove = true
			dive_back.emit()


## The rooms' lamps (CityStreetRooms Lamp_<id>) take each room's jack light while the jack's walls move (their own energy kept
## as metadata and given back after), so the REVEAL and its reverse read in the street's light, not only on the boxes.
func _lay_lamps(jack: bool, walls: Dictionary) -> void:
	for n in _lamps():
		var l := n as Light3D
		if not l.has_meta(LAMP_META):
			l.set_meta(LAMP_META, l.light_energy)
		var e: float = float(l.get_meta(LAMP_META))
		var id: int = int(String(l.name).get_slice("_", 1))
		var lit: float = 1.0
		if jack and walls.has(id):
			lit = CityZoomMotion.jack_light(cfg, float((walls[id] as Dictionary).get("open", 0.0)), float(natural.get(id, 0.0)))
		l.light_energy = e * lit


func _lamps() -> Array[Node]:
	var out: Array[Node] = []
	if rooms == null:
		return out
	for n in rooms.find_children("Lamp_*", "Light3D", true, false):
		out.append(n)
	return out
