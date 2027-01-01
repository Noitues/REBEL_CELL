class_name BAdvanceSticker
extends Button
## Critic r1 (city 3, screens_b107 advance_choice.png): the advance choice's BACK TO x / MOVE IN as the plate's die-cut stickers. Each
## is a dark rounded slab with a thick white die-cut border and an ink drop shadow, lettered in display caps (BACK
## white, MOVE IN lime). A tail runs from the slab's edge to the site's badge (`tail_to`, in this control's px) and never
## covers it. Under the slab sits a small dark chip with the hand-lettered subline, if it has one. The
## control's rect is the slab and border only (tests and clicks read it), so the tail and subline are drawn outside it.
## STFX2: the slab wears a StickerFx (hover peels a corner, a press lifts it, no outline); the tail and the subline stay the control's own.
## View only: the scene decides what a press means.

## Tokens (canvas px at the 1280 x 720 base).
const LETTER_STEP := UiTheme.HEADING
const SUB_STEP := UiTheme.CAPTION
const PAD := Vector2(14, 6)
const BORDER := 4.0
const RIM := 1.5
const CORNER := 7
const SHADOW_OFF := Vector2(3, 4)
const TAIL_HALF := 7.0
const SUB_GAP := 4.0
const SUB_PAD := Vector2(6, 2)
const FX_MARGIN := 16.0                    ## the painted slab's room for its tilt and drop shadow

var ink: Color = Palette.TEXT_HI
var tilt: float = 0.0
var subline: String = ""
## The tail's tip (this control's px; INF = no tail).
var tail_to: Vector2 = Vector2.INF:
	set(v):
		tail_to = v
		queue_redraw()
var _hot: bool = false
var fx: StickerFx = null


func _init(p_text: String = "", p_ink: Color = Palette.TEXT_HI, p_tilt: float = 0.0, p_subline: String = "") -> void:
	text = p_text
	ink = p_ink
	tilt = p_tilt
	subline = p_subline
	flat = true
	clip_text = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for box in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	for key in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color", &"font_disabled_color"]:
		add_theme_color_override(key, Palette.CLEAR)  # the sticker draws its own lettering
	mouse_entered.connect(func() -> void: _hot = true; _fx_hover(true); queue_redraw())
	mouse_exited.connect(func() -> void: _hot = false; _fx_hover(false); queue_redraw())
	button_down.connect(func() -> void: if fx != null and not disabled: fx.set_lifted(true))
	button_up.connect(func() -> void: if fx != null: fx.set_lifted(false))
	pressed.connect(func() -> void: if fx != null and not disabled: fx.slam())   # STFX6: it stays on screen: slam only, no dissolve
	_fit()


func _ready() -> void:
	fx = StickerFx.attach(self)
	fx.hides_host = false   # the tail and the subline are the control's own and stay while the slab is the fx's
	fx.visibility_changed.connect(queue_redraw)
	_fx_sync()
	resized.connect(_fx_sync)


func _fx_sync() -> void:
	if fx != null:
		fx.set_painter(_paint_slab, Rect2(Vector2.ZERO, size), FX_MARGIN)
		fx.set_disabled(disabled)


func _fx_hover(on: bool) -> void:
	if fx == null or disabled:
		return
	if on:
		fx.hover_enter(get_local_mouse_position())
	else:
		fx.hover_exit()


func _fit() -> void:
	var f: Font = Palette.display()
	var px: int = UiTheme.font_px(LETTER_STEP)
	var w: Vector2 = Vector2(f.get_string_size(String(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, f.get_ascent(px))
	custom_minimum_size = w + (PAD + Vector2(BORDER, BORDER)) * 2.0
	size = custom_minimum_size
	pivot_offset = size * 0.5
	if fx != null:
		fx.invalidate()


## The subline chip's rect (this control's px) under the slab; empty without a subline.
func subline_rect() -> Rect2:
	if subline == "":
		return Rect2()
	var f: Font = Palette.hand()
	var px: int = UiTheme.font_px(SUB_STEP)
	var sz := Vector2(f.get_string_size(subline, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, f.get_height(px)) + SUB_PAD * 2.0
	return Rect2(Vector2((size.x - sz.x) * 0.5, size.y + SUB_GAP), sz)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	if tail_to != Vector2.INF:
		draw_set_transform(c, deg_to_rad(tilt), Vector2.ONE)
		_tail(Rect2(-c, size), tail_to - c)
	if fx == null or not fx.visible:
		_paint_slab(self, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sr: Rect2 = subline_rect()
	if sr.has_area():
		var hf: Font = Palette.hand()
		var hp: int = UiTheme.font_px(SUB_STEP)
		draw_rect(sr, Palette.VINYL_INK)
		draw_string(hf, sr.position + Vector2(SUB_PAD.x, SUB_PAD.y + hf.get_ascent(hp)), subline, HORIZONTAL_ALIGNMENT_LEFT, -1, hp, Palette.TEXT_HI)


## STFX2: the slab (shadow, die-cut border, dark face, lettering) at rest on `ci`, this control's (0, 0) at `origin`. Hover is the peel and a
## press the lift (StickerFx); no outline or glow.
func _paint_slab(ci: CanvasItem, origin: Vector2) -> void:
	var c: Vector2 = size * 0.5
	ci.draw_set_transform(origin + c, deg_to_rad(tilt), Vector2.ONE)
	var outer := Rect2(-c, size)
	var slab: Rect2 = outer.grow(-BORDER)
	_round(ci, Rect2(outer.position + SHADOW_OFF, outer.size), Palette.SHADOW)
	_round(ci, outer, Palette.STICKER_DIE_CUT)
	_round(ci, slab, Palette.VINYL_INK)
	var f: Font = Palette.display()
	var px: int = UiTheme.font_px(LETTER_STEP)
	var tw: float = f.get_string_size(String(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-tw * 0.5, (f.get_ascent(px) - f.get_descent(px)) * 0.5), String(text), HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		ink if not disabled else Palette.DISABLED)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The tail: a white wedge with an ink rim from the slab's edge facing `to` (centre-relative px) to `to`.
func _tail(outer: Rect2, to: Vector2) -> void:
	var d: Vector2 = to.normalized() if to != Vector2.ZERO else Vector2.DOWN
	var edge: Vector2 = Vector2(clampf(d.x * outer.size.x, -outer.size.x * 0.5, outer.size.x * 0.5) * 0.8,
		clampf(d.y * outer.size.y, -outer.size.y * 0.5, outer.size.y * 0.5) * 0.8)
	var n: Vector2 = d.orthogonal() * TAIL_HALF
	var tri := PackedVector2Array([edge + n, to, edge - n])
	draw_colored_polygon(tri, Palette.STICKER_DIE_CUT)


func _round(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(CORNER)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)
