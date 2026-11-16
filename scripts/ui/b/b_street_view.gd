extends BView
## Netrun street (S8a placeholder for art's staged street, `art/netrun-zoom-port` not merged yet): the room web
## drawn as generated (layers left to right, links as lines), node words from NAME_MAP (BWords.node_word; maskTypes:
## no wheel name), the path walked, the runner's health. Hover highlights the hovered NEXT room only (pick-B variant
## B, B-098); a click enters it (`go:ID`). Art seam: `RoomWeb` (art's street view replaces its drawing; it needs
## `room_rect(id)` and the `go:ID` intent only).

const ROOM := Vector2(118, 54)
const ORIGIN := Vector2(40, 120)
const STEP_X := 146.0
const STEP_Y := 76.0

var hover_room: int = -1
var _web: Control = null
var _rects: Dictionary = {}


func _rebuild() -> void:
	clear(self)
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var op: BOperativeState = gs.ss.runner()
	add_child(make_label(tr("NETRUN  %s") % s.name, UiTheme.font_px(UiTheme.HEADING), PUNK))
	var hp := make_label(tr("%s   RUN HEALTH %d / %d   unbanked credits %d") % [op.cs if op != null else "?", s.hp,
		s.max_hp, s.unb_credits], UiTheme.font_px(UiTheme.LABEL), INK)
	hp.position = Vector2(0, 36)
	add_child(hp)
	var hint := make_label(tr("Click a lit room to go on. Health does not refill on the street."), UiTheme.font_px(UiTheme.CAPTION), DIM)
	hint.position = Vector2(0, 62)
	add_child(hint)
	_layout()
	_web = Control.new()
	_web.name = "RoomWeb"
	_web.set_anchors_preset(Control.PRESET_FULL_RECT)
	_web.mouse_filter = Control.MOUSE_FILTER_STOP
	_web.draw.connect(_draw_web)
	_web.gui_input.connect(_web_input)
	add_child(_web)


func _layout() -> void:
	_rects.clear()
	var s: StreetState = gs.c.street
	var tallest: int = 1
	for layer in s.layers:
		tallest = maxi(tallest, (layer as Array).size())
	for li in s.layers.size():
		var layer: Array = s.layers[li]
		var off: float = (tallest - layer.size()) * STEP_Y / 2.0
		for n in layer:
			var node: StreetNodeState = n
			_rects[node.id] = Rect2(ORIGIN + Vector2(li * STEP_X, off + node.idx * STEP_Y), ROOM)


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
		if (_rects[id] as Rect2).has_point(p):
			return int(id)
	return -1


func _web_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h: int = _room_at((e as InputEventMouseMotion).position)
		h = h if next_ids().has(h) else -1
		if h != hover_room:
			hover_room = h
			_web.queue_redraw()
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var id: int = _room_at(mb.position)
		if id >= 0:
			click_room(id)


## Enter room `id` (the session refuses a room that is not next).
func click_room(id: int) -> void:
	intent.emit("go:%d" % id)


func _draw_web() -> void:
	var s: StreetState = gs.c.street
	var font: Font = get_theme_default_font()
	var nx: Array[int] = next_ids()
	for node in s.nodes():
		for l in node.links:
			if _rects.has(l):
				var walked: bool = s.path.has(node.id) and s.path.has(l)
				_web.draw_line((_rects[node.id] as Rect2).get_center(), (_rects[l] as Rect2).get_center(),
					PENCIL_YELLOW if walked else Color(DIM, 0.45), 3.0 if walked else 1.5)
	for node in s.nodes():
		var r: Rect2 = _rects[node.id]
		var walked: bool = s.path.has(node.id)
		var col: Color = ENAMEL
		if node.is_elite() or node.type == StreetNodeState.T_BOSS:
			col = PENCIL_RED.darkened(0.45)
		elif not node.is_fight():
			col = TEAL.darkened(0.45)
		_web.draw_rect(r, Color(col, 1.0 if nx.has(node.id) or walked else 0.45))
		var edge: Color = PUNK if node.id == hover_room else (INK if nx.has(node.id) else Color(DIM, 0.5))
		_web.draw_rect(r, edge, false, 4.0 if node.id == hover_room else 1.0)
		if node.id == s.pos:
			_web.draw_circle(r.position + Vector2(r.size.x - 10, 10), 6.0, PENCIL_YELLOW)
		_web.draw_string(font, r.position + Vector2(6, 22), BWords.node_word(node.type), HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x - 8, UiTheme.font_px(UiTheme.CAPTION), INK)
		_web.draw_string(font, r.position + Vector2(6, 42), node.place, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, UiTheme.font_px(UiTheme.CAPTION), DIM)
