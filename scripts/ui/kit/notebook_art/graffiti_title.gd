class_name GraffitiTitle
extends Control
## NB1: the notebook's graffiti title (ROSTER, ARCHIVE, operative names, section headers). Sedgwick
## Ave Display (OFL) in the wildstyle-lite form of `GraffitiPaint` (NB1c: this node draws through it, so the node and the
## draw-callback path look the same): pink -> cyan fill, white ring, near-black outline, block extrusion, flourishes, and
## running-paint drips in the outline's colour. Godot effects only (A-202). Same text + same seed = same picture (NbHash).
##
## Slot API (the swap for a drip-lettered title): `GraffitiTitle.new(text, font_size, seed)`; set
## `text` / `font_size` / `drip_seed` (the control resizes itself), or `fit_width(w)` to fit a label.
## `drips()` is the drip list (tests, previews). View only: it ignores the mouse.

const FONT_PATH := "res://assets/fonts/SedgwickAveDisplay-Regular.ttf"
## The gradient's two ends (cyan above, hot pink below).
const COLOR_TOP := NbPalette.H_5CE1FF
const COLOR_BOTTOM := NbPalette.H_FF3DA8
const OUTLINE_DARK := NbPalette.N_0p03_0p02_0p06_1p0
const OUTLINE_WHITE := NbPalette.H_FFFFFF
## Outline widths as a share of the font size: the white ring and the dark ring outside it.
const WHITE_K := 0.03
const DARK_K := 0.085
## Drips: count scales with the letters (see `drips_for`), length (share of the font size),
## width at the letter (share), tip radius (share of the drip's width).
## NB1d: per letter, one drip below the first share, two below the second, else three (about 1.8 a letter); the anchor range.
const DRIP_PER_LETTER_SHARE := Vector2(0.35, 0.85)
const DRIP_ANCHOR := Vector2(0.14, 0.86)
const DRIP_MIN_PER_LETTER := 1.5
## NB1c: running paint. Lengths are short (about half the drips), medium, or a few long, as a share of the font size.
const DRIP_LEN_K := Vector2(0.14, 1.0)
const DRIP_SHORT_K := Vector2(0.14, 0.3)
const DRIP_MID_K := Vector2(0.3, 0.55)
const DRIP_LONG_K := Vector2(0.7, 1.0)
const DRIP_SHORT_SHARE := 0.55
const DRIP_MID_SHARE := 0.88
## Drip width (share of the font size) = the neck; the root at the letter flares to ROOT times it, the bead at the end is TIP
## times it in radius.
const DRIP_W_K := 0.05
const DRIP_ROOT_K := 3.0
const DRIP_NECK_K := 0.9
const DRIP_TIP_K := 1.4

var text: String = "":
	set(v):
		text = v
		_relayout()
var font_size: int = 64:
	set(v):
		font_size = maxi(v, 8)
		_relayout()
var drip_seed: int = 0:
	set(v):
		drip_seed = v
		_relayout()
var _drips: Array = []
var _pad: Vector2 = Vector2.ZERO
var _word_w: float = 0.0


func _init(p_text: String = "", p_size: int = 64, p_seed: int = -1) -> void:
	name = "GraffitiTitle"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	NbFontWarm.attach(self)
	font_size = p_size
	drip_seed = NbHash.seed_of(p_text) if p_seed < 0 else p_seed
	text = p_text


## The face (cached by the engine's resource loader).
static func face() -> Font:
	return load(FONT_PATH) as Font


## Resizes the lettering so the text is `w` px wide (drips and outline extra), within 8..512 px.
func fit_width(w: float) -> void:
	var one: float = face().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	if one <= 0.0:
		return
	font_size = clampi(int(100.0 * w / one), 8, 512)


## The drips for a text: [[letter index, length px, anchor 0-1 across the letter], ...] in letter order, then left to right.
## NB1d: about 1.5-2 drips per letter (DRIP_PER_LETTER_SHARE: one, two or three roots on a letter), the roots spread along the letter's
## bottom (a letter's drips share its width in equal slots, jittered), lengths mostly short, some mid, a few long.
## Pure: the same (text, size, seed) always gives the same list.
static func drips_for(p_text: String, p_size: int, p_seed: int) -> Array:
	var out: Array = []
	var letters: Array[int] = []
	var counts: Dictionary = {}
	var total: int = 0
	for i in p_text.length():
		if p_text[i] == " " or p_text[i] == "
":
			continue
		var pick: float = NbHash.unit(p_seed, i * 7 + 1)
		letters.append(i)
		counts[i] = 1 if pick < DRIP_PER_LETTER_SHARE.x else (2 if pick < DRIP_PER_LETTER_SHARE.y else 3)
		total += int(counts[i])
	# a short word never falls under DRIP_MIN_PER_LETTER: the single-drip letters with the lowest hash get a second drip
	var ranked: Array[int] = letters.duplicate()
	ranked.sort_custom(func(x: int, y: int) -> bool:
		var hx: float = NbHash.unit(p_seed, x * 7 + 1)
		var hy: float = NbHash.unit(p_seed, y * 7 + 1)
		return hx < hy if hx != hy else x < y)
	for i in ranked:
		if float(total) >= DRIP_MIN_PER_LETTER * float(letters.size()):
			break
		if int(counts[i]) == 1:
			counts[i] = 2
			total += 1
	for i in letters:
		var n: int = counts[i]
		for j in n:
			var k: int = i * 7 + j * 29
			var cls: float = NbHash.unit(p_seed, k + 4)
			var band: Vector2 = DRIP_SHORT_K if cls < DRIP_SHORT_SHARE else (DRIP_MID_K if cls < DRIP_MID_SHARE else DRIP_LONG_K)
			var len_px: float = NbHash.range_f(p_seed, k + 2, band.x, band.y) * float(p_size)
			var slot: float = (float(j) + 0.5) / float(n)
			var anchor: float = clampf(slot + NbHash.range_f(p_seed, k + 3, -0.5, 0.5) * 0.6 / float(n), DRIP_ANCHOR.x, DRIP_ANCHOR.y)
			out.append([i, len_px, anchor])
	return out


## The tapered running-paint outline of a drip hanging from `o`: wide where it leaves the letter, flaring in to a thin neck that
## narrows a little toward the end, ending at the bead's centre (`o + (0, length)`); `w` is the neck width. Points: root left,
## root right, down the right side (3), the end right, the end left, up the left side (3).
static func drip_poly(o: Vector2, length: float, w: float) -> PackedVector2Array:
	var root_h: float = w * DRIP_ROOT_K * 0.5
	var neck_h: float = w * DRIP_NECK_K * 0.5
	var flare: float = minf(length * 0.5, w * 10.0)
	var end_h: float = neck_h * 0.8
	return PackedVector2Array([
		Vector2(o.x - root_h, o.y), Vector2(o.x + root_h, o.y),
		Vector2(o.x + neck_h * 1.9, o.y + flare * 0.35), Vector2(o.x + neck_h * 1.25, o.y + flare * 0.75), Vector2(o.x + neck_h, o.y + flare),
		Vector2(o.x + end_h, o.y + length), Vector2(o.x - end_h, o.y + length),
		Vector2(o.x - neck_h, o.y + flare), Vector2(o.x - neck_h * 1.25, o.y + flare * 0.75), Vector2(o.x - neck_h * 1.9, o.y + flare * 0.35),
	])


## Draws a drip of `length` px at `o` for lettering of `px`: the tapered stem and its rounded bead, in `col`.
static func draw_drip(ci: CanvasItem, o: Vector2, length: float, px: int, col: Color) -> void:
	var w: float = float(px) * DRIP_W_K
	ci.draw_colored_polygon(drip_poly(o, length, w), col)
	ci.draw_circle(Vector2(o.x, o.y + length), w * DRIP_TIP_K, col)


## This title's drips.
func drips() -> Array:
	return _drips


## The text's origin (baseline-left) in this control, px.
func origin() -> Vector2:
	return Vector2(_pad.x, _pad.y + face().get_ascent(font_size))


## Ring widths (px): white, dark.
func ring_px() -> Vector2:
	return Vector2(maxf(2.0, float(font_size) * WHITE_K), maxf(2.0, float(font_size) * DARK_K))


func _draw() -> void:
	if text != "":
		GraffitiPaint.paint(self, origin(), text, font_size, drip_seed)


func _relayout() -> void:
	var f := face()
	var rings := ring_px()
	_drips = drips_for(text, font_size, drip_seed)
	var longest: float = 0.0
	for d in _drips:
		longest = maxf(longest, float(d[1]))
	_word_w = 0.0
	var lay: Array[Dictionary] = GraffitiPaint.layout(f, text, font_size, drip_seed)
	if not lay.is_empty():
		var last: Dictionary = lay[lay.size() - 1]
		_word_w = float(last["x"]) + float(last["adv"]) * 0.5
	var ring: float = rings.x + rings.y
	var p: float = float(font_size)
	# room for the flourishes (up and out at the ends) and the extrusion (down and right)
	_pad = Vector2(ring + p * GraffitiPaint.SPIKE_K, ring + p * GraffitiPaint.SPIKE_K * 0.5)
	var tip: float = p * DRIP_W_K * DRIP_TIP_K + ring
	var ext: Vector2 = GraffitiPaint.EXTRUDE_STEP_K * p * float(GraffitiPaint.EXTRUDE_STEPS)
	var bottom_extra: float = maxf(ext.y, longest + tip - f.get_descent(font_size))
	custom_minimum_size = Vector2(_word_w + _pad.x * 2.0 + ext.x, f.get_height(font_size) + _pad.y * 2.0 + bottom_extra)
	size = custom_minimum_size
	queue_redraw()
