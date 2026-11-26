class_name GraffitiTitle
extends Control
## NB1: the notebook's graffiti title (ROSTER, ARCHIVE, operative names, section headers). Sedgwick
## Ave Display (OFL) lettered with a pink -> cyan gradient fill (shader), a white outline, a dark
## outer outline and many thin drips in the outline's colour that hang from chosen letters. All three layers and the
## drips are Godot effects (A-202): no baked image. Same text + same seed = same drips (NbHash).
##
## Slot API (the swap for a drip-lettered title): `GraffitiTitle.new(text, font_size, seed)`; set
## `text` / `font_size` / `drip_seed` (the control resizes itself), or `fit_width(w)` to fit a label.
## `drips()` is the drip list (tests, previews). View only: it ignores the mouse.

const FONT_PATH := "res://assets/fonts/SedgwickAveDisplay-Regular.ttf"
const FILL_SHADER := preload("res://shaders/kit/notebook_title_fill.gdshader")
## The gradient's two ends (cyan above, hot pink below).
const COLOR_TOP := NbPalette.H_5CE1FF
const COLOR_BOTTOM := NbPalette.H_FF3DA8
const OUTLINE_DARK := NbPalette.N_0p03_0p02_0p06_1p0
const OUTLINE_WHITE := NbPalette.H_FFFFFF
## Outline widths as a share of the font size: the white ring and the dark ring outside it.
const WHITE_K := 0.03
const DARK_K := 0.085
## Drips: count scales with the letters (DRIPS_MIN..DRIPS_MAX), length (share of the font size),
## width at the letter (share), tip radius (share of the drip's width).
const DRIPS_MIN := 4
const DRIPS_MAX := 10
const DRIP_LEN_K := Vector2(0.28, 0.85)
const DRIP_W_K := 0.042
const DRIP_TIP_K := 0.9
## Two drips never hang from letters closer than this (letter count).
const DRIP_MIN_GAP := 1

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
var _x_of: PackedFloat32Array = PackedFloat32Array()
var _pad: Vector2 = Vector2.ZERO
var _layers: Array[NbTitleLayer] = []


func _init(p_text: String = "", p_size: int = 64, p_seed: int = -1) -> void:
	name = "GraffitiTitle"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for m in [NbTitleLayer.Mode.OUTER, NbTitleLayer.Mode.WHITE, NbTitleLayer.Mode.FILL]:
		var layer := NbTitleLayer.new(self, m)
		_layers.append(layer)
		add_child(layer)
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


## The drips for a text: [[letter index, length px, anchor 0-1 across the letter], ...] in letter order.
## Pure: the same (text, size, seed) always gives the same list.
static func drips_for(p_text: String, p_size: int, p_seed: int) -> Array:
	var letters: Array[int] = []
	for i in p_text.length():
		if p_text[i] != " " and p_text[i] != "\n":
			letters.append(i)
	var out: Array = []
	if letters.is_empty():
		return out
	var want: int = mini(clampi(DRIPS_MIN + letters.size() / 3, DRIPS_MIN, DRIPS_MAX), roundi(float(letters.size()) * 0.8))
	# letters ranked by their hash (ties by index); a letter next to a taken one is skipped
	var ranked: Array[int] = letters.duplicate()
	ranked.sort_custom(func(a: int, b: int) -> bool:
		var ha: float = NbHash.unit(p_seed, a * 7 + 1)
		var hb: float = NbHash.unit(p_seed, b * 7 + 1)
		return ha < hb if ha != hb else a < b)
	var taken: Array[int] = []
	for i in ranked:
		if taken.size() >= want:
			break
		var near: bool = false
		for t in taken:
			if absi(t - i) < DRIP_MIN_GAP:
				near = true
		if not near:
			taken.append(i)
	taken.sort()
	for i in taken:
		var len_px: float = NbHash.range_f(p_seed, i * 7 + 2, DRIP_LEN_K.x, DRIP_LEN_K.y) * float(p_size)
		var anchor: float = NbHash.range_f(p_seed, i * 7 + 3, 0.25, 0.75)
		out.append([i, len_px, anchor])
	return out


## This title's drips.
func drips() -> Array:
	return _drips


## The text's origin (baseline-left) in this control, px.
func origin() -> Vector2:
	return Vector2(_pad.x, _pad.y + face().get_ascent(font_size))


## Where a drip leaves its letter (control space): across the letter by its anchor, just above the baseline.
func drip_origin(d: Array) -> Vector2:
	var i: int = d[0]
	var adv: float = face().get_string_size(text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Vector2(_pad.x + _x_of[i] + adv * float(d[2]), origin().y - float(font_size) * 0.06)


## Ring widths (px): white, dark.
func ring_px() -> Vector2:
	return Vector2(maxf(2.0, float(font_size) * WHITE_K), maxf(2.0, float(font_size) * DARK_K))


## The vertical extent of the lettering (control space): the gradient runs across it.
func body_y() -> Vector2:
	var f := face()
	return Vector2(_pad.y, _pad.y + f.get_ascent(font_size) + f.get_descent(font_size))


func _relayout() -> void:
	if _layers.is_empty():
		return
	var f := face()
	var rings := ring_px()
	_drips = drips_for(text, font_size, drip_seed)
	var longest: float = 0.0
	for d in _drips:
		longest = maxf(longest, float(d[1]))
	var text_w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_x_of = PackedFloat32Array()
	for i in text.length():
		_x_of.append(f.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var ring: float = rings.x + rings.y
	_pad = Vector2(ring + 2.0, ring + 2.0)
	var tip: float = float(font_size) * DRIP_W_K * DRIP_TIP_K + ring
	var bottom_extra: float = maxf(0.0, longest + tip - f.get_descent(font_size))
	custom_minimum_size = Vector2(text_w + _pad.x * 2.0, f.get_height(font_size) + _pad.y * 2.0 + bottom_extra)
	size = custom_minimum_size
	for l in _layers:
		l.queue_redraw()
