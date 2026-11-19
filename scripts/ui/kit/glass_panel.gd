class_name GlassPanel
extends StyleBox
## CO1: THE glass of the net, one dialect for every glass panel, pill, rail and chip on every Campaign B screen: navy fill, a
## cut corner at the top-left and the bottom-right, an edge, a faint inner line as the glow, an optional header tab and bevel
## (the BStreetFrame drawing, which now extends this). Edge color says what the panel means (info cyan, go lime, warn amber,
## harm red), never which screen it is on. Paper, notebook, sticker and corp-document looks are NOT glass: they keep theirs.
## View only: it paints a polygon and lines and holds no state of the game.

## The corner cut (px) at the top-left and the bottom-right, the inner glow's inset and alpha, the header tab's size, the bevel
## lines' width and alphas.
const CUT := 7.0
const GLOW_INSET := 4.0
const GLOW_A := 0.3
const TAB := Vector2(34.0, 3.0)
const BEVEL_W := 2.0
const BEVEL_LIT_A := 0.45
const BEVEL_DARK_A := 0.55
const EDGE_W := 2.0
## The default padding inside a panel (px), the fill, a chip's hover lift and its disabled alpha.
const PAD := 6.0
const FILL := Color(Palette.NET_BG_INNER, 0.94)
const HOT_LIFT := 0.1
const OFF_A := 0.45

var fill: Color = FILL
var edge: Color = Palette.CLEAR
var bevel: bool = false
var tab: bool = true


## The info edge (the net's cyan, re-valued by the skin): the default edge of a panel or chip given none.
static func info() -> Color:
	return PaletteSkins.chrome(Palette.NET_CYAN)


func _init(p_fill: Color = FILL, p_edge: Color = Palette.CLEAR, p_bevel: bool = false, p_tab: bool = true) -> void:
	fill = p_fill
	edge = p_edge if p_edge.a > 0.0 else info()
	bevel = p_bevel
	tab = p_tab
	set_content_margin_all(PAD)


## A glass panel of `p_edge`, padded `pad` px (a header tab only with `with_tab`).
static func make(p_edge: Color = Palette.CLEAR, p_fill: Color = FILL, pad: float = PAD, with_tab: bool = false) -> GlassPanel:
	var g := GlassPanel.new(p_fill, p_edge, false, with_tab)
	g.set_content_margin_all(pad)
	return g


## The cut-corner outline of `r` (clockwise from the top edge's start), the cut at top-left and bottom-right.
static func outline(r: Rect2, cut: float = CUT) -> PackedVector2Array:
	var c: float = minf(cut, minf(r.size.x, r.size.y) * 0.5)
	var tl: Vector2 = r.position
	var br: Vector2 = r.end
	return PackedVector2Array([Vector2(tl.x + c, tl.y), Vector2(br.x, tl.y), Vector2(br.x, br.y - c), Vector2(br.x - c, br.y),
		Vector2(tl.x, br.y), Vector2(tl.x, tl.y + c)])


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var pts: PackedVector2Array = outline(rect)
	RenderingServer.canvas_item_add_polygon(to_canvas_item, pts, PackedColorArray([fill]))
	var inner: PackedVector2Array = outline(rect.grow(-GLOW_INSET), CUT - 2.0)
	inner.append(inner[0])
	RenderingServer.canvas_item_add_polyline(to_canvas_item, inner, PackedColorArray([Color(edge, GLOW_A)]), 1.0, true)
	if bevel:
		var lit := Vector2(rect.position.x + CUT, rect.position.y + EDGE_W + 1.0)
		RenderingServer.canvas_item_add_line(to_canvas_item, lit, Vector2(rect.end.x - EDGE_W, lit.y), Color(Palette.TEXT_HI, BEVEL_LIT_A), BEVEL_W)
		var low := Vector2(rect.position.x + EDGE_W, rect.end.y - EDGE_W - 1.0)
		RenderingServer.canvas_item_add_line(to_canvas_item, low, Vector2(rect.end.x - CUT, low.y), Color(Palette.NIGHT_SKY, BEVEL_DARK_A), BEVEL_W)
	var line: PackedVector2Array = pts.duplicate()
	line.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to_canvas_item, line, PackedColorArray([edge]), EDGE_W, true)
	if tab:
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position + Vector2(CUT + 6.0, -1.0), TAB), edge)


## The one secondary button: `b` becomes a glass chip of `p_edge` (normal, hover lifted, pressed, disabled dimmed, focus ring),
## its words in `ink`. Primary actions are die-cut stickers (the art's), never this.
## `lit` is the chosen chip of a row (a tab, a filter): lime fill, ink words.
static func style_chip(b: Button, p_edge: Color = Palette.CLEAR, ink: Color = Palette.TEXT_HI, lit: bool = false) -> void:
	if p_edge.a <= 0.0:
		p_edge = info()
	var base: Color = Palette.CELL_ACID if lit else FILL
	if lit:
		ink = Palette.INK
	var states: Dictionary = {"normal": [base, p_edge], "hover": [base.lightened(HOT_LIFT), Palette.TEXT_HI],
		"pressed": [base.darkened(HOT_LIFT), p_edge], "disabled": [Color(base, OFF_A), Color(p_edge, OFF_A)],
		}
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())  # A-219: no focus look
	for st in states.keys():
		var g := GlassPanel.new(states[st][0], states[st][1], st == "pressed", false)
		g.set_content_margin(SIDE_LEFT, UiTheme.SP_M)
		g.set_content_margin(SIDE_RIGHT, UiTheme.SP_M)
		g.set_content_margin(SIDE_TOP, UiTheme.SP_XS)
		g.set_content_margin(SIDE_BOTTOM, UiTheme.SP_XS)
		b.add_theme_stylebox_override(st, g)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:  # focus as rest (A-219)
		b.add_theme_color_override(k, ink)
	b.add_theme_color_override("font_disabled_color", Color(ink, OFF_A))
	b.add_theme_font_override("font", Palette.mono())
