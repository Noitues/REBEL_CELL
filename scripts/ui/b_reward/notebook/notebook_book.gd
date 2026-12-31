class_name NotebookBook
extends Control
## Reward A2 "one page at a time": the open loot notebook (concept rn_a.book_a): its drop shadow on the desk, the black-
## and-white marbled boards and the black cloth spine (notebook_cover.gdshader), the stack of page edges at each
## fore-edge, and the two ruled pages (notebook_page.gdshader) sharing one light: the left page (the loot log; the spine
## on its right, the margin on its right) and the right page (the hero choice; the spine on its left, the margin on its
## left). Build's layout puts its content into `left_page` / `right_page` (plain Controls the size of each page).
## Look: NotebookLook. View only.

const COVER_SHADER := preload("res://shaders/notebook/notebook_cover.gdshader")
const PAGE_SHADER := preload("res://shaders/notebook/notebook_page.gdshader")
## Soft-shadow passes (each a little larger, fainter) under the book.
const SHADOW_PASSES := 6

var look: NotebookLook = NotebookLook.shared()
## The pages (content goes in them; their own shader draws the paper under it).
var left_page: Control = null
var right_page: Control = null
var _cover: ColorRect = null
## PNC1 (2.5): the spine in the middle, so the two splayed pages are the same size (the loot book keeps its own gutter).
var equal_pages: bool = false


func _init(p_height: float = 0.0, p_equal: bool = false) -> void:
	equal_pages = p_equal
	name = "NotebookBook"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = look.book_rect.position
	size = look.book_rect.size if p_height <= 0.0 else Vector2(look.book_rect.size.x, minf(p_height, look.book_rect.size.y))
	_cover = ColorRect.new()
	_cover.name = "Cover"
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.size = size
	var m := ShaderMaterial.new()
	m.shader = COVER_SHADER
	m.set_shader_parameter(&"book_size", size)
	m.set_shader_parameter(&"marble", load(look.marble_path))
	m.set_shader_parameter(&"marble_px", look.marble_px)
	m.set_shader_parameter(&"marble_k", look.marble_k)
	m.set_shader_parameter(&"cloth", load(look.cloth_path))
	m.set_shader_parameter(&"cloth_px", look.cloth_px)
	m.set_shader_parameter(&"spine_color", look.spine_color)
	m.set_shader_parameter(&"gutter_x", gutter())
	m.set_shader_parameter(&"spine_w", look.spine_w)
	m.set_shader_parameter(&"corner_r", look.corner_r)
	m.set_shader_parameter(&"edge_burn", look.edge_burn)
	m.set_shader_parameter(&"edge_reach", look.edge_reach)
	_cover.material = m
	add_child(_cover)
	var stack := Control.new()
	stack.name = "PageEdges"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.size = size
	stack.draw.connect(_draw_edges.bind(stack))
	add_child(stack)
	left_page = _page("LeftPage", left_page_rect(), 1.0, left_page_rect().size.x - look.margin_x - look.margin_gap)
	right_page = _page("RightPage", right_page_rect(), -1.0, look.margin_x)


## The spine's x in the book (px): the look's, or the middle when the pages are equal.
func gutter() -> float:
	return size.x * 0.5 if equal_pages else look.gutter_x


## The left page's rect in the book (px).
func left_page_rect() -> Rect2:
	var top: float = look.page_inset.y
	var x0: float = look.page_inset.x
	return Rect2(x0, top, gutter() - look.gutter_gap - x0, size.y - top * 2.0)


## The right page's rect in the book (px).
func right_page_rect() -> Rect2:
	var top: float = look.page_inset.y
	var x0: float = gutter() + look.gutter_gap
	return Rect2(x0, top, size.x - look.page_inset.x - x0, size.y - top * 2.0)


func _page(nm: String, r: Rect2, gutter_side: float, margin_x: float) -> Control:
	var paper := ColorRect.new()
	paper.name = nm + "Paper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.position = r.position
	paper.size = r.size
	var m := ShaderMaterial.new()
	m.shader = PAGE_SHADER
	var L := look
	for kv in [[&"page_size", r.size], [&"page_origin", r.position], [&"paper", L.paper], [&"grain", load(L.grain_path)],
			[&"grain_px", L.grain_px], [&"grain_k", L.grain_k], [&"grain2_px", L.grain2_px], [&"grain2_k", L.grain2_k],
			[&"curl_px", L.curl_px], [&"curl_flap_shade", L.curl_flap_shade], [&"curl_under_shade", L.curl_under_shade],
			[&"curl_shadow_px", L.curl_shadow_px], [&"curl_shadow_k", L.curl_shadow_k], [&"rule_color", L.rule_color], [&"rule_first", L.rule_first],
			[&"rule_pitch", L.rule_pitch], [&"rule_px", L.rule_px], [&"margin_color", L.margin_color], [&"margin_x", margin_x],
			[&"margin_gap", L.margin_gap], [&"margin_px", L.margin_px], [&"gutter_side", gutter_side],
			[&"gutter_shade", L.gutter_shade], [&"gutter_reach", L.gutter_reach], [&"gutter_far", L.gutter_far],
			[&"bulge_k", L.bulge_k], [&"edge_k", L.edge_k], [&"lamp", L.lamp], [&"lamp_radius", L.lamp_radius],
			[&"lamp_k", L.lamp_k], [&"lamp_tint", L.lamp_tint], [&"vignette_center", L.vignette_center],
			[&"vignette_radius", L.vignette_radius], [&"vignette_k", L.vignette_k]]:
		m.set_shader_parameter(kv[0], kv[1])
	paper.material = m
	add_child(paper)
	var content := Control.new()
	content.name = nm
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.position = r.position
	content.size = r.size
	add_child(content)
	return content


## The page edges stacked at each fore-edge (a few layers, each a little darker and lower), under the pages.
func _draw_edges(c: Control) -> void:
	var L := look
	for side in [[left_page_rect(), -1.0], [right_page_rect(), 1.0]]:
		var r: Rect2 = side[0]
		var out: float = side[1]
		for k in range(L.stack_layers, 0, -1):
			var off: float = L.stack_step * k
			var col: Color = L.stack_color.darkened(L.stack_darken * (k - 1))
			# each layer a little further out at the fore-edge and a little lower
			var shift := Vector2(out * off * 2.0, off * 2.0)
			c.draw_rect(Rect2(r.position + Vector2(minf(0.0, shift.x), 0.0), r.size + Vector2(absf(shift.x), shift.y)), col)


func _draw() -> void:
	# the soft drop shadow on the desk: a few rounded passes, each larger and fainter
	var L := look
	for i in SHADOW_PASSES:
		var grow: float = L.shadow_blur * float(i) / float(SHADOW_PASSES)
		var col: Color = L.shadow_color
		col.a *= (1.0 - float(i) / float(SHADOW_PASSES)) / float(SHADOW_PASSES) * 2.0
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(roundi(L.corner_r + grow))
		draw_style_box(sb, Rect2(L.shadow_offset - Vector2.ONE * grow, size + Vector2.ONE * grow * 2.0))
