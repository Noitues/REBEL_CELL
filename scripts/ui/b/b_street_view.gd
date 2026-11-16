extends BView
## Netrun street on the real city (RC1b; designer 2026-11-16: "No staged streets ... each netrun is along those exact
## city streets and we zoom to those exact building. Nothing faked."). The campaign's own 3D city (`StreetCity`, a
## CityView3D with art's zoom-rule dress, motion, night look and grade: `stage_city`) framed on the netrun's real street
## (`gs.street_polyline()`, BStreetStage.city_camera: the window's layers, the current layer and its options always in
## frame), each room drawn on its real building (`gs.room_lot(node)`: a marker on the building and its footprint outlined).
## The web is drawn as generated: links as wax lines in the ring grammar (you / walked lime, next orange, ahead white
## dashes, cut off grey). Only the current room and its options are drawn in full (A-127), the rest dimmed. Hover = the
## hovered NEXT room only (pink edge, fill and beam). Node words via BWords (ELITE ROUTER, SERVER RACK ...; maskTypes:
## no wheel name). A click on a room emits `go:ID` (the session refuses a room that is not next, worded by BWords).
## `WholeStreet`: the whole web small, with the frame's window. Golden mode (no city) draws the web as a flat diagram.
## Art seams: `StreetCity` (zoom-to-building, LOD as it zooms, the final street lighting: it is handed `cam` only),
## `RoomWeb` (room stickers / room art replace its placeholder markers; it needs `room_rect(id)`,
## `room_footprint(id)` and the `go:ID` intent only).
## Art (zoom to building on RC1b): a drawn city lands on the in-street pose (BStreetStage.street_pose: on the netrun
## street, looking at the current room, before the first step the first option, and its options); the first time a street
## shows, CityZoomToRun plays the zoom from the city view down to it (the jack-in's dive time; the rooms show when it
## lands); `room_rect` / `room_footprint` are placed by the live Camera3D on that pose. Headless, or no pose fits: the
## RC1b iso framing.

const RING_COL: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI, Palette.TEXT_LO]
## Dimmed rooms (not counted toward the 6): alpha of their fill and edge (art NOTES call 3: x0.6).
const DIM_K := 0.6
## Size of the view before it has one (the body under the top bar at 1280 x 720).
const REF_SIZE := Vector2(1280, 680)
## The top bar (title, health, hint), the legend strip and the frame's padding (px).
const HEAD_H := 84.0
const LEGEND_H := 34.0
const SAFE_PAD := 16.0
## The whole web, small, in the top bar's right end (px).
const MINI := Vector2(240, 62)

var hover_room: int = -1
## The street camera of the last layout (null in golden mode; art seam).
var cam: CityIsoCamera = null
var _web: Control = null
var _rects: Dictionary = {}
var _feet: Dictionary = {}
var _poly: PackedVector2Array = PackedVector2Array()
var _street_px: PackedVector2Array = PackedVector2Array()
var _city: CityView3D = null
var _tex: TextureRect = null
var _grounded: bool = false
var _focus: float = 0.0
## Art (zoom to building): the room the camera zoomed to (BStreetStage.zoom_room) and its building's lot, the zoom from
## the city view playing / played (once per street, kept across the view being remade after a fight: `_zoomed_street`),
## and whether `cam` is the in-street pose.
var zoom_node: int = -1
var zoom_lot: Vector2i = Vector2i.ZERO
var zoom: CityZoomToRun = null
static var _zoomed_street: String = ""
var in_street: bool = false


func _ready() -> void:
	resized.connect(_place)


## The street's city on the campaign's own city seed (`gs.c.city_seed`, the city the rules built the rooms on; the
## default city in golden mode): made on the first rebuild, made again when the campaign changes cities.
func _ensure_city() -> void:
	if not CityView3D.can_render():
		return
	var want: int = city_seed()
	if _city != null and _city.city_seed == want:
		return
	if _city != null:
		bury(_city)
		bury(_tex)
	_grounded = false
	_city = CityView3D.new()
	_city.name = "StreetCity"
	_city.city_seed = want
	_city.size = Vector2i(_view_size() * (BStreetStage.REF_VIEW.x / _view_size().x))
	add_child(_city)
	_tex = TextureRect.new()
	_tex.name = "StreetCityPicture"
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.texture = _city.get_texture()
	stage_city(_city, _tex)
	add_child(_tex)
	move_child(_tex, 0)
	_city.model_ready.connect(_place)


## The seed of the city this street is drawn on: the campaign's own (`gs.c.city_seed`, the city the rules laid the rooms
## on), the running default in golden mode.
func city_seed() -> int:
	return gs.c.city_seed if gs != null and gs.c.city_seed != 0 else CityPlan.current_seed()


## Dresses `city` (in the tree) and its picture `tex` with art's street look (S8f plate match, minus the staged run, which
## RC1b withdrew: no target is set, the city stays the real city): the zoom rules on and the round-1 per-zoom layers off
## (CityZoomLayers); the city's own life and night look (CityViewMotion drives CityView3D.set_night_share: lit windows,
## corp tints, the r6 grade, ink and fog); the netrun band held (see-through LOD and the map grade); the network decal
## hidden; the G1 2D finish on the picture (as NeonCity).
static func stage_city(city: CityView3D, tex: CanvasItem) -> void:
	# Art: the same dress plus the B street light (CityZoomToRun.dress: zr_b_street_light on the zoom street's post look).
	CityZoomToRun.dress(city, tex)


func _process(_d: float) -> void:
	# The city's ground lands a little after the view opens: re-seat the camera and the rooms once on it.
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()


func _view_size() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## True when the street's city is drawn and its chunks are placed (headless: always).
func city_built() -> bool:
	return _city == null or _city.built()


func _keep(n: Node) -> bool:
	return n == _city or n == _tex


func _rebuild() -> void:
	_ensure_city()
	for ch in get_children():
		if not _keep(ch):
			bury(ch)
	var s: StreetState = gs.c.street
	var op: BOperativeState = gs.ss.runner()
	_web = Control.new()
	_web.name = "RoomWeb"
	_web.set_anchors_preset(Control.PRESET_FULL_RECT)
	_web.mouse_filter = Control.MOUSE_FILTER_STOP
	_web.draw.connect(_draw_web)
	_web.gui_input.connect(_web_input)
	add_child(_web)
	var head := ColorRect.new()
	head.color = Color(PANEL, 0.8)
	head.size = Vector2(_view_size().x, HEAD_H)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	move_child(head, _web.get_index())
	var title := make_label(tr("NETRUN  %s") % s.name, UiTheme.font_px(UiTheme.HEADING), PUNK)
	title.position = Vector2(12, 2)
	add_child(title)
	var hp := make_label(tr("%s   RUN HEALTH %d / %d   unbanked credits %d") % [op.cs if op != null else "?", s.hp,
		s.max_hp, s.unb_credits], UiTheme.font_px(UiTheme.LABEL), INK)
	hp.position = Vector2(12, 36)
	add_child(hp)
	var hint := make_label(tr("Click a lit room to go on. Health does not refill on the street."), UiTheme.font_px(UiTheme.CAPTION), DIM)
	hint.position = Vector2(12, 62)
	add_child(hint)
	_place()


## Seats the street camera on the current layer and lays the rooms out under it (Call Down from refresh / resize). City
## mode: the camera framed on the real netrun street, each room on its real building. Golden mode (no city): the web as
## a flat diagram, the city hidden.
func _place() -> void:
	if gs == null or gs.c.street == null:
		return
	var s: StreetState = gs.c.street
	var cfg: CityConfig = CityView3D.CONFIG
	var depth: int = s.layers.size()
	if _city != null and _city.layer(&"network") != null:
		_city.layer(&"network").visible = false  # the plates hide the network decal (nr_zoom); kept off once the city lands
	_focus = BStreetStage.focus_layer(depth, BStreetStage.cur_layer(s))
	var vs: Vector2 = _view_size()
	var safe: Rect2 = safe_rect()
	_poly = gs.street_polyline()
	_rects.clear()
	_feet.clear()
	_street_px = PackedVector2Array()
	if _poly.size() > 1:
		var ground: Callable = Callable()
		if _city != null and _city.model != null:
			ground = _city.model.ground_at
		var rooms: Dictionary = {}
		for node in s.nodes():
			rooms[node.id] = gs.room_lot(node.id)
		# Art (zoom to building): a drawn city lands on the in-street pose (the camera on the netrun street looking at the
		# zoom room and its options); headless, or when no pose holds the counted rooms, RC1b's iso framing.
		var pose: CityIsoCamera = null
		if _city != null and _city.model != null:
			var streets: Dictionary = CityZoomTo.street_lots(_city.model)
			pose = BStreetStage.street_pose(cfg, _poly, s, rooms, vs, safe, ground, func(l: Vector2i) -> bool: return streets.has(l))
		in_street = pose != null
		cam = pose if pose != null else BStreetStage.city_camera(cfg, _poly, s, rooms, _focus, vs, safe, ground)
		if _city != null:
			# The city renders at art's reference width (its zoom bands are px per BU at 1920 wide), scaled to the view.
			var rs: Vector2 = vs * (BStreetStage.REF_VIEW.x / vs.x)
			_city.set_view_size(Vector2i(rs.round()))
			_seat_city(s, rooms)
		if _tex != null:
			_tex.visible = true
		var px: Callable = _px_fn()
		for node in s.nodes():
			if in_street:
				_rects[node.id] = BStreetStage.pose_room_rect(cfg, cam, rooms[node.id], ground, px)
				_feet[node.id] = BStreetStage.pose_footprint(cfg, rooms[node.id], ground, px)
			else:
				_rects[node.id] = BStreetStage.city_room_rect(cfg, cam, rooms[node.id], ground)
				_feet[node.id] = BStreetStage.footprint(cfg, cam, rooms[node.id], ground)
		_street_px = BStreetStage.pose_street_px(cfg, _poly, ground, px) if in_street else BStreetStage.street_px(cfg, cam, _poly, ground)
		# Rooms framed out of the safe rect (far layers) are not drawn over the top bar or the legend.
		var keep: Array[int] = BStreetStage.counted(s)
		for id in _rects.keys():
			if not keep.has(int(id)) and not safe.grow(8.0).encloses(_rects[id]):
				_rects.erase(id)
				_feet.erase(id)
	else:
		cam = null
		if _tex != null:
			_tex.visible = false
		for li in depth:
			for n in s.layers[li]:
				var node: StreetNodeState = n
				_rects[node.id] = BStreetStage.schematic_rect(safe, li, node.row, _focus)
	if _web != null:
		_web.visible = not zooming()
		_web.queue_redraw()


## Art: points the city at `cam`. The first in-street pose of a street plays the zoom from the city view down to it
## (CityZoomToRun over the jack-in's dive; the rooms show when it lands); a later step (or a re-layout) seats the pose at
## once. The zoom room's building and its options' buildings are kept out of the occluder melt.
func _seat_city(s: StreetState, rooms: Dictionary) -> void:
	zoom_node = BStreetStage.zoom_room(s)
	var rec: Dictionary = rooms.get(zoom_node, {})
	zoom_lot = rec.get("lot", Vector2i.ZERO)
	if in_street and _city.zoom_street != null:
		_city.zoom_street.set_hosts(_host_keys(s, rooms))
	var key: String = "%d/%d/%d" % [s.seed, s.st, s.layers.size()]
	if zooming():
		zoom.final_cam = cam
	elif in_street and _zoomed_street != key:
		_zoomed_street = key
		if zoom != null and is_instance_valid(zoom):
			zoom.queue_free()
		zoom = CityZoomToRun.new()
		zoom.name = "CityZoomToRun"
		_city.add_child(zoom)
		zoom.finished.connect(_on_zoom_landed)
		zoom.start(_city, zoom_lot, cam)
		if _city.zoom_street != null:
			_city.zoom_street.set_hosts(_host_keys(s, rooms))  # start() set the lot's own street walls: ours are the rooms
	else:
		_city.set_iso(cam)


func _on_zoom_landed() -> void:
	_place()


## True while the zoom from the city view to the street plays (the rooms show when it lands).
func zooming() -> bool:
	return zoom != null and is_instance_valid(zoom) and zoom.playing


## The prisms of the counted rooms' buildings (prism key -> true): the subject of the in-street frame, never melted.
func _host_keys(s: StreetState, rooms: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if _city == null or _city.model == null:
		return out
	var cells: Array[Rect2i] = []
	for id in BStreetStage.counted(s):
		var r: Dictionary = rooms.get(id, {})
		if not r.is_empty():
			cells.append(r["cell"])
	for pr: Dictionary in _city.model.prisms:
		for c in cells:
			if (pr["cell"] as Rect2i).intersects(c):
				out[int(pr["key"])] = true
				break
	return out


## Screen px (of this view) of a world point under `cam`: the live Camera3D's projection (CityView3D renders at art's
## reference width, scaled to the view) when the city shows `cam`, else BStreetStage.pose_px.
func _px_fn() -> Callable:
	var c3: Camera3D = _city.camera if _city != null and not zooming() else null
	if c3 != null and c3.projection == Camera3D.PROJECTION_FRUSTUM:
		c3 = null  # a lens-shifted frustum: unproject_position disagrees with the render maths (open), use pose_px
	var k: float = _view_size().x / maxf(float(_city.size.x), 1.0) if _city != null else 1.0
	var pose: CityIsoCamera = cam
	return func(w: Vector3) -> Vector2:
		if c3 != null and c3.is_inside_tree():
			return Vector2.INF if c3.is_position_behind(w) else c3.unproject_position(w) * k
		return BStreetStage.pose_px(pose, w)


## The part of the view the rooms are framed in (px): under the top bar, over the legend.
func safe_rect() -> Rect2:
	var vs: Vector2 = _view_size()
	return Rect2(SAFE_PAD, HEAD_H + SAFE_PAD, vs.x - SAFE_PAD * 2.0, vs.y - HEAD_H - LEGEND_H - SAFE_PAD * 2.0)


## The screen rect of room `id` (art seam).
func room_rect(id: int) -> Rect2:
	return _rects.get(id, Rect2())


## The screen outline of room `id`'s real building on the ground (empty in golden mode; art seam).
func room_footprint(id: int) -> PackedVector2Array:
	return _feet.get(id, PackedVector2Array())


## RC2: true when room `id` is an underground room (below grade under open land; `gs.room_lot(id).depth_bu` is its depth).
## Art seam: the transparent-foreground cut over underground rooms only (DECISIONS 2026-11-16).
func is_underground(id: int) -> bool:
	return gs != null and bool(gs.room_lot(id).get("underground", false))


## The ids of the rooms the runner may enter now.
func next_ids() -> Array[int]:
	var out: Array[int] = []
	for n in gs.c.street.next_nodes():
		out.append(n.id)
	return out


## The room under `p`: the next rooms first (the ones a click can take), then the rest; of those whose marker holds `p`,
## the nearest center (ties by id).
func _room_at(p: Vector2) -> int:
	var nx: Array[int] = next_ids()
	var rest: Array = []
	for id in _rects.keys():
		if not nx.has(int(id)):
			rest.append(id)
	IdSort.sort_ids(rest)
	for group in [nx, rest]:
		var best: int = -1
		var best_d: float = INF
		for id in group:
			var r: Rect2 = _rects.get(id, Rect2())
			if r.has_area() and r.grow(4.0).has_point(p):
				var d: float = r.get_center().distance_squared_to(p)
				if d < best_d:
					best_d = d
					best = int(id)
		if best >= 0:
			return best
	return -1


func _web_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h: int = _room_at((e as InputEventMouseMotion).position)
		set_hover(h if next_ids().has(h) else -1)
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var id: int = _room_at(mb.position)
		if id >= 0:
			click_room(id)


## Hovers room `id` (only a next room lights; -1 = none).
func set_hover(id: int) -> void:
	id = id if next_ids().has(id) else -1
	if id != hover_room:
		hover_room = id
		if _web != null:
			_web.queue_redraw()


## Enter room `id` (the session refuses a room that is not next).
func click_room(id: int) -> void:
	intent.emit("go:%d" % id)


func _kind_col(node: StreetNodeState) -> Color:
	if node.type == StreetNodeState.T_BOSS or node.is_elite():
		return PENCIL_RED
	if node.type == StreetNodeState.T_SHOP:
		return Palette.RESIST_GOLD
	if node.type == StreetNodeState.T_EVENT:
		return TEAL
	return Palette.NEON_VIOLET


func _draw_web() -> void:
	var s: StreetState = gs.c.street
	var font: Font = get_theme_default_font()
	var reach: Dictionary = BStreetStage.reach(s)
	var full: Array[int] = BStreetStage.counted(s)
	# The real street under the rooms (city mode): the netrun walks it to the site's door.
	if _street_px.size() > 1:
		_web.draw_polyline(_street_px, Color(TEAL, 0.45), 3.0)
	# The real buildings of the counted rooms (and the hovered one): their footprints on the ground, tied to the marker.
	for node in s.nodes():
		var fp: PackedVector2Array = _feet.get(node.id, PackedVector2Array())
		var r0: Rect2 = _rects.get(node.id, Rect2())
		if fp.size() < 3 or not (full.has(node.id) or node.id == hover_room):
			continue
		var rc: Color = PUNK if node.id == hover_room else RING_COL[BStreetStage.ring(s, node.id, reach)]
		var loop: PackedVector2Array = fp.duplicate()
		loop.append(fp[0])
		_web.draw_colored_polygon(fp, Color(rc, 0.16))
		_web.draw_polyline(loop, Color(rc, 0.9), 2.0)
		if r0.has_area():
			var foot_c: Vector2 = (fp[0] + fp[2]) * 0.5
			if is_underground(node.id):
				_web.draw_dashed_line(foot_c, r0.get_center(), Color(rc, 0.8), 2.0, 6.0)  # RC2: the shaft down to the room below grade
			else:
				_web.draw_line(foot_c, r0.get_center(), Color(rc, 0.6), 1.5)
	# Links (wax): walked lime, you -> next orange, ahead white dashes, cut off grey.
	for node in s.nodes():
		var a: Rect2 = _rects.get(node.id, Rect2())
		for l in node.links:
			var b: Rect2 = _rects.get(l, Rect2())
			if not a.has_area() or not b.has_area():
				continue
			var p0: Vector2 = a.get_center()
			var p1: Vector2 = b.get_center()
			if s.path.has(node.id) and s.path.has(l):
				_web.draw_line(p0, p1, Palette.CELL_ACID, 5.0)
			elif node.id == s.pos:
				_web.draw_line(p0, p1, Palette.CRT_AMBER, 4.0 if l == hover_room else 3.0)
			elif reach.has(node.id) and reach.has(l):
				_web.draw_dashed_line(p0, p1, Color(INK, 0.8), 2.0, 10.0)
			else:
				_web.draw_line(p0, p1, Color(DIM, 0.35), 1.5)
	if s.pos < 0:
		var entry: Vector2 = _street_px[0] if not _street_px.is_empty() else Vector2(0, 0)
		for id in next_ids():
			var b0: Rect2 = _rects.get(id, Rect2())
			if b0.has_area():
				_web.draw_line(entry if not _street_px.is_empty() else Vector2(0, b0.get_center().y), b0.get_center(), Palette.CRT_AMBER, 3.0)
	# The beam above the hovered next room.
	if hover_room >= 0 and _rects.has(hover_room):
		var hr: Rect2 = _rects[hover_room]
		_web.draw_line(Vector2(hr.get_center().x, HEAD_H), Vector2(hr.get_center().x, hr.position.y), Color(PUNK, 0.55), 4.0)
	for node in s.nodes():
		var r: Rect2 = _rects.get(node.id, Rect2())
		if not r.has_area():
			continue
		var rg: int = BStreetStage.ring(s, node.id, reach)
		var k: float = 1.0 if full.has(node.id) or rg == BStreetStage.Ring.WALKED else DIM_K
		if rg == BStreetStage.Ring.CUT:
			k *= DIM_K
		_web.draw_rect(r, Color(_kind_col(node).darkened(0.55), 0.9 * k))
		var ring_col: Color = RING_COL[rg]
		_web.draw_rect(r, Color(ring_col, k), false, 3.0 if full.has(node.id) else 1.5)
		if node.id == hover_room:
			_web.draw_rect(r.grow(5.0), Color(PUNK, 0.22))
			_web.draw_rect(r.grow(5.0), PUNK, false, 4.0)
		var word_col: Color = Color(INK, k)
		var fs_px: int = UiTheme.font_px(UiTheme.CAPTION)
		if full.has(node.id) or node.id == hover_room:
			var word: String = BWords.node_word(node.type)
			var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px).x + 10.0
			var tag := Rect2(Vector2(r.end.x + 4, r.get_center().y - (fs_px + 4) * 0.5), Vector2(tw, fs_px + 4))
			_web.draw_rect(tag, Color(PANEL, 0.85))
			_web.draw_string(font, tag.position + Vector2(4, fs_px - 1), word, HORIZONTAL_ALIGNMENT_LEFT,
				tag.size.x - 6, fs_px, word_col)
		else:
			_web.draw_string(font, r.position + Vector2(3, r.size.y * 0.5 + fs_px * 0.35), BWords.node_word(node.type).left(1),
				HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 4, fs_px, word_col)
		if node.id == s.pos:
			_web.draw_circle(r.position + Vector2(r.size.x - 8, 8), 6.0, Palette.CELL_ACID)
	_draw_legend(font)
	_draw_whole_street(s, reach)


func _draw_legend(font: Font) -> void:
	var fs_px: int = UiTheme.font_px(UiTheme.CAPTION)
	var y: float = _view_size().y - 26.0
	_web.draw_rect(Rect2(8, y - 4, 900, fs_px + 12), Color(PANEL, 0.85))
	var x: float = 16.0
	var items: Array = [[tr("you / walked"), Palette.CELL_ACID], [tr("next"), Palette.CRT_AMBER], [tr("ahead"), INK],
		[tr("cut off"), DIM]]
	for kind in ["fight", "elite", "event", "shop", "rack"]:
		var n := StreetNodeState.new()
		n.type = kind
		items.append([BWords.node_word(kind), _kind_col(n)])
	for it in items:
		_web.draw_rect(Rect2(x, y + 2, 10, 10), it[1])
		_web.draw_string(font, Vector2(x + 14, y + fs_px), String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px, INK)
		x += 22.0 + font.get_string_size(String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px).x


## The whole web small (layers left to right, stories bottom to top) with the frame's window (`WholeStreet`), in the top
## bar's right end.
func _draw_whole_street(s: StreetState, reach: Dictionary) -> void:
	var depth: int = s.layers.size()
	var box := Rect2(Vector2(_view_size().x - MINI.x - 16.0, (HEAD_H - MINI.y) * 0.5), MINI)
	_web.draw_rect(box.grow(4.0), Color(PANEL, 0.85))
	var sx: float = box.size.x / maxf(1.0, depth - 1)
	var sy: float = box.size.y / 3.0
	var at := func(li: int, row: int) -> Vector2: return box.position + Vector2(li * sx, box.size.y - row * sy)
	var w: float = BStreetStage.window_layers()
	var x0: float = clampf(_focus - w * 0.5, -0.5, depth - 0.5)
	var x1: float = clampf(_focus + w * 0.5, -0.5, depth - 0.5)
	_web.draw_rect(Rect2(box.position.x + x0 * sx, box.position.y - 4, (x1 - x0) * sx, box.size.y + 8), Color(INK, 0.6), false, 1.0)
	for li in depth:
		for n in s.layers[li]:
			var node: StreetNodeState = n
			for l in node.links:
				var o: StreetNodeState = s.node(l)
				if o != null:
					var walked: bool = s.path.has(node.id) and s.path.has(l)
					_web.draw_line(at.call(li, node.row), at.call(li + 1, o.row), Palette.CELL_ACID if walked else Color(DIM, 0.5),
						2.0 if walked else 1.0)
	for li in depth:
		for n in s.layers[li]:
			var node: StreetNodeState = n
			var rg: int = BStreetStage.ring(s, node.id, reach)
			_web.draw_circle(at.call(li, node.row), 3.5, RING_COL[rg] if rg != BStreetStage.Ring.AHEAD else _kind_col(node))
