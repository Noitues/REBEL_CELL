class_name DeckPocket
extends Control
## Reward A2: the deck as a kraft library pocket glued into the loot log page (concept nb_n.lib_pocket): the backs of
## the deck's stickers standing up out of its mouth, the kraft pocket (its shoulders cut down from the middle, the baked
## kraft stock tinted light to dark, a thumb notch at the mouth, its stitched sides and foot), and the count written ON it in
## marker: DECK underlined, then "13 + 1 = 14" with the new total inked bigger (or "16 payloads" when nothing changed). The
## pick's tether lands at `mouth()`; `pulse()` swells it as a pick lands (Motion `land_motion`). Look: NotebookLook.
## View only.

const PEEK_TOP := 0.55
## The thumb notch: a half-moon cut down from the mouth (radii as shares of the pocket), the pocket's back showing in it.
const NOTCH_SHARE := Vector2(0.15, 0.14)
const NOTCH_POINTS := 18
const NOTCH_BACK_DARKEN := 0.35
const TEXT_INSET := Vector2(17, 0)
## The pocket's two written rows (baselines as shares of its height): DECK, then the sum (SC5b's +1 chip sits under).
const HEAD_ROW := 0.33
const SUM_ROW := 0.6

## SC5i: a sum that is still a selection is written in pencil with a question mark ("13 + 1 ?"); the final one is ink.
const PENCIL_ALPHA := 0.55

var look: NotebookLook = NotebookLook.shared()
## SC5i: the picked cards are not final yet (the sum reads as pencil).
var provisional: bool = false:
	set(v):
		provisional = v
		queue_redraw()
var from_n: int = 0
var to_n: int = 0
var _pop: Tween = null
## r4: the deck's cards standing in the pocket (content keys, front first) and their kinds; empty: plain inks.
var peek_keys: PackedStringArray = PackedStringArray()
var peek_kinds: PackedStringArray = PackedStringArray()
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


## r4: the cards whose stickers stand in the pocket (keys and kinds, as many as the look's `peek_count` are used).
func set_peeks(keys: PackedStringArray, kinds: PackedStringArray) -> void:
	peek_keys = keys
	peek_kinds = kinds
	queue_redraw()


## Swells the pocket once (a pick lands).
func pulse() -> void:
	_pop = Motion.pop(self, look.land_motion)


## r3: a run of stitches from `a` to `b` (dashes of the look's length and gap).
func _stitch(a: Vector2, b: Vector2) -> void:
	var L := look
	var run: float = a.distance_to(b)
	var dir: Vector2 = (b - a) / maxf(1.0, run)
	var at: float = 0.0
	while at < run:
		var e: float = minf(run, at + L.stitch_dash)
		draw_line(a + dir * at, a + dir * e, L.stitch_ink, 1.6, true)
		at = e + L.stitch_gap


func _top() -> float:
	return size.y - look.pocket_size.y


func _draw() -> void:
	var L := look
	var top: float = _top()
	var w: float = L.pocket_size.x
	var h: float = L.pocket_size.y
	# r3: the pocket's shadow on the page
	var shadow := PackedVector2Array([Vector2(0, top + L.pocket_shoulder), Vector2(w * 0.5, top), Vector2(w, top + L.pocket_shoulder),
		Vector2(w, top + h), Vector2(0, top + h)])
	for i in shadow.size():
		shadow[i] += L.pocket_shadow_offset
	draw_colored_polygon(shadow, L.pocket_shadow)
	# the mouth's dark: the inside of the pocket behind the stickers
	draw_colored_polygon(PackedVector2Array([Vector2(3, top + L.pocket_shoulder), Vector2(w * 0.5, top - 3.0),
		Vector2(w - 3, top + L.pocket_shoulder), Vector2(w - 3, top + L.pocket_shoulder + 6.0), Vector2(3, top + L.pocket_shoulder + 6.0)]),
		L.mouth_dark)
	# r3: the deck's stickers standing in the pocket, die-cut vinyl (white border, keyline, an ink each, a small turn)
	for k in L.peek_count:
		var cx: float = L.peek_size.x * 0.5 + k * (w - L.peek_size.x) / maxf(1.0, L.peek_count - 1) + NotebookInk.jitter(k, 1) * 4.0
		var rise: float = L.peek_rise.x * 0.5 * (1.0 + NotebookInk.jitter(k, 2))
		var r := Rect2(Vector2(-L.peek_size.x * 0.5, -L.peek_size.y * 0.5), L.peek_size)
		var at := Vector2(cx, top - L.peek_size.y * PEEK_TOP - rise + L.peek_size.y * 0.5)
		draw_set_transform(at, deg_to_rad(L.peek_turn * NotebookInk.jitter(k, 3)), Vector2.ONE)
		var body: PackedVector2Array = DefaceDraw.rect_poly(r.grow(-L.peek_border_px), L.peek_size.x * 0.24)
		var cut: PackedVector2Array = DefaceDraw.rect_poly(r, L.peek_size.x * 0.24 + L.peek_border_px)
		var back: PackedVector2Array = cut.duplicate()
		for i in back.size():
			back[i] += Vector2(1.5, 2.0)
		draw_colored_polygon(back, Color(L.pocket_shadow, L.pocket_shadow.a * 0.8))
		draw_colored_polygon(cut, L.peek_stock.lightened(0.5))
		var ink: Color = L.peek_inks[k % L.peek_inks.size()] if not L.peek_inks.is_empty() else L.peek_stock
		if k < peek_kinds.size():
			ink = DefaceLook.shared().kind_color(peek_kinds[k])
		draw_colored_polygon(body, ink)
		if k < peek_keys.size():  # r4: the card's pictogram, small, on its sticker's visible top
			var box: float = L.peek_size.y * L.peek_art_share
			CardIcons.draw(self, CardIconLook.shared(), peek_keys[k], Vector2(0, -L.peek_size.y * L.peek_art_up), box, 0.06)
		var ring := PackedVector2Array(cut)
		ring.append(cut[0])
		draw_polyline(ring, L.peek_edge, 1.2, true)
		# the gloss band across the vinyl's top
		var gl := Rect2(r.position + Vector2(L.peek_border_px * 2.0, L.peek_border_px * 2.0), Vector2(r.size.x - L.peek_border_px * 4.0, 4.0))
		draw_rect(gl, Color(L.peek_stock.lightened(0.8), 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the pocket: shoulders cut down from the middle, kraft stock light at the mouth to dark at the foot
	var pts := PackedVector2Array([Vector2(0, top + L.pocket_shoulder), Vector2(w * 0.5, top), Vector2(w, top + L.pocket_shoulder),
		Vector2(w, top + h), Vector2(0, top + h)])
	var cols := PackedColorArray([L.kraft_light, L.kraft_light, L.kraft_light, L.kraft_dark, L.kraft_dark])
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / L.kraft_px)
	# r4: the pocket card's thickness: its edge's side under the face
	var edge := PackedVector2Array()
	for q in pts:
		edge.append(q + Vector2(0, L.pocket_thick_px))
	draw_colored_polygon(edge, L.kraft_dark.darkened(0.35))
	draw_polygon(pts, cols, uvs, load(L.kraft_path) as Texture2D)
	# the thumb notch
	var rad: Vector2 = L.pocket_size * NOTCH_SHARE
	var moon := PackedVector2Array()
	for i in NOTCH_POINTS + 1:
		var t: float = PI * float(i) / float(NOTCH_POINTS)
		moon.append(Vector2(w * 0.5, top) + Vector2(cos(t) * rad.x, sin(t) * rad.y))
	draw_colored_polygon(moon, L.kraft_dark.darkened(NOTCH_BACK_DARKEN))  # r3: the pocket's back through the notch
	draw_polyline(moon, L.notch_shade, 1.5, true)
	# r3: the lip's light along the cut shoulders, and the stitching down the sides and across the foot
	draw_polyline(PackedVector2Array([Vector2(1, top + L.pocket_shoulder + 1.5), Vector2(w * 0.5, top + 1.5),
		Vector2(w - 1, top + L.pocket_shoulder + 1.5)]), L.lip_light, 2.0, true)
	var si: float = L.stitch_inset
	_stitch(Vector2(si, top + L.pocket_shoulder + si), Vector2(si, top + h - si))
	_stitch(Vector2(si, top + h - si), Vector2(w - si, top + h - si))
	_stitch(Vector2(w - si, top + h - si), Vector2(w - si, top + L.pocket_shoulder + si))
	# the count, written on the pocket
	var f: Font = Palette.hand()
	var y: float = top + h * HEAD_ROW
	var head: String = TranslationServer.translate("DECK")
	draw_string(f, Vector2(TEXT_INSET.x, y), head, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_head_px, L.pen)
	NotebookInk.underline(self, TEXT_INSET.x - 1.0, TEXT_INSET.x + f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_head_px).x + 3.0,
		y + L.mark_px * 2.5, L.pen, L.mark_px, 6, L)
	var y2: float = top + h * SUM_ROW
	if to_n != from_n and provisional:
		var pencil_sum: String = TranslationServer.translate("%d + %d ?") % [from_n, to_n - from_n]
		draw_string(f, Vector2(TEXT_INSET.x, y2), pencil_sum, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_sum_px, Color(L.pen, PENCIL_ALPHA))
	elif to_n != from_n:
		var sum: String = "%d + %d = " % [from_n, to_n - from_n]
		draw_string(f, Vector2(TEXT_INSET.x, y2), sum, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_sum_px, L.pen)
		var sx: float = TEXT_INSET.x + f.get_string_size(sum, HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_sum_px).x
		draw_string(f, Vector2(sx, y2 + 2.0), str(to_n), HORIZONTAL_ALIGNMENT_LEFT, -1, L.pocket_total_px, L.pen)
	else:
		draw_string(f, Vector2(TEXT_INSET.x, y2), TranslationServer.translate("%d payloads") % to_n, HORIZONTAL_ALIGNMENT_LEFT, -1,
			L.pocket_sum_px, L.pen)
