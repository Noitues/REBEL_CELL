class_name HandPage
extends Control
## SC7a: the fight's hand as the top half of our composition notebook's sticker page (the reward page's language,
## NotebookLook): marbled board round a cream ruled page whose lower half runs off the screen, a black cloth binding
## along its top edge, "PAYLOADS" heading it in ink with the loaded count and the pile counters. The payload stickers
## sit in the `Slots` host (the view puts each one's Button there at `slot_center`); a peeled sticker leaves its empty
## die-cut. Holds no state: the view rebuilds the page from the session's hand. Art owns this look (the named seams:
## `look`, the page material in `_make_paper`, the ink in `_draw_ink`).

const BOARD_PAD := 9.0
const BAND_H := 14.0
## The page's size (px): wide enough for the hand, tall past the screen's foot so only its top half shows.
const BOARD_SIZE := Vector2(752.0, 200.0)
## The margin rule's x on the page (a muted blue double rule) and the first slot's inset from the page's left edge.
const MARGIN_X := 38.0
const SLOTS_INSET := 62.0
const SLOTS_RIGHT_INSET := 24.0
## Slots are laid for at least this many stickers (a smaller hand leaves the rest of the row empty).
const MIN_SLOTS := 5
## The slot row's centre (px below the page's top edge) and the heading's baseline.
const SLOT_ROW_Y := 84.0
const HEAD_BASELINE := 28.0
const COUNT_BASELINE := 26.0
## FX1: the header strip (PAYLOADS and the counters, px from the page's top edge) the page flip leaves alone: it peels the
## page below it, so the title and counters stay readable throughout.
const FLIP_HEADER_H := 44.0
## The lamp over the page: cool-lit, falling off down the page (shares of the page's size).
const LAMP_AT := Vector2(0.5, 0.0)
const LAMP_RADIUS := Vector2(0.8, 1.1)
const VIGNETTE_RADIUS := Vector2(0.62, 0.85)

const PAGE_SHADER := preload("res://shaders/notebook/notebook_page.gdshader")

var look: NotebookLook = NotebookLook.shared()
## The words in ink: the heading, the loaded count and the pile counters (the view sets them before `add_child`).
var heading: String = ""
var loaded_text: String = ""
var piles_text: String = ""
## Where the slot Buttons go.
var slots: Control = null
var _ink: Control = null


func _draw() -> void:
	# art r5: the notebook's soft drop shadow on the desk (round the board; its foot runs off the screen)
	var L := look
	var n: int = maxi(1, L.hand_shadow_passes)
	for i in n:
		var grow: float = L.hand_shadow_px * float(i + 1) / float(n)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(L.hand_shadow, L.hand_shadow.a / float(n))
		sb.set_corner_radius_all(roundi(L.corner_r + grow))
		draw_style_box(sb, Rect2(-Vector2.ONE * grow, size + Vector2.ONE * grow * 2.0))


func _init() -> void:
	name = "HandPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BOARD_SIZE
	custom_minimum_size = BOARD_SIZE
	var board := TextureRect.new()
	board.name = "Board"
	board.texture = load(look.marble_path)
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_TILE
	board.modulate = Palette.NO_TINT.darkened(1.0 - look.marble_k)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	add_child(_make_paper())
	var band := TextureRect.new()
	band.name = "Binding"
	band.texture = load(look.cloth_path)
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_TILE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.size = Vector2(BOARD_SIZE.x, BAND_H)
	add_child(band)
	_ink = Control.new()
	_ink.name = "Ink"
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	slots = Control.new()
	slots.name = "Loaded"
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(slots)


## The page's rect inside the board (px).
static func page_rect() -> Rect2:
	return Rect2(Vector2(BOARD_PAD, BAND_H), BOARD_SIZE - Vector2(BOARD_PAD * 2.0, BAND_H))


## The centre of slot `k` of `n` (page control's px): a row across the page right of its margin rule.
static func slot_center(k: int, n: int) -> Vector2:
	var r: Rect2 = page_rect()
	var count: int = maxi(n, MIN_SLOTS)
	var left: float = r.position.x + SLOTS_INSET
	var span: float = r.size.x - SLOTS_INSET - SLOTS_RIGHT_INSET
	var step: float = span / float(count)
	return Vector2(left + step * (float(k) + 0.5), r.position.y + SLOT_ROW_Y)


## The slot's pitch for a hand of `n` (px): a sticker's room is this wide.
static func slot_step(n: int) -> float:
	var r: Rect2 = page_rect()
	return (r.size.x - SLOTS_INSET - SLOTS_RIGHT_INSET) / float(maxi(n, MIN_SLOTS))


func _make_paper() -> Control:
	var r: Rect2 = page_rect()
	var paper := ColorRect.new()
	paper.name = "Paper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.position = r.position
	paper.size = r.size
	var m := ShaderMaterial.new()
	m.shader = PAGE_SHADER
	var L := look
	for kv in [[&"page_size", r.size], [&"page_origin", Vector2.ZERO], [&"paper", L.paper], [&"grain", load(L.grain_path)],
			[&"grain_px", L.grain_px], [&"grain_k", L.grain_k], [&"grain2_px", L.grain2_px], [&"grain2_k", L.grain2_k],
			[&"curl_px", L.curl_px], [&"curl_flap_shade", L.curl_flap_shade], [&"curl_under_shade", L.curl_under_shade],
			[&"curl_shadow_px", L.curl_shadow_px], [&"curl_shadow_k", L.curl_shadow_k], [&"rule_color", L.rule_color],
			[&"rule_first", L.rule_first], [&"rule_pitch", L.rule_pitch], [&"rule_px", L.rule_px],
			# the margin is the ruling's muted blue, never the reward page's red (red is reserved)
			[&"margin_color", L.rule_color], [&"margin_x", MARGIN_X], [&"margin_gap", L.margin_gap], [&"margin_px", L.margin_px],
			[&"gutter_side", 0.0], [&"bulge_k", L.bulge_k], [&"edge_k", L.edge_k], [&"lamp", r.size * LAMP_AT],
			[&"lamp_radius", r.size * LAMP_RADIUS], [&"lamp_k", L.lamp_k], [&"lamp_tint", L.lamp_tint],
			[&"vignette_center", r.size * 0.5], [&"vignette_radius", r.size * VIGNETTE_RADIUS], [&"vignette_k", L.vignette_k]]:
		m.set_shader_parameter(kv[0], kv[1])
	paper.material = m
	return paper


## Asks the ink (the words) to be drawn again after the view changed them.
func refresh_ink() -> void:
	if _ink != null:
		_ink.queue_redraw()


func _draw_ink() -> void:
	var r: Rect2 = page_rect()
	var L := look
	# art r5: the cool room light, bright at the binding and falling off down the page (under the ink and stickers)
	var lit := Color(L.hand_light, 0.0)
	var dim := Color(L.hand_light, L.hand_light_k)
	_ink.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([lit, lit, dim, dim]))
	var f: Font = Palette.hand()
	var px: int = UiTheme.font_px(UiTheme.TITLE)
	var small: int = UiTheme.font_px(UiTheme.BODY)
	# PTS1 CB5: the heading sits at the centre of the page, written a little downhill; the piles a little uphill (the concept's hand)
	var hw: float = f.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(r.position.x + r.size.x * 0.5 - hw * 0.5, r.position.y + HEAD_BASELINE)
	_ink.draw_set_transform(at, deg_to_rad(L.hand_ink_tilt), Vector2.ONE)
	_ink.draw_string(f, Vector2.ZERO, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, px, L.pen)
	NotebookInk.underline(_ink, 0.0, hw, 5.0, L.pen, 1.6, heading.hash(), L)
	if loaded_text != "":
		_ink.draw_string(f, Vector2(hw + 28.0, COUNT_BASELINE - HEAD_BASELINE), loaded_text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, L.pen)
	var pw: float = f.get_string_size(piles_text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	_ink.draw_set_transform(Vector2(r.end.x - SLOTS_RIGHT_INSET - pw, r.position.y + COUNT_BASELINE), deg_to_rad(L.hand_piles_tilt),
		Vector2.ONE)
	_ink.draw_string(f, Vector2.ZERO, piles_text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, L.pen)
	_ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
