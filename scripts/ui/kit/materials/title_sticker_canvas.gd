class_name TitleStickerCanvas
extends Control
## A-202 title option A: one title plan sticker word drawn with the kit's vinyl sticker build (VinylSticker's Anton art
## face, per-glyph jitter from KitNoise, the white die-cut grown round every glyph with the band that closes the
## notches, the stepped extrude, the ink keyline, the gradient fill through the kit's sticker_fill shader), at the
## look's bake scale, for tools/art/title_sticker_baker.tscn to capture. Extras of round 33 (menu33.py):
## - a letter slot can hold the rebel-fist pictogram (FistPictogram) with its own fill, keyline and extrude;
## - SIMULATE's split ghosts (pink left, green right) under the fill, inside the keyline (`ghost`).
## `mode` draws the art or one of the masks the glitch needs (the fill, the lettering). View only (a bake tool's
## canvas); never in a game screen.

enum Mode { ART, FILL_MASK, LETTER_MASK }

const FILL_SHADER := preload("res://shaders/kit/sticker_fill.gdshader")
## The fist sits this share of the caps below the baseline (round 33 lettering_sub: its foot on the O's bottom).
const FIST_FOOT_K := 0.06
## The fist box's width as a share of its slot's advance.
const FIST_W_K := 0.98
## A glyph's vertical jitter as a share of the lettering size (VinylSticker's 0.03).
const JITTER_Y_K := 0.03

var look: TitleStickerLook = TitleStickerLook.shared()
var word: String = ""
var fill_cols: Array[Color] = []
var seed: int = 1
var fist: bool = false
var mode: Mode = Mode.ART
## The split ghosts' strength (0 = none): their offset is the look's split_px x this.
var ghost: float = 0.0
## The die-cut body (px in this control).
var body_rect: Rect2 = Rect2()

var _font: Font = null
var _px: int = 0
var _glyphs: Array = []  # [char, baseline pos, angle, centre, pict box (Rect2, empty = a letter)]
var _lines_y: Array[float] = []
var _base: Control = null
var _ghost: Control = null
var _fill: Control = null
var _pict: Control = null
var _gaps: Control = null
var _fill_mat: ShaderMaterial = null
var _pict_mat: ShaderMaterial = null
var _fist: Dictionary = {}


## Sets the word up (`fist_on`: the look's fist slot holds the pictogram) and lays it out.
func setup(p_word: String, p_fill: Array[Color], p_seed: int, fist_on: bool) -> TitleStickerCanvas:
	word = p_word
	fill_cols = p_fill
	seed = p_seed
	fist = fist_on
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = VinylSticker.art_font()
	_px = look.lettering_px
	_fill_mat = ShaderMaterial.new()
	_fill_mat.shader = FILL_SHADER
	_pict_mat = ShaderMaterial.new()
	_pict_mat.shader = FILL_SHADER
	for c in [&"_base", &"_ghost", &"_fill", &"_pict", &"_gaps"]:
		var l := Control.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		set(c, l)
	_base.draw.connect(_draw_base)
	_ghost.draw.connect(_draw_ghost)
	_fill.draw.connect(_draw_fill)
	_pict.draw.connect(_draw_pict)
	_gaps.draw.connect(_draw_gaps)
	_layout()
	return self


## The kit's die-cut edge at the bake scale.
func edge() -> float:
	return minf(float(_px) * VinylSticker.EDGE_SHARE, VinylSticker.EDGE_MAX_PX * look.scale_k)


func keyline() -> float:
	return VinylSticker.KEYLINE_PX * look.scale_k


func extrude() -> float:
	return VinylSticker.EXTRUDE_PX * look.scale_k


## Redraws every layer in `m` (with the split ghosts at `ghost_k`).
func show_mode(m: Mode, ghost_k: float = 0.0) -> void:
	mode = m
	ghost = ghost_k
	_fill.material = _fill_mat if m == Mode.ART else null
	_pict.material = _pict_mat if m == Mode.ART else null
	for l: Control in [_base, _ghost, _fill, _pict, _gaps]:
		l.queue_redraw()


func _layout() -> void:
	var reach: float = edge() + keyline()
	var cap: float = float(_px) * VinylSticker.CAP_SHARE
	var track: float = VinylSticker.TRACK_PX * look.scale_k
	var o_adv: float = _font.get_string_size("O", HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var advs: Array[float] = []
	var w: float = 0.0
	for i in word.length():
		var a: float = o_adv * look.fist_advance_k if fist and i == look.fist_slot else _font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
		advs.append(a)
		w += a + track
	w = maxf(w - track, 0.0)
	var pad: float = (reach + extrude()) * 2.0
	body_rect = Rect2(Vector2(pad, pad), Vector2(w + reach * 2.0, cap + reach * 2.0))
	var full: Vector2 = body_rect.end + Vector2(pad, pad)
	size = full
	for l: Control in [_base, _ghost, _fill, _pict, _gaps]:
		l.size = full
	var base_y: float = body_rect.position.y + reach + cap
	_lines_y = [base_y]
	var x: float = body_rect.position.x + reach
	for i in word.length():
		var ch: String = word[i]
		var ang: float = deg_to_rad(KitNoise.h11(seed, i, 1) * VinylSticker.JITTER_DEG)
		var dy: float = KitNoise.h11(seed, i, 2) * JITTER_Y_K * float(_px)
		var centre := Vector2(x + advs[i] * 0.5, base_y - cap * 0.5 + dy)
		var box := Rect2()
		if fist and i == look.fist_slot:
			var gh: float = cap * look.fist_height_k
			var gw: float = advs[i] * FIST_W_K
			box = Rect2(Vector2(x + (advs[i] - gw) * 0.5, base_y + cap * FIST_FOOT_K - gh + dy), Vector2(gw, gh))
			_fist = FistPictogram.shapes(gw, gh)
		_glyphs.append([ch, Vector2(x, base_y + dy), ang, centre, box])
		x += advs[i] + track
	# The fill shader reads VERTEX in the glyph's own space (each glyph is drawn about its centre with
	# draw_set_transform), so the gradient band is set about the glyph centre: the caps for a letter, the box for the fist.
	_fill_mat.set_shader_parameter(&"mode", 0)
	_fill_mat.set_shader_parameter(&"band_top", -cap * 0.5)
	_fill_mat.set_shader_parameter(&"band_bottom", cap * 0.5)
	_pict_mat.set_shader_parameter(&"mode", 0)
	var fist_top: float = cap * (0.5 + FIST_FOOT_K - look.fist_height_k)
	_pict_mat.set_shader_parameter(&"band_top", fist_top)
	_pict_mat.set_shader_parameter(&"band_bottom", cap * (0.5 + FIST_FOOT_K))
	_fill_mat.set_shader_parameter(&"fill_top", fill_cols[0])
	_fill_mat.set_shader_parameter(&"fill_bottom", fill_cols[1])
	_pict_mat.set_shader_parameter(&"fill_top", Palette.CORP_REBEL_CELL.lightened(look.fist_top_lift))
	_pict_mat.set_shader_parameter(&"fill_bottom", Palette.CORP_REBEL_CELL)


## One glyph (a letter, or the fist grown by `grow`) at `offset`, in `col`; `outline_px` is the letter's outline width.
func _glyph(layer: Control, g: Array, offset: Vector2, outline_px: float, grow: float, col: Color) -> void:
	var centre: Vector2 = g[3] + offset
	layer.draw_set_transform(centre, g[2])
	var box: Rect2 = g[4]
	if box.has_area():
		FistPictogram.draw_fill(layer, _fist, box.position + offset - centre, grow, col)
		return
	var at: Vector2 = g[1] + offset - centre
	if outline_px > 0.0:
		layer.draw_string_outline(_font, at, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, _px, int(outline_px), col)
	layer.draw_string(_font, at, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, _px, col)


func _draw_base() -> void:
	var per: float = VinylSticker.OUTLINE_PER_REACH
	var key: float = keyline()
	if mode == Mode.LETTER_MASK:
		for g in _glyphs:
			_glyph(_base, g, Vector2.ZERO, key * per, key, Palette.STICKER_DIE_CUT)
		_base.draw_set_transform(Vector2.ZERO, 0.0)
		return
	if mode != Mode.ART:
		return
	var reach: float = edge() + key
	for g in _glyphs:
		_glyph(_base, g, Vector2.ZERO, reach * per, reach, Palette.STICKER_DIE_CUT)
	_base.draw_set_transform(Vector2.ZERO, 0.0)
	var cap: float = float(_px) * VinylSticker.CAP_SHARE
	for y in _lines_y:
		var band := Rect2(body_rect.position.x + reach * 0.6, y - cap + reach * 0.35, body_rect.size.x - reach * 1.2, cap - reach * 0.7)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.STICKER_DIE_CUT
		sb.set_corner_radius_all(int(reach))
		sb.anti_aliasing = true
		_base.draw_style_box(sb, band)
	var step: float = 1.0
	while step <= extrude():
		for g in _glyphs:
			_glyph(_base, g, Vector2(step * VinylSticker.EXTRUDE_SLANT, step), key * per, key, Palette.VINYL_EXTRUDE)
		step += 1.0
	for g in _glyphs:
		_glyph(_base, g, Vector2.ZERO, key * per, key, Palette.VINYL_INK)
	_base.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_ghost() -> void:
	if mode != Mode.ART or ghost <= 0.0:
		return
	var dx: float = look.split_px * look.scale_k * ghost
	for side: Array in [[-dx, Palette.RING_GLITCH_PINK], [dx, Palette.RING_CORRUPT]]:
		var col: Color = Color(side[1] as Color, look.ghost_alpha)
		for g in _glyphs:
			if not (g[4] as Rect2).has_area():
				_glyph(_ghost, g, Vector2(side[0] as float, 0.0), 0.0, 0.0, col)
	_ghost.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_fill() -> void:
	if mode == Mode.LETTER_MASK:
		return
	for g in _glyphs:
		if not (g[4] as Rect2).has_area():
			_glyph(_fill, g, Vector2.ZERO, 0.0, 0.0, Palette.STICKER_DIE_CUT)
	_fill.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_pict() -> void:
	if mode == Mode.LETTER_MASK or _fist.is_empty():
		return
	for g in _glyphs:
		var box: Rect2 = g[4]
		if box.has_area():
			_glyph(_pict, g, Vector2.ZERO, 0.0, 0.0, Palette.STICKER_DIE_CUT)
	_pict.draw_set_transform(Vector2.ZERO, 0.0)


## The fist's ink gaps over its fill (no fill shader on this layer, so they stay ink).
func _draw_gaps() -> void:
	if mode != Mode.ART or _fist.is_empty():
		return
	for g in _glyphs:
		var box: Rect2 = g[4]
		if box.has_area():
			_gaps.draw_set_transform(g[3] as Vector2, g[2] as float)
			FistPictogram.draw_gaps(_gaps, _fist, box.position - (g[3] as Vector2), Palette.VINYL_INK)
	_gaps.draw_set_transform(Vector2.ZERO, 0.0)
