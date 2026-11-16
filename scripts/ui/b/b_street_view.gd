extends BView
## Netrun street (S8a2) on art's staged street: the real 3D city at street level (`StreetCity`, a CityView3D with
## the zoom rules and layers on: art's `city_zoom_*` seams), the street camera slid along the staged segment
## (BStreetStage: one layer every 2 lots, the segment 16 lots for 8 layers / 20 for the HQ street's 10), and the room
## web drawn as generated over it (`RoomWeb`): one placeholder room per node on its story, links as wax lines in the
## ring grammar (you / walked lime, next orange, ahead white dashes, cut off grey). Only the current room and its
## options are drawn in full (A-127), the rest dimmed. Hover = pick-B variant B, the hovered NEXT room only (pink
## edge, fill and beam). Node words via BWords (ELITE ROUTER, SERVER RACK ...; maskTypes: no wheel name). A click on
## a room emits `go:ID` (the session refuses a room that is not next, worded by BWords). `WholeStreet`: the whole web
## small, with the frame's window. Art seams: `StreetCity` (the staged city), `RoomWeb` (room stickers / room art
## replace its placeholder rooms; it needs `room_rect(id)` and the `go:ID` intent only). No motion (motion pass).

const RING_COL: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI, Palette.TEXT_LO]
## Dimmed rooms (not counted toward the 6): alpha of their fill and edge (art NOTES call 3: x0.6).
const DIM_K := 0.6
## Size of the view before it has one (the body under the top bar at 1280 x 720).
const REF_SIZE := Vector2(1280, 680)
const MINI := Rect2(1000, 520, 260, 120)

var hover_room: int = -1
var _web: Control = null
var _rects: Dictionary = {}
var _city: CityView3D = null
var _tex: TextureRect = null
var _grounded: bool = false
var _focus: float = 0.0
var _target: CityZoomTarget = null
var _target_depth: int = -1


func _ready() -> void:
	if CityView3D.can_render():
		_city = CityView3D.new()
		_city.name = "StreetCity"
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
		resized.connect(_place)


## Dresses `city` (in the tree) and its picture `tex` as art's staged-run plates are shot (tools/look_parity/nr_zoom.gd
## --zr --run=L on the HQ city; S8f plate match): the zoom rules on and the round-1 per-zoom layers off (CityZoomLayers:
## blade signs, light boxes and prop slabs over the frontage); the city's own life and night look (CityViewMotion drives
## CityView3D.set_night_share, which puts on the art look: lit windows, corp tints, the r6 grade, ink and fog; without it
## the street drew the bare ramp, dark unlit towers in a heavy fog); the netrun band held (see-through LOD and the map
## grade, as the HQ's raid band on the plates); the network decal hidden; the G1 2D finish on the picture (as NeonCity).
static func stage_city(city: CityView3D, tex: CanvasItem) -> void:
	city.add_child(CityViewMotion.make(city))
	city.band_lock = CityLod.Band.NETRUN
	var net: Node3D = city.layer(&"network")
	if net != null:
		net.visible = false
	city.set_zoom_rules(true)
	city.set_zoom_layers(false)
	var finish: ShaderMaterial = city.finish_material()
	tex.material = finish
	city.set_finish_2d(finish != null)


func _process(_d: float) -> void:
	# The city's ground lands a little after the view opens: re-seat the camera and the rooms once on it.
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()


func _view_size() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## True when the staged city is drawn and its chunks are placed (headless: always).
func city_built() -> bool:
	return _city == null or _city.built()


func _keep(n: Node) -> bool:
	return n == _city or n == _tex


func _rebuild() -> void:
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
	head.size = Vector2(_view_size().x, 84)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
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


## Seats the street camera on the current layer and lays the rooms out under it (Call Down from refresh / resize).
func _place() -> void:
	if gs == null or gs.c.street == null:
		return
	var s: StreetState = gs.c.street
	var cfg: CityConfig = CityView3D.CONFIG
	var depth: int = s.layers.size()
	var t: CityZoomTarget = BStreetStage.target_for(cfg, depth)
	if _city != null and _city.layer(&"network") != null:
		_city.layer(&"network").visible = false  # the plates hide the network decal (nr_zoom); kept off once the city lands
	if _city != null and _city.model != null and _city.zoom_street != null:
		if _target == null or _target_depth != depth:
			_target = BStreetStage.picked_target(cfg, depth, _city.model, _city.cleared_lots())
			_target_depth = depth
			_city.zoom_street.set_target(_target)
		t = _target
	_focus = BStreetStage.focus_layer(cfg, depth, BStreetStage.cur_layer(s))
	var ground: Callable = Callable()
	if _city != null and _city.model != null:
		ground = _city.model.ground_at
	var vs: Vector2 = _view_size()
	var cam: CityIsoCamera = BStreetStage.camera(cfg, t, depth, _focus, vs, ground)
	if _city != null:
		# The staged city renders at art's reference width (its zoom bands are px per BU at 1920 wide), scaled to the view.
		var rs: Vector2 = vs * (BStreetStage.REF_VIEW.x / vs.x)
		_city.set_view_size(Vector2i(rs.round()))
		_city.set_iso(cam)
	_rects.clear()
	for li in depth:
		for n in s.layers[li]:
			var node: StreetNodeState = n
			_rects[node.id] = BStreetStage.room_rect(cfg, cam, t, li, node.row, depth, ground)
	if _web != null:
		_web.queue_redraw()


## The screen rect of room `id` (art seam).
func room_rect(id: int) -> Rect2:
	return _rects.get(id, Rect2())


## The ids of the rooms the runner may enter now.
func next_ids() -> Array[int]:
	var out: Array[int] = []
	for n in gs.c.street.next_nodes():
		out.append(n.id)
	return out


func _room_at(p: Vector2) -> int:
	var ids: Array = _rects.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if (_rects[id] as Rect2).grow(4.0).has_point(p):
			return int(id)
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
	# Links first (wax): walked lime, you -> next orange, ahead white dashes, cut off grey.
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
		for id in next_ids():
			var b0: Rect2 = _rects.get(id, Rect2())
			if b0.has_area():
				_web.draw_line(Vector2(0, b0.get_center().y), b0.get_center(), Palette.CRT_AMBER, 3.0)
	# Pick B variant B: the beam behind the rooms above the hovered next room.
	if hover_room >= 0 and _rects.has(hover_room):
		var hr: Rect2 = _rects[hover_room]
		_web.draw_line(Vector2(hr.get_center().x, 0), Vector2(hr.get_center().x, hr.position.y), Color(PUNK, 0.55), 4.0)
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


## The whole web small (layers left to right, stories bottom to top) with the frame's window (`WholeStreet`).
func _draw_whole_street(s: StreetState, reach: Dictionary) -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var depth: int = s.layers.size()
	var box: Rect2 = MINI
	box.position.x = _view_size().x - MINI.size.x - 16.0
	box.position.y = _view_size().y - MINI.size.y - 40.0
	_web.draw_rect(box.grow(6.0), Color(PANEL, 0.85))
	var sx: float = box.size.x / maxf(1.0, depth - 1)
	var sy: float = box.size.y / 3.0
	var at := func(li: int, row: int) -> Vector2: return box.position + Vector2(li * sx, box.size.y - row * sy)
	var w: float = BStreetStage.window_layers(cfg)
	var x0: float = clampf(_focus - w * 0.5, -0.5, depth - 0.5)
	var x1: float = clampf(_focus + w * 0.5, -0.5, depth - 0.5)
	_web.draw_rect(Rect2(box.position.x + x0 * sx, box.position.y - 6, (x1 - x0) * sx, box.size.y + 12), Color(INK, 0.6), false, 1.0)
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
			_web.draw_circle(at.call(li, node.row), 4.0, RING_COL[rg] if rg != BStreetStage.Ring.AHEAD else _kind_col(node))
