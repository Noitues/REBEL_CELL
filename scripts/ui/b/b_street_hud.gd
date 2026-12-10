class_name BStreetHud
extends Control
## SC5a (art's netrun street look B4): the HUD of the netrun street over the city, under the one HudBar (E6: no header strip
## of its own): the one glass column on the right (the hover card, its last line the final target), the controls (bottom
## right: GO and CITY) and the collapsible minimap (bottom left; A-210: no legend strip). Words and numbers
## come from BStreetInfo (session and levers), colors from BStreetLook.
## Signal Up: the two keys emit `go_pressed` / `grid_pressed`, the minimap fold emits `mini_toggled`; the view decides.
## Every piece is its own node (separate and movable); the root ignores the mouse, only the buttons take it.

signal go_pressed
signal grid_pressed
signal mini_toggled(open: bool)

const INK := Palette.TEXT_HI
const DIM := Palette.TEXT_LO
## Minimap: node radius (px).
const MINI_NODE_R := 3.5
const MINI_PAD := 10.0
## CO2-b7 row 9b: the street map is a position tick, this tall (px).
const MINI_TICK_H := 24.0

var gs: BCampaignSession = null
## The room the card shows (-1 = none) and the one GO takes (-1 = none).
var card_id: int = -1
var go_id: int = -1
## The hovered room (its mark in the minimap).
var hover_id: int = -1
var mini_open: bool = true
## NS1 (b): the street map reads right to left when the street camera does (a frontage side +1 run, BStreetStage.route_ltr).
var mini_rtl: bool = false
## Maps a street node to its kind color (the view's `_kind_col`).
var kind_color: Callable = Callable()

var _column: VBoxContainer = null
var _card: Control = null
var _controls: Control = null
var _go: Button = null
var _grid: Button = null
var _mini: Control = null
var _mini_web: Control = null
var _enabled: bool = true
var _go_text_w: float = 0.0
## Art's seam: the street view's `room_picture(room_id) -> Texture2D` (called when the view has it; null or absent = no slot).
var picture_source: Object = null


func _init() -> void:
	name = "StreetHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Rebuilds every piece for a view `vs` px big from the session `p_gs`.
func build(p_gs: BCampaignSession, vs: Vector2) -> void:
	gs = p_gs
	for ch in get_children():
		BView.bury(ch)
	_column = null
	_card = null
	_controls = null
	_mini = null
	_mini_web = null
	if gs == null or gs.c.street == null:
		return
	_build_column(vs)
	_build_controls(vs)
	# PTS1 NR7: no bottom-left mini-map (`_build_mini` stays for the scroll-out zoom, NR9)
	set_enabled(_enabled)


## Hover / target change: the card and the GO key follow (the rest stays).
func set_focus(p_card: int, p_go: int, p_hover: int) -> void:
	if p_card == card_id and p_go == go_id and p_hover == hover_id:
		return
	card_id = p_card
	go_id = p_go
	hover_id = p_hover
	if gs == null or gs.c.street == null or _column == null:
		return
	var at: int = _card.get_index() if _card != null else 0
	if _card != null:
		_column.remove_child(_card)
		BView.bury(_card)
	_card = _make_card()
	_column.add_child(_card)
	_column.move_child(_card, at)
	_fill_go()
	if _mini_web != null:
		_mini_web.queue_redraw()


## True while the HUD's buttons take input (off while the street's camera moves or a room's screen is over it).
func set_enabled(on: bool) -> void:
	_enabled = on
	for b in [_go]:
		if b != null:
			(b as Button).disabled = not on or (b == _go and go_id < 0)


# ---------------------------------------------------------------- header
# E6 (HUD1): no header strip of the street's own: the one HudBar over every screen carries the run's facts.


# ---------------------------------------------------------------- the column: the hover card (E5: the final target is its last line)

func _build_column(vs: Vector2) -> void:
	var col := VBoxContainer.new()
	col.name = "Column"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", int(BStreetLook.GAP))
	var w: float = BStreetLook.column_w(vs)
	col.position = Vector2(vs.x - w - BStreetLook.MARGIN, BStreetLook.MARGIN)
	col.custom_minimum_size = Vector2(w, 0.0)
	col.size = Vector2(w, 0.0)
	add_child(col)
	_column = col
	_card = _make_card()
	col.add_child(_card)


func _rule() -> Control:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(DIM, BStreetLook.RULE_A)
	r.custom_minimum_size = Vector2(0.0, 1.0)
	return r


func _panel(nm: String, edge: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = nm
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BStreetLook.panel(edge))
	return p


func _vbox(parent: Node) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	parent.add_child(v)
	return v


func _kind_col(n: StreetNodeState) -> Color:
	return kind_color.call(n) if kind_color.is_valid() else BStreetLook.ROUTE_NEXT


## The hover card: the only big panel. No room hovered: the street's hint.
func _make_card() -> Control:
	var s: StreetState = gs.c.street
	var n: StreetNodeState = s.node(card_id) if card_id >= 0 else null
	var edge: Color = BStreetLook.ROUTE_NEXT
	var p: PanelContainer = _panel("HoverCard", edge)
	var v: VBoxContainer = _vbox(p)
	var mono: Font = Palette.body()
	var body: Font = Palette.body()
	if n == null:
		# CO2-b7 row 9a (OVERNIGHT default, designer to confirm): no hover, no card (the floating TARGET strip repeated the
		# SERVER RACK sticker); the final target and its Heat are the hovered rack's card
		p.visible = false
		return p
	var info: Dictionary = BStreetInfo.card(gs, n)
	# the inset room picture: the view's picture of the room when it has one; no picture, no slot (never an empty box)
	var tex: Texture2D = null
	if picture_source != null and is_instance_valid(picture_source) and picture_source.has_method("room_picture"):
		tex = picture_source.call("room_picture", n.id) as Texture2D
	if tex != null:
		var pic := TextureRect.new()
		pic.name = "RoomPicture"
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(0.0, BStreetLook.PICTURE_H)
		# E6: art's dresser may tint the still (room_picture_material: the room's kind colour, never the still's own red)
		if picture_source.has_method("room_picture_material"):
			pic.material = picture_source.call("room_picture_material", n.id) as Material
		v.add_child(pic)
	if String(info["sub"]) != "":
		v.add_child(BHqLook.text(String(info["sub"]), mono, UiTheme.font_px(UiTheme.CAPTION), DIM))
	v.add_child(_rule())
	for row in info["rows"]:
		v.add_child(BHqLook.text(String(row), body, UiTheme.font_px(UiTheme.BODY), INK, true))
	var on := HBoxContainer.new()
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_theme_constant_override("separation", UiTheme.SP_S)
	on.add_child(BHqLook.text(tr("ONWARD"), mono, UiTheme.font_px(UiTheme.CAPTION), DIM))
	var kinds: Array = info["onward"]
	if kinds.is_empty():
		on.add_child(BHqLook.text(tr("Ends the street."), body, UiTheme.font_px(UiTheme.CAPTION), INK))
	for k in kinds:
		var sw := ColorRect.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kn := StreetNodeState.new()
		kn.type = String(k)
		sw.color = _kind_col(kn)
		sw.custom_minimum_size = Vector2(UiTheme.SP_S, UiTheme.SP_S)
		on.add_child(sw)
		on.add_child(BHqLook.text(BWords.node_word(String(k)), body, UiTheme.font_px(UiTheme.CAPTION), INK))
	v.add_child(on)
	if info.has("final"):
		_add_target_line(v)
	return p


## E5 (A-184, no boxy side panels): the final target as one line at the foot of the hover card: "TARGET  SERVER RACK  HEAT +8"
## (the room word in the target's cyan, the capture's Heat in heat orange; no layer number, A-186).
func _add_target_line(v: VBoxContainer) -> void:
	var fin: StreetNodeState = BStreetInfo.final_node(gs.c.street)
	if fin == null:
		return
	var note: Dictionary = BStreetInfo.final_note(gs)
	v.add_child(_rule())
	var h := HBoxContainer.new()
	h.name = "TargetLine"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	h.add_child(BHqLook.text(tr("TARGET"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), DIM))
	h.add_child(BHqLook.text(BWords.node_word(fin.type), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), BStreetLook.FINAL))
	if int(note.get("heat", -1)) >= 0:
		h.add_child(BHqLook.text(tr("HEAT +%d") % int(note["heat"]), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), BStreetLook.HEAT))
	v.add_child(h)


# ---------------------------------------------------------------- controls

func _build_controls(vs: Vector2) -> void:
	var w: float = BStreetLook.column_w(vs)
	var row := HBoxContainer.new()
	row.name = "Controls"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(BStreetLook.GAP))
	row.position = Vector2(vs.x - w - BStreetLook.MARGIN, vs.y - BStreetLook.MARGIN - BStreetLook.CONTROLS_H)
	row.custom_minimum_size = Vector2(w, BStreetLook.CONTROLS_H)
	row.size = Vector2(w, BStreetLook.CONTROLS_H)
	add_child(row)
	_controls = row
	# the GO key's text width: its share of the row less its glass margins and edge
	_go_text_w = (w - BStreetLook.GAP) * 2.0 / 3.0 - 2.0 * (BStreetLook.KEY_PAD + BStreetLook.EDGE_PX)
	_go = _key("GoRoom", BStreetLook.ROUTE_HOVERED, 2.0)
	_go.pressed.connect(func() -> void: go_pressed.emit())
	_go.visible = false  # PTS1 NR8: no GO button (a room click / Enter still goes); the node stays for the key's logic
	row.add_child(_go)
	# PTC1 NR9: no CITY key: the mouse wheel zooms out to the city (BStreetView), G does the same from the keyboard
	_fill_go()


## The largest font size from `max_px` down to `min_px` at which `t` fits `width` px (min_px when none does).
func _fit_px(t: String, font: Font, max_px: int, min_px: int, width: float) -> int:
	for px in range(max_px, min_px - 1, -1):
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
			return px
	return min_px


## Gives key `b` its glass states in the accent `edge`.
func _style_key(b: Button, edge: Color) -> void:
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var a: float = 0.28 if st == "hover" or st == "pressed" else (0.06 if st == "disabled" else 0.14)
		b.add_theme_stylebox_override(st, BStreetLook.flat(Color(edge, 0.45 if st == "disabled" else 1.0), a))


## A flat-glass key (no physical-button look) holding a text column.
func _key(nm: String, edge: Color, stretch: float) -> Button:
	var b := Button.new()
	b.name = nm
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = stretch
	b.focus_mode = Control.FOCUS_NONE
	_style_key(b, edge)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	return b


## The GO key: "GO" over its key "[ENTER]".
func _fill_go() -> void:
	if _go == null:
		return
	var v: VBoxContainer = _go.get_child(0)
	for ch in v.get_children():
		BView.bury(ch)
	var n: StreetNodeState = gs.c.street.node(go_id) if go_id >= 0 else null
	var head: String = tr("GO  %s") % BStreetInfo.go_word(n) if n != null else tr("GO")
	var disp: Font = Palette.display()
	# the primary action: the biggest type on the screen's controls, in the hovered accent
	var accent: Color = BStreetLook.ROUTE_HOVERED  # E5: never the room kind colour (red is reserved for threat)
	if n == null:
		accent = DIM  # E8: nothing picked: GO reads as waiting, not as the live primary action
	_style_key(_go, accent)
	var px: int = _fit_px(head, disp, UiTheme.font_px(UiTheme.HEADING), UiTheme.font_px(UiTheme.CAPTION), _go_text_w)
	var hl: Label = BHqLook.text(head, disp, px, accent)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.clip_text = true
	v.add_child(hl)
	# A-210: the key cap only, no instruction
	var sub: Label = BHqLook.text(tr("[ENTER]"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.clip_text = true
	v.add_child(sub)
	_go.disabled = not _enabled or go_id < 0


# ---------------------------------------------------------------- minimap

func _build_mini(vs: Vector2) -> void:
	var p := PanelContainer.new()
	p.name = "Minimap"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BStreetLook.panel(BHqLook.cyan()))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	p.add_child(v)
	var fold := Button.new()
	fold.name = "MiniFold"
	fold.flat = true
	fold.focus_mode = Control.FOCUS_NONE
	fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	fold.add_theme_font_override("font", Palette.body())
	fold.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	fold.add_theme_color_override("font_color", BHqLook.cyan())
	fold.text = tr("STREET  -") if mini_open else tr("STREET  +")
	fold.pressed.connect(func() -> void:
		mini_open = not mini_open
		mini_toggled.emit(mini_open)
		build(gs, vs))
	v.add_child(fold)
	if mini_open:
		var web := Control.new()
		web.name = "MiniWeb"
		web.mouse_filter = Control.MOUSE_FILTER_IGNORE
		web.custom_minimum_size = Vector2(BStreetLook.MINI.x, MINI_TICK_H)
		web.draw.connect(_draw_mini.bind(web))
		v.add_child(web)
		_mini_web = web
		# A-210: no route-state legend strip (the line's state reads on its own)
	var h: float = MINI_TICK_H + 48.0 if mini_open else 32.0
	p.position = Vector2(BStreetLook.MARGIN, vs.y - BStreetLook.MARGIN - h)
	add_child(p)
	_mini = p


## Netrun E9: the hover card's rect in the HUD's (the view's) px; Rect2() with no card.
func card_rect() -> Rect2:
	if _card == null or not _card.is_inside_tree():
		return Rect2()
	return Rect2(_card.global_position - global_position, _card.size)


## R2b: docks the hover card's column where its card covers none of `blocked` (the composed rooms and their pins, in the
## HUD's px, grown by zr_e_kit_c_dock.pad): down the right edge, then down the left edge, in steps of .step px, between
## the top margin and the controls (right) or the street map (left); none free, the spot with the least covered area,
## each rect's area times its weight (`weights`, parallel; none: 1; the view weighs the current, next and hovered
## rooms zr_e_kit_c_dock.key_w). POLISH1 S2: `focus` (the card room's rect in the HUD's px; empty = none) docks the card
## BESIDE that room first (right of it, else left, centered on it and kept inside the margins): taken when the other rooms
## lose under zr_e_kit_c_dock.near_cover of the card's area, else the edge search above runs. Returns the column's new top-left.
func dock(blocked: Array[Rect2], vs: Vector2, weights: Array[float] = [], focus: Rect2 = Rect2()) -> Vector2:
	if _column == null or _card == null:
		return Vector2.ZERO
	var dk: Dictionary = CityView3D.CONFIG.zr_e_kit_c_dock
	var w: float = BStreetLook.column_w(vs)
	var ch: float = maxf(_card.get_combined_minimum_size().y, _card.size.y)
	var grown: Array[Rect2] = []
	for r: Rect2 in blocked:
		grown.append(r.grow(float(dk["pad"])))
	var right_floor: float = (_controls.position.y if _controls != null else vs.y) - BStreetLook.GAP
	var left_floor: float = (_mini.position.y if _mini != null else vs.y) - BStreetLook.GAP
	if focus.has_area():
		var near: Vector2 = _dock_beside(focus, grown, w, ch, vs, right_floor, left_floor, float(dk["pad"]), float(dk["near_cover"]))
		if near.x >= 0.0:
			_column.position = near
			return near
	var best := Vector2(vs.x - w - BStreetLook.MARGIN, BStreetLook.MARGIN)
	var best_a: float = INF
	for side: int in [0, 1]:
		var x: float = vs.x - w - BStreetLook.MARGIN if side == 0 else BStreetLook.MARGIN
		var floor_y: float = right_floor if side == 0 else left_floor
		var y: float = BStreetLook.MARGIN
		while y + ch <= floor_y:
			var c := Rect2(x, y, w, ch)
			var a: float = 0.0
			for i in grown.size():
				var r: Rect2 = grown[i]
				if r.intersects(c):
					a += r.intersection(c).get_area() * (weights[i] if i < weights.size() else 1.0)
			if a < best_a - 0.5:
				best_a = a
				best = Vector2(x, y)
			if a <= 0.0:
				_column.position = best
				return best
			y += float(dk["step"])
	_column.position = best
	return best


## POLISH1 S2: the spot for the card (`w` x `ch`) beside `focus`: right of it, else left, vertically centered on it and clamped between
## the margin and the floor of the side's panels. Returns (-1, -1) when neither side fits the view or both cover other rooms
## (`grown`, ignoring the focus room itself) by more than `cover` of the card's area.
func _dock_beside(focus: Rect2, grown: Array[Rect2], w: float, ch: float, vs: Vector2, right_floor: float, left_floor: float,
		gap: float, cover: float) -> Vector2:
	var best := Vector2(-1.0, -1.0)
	var best_a: float = INF
	for side: int in [0, 1]:
		var x: float = focus.end.x + gap + 1.0 if side == 0 else focus.position.x - gap - 1.0 - w
		if x < BStreetLook.MARGIN or x + w > vs.x - BStreetLook.MARGIN:
			continue
		var floor_y: float = right_floor if side == 0 else left_floor
		var y: float = clampf(focus.get_center().y - ch * 0.5, BStreetLook.MARGIN, maxf(floor_y - ch, BStreetLook.MARGIN))
		var c := Rect2(x, y, w, ch)
		var a: float = 0.0
		for r: Rect2 in grown:
			if r.intersects(focus.grow(0.5)) and r.encloses(focus):
				continue  # the focus room's own (grown) rect
			a += r.intersection(c).get_area() if r.intersects(c) else 0.0
		if a < best_a - 0.5:
			best_a = a
			best = Vector2(x, y)
	if best_a > cover * w * ch:
		return Vector2(-1.0, -1.0)
	return best


## Netrun E8: the HUD panels that lie over the street picture (the street map), as rects in the HUD's (the view's) px; the
## framing keeps the route clear of them and the links never run under them.
func keep_out_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _mini != null:
		out.append(Rect2(_mini.position, _mini.size.max(_mini.get_combined_minimum_size())))
	return out


## The whole layered graph as room dots (the street scene draws the route, no links here), layers left to right and stories bottom to top; the current layer's
## column is lit, the hovered room is boxed. E5 (A-186): no L number ticks.
func _draw_mini(web: Control) -> void:
	var s: StreetState = gs.c.street if gs != null else null
	if s == null or s.layers.is_empty():
		return
	var depth: int = s.layers.size()
	var area := Rect2(Vector2(MINI_PAD, MINI_PAD), web.size - Vector2(MINI_PAD * 2.0, MINI_PAD * 2.0))
	var sx: float = area.size.x / maxf(1.0, depth - 1)
	var rtl: bool = mini_rtl
	# CO2-b7 row 9b (OVERNIGHT default, designer to confirm): the street scene draws the route; this map is a position
	# tick only, where you are along the street (the current layer's column), no room dots
	var cur: int = maxi(BStreetStage.cur_layer(s), 0)  # before the first move the tick stands at the street start
	if depth > 0:
		var x: float = area.position.x + mini_col(cur, depth, rtl) * sx
		web.draw_line(Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.end.y), Color(BStreetLook.ROUTE_WALKED, 0.35), 1.0)
		web.draw_rect(Rect2(x - MINI_NODE_R, area.end.y - MINI_NODE_R * 2.0, MINI_NODE_R * 2.0, MINI_NODE_R * 4.0), BStreetLook.ROUTE_WALKED)


## NS1 (b): mirrors the street map so its layer order runs the way the street camera reads the run (`rtl`: right to left).
func set_mini_rtl(rtl: bool) -> void:
	if rtl == mini_rtl:
		return
	mini_rtl = rtl
	if _mini_web != null:
		_mini_web.queue_redraw()


## The street map column of layer `li` of `depth` (0 = the left edge): the layer itself, or mirrored when `rtl`. Pure.
static func mini_col(li: int, depth: int, rtl: bool) -> int:
	return depth - 1 - li if rtl else li
