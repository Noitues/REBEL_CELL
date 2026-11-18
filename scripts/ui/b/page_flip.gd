class_name PageFlip
extends Control
## SC7a: the fight's page flip, played when a new hand is drawn. The old half page (a still of the screen, taken
## before the hand is rebuilt) curls up and over from its top-right corner: the fold is the bisector between the
## corner and where the corner has been dragged to, the part behind the fold is turned over (it shows the paper's
## back, darker at the fold with a light band where it curls), the fold casts a soft shadow on the page under it,
## and the new page is the HandPage beneath this control. Timing is the motion table's `page_flip` (duration; the
## amplitude is the lift of the corner above the page as a share of its height); a press completes it
## (MotionSkip), and without live motion `start` returns false and the caller shows the new hand at once.
## Pure geometry in `fold`, drawing in `_draw`. View only; art owns the look (`paper_back`, the shades, the
## curl highlight: the named seams below).

## The flip ended (finished or skipped).
signal finished

const ID := &"page_flip"
## FX1: the corner is dragged along this diagonal (degrees below the page's leftward edge) so the fold runs across the
## corner (a corner peel), not up and down the page; END_OVER is how far past the far corner the fold ends (a share), so
## the whole old page has been swept off at progress 1.
const PEEL_DEG := 38.0
const END_OVER := 1.05
## The back of the paper: the page paper's colour (NotebookLook) darkened this much (its edge line); the back itself is
## NotebookLook.flip_back, shaded from `flip_fold_shade` at the fold up to full light over the curl (art r5, alt_A4_flip).
const BACK_DARKEN := 0.06
## The curl's light: steps across `flip_curl_px`, and the share of it where the light peaks.
const CURL_STEPS := 16
const CURL_PEAK := 0.7
## The lifted flap's soft shadow on the page under it: its passes (each a little wider).
const FLAP_SHADOW_PASSES := 4
const FLAP_SHADOW_GROW := 5.0
## The cut edges' light (the paper's edge catching the lamp, px).
const EDGE_LIGHT_PX := 1.5
## The fold's soft shadow on the page under it: the bands (each wider and fainter) and the band width (px).
const SHADOW_BANDS := 5
const SHADOW_BAND_PX := 9.0
const SHADOW_ALPHA := 0.07
## The flap's own shade near its fold (bands, band width px, alpha) and the curl's highlight band (px, alpha).
const FLAP_BANDS := 4
const FLAP_BAND_PX := 12.0
const FLAP_ALPHA := 0.06
const HIGHLIGHT_PX := 7.0
const HIGHLIGHT_ALPHA := 0.45
## The control reaches this far above the page (the flap rises over the wheel's foot) and to each side (px).
const RISE_PX := 120.0
const SIDE_PX := 40.0

var look: NotebookLook = NotebookLook.shared()
## The still of the old page.
var texture: Texture2D = null
## The page's rect in this control's local px.
var page: Rect2 = Rect2()
## 0 = the old page whole, 1 = turned away.
var progress: float = 0.0
var _running: bool = false


## Starts the flip of `still` (the old page's pixels) over `page_rect` (the page's rect in `host`'s px; the control
## reaches RISE_PX above it). False (nothing added, the caller shows the new page at once) when motion is not live.
func start(host: Control, page_rect: Rect2, still: Image) -> bool:
	if not Motion.live(ID) or still == null or still.is_empty():
		return false
	name = "PageFlip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture = ImageTexture.create_from_image(still)
	position = page_rect.position - Vector2(SIDE_PX, RISE_PX)
	size = page_rect.size + Vector2(SIDE_PX * 2.0, RISE_PX)
	page = Rect2(Vector2(SIDE_PX, RISE_PX), page_rect.size)
	progress = 0.0
	_running = true
	MotionSkip.register(self)
	host.add_child(self)
	set_process(true)
	return true


func _process(delta: float) -> void:
	if not _running:
		return
	progress = minf(1.0, progress + delta / maxf(0.01, Motion.seconds(ID)))
	queue_redraw()
	if progress >= 1.0:
		complete_motion()


## MotionSkip: the flip runs.
func motion_running() -> bool:
	return _running


## MotionSkip: the new page shows at once.
func complete_motion() -> void:
	if not _running:
		return
	_running = false
	progress = 1.0
	finished.emit()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


## Where the dragged corner is at progress `p` (0..1) on a page of `size`: it leaves the top-right corner and is drawn
## down and left along the peel diagonal until the fold has passed the far corner; the entry's amplitude (a share of
## the page's height) is how far the corner lifts above that line.
static func corner_at(size: Vector2, p: float, lift: float) -> Vector2:
	var e: float = smoothstep(0.0, 1.0, clampf(p, 0.0, 1.0))
	var ang: float = deg_to_rad(PEEL_DEG)
	var dir := Vector2(-cos(ang), sin(ang))
	var reach: float = 2.0 * (size.x * cos(ang) + size.y * sin(ang)) * END_OVER
	return Vector2(size.x, 0.0) + dir * reach * e + Vector2(0.0, -sin(e * PI) * lift * size.y)


## The fold of a page of `size` at progress `p`: {stay, flap, flap_src, m, n}. `m` is the fold's midpoint and `n` its
## unit normal (toward the dragged corner); `stay` is the part of the page on the corner's side (it stays, drawn
## with its own pixels); `flap_src` is the part behind the fold in page px and `flap` the same turned over the fold.
## Empty polygons when nothing is on that side (p = 0 has no flap).
static func fold(size: Vector2, p: float, lift: float) -> Dictionary:
	var rect := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	var c: Vector2 = corner_at(size, p, lift)
	var from := Vector2(size.x, 0.0)
	var d: Vector2 = c - from
	if d.length() < 0.5:
		return {"stay": rect, "flap": PackedVector2Array(), "flap_src": PackedVector2Array(), "m": from, "n": Vector2.LEFT}
	var n: Vector2 = d.normalized()
	var m: Vector2 = from + d * 0.5
	var stay: PackedVector2Array = clip(rect, m, n, 1.0)
	var src: PackedVector2Array = clip(rect, m, n, -1.0)
	var flap := PackedVector2Array()
	for q in src:
		flap.append(q - 2.0 * (q - m).dot(n) * n)
	return {"stay": stay, "flap": flap, "flap_src": src, "m": m, "n": n}


## `poly` clipped to the half plane `side * (p - m).dot(n) >= 0` (Sutherland-Hodgman).
static func clip(poly: PackedVector2Array, m: Vector2, n: Vector2, side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count: int = poly.size()
	for i in count:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % count]
		var da: float = side * (a - m).dot(n)
		var db: float = side * (b - m).dot(n)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## The area of a simple polygon (px squared).
static func area(poly: PackedVector2Array) -> float:
	var s: float = 0.0
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5


func _draw() -> void:
	if texture == null or page.size == Vector2.ZERO:
		return
	var f: Dictionary = fold(page.size, progress, Motion.amplitude(ID))
	var stay: PackedVector2Array = f["stay"]
	var flap: PackedVector2Array = f["flap"]
	var m: Vector2 = f["m"]
	var n: Vector2 = f["n"]
	if stay.size() >= 3:
		var uvs := PackedVector2Array()
		for q in stay:
			uvs.append(q / page.size)
		draw_set_transform(page.position, 0.0, Vector2.ONE)
		draw_colored_polygon(stay, Palette.NO_TINT, uvs, texture)
		# the fold's soft shadow on the page under it (the bands: fainter further from the fold)
		for k in SHADOW_BANDS:
			var band: PackedVector2Array = _band(stay, m, n, 1.0, SHADOW_BAND_PX * float(SHADOW_BANDS - k))
			if band.size() >= 3 and flap.size() >= 3:
				draw_colored_polygon(band, Color(Palette.NIGHT_STREET, look.flip_fold_shadow_a / float(SHADOW_BANDS)))
	if flap.size() >= 3:
		# art r5: the lifted flap's soft shadow, wide and offset (it is lifted off the page)
		for k in FLAP_SHADOW_PASSES:
			var sh := PackedVector2Array()
			for q in flap:
				sh.append(q + look.flip_flap_shadow_offset * float(k + 1) / float(FLAP_SHADOW_PASSES))
			for g in Geometry2D.offset_polygon(sh, FLAP_SHADOW_GROW * float(k), Geometry2D.JOIN_ROUND):
				draw_colored_polygon(g, Color(Palette.NIGHT_STREET, look.flip_flap_shadow_a / float(FLAP_SHADOW_PASSES)))
		# the paper's back: cool, shaded at the fold, rising to full light over the curl, a little down past it
		# smooth: each band between two steps is drawn with its corners' own shade (no visible steps)
		for k in CURL_STEPS:
			var w0: float = look.flip_curl_px * float(k) / float(CURL_STEPS)
			var band: PackedVector2Array = clip(flap, m + n * w0, n, 1.0)
			if k < CURL_STEPS - 1:
				band = clip(band, m + n * (look.flip_curl_px * float(k + 1) / float(CURL_STEPS)), n, -1.0)
			if band.size() < 3:
				continue
			var cols := PackedColorArray()
			for q in band:
				cols.append(_back_at((q - m).dot(n)))
			draw_polygon(band, cols)
		# darker right at the fold
		for k in FLAP_BANDS:
			var shade: PackedVector2Array = _band(flap, m, n, 1.0, FLAP_BAND_PX * float(FLAP_BANDS - k))
			if shade.size() >= 3:
				draw_colored_polygon(shade, Color(Palette.NIGHT_STREET, FLAP_ALPHA))
		var hi: PackedVector2Array = _band(flap, m, n, 1.0, HIGHLIGHT_PX)
		if hi.size() >= 3:
			draw_colored_polygon(hi, Color(look.paper, HIGHLIGHT_ALPHA))
		# the cut edges catch the lamp
		var edge := PackedVector2Array(flap)
		edge.append(flap[0])
		draw_polyline(edge, look.paper.lightened(0.6), EDGE_LIGHT_PX, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The paper back's ink `d` px from the fold: `flip_fold_shade` at the fold, full light at CURL_PEAK of the curl's reach,
## held past it.
func _back_at(d: float) -> Color:
	var t: float = clampf(d / maxf(1.0, look.flip_curl_px), 0.0, 1.0)
	var light: float = sin(clampf(t / CURL_PEAK, 0.0, 1.0) * PI * 0.5)
	return Color(look.flip_back * lerpf(look.flip_fold_shade, 1.0, light), 1.0)


## The part of `poly` within `width` px of the fold on the corner's side (the side the flap lies on: `n`'s).
static func _band(poly: PackedVector2Array, m: Vector2, n: Vector2, side: float, width: float) -> PackedVector2Array:
	var near: PackedVector2Array = clip(poly, m, n, side)
	return clip(near, m + n * width, n, -side)
