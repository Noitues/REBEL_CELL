class_name BStreetHud
extends Control
## SC5a (art's netrun street look B4): the HUD of the netrun street over the city: the header strip (top left), the one glass
## column on the right (hover card, final target note, route key), the controls (bottom right: GO and GRID VIEW) and the
## collapsible minimap (bottom left). Words and numbers come from BStreetInfo (session and levers), colors from BStreetLook.
## Signal Up: the two keys emit `go_pressed` / `grid_pressed`, the minimap fold emits `mini_toggled`; the view decides.
## Every piece is its own node (separate and movable); the root ignores the mouse, only the buttons take it.

signal go_pressed
signal grid_pressed
signal mini_toggled(open: bool)

const INK := Palette.TEXT_HI
const DIM := Palette.TEXT_LO
## Minimap: node radius (px), link width (px), the layer ticks' font size.
const MINI_NODE_R := 3.5
const MINI_LINK_PX := 1.5
const MINI_TICK_PX := 10
const MINI_PAD := 10.0
## The swatch size of the route key (px) and the room picture's glyph size.
const SWATCH := Vector2(28.0, 10.0)

var gs: BCampaignSession = null
## The room the card shows (-1 = none) and the one GO takes (-1 = none).
var card_id: int = -1
var go_id: int = -1
## The hovered room (its mark in the minimap).
var hover_id: int = -1
var mini_open: bool = true
## Maps a street node to its kind color (the view's `_kind_col`).
var kind_color: Callable = Callable()

var _header: Control = null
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
	_header = null
	_column = null
	_card = null
	_controls = null
	_mini = null
	_mini_web = null
	if gs == null or gs.c.street == null:
		return
	_build_header(vs)
	_build_column(vs)
	_build_controls(vs)
	_build_mini(vs)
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
	for b in [_go, _grid]:
		if b != null:
			(b as Button).disabled = not on or (b == _go and go_id < 0)


# ---------------------------------------------------------------- header

func _build_header(vs: Vector2) -> void:
	var s: StreetState = gs.c.street
	var op: BOperativeState = gs.ss.runner()
	var p := PanelContainer.new()
	p.name = "Header"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BStreetLook.panel(BHqLook.cyan()))
	p.position = Vector2(BStreetLook.MARGIN, BStreetLook.MARGIN)
	p.custom_minimum_size = Vector2(vs.x * 0.6, BStreetLook.HEADER_H)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	p.add_child(box)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", UiTheme.SP_M)
	box.add_child(line)
	var disp: Font = Palette.display()
	var mono: Font = Palette.body()
	line.add_child(BHqLook.text(tr("NETRUN"), disp, UiTheme.font_px(UiTheme.LABEL), BStreetLook.ROUTE_HOVERED))
	line.add_child(BHqLook.text(s.name, disp, UiTheme.font_px(UiTheme.LABEL), INK))
	line.add_child(BHqLook.text(op.cs if op != null else "?", mono, UiTheme.font_px(UiTheme.BODY), DIM))
	line.add_child(BHqLook.text(tr("RUN HEALTH"), mono, UiTheme.font_px(UiTheme.CAPTION), DIM))
	var bar := Control.new()
	bar.name = "HealthBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = BStreetLook.BAR
	bar.draw.connect(func() -> void:
		var frac: float = clampf(float(s.hp) / maxf(1.0, float(s.max_hp)), 0.0, 1.0)
		var r := Rect2(Vector2(0.0, (bar.size.y - BStreetLook.BAR.y) * 0.5), BStreetLook.BAR)
		bar.draw_rect(r, Color(DIM, 0.3))
		bar.draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), BStreetLook.ROUTE_WALKED))
	line.add_child(bar)
	line.add_child(BHqLook.text("%d/%d" % [s.hp, s.max_hp], disp, UiTheme.font_px(UiTheme.LABEL), INK))
	line.add_child(BHqLook.text(tr("UNBANKED CR"), mono, UiTheme.font_px(UiTheme.CAPTION), DIM))
	line.add_child(BHqLook.text(str(s.unb_credits), disp, UiTheme.font_px(UiTheme.LABEL), BStreetLook.ROUTE_WALKED))
	box.add_child(BHqLook.text(BStreetInfo.orient(s), mono, UiTheme.font_px(UiTheme.BODY), BHqLook.cyan()))
	add_child(p)
	_header = p


# ---------------------------------------------------------------- the column: card, final target note, route key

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
	var note: Control = _make_final()
	if note != null:
		col.add_child(note)
	col.add_child(_make_key())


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
	var disp: Font = Palette.display()
	var mono: Font = Palette.body()
	var body: Font = Palette.body()
	if n == null:
		v.add_child(BHqLook.text(tr("Click a lit room to go on. Health does not refill on the street."), body, UiTheme.font_px(UiTheme.BODY),
			DIM, true))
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
		v.add_child(pic)
	v.add_child(BHqLook.text(String(info["title"]), disp, UiTheme.font_px(UiTheme.HEADING), INK))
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
	return p


func _make_final() -> Control:
	var note: Dictionary = BStreetInfo.final_note(gs)
	if note.is_empty():
		return null
	var p: PanelContainer = _panel("FinalTarget", BStreetLook.FINAL)
	var v: VBoxContainer = _vbox(p)
	v.add_child(BHqLook.text(String(note["title"]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), BStreetLook.FINAL))
	for row in note["rows"]:
		v.add_child(BHqLook.text(String(row), Palette.body(), UiTheme.font_px(UiTheme.BODY), INK, true))
	if int(note["heat"]) >= 0:
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", UiTheme.SP_S)
		h.add_child(BHqLook.text(tr("On capture:"), Palette.body(), UiTheme.font_px(UiTheme.BODY), DIM))
		h.add_child(BHqLook.text(tr("HEAT +%d") % int(note["heat"]), Palette.display(), UiTheme.font_px(UiTheme.LABEL), BStreetLook.FINAL))
		v.add_child(h)
	return p


## The route key: walked / next / ahead / hovered / cut off swatches in BStreetLook's colors.
func _make_key() -> Control:
	var p: PanelContainer = _panel("RouteKey", BHqLook.cyan())
	var v: VBoxContainer = _vbox(p)
	v.add_child(BHqLook.text(tr("ROUTE KEY"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan()))
	v.add_child(_rule())
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiTheme.SP_M)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	v.add_child(grid)
	var words: Dictionary = {NetrunStreetInk.STATE_WALKED: tr("walked"), NetrunStreetInk.STATE_NEXT: tr("next"),
		NetrunStreetInk.STATE_AHEAD: tr("ahead"), NetrunStreetInk.STATE_HOVERED: tr("hovered"), NetrunStreetInk.STATE_CUT: tr("cut off")}
	for state in NetrunStreetInk.KEY_ORDER:
		var cell := HBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_constant_override("separation", UiTheme.SP_S)
		var sw := Control.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.custom_minimum_size = SWATCH
		var col: Color = NetrunStreetInk.color_of(state)
		var dashed: bool = NetrunStreetInk.is_dashed(state)
		var cut: bool = NetrunStreetInk.is_hatched(state)
		var hov: bool = state == NetrunStreetInk.STATE_HOVERED
		sw.draw.connect(func() -> void:
			var mid: float = sw.size.y * 0.5
			if hov:
				sw.draw_rect(Rect2(Vector2.ZERO, sw.size), col, false, 2.0)
			elif cut:
				var hatch := Color(BStreetLook.CUT_HATCH, BStreetLook.CUT_OFF_ALPHA)
				sw.draw_rect(Rect2(Vector2.ZERO, sw.size), BStreetLook.CUT_FILL)
				sw.draw_line(Vector2(0.0, sw.size.y), Vector2(sw.size.x * 0.5, 0.0), hatch, 1.0)
				sw.draw_line(Vector2(sw.size.x * 0.5, sw.size.y), Vector2(sw.size.x, 0.0), hatch, 1.0)
			elif dashed:
				sw.draw_dashed_line(Vector2(0.0, mid), Vector2(sw.size.x, mid), col, 2.0, 6.0)
			else:
				sw.draw_line(Vector2(0.0, mid), Vector2(sw.size.x, mid), col, 3.0))
		cell.add_child(sw)
		cell.add_child(BHqLook.text(String(words[state]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), INK))
		grid.add_child(cell)
	# the room types: one swatch in the room's own color per kind, with the room word
	v.add_child(_rule())
	var types := GridContainer.new()
	types.name = "TypeKey"
	types.mouse_filter = Control.MOUSE_FILTER_IGNORE
	types.columns = 2
	types.add_theme_constant_override("h_separation", UiTheme.SP_M)
	types.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	v.add_child(types)
	for k in BStreetInfo.KIND_ORDER:
		var kn := StreetNodeState.new()
		kn.type = String(k)
		var tc := HBoxContainer.new()
		tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tc.add_theme_constant_override("separation", UiTheme.SP_S)
		var ts := ColorRect.new()
		ts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ts.color = _kind_col(kn)
		ts.custom_minimum_size = Vector2(UiTheme.SP_S, UiTheme.SP_S)
		tc.add_child(ts)
		tc.add_child(BHqLook.text(BWords.node_word(String(k)), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), INK))
		types.add_child(tc)
	return p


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
	# the GO key's text width: its share of the row (2 : 1 with GRID VIEW) less its glass margins and edge
	_go_text_w = (w - BStreetLook.GAP) * 2.0 / 3.0 - 2.0 * (BStreetLook.KEY_PAD + BStreetLook.EDGE_PX)
	_go = _key("GoRoom", BStreetLook.ROUTE_HOVERED, 2.0)
	_go.pressed.connect(func() -> void: go_pressed.emit())
	row.add_child(_go)
	_grid = _key("GridView", BHqLook.cyan(), 1.0)
	_grid.pressed.connect(func() -> void: grid_pressed.emit())
	row.add_child(_grid)
	var gv: VBoxContainer = _grid.get_child(0)
	var grid_w: float = (w - BStreetLook.GAP) / 3.0 - 2.0 * (BStreetLook.KEY_PAD + BStreetLook.EDGE_PX)
	var gt: String = tr("GRID VIEW")
	var gl: Label = BHqLook.text(gt, Palette.display(), _fit_px(gt, Palette.display(), UiTheme.font_px(UiTheme.LABEL),
		UiTheme.font_px(UiTheme.CAPTION), grid_w), BHqLook.cyan())
	var gs2: Label = BHqLook.text(tr("[G]  the city"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), DIM)
	for l in [gl, gs2]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(l as Label).clip_text = true
		gv.add_child(l)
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


## The GO key's words: "GO  .  RACK" over "[ENTER]  or click the room" (the room kind of the target).
func _fill_go() -> void:
	if _go == null:
		return
	var v: VBoxContainer = _go.get_child(0)
	for ch in v.get_children():
		BView.bury(ch)
	var n: StreetNodeState = gs.c.street.node(go_id) if go_id >= 0 else null
	var head: String = tr("GO  %s") % BStreetInfo.go_word(n) if n != null else tr("GO  PICK A ROOM")
	var disp: Font = Palette.display()
	# the primary action: the biggest type on the screen's controls, in the accent of the room it takes
	var accent: Color = _kind_col(n) if n != null else BStreetLook.ROUTE_HOVERED
	_style_key(_go, accent)
	var px: int = _fit_px(head, disp, UiTheme.font_px(UiTheme.HEADING), UiTheme.font_px(UiTheme.CAPTION), _go_text_w)
	var hl: Label = BHqLook.text(head, disp, px, accent)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.clip_text = true
	v.add_child(hl)
	var sub: Label = BHqLook.text(tr("[ENTER]  or click the room"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), DIM)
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
	fold.text = tr("STREET MAP  -") if mini_open else tr("STREET MAP  +")
	fold.pressed.connect(func() -> void:
		mini_open = not mini_open
		mini_toggled.emit(mini_open)
		build(gs, vs))
	v.add_child(fold)
	if mini_open:
		var web := Control.new()
		web.name = "MiniWeb"
		web.mouse_filter = Control.MOUSE_FILTER_IGNORE
		web.custom_minimum_size = BStreetLook.MINI
		web.draw.connect(_draw_mini.bind(web))
		v.add_child(web)
		_mini_web = web
	var h: float = BStreetLook.MINI.y + 48.0 if mini_open else 32.0
	p.position = Vector2(BStreetLook.MARGIN, vs.y - BStreetLook.MARGIN - h)
	add_child(p)
	_mini = p


## The whole layered graph L1..Ln, layers left to right and stories bottom to top, in the route key's state colors; the current
## layer's column is lit, the hovered room is boxed.
func _draw_mini(web: Control) -> void:
	var s: StreetState = gs.c.street if gs != null else null
	if s == null or s.layers.is_empty():
		return
	var depth: int = s.layers.size()
	var reach: Dictionary = BStreetStage.reach(s)
	var area := Rect2(Vector2(MINI_PAD, MINI_PAD), web.size - Vector2(MINI_PAD * 2.0, MINI_PAD * 2.0 + MINI_TICK_PX))
	var sx: float = area.size.x / maxf(1.0, depth - 1)
	var sy: float = area.size.y / 3.0
	var at := func(li: int, row: int) -> Vector2: return area.position + Vector2(li * sx, area.size.y - row * sy)
	var cur: int = BStreetStage.cur_layer(s)
	if cur >= 0:
		var band := Rect2(area.position.x + cur * sx - sx * 0.4, 0.0, sx * 0.8, web.size.y)
		web.draw_rect(band, Color(BStreetLook.ROUTE_WALKED, 0.14))
	var font: Font = Palette.body()
	for li in depth:
		var lit: bool = li == cur
		web.draw_string(font, Vector2(area.position.x + li * sx - MINI_TICK_PX * 0.8, web.size.y - 2.0), "L%d" % (li + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, MINI_TICK_PX, BStreetLook.ROUTE_WALKED if lit else DIM)
	for li in depth:
		for n in s.layers[li]:
			var node: StreetNodeState = n
			for l in node.links:
				var o: StreetNodeState = s.node(l)
				if o == null:
					continue
				var col: Color
				var wide: float = MINI_LINK_PX
				if s.path.has(node.id) and s.path.has(l):
					col = BStreetLook.ROUTE_WALKED
					wide *= 2.0
				elif node.id == s.pos:
					col = BStreetLook.ROUTE_HOVERED if l == hover_id else BStreetLook.ROUTE_NEXT
				elif reach.has(node.id) and reach.has(l):
					col = BStreetLook.ROUTE_AHEAD
				else:
					continue  # a cut-off room's links are never drawn (NetrunStreetInk.is_hatched)
				web.draw_line(at.call(li, node.row), at.call(li + 1, o.row), col, wide)
	for li in depth:
		for n in s.layers[li]:
			var node: StreetNodeState = n
			var rg: int = BStreetStage.ring(s, node.id, reach)
			var pt: Vector2 = at.call(li, node.row)
			var c: Color = BStreetLook.ring_color(rg)
			if rg == BStreetStage.Ring.CUT:
				c.a = BStreetLook.CUT_OFF_ALPHA
			web.draw_circle(pt, MINI_NODE_R, c)
			if node.id == hover_id:
				web.draw_rect(Rect2(pt - Vector2.ONE * (MINI_NODE_R + 2.0), Vector2.ONE * (MINI_NODE_R + 2.0) * 2.0),
					BStreetLook.ROUTE_HOVERED, false, 1.5)
