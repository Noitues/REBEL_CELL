class_name BStreetFrame
extends StyleBox
## SC5d: the framed glass of the netrun street HUD in the style guide's panel language (docs/STYLE_GUIDE.md terminal_* glass: navy
## fill, edge in the accent, cut corners, a header tab, a faint inner line as the glow). `bevel` adds the primary-key finish
## (a lit top edge, a dark foot). View only: it paints a polygon and lines, it holds no state of the game.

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

var fill: Color = Palette.NIGHT_SKY
var edge: Color = Palette.TEXT_HI
var bevel: bool = false
var tab: bool = true


func _init(p_fill: Color = Palette.NIGHT_SKY, p_edge: Color = Palette.TEXT_HI, p_bevel: bool = false, p_tab: bool = true) -> void:
	fill = p_fill
	edge = p_edge
	bevel = p_bevel
	tab = p_tab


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
