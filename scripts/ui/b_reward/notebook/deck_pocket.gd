class_name DeckPocket
extends Control
## Reward A2: the deck as a kraft library pocket glued into the loot log page (concept nb_n.lib_pocket): the backs of
## the deck's stickers standing up out of its mouth, the kraft pocket (its shoulders cut down from the middle, the baked
## kraft stock tinted light to dark, a thumb notch at the mouth, the glued side flaps), and the count written ON it in
## marker: DECK underlined, then "13 + 1 = 14" with the new total in red (or "16 cards" when nothing changed). The
## pick's tether lands at `mouth()`; `pulse()` swells it as a pick lands (Motion `land_motion`). Look: NotebookLook.
## View only.

const PEEK_TOP := 0.55
## The thumb notch: a half-moon cut down from the mouth (radii as shares of the pocket), the card backs showing in it.
const NOTCH_SHARE := Vector2(0.15, 0.14)
const NOTCH_POINTS := 18
const NOTCH_BACK_DARKEN := 0.12
const FLAP_INSET := 5.0
const TEXT_INSET := Vector2(17, 0)
## The pocket's two written rows (baselines as shares of its height): DECK, then the sum (SC5b's +1 chip sits under).
const HEAD_ROW := 0.33
const SUM_ROW := 0.6

var look: NotebookLook = NotebookLook.shared()
var from_n: int = 0
var to_n: int = 0
var _pop: Tween = null
## The pocket's swell while a pick lands (1 at rest; Motion drives it).
var swell: float = 1.0:
	set(v):
		swell = v
		scale = Vector2.ONE * v


func _init(p_from: int = 0, p_to: int = 0) -> void:
	name = "DeckPocket"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	from_n = p_from
	to_n = p_to
	size = look.pocket_size + Vector2(0, look.peek_size.y * PEEK_TOP + look.peek_rise.y)
	custom_minimum_size = size
	pivot_offset = Vector2(size.x * 0.5, size.y)
	rotation = deg_to_rad(look.pocket_tilt)
	MotionSkip.register_passive(self)  # ANIM-R6 D7: the swell settles with any press that ends a motion


## MotionSkip (ANIM-R6 D7, a short motion: `register_passive`): the landing swell runs.
func motion_running() -> bool:
	return _pop != null and _pop.is_valid() and _pop.is_running()


## MotionSkip: the pocket at rest.
func complete_motion() -> void:
	Motion.settle(self, ^"scale")
	_pop = null


## Sets the count (from -> to) and redraws.
func set_count(p_from: int, p_to: int) -> void:
	from_n = p_from
	to_n = p_to
	queue_redraw()


## The pocket's mouth (global px): where a peeled sticker goes in.
func mouth() -> Vector2:
	return get_global_transform() * Vector2(size.x * 0.5, _top())


## Swells the pocket once (a pick lands).
func pulse() -> void:
	_pop = Motion.pop(self, look.land_motion)


func _top() -> float:
	return size.y - look.pocket_size.y


func _draw() -> void:
	var L := look
	var top: float = _top()
	var w: float = L.pocket_size.x
	# the deck stickers' backs standing in the pocket
	for k in L.peek_count:
		var cx: float = L.peek_size.x * 0.5 + k * (w - L.peek_size.x) / maxf(1.0, L.peek_count - 1) + NotebookInk.jitter(k, 1) * 4.0
		var rise: float = L.peek_rise.x * 0.5 * (1.0 + NotebookInk.jitter(k, 2))
		var r := Rect2(Vector2(cx - L.peek_size.x * 0.5, top - L.peek_size.y * PEEK_TOP - rise), L.peek_size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = L.peek_stock if k % 2 == 1 else L.peek_stock_alt
		sb.border_color = L.peek_edge
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(roundi(L.peek_size.x * 0.22))
		draw_style_box(sb, r)
	# the pocket: shoulders cut down from the middle, kraft stock light at the mouth to dark at the foot
	var h: float = L.pocket_size.y
	var pts := PackedVector2Array([Vector2(0, top + L.pocket_shoulder), Vector2(w * 0.5, top), Vector2(w, top + L.pocket_shoulder),
		Vector2(w, top + h), Vector2(0, top + h)])
	var cols := PackedColorArray([L.kraft_light, L.kraft_light, L.kraft_light, L.kraft_dark, L.kraft_dark])
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / L.kraft_px)
	draw_polygon(pts, cols, uvs, load(L.kraft_path) as Texture2D)
	# the thumb notch and the glued flaps
	var rad: Vector2 = L.pocket_size * NOTCH_SHARE
	var moon := PackedVector2Array()
	for i in NOTCH_POINTS + 1:
		var t: float = PI * float(i) / float(NOTCH_POINTS)
		moon.append(Vector2(w * 0.5, top) + Vector2(cos(t) * rad.x, sin(t) * rad.y))
	draw_colored_polygon(moon, L.peek_stock.darkened(NOTCH_BACK_DARKEN))
	draw_polyline(moon, L.notch_shade, 1.5, true)
	for x in [FLAP_INSET, w - FLAP_INSET]:
		NotebookInk.stroke(self, Vector2(x, top + L.pocket_shoulder + FLAP_INSET * 2.0), Vector2(x, top + h - FLAP_INSET), Color(L.kraft_dark.darkened(0.3), 0.55),
			1.4, roundi(x), L)
	# the count, written on the pocket
	var f: Font = Palette.hand()
	var y: float = top + h * HEAD_ROW
	var head: String = TranslationServer.translate("DECK")
	draw_string(f, Vector2(TEXT_INSET.x, y), head, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_head_px, L.pen)
	NotebookInk.underline(self, TEXT_INSET.x - 1.0, TEXT_INSET.x + f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_head_px).x + 3.0,
		y + L.mark_px * 2.5, L.pen, L.mark_px, 6, L)
	var y2: float = top + h * SUM_ROW
	if to_n != from_n:
		var sum: String = "%d + %d = " % [from_n, to_n - from_n]
		draw_string(f, Vector2(TEXT_INSET.x, y2), sum, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_sum_px, L.pen)
		var sx: float = TEXT_INSET.x + f.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_sum_px).x
		draw_string(f, Vector2(sx, y2 + 2.0), str(to_n), HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_total_px, L.red_pen)
	else:
		draw_string(f, Vector2(TEXT_INSET.x, y2), TranslationServer.translate("%d cards") % to_n, HORIZONTAL_ALIGNMENT_LEFT, -1,
			L.pocket_sum_px, L.pen)
