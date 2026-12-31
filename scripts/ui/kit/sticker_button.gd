class_name StickerButton
extends Button
## A taped paper sticker that presses like a button (combat actions around the spinner:
## NUDGE, RESPIN, UNDO and the toggles). Marker text on note paper, a tilt, tape; hover or
## focus lifts it with an acid glow. The scene decides what a press means.

var paper: Color = Palette.NOTE_YELLOW
var tilt: float = 0.0
var _hot: bool = false
## A drawn mark before the lettering ("respin": a circular arrow, "undo": a hooked arrow),
## so the sticker reads without words (H22). "" = none.
var drawn_icon: String = ""
const ICON_ROOM := 22.0

## Marker lettering size and sticker height at text scale 1.0 (px).
const FONT_SIZE := 14
const HEIGHT := 30.0
const MIN_WIDTH := 64.0
const PADDING := 22.0
## Alpha of the acid glow behind a hot sticker.
const GLOW_ALPHA: float = 0.5
## How far the glow grows past the sticker rect (px).
const GLOW_GROW_PX: float = 3.0
## Drop shadow offset (px).
const SHADOW_OFFSET: Vector2 = Vector2(3, 4)
## Alpha of the paper outline.
const OUTLINE_ALPHA: float = 0.45
## Alpha of the disabled ink.
const DISABLED_INK_ALPHA: float = 0.5
## Darkening of the paper when disabled.
const DISABLED_DARKEN: float = 0.45
## Tape strip: left offset x (px).
const TAPE_OFFSET_X: float = -12.0
## Tape strip: rise above the sticker top (px).
const TAPE_RISE_PX: float = 5.0
## Tape strip size (px).
const TAPE_SIZE: Vector2 = Vector2(24, 9)
## Stroke width of drawn icons (px).
const ICON_LINE_PX: float = 2.0
## Point count of icon arcs.
const ARC_POINTS_RESPIN: int = 14
const ARC_POINTS_UNDO: int = 10
## Arrowhead half-sizes for the respin icon (px).
const RESPIN_HEAD_TANGENT_PX: float = 5.0
const RESPIN_HEAD_NORMAL_PX: float = 4.0
## Undo icon geometry.
const UNDO_CENTER_SHIFT: Vector2 = Vector2(1, 1)
const UNDO_ARC_RATIO: float = 0.8
const UNDO_TIP_EXTRA_PX: float = 2.0
const UNDO_HEAD_LEN_PX: float = 5.0
const UNDO_HEAD_HALF_PX: float = 4.0
## Fraction of PI for the respin arc start and end angle.
const RESPIN_ARC_START: float = 0.8
const RESPIN_ARC_END: float = 0.9


func _init(p_text: String = "", p_paper: Color = Palette.NOTE_YELLOW, p_tilt: float = 0.0) -> void:
	text = p_text
	paper = p_paper
	tilt = p_tilt
	flat = true
	clip_text = true  # the sticker measures and draws its own lettering (_fit)
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(key, Color(0, 0, 0, 0))  # the sticker draws its own text
	mouse_entered.connect(func() -> void: _hot = true; _fx_hover(true); queue_redraw())
	mouse_exited.connect(func() -> void: _hot = false; _fx_hover(false); queue_redraw())
	button_down.connect(func() -> void: _fx_lift(true))
	button_up.connect(func() -> void: _fx_lift(false))
	pressed.connect(func() -> void: if fx != null and not disabled: fx.slam())   # STFX6: it stays on screen: slam only, no dissolve
	KitState.track(self)  # ART-0 F (art pass W2, §6): the six states
	_fit()


## STFX1: the sticker's overlay (hover peels a corner, a press lifts it); made when the sticker enters the tree.
var fx: StickerFx = null


func _ready() -> void:
	fx = StickerFx.attach(self)
	fx.set_painter(_paint, Rect2(Vector2.ZERO, size))
	fx.set_disabled(disabled)
	resized.connect(_fx_resync)


func _fx_resync() -> void:
	if fx != null:
		fx.set_painter(_paint, Rect2(Vector2.ZERO, size))
		fx.set_disabled(disabled)


func _fx_hover(on: bool) -> void:
	if fx == null or disabled:
		return
	if on:
		fx.hover_enter(get_local_mouse_position())
	else:
		fx.hover_exit()


func _fx_lift(on: bool) -> void:
	if fx != null and not disabled:
		fx.set_lifted(on)


## ART-0 F (§6): the state drawn now (KitState).
func state() -> StringName:
	return KitState.of(self)


## ART-0 F (§6 Error / refused): flashes the refused state (HARM outline, no-entry mark).
func refuse() -> void:
	KitState.refuse(self)


## The lettering size: Settings.text_scale reaches the stickers too (GDD 9.6).
static func font_px() -> int:
	return roundi(FONT_SIZE * Settings.text_scale)


## The lettering as drawn and measured: translated (H23 S16: drawn words never were).
func shown_text() -> String:
	return text if pre_translated else String(text)  # H24 S4: tr, so a page shown as given still translates the key


## The label is already translated (its caller builds it from translated parts with a
## number or key hint in it, which no translation key matches).
var pre_translated := false
## Critic UI r1 (HQ): a disabled sticker draws its lock inside its face (left, in the icon room) instead of the kit's
## corner badge, which a big primary sticker shows clipped onto its corner.
var lock_inside := false
## The tape strip on the sticker's top edge (off for the HQ workshop's big primaries, where it read as an artifact).
var taped := true


func _fit() -> void:
	var scale := Settings.text_scale
	var w := Palette.marker().get_string_size(shown_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_px()).x + PADDING * scale + (ICON_ROOM * scale if _icon_room() else 0.0)
	custom_minimum_size = Vector2(maxf(MIN_WIDTH * scale, w), HEIGHT * scale)
	size = get_combined_minimum_size()


## Re-measures after a text-scale change.
func _icon_room() -> bool:
	return drawn_icon != "" or (lock_inside and disabled)


func refit() -> void:
	_fit()
	if fx != null:
		fx.invalidate()
	queue_redraw()


func _draw_icon(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	match drawn_icon:
		"respin":
			ci.draw_arc(c, r, -PI * RESPIN_ARC_START, PI * RESPIN_ARC_END, ARC_POINTS_RESPIN, col, ICON_LINE_PX)
			var a := PI * RESPIN_ARC_END
			var tip := c + Vector2(cos(a), sin(a)) * r
			var tg := Vector2(-sin(a), cos(a))
			ci.draw_colored_polygon(PackedVector2Array([tip + tg * RESPIN_HEAD_TANGENT_PX, tip + tg.orthogonal() * RESPIN_HEAD_NORMAL_PX, tip - tg.orthogonal() * RESPIN_HEAD_NORMAL_PX]), col)
		"undo":
			ci.draw_arc(c + UNDO_CENTER_SHIFT, r * UNDO_ARC_RATIO, -PI * 0.5, PI * 0.5, ARC_POINTS_UNDO, col, ICON_LINE_PX)
			ci.draw_line(c + Vector2(1, -r * UNDO_ARC_RATIO + 1), c + Vector2(-r, -r * UNDO_ARC_RATIO + 1), col, ICON_LINE_PX)
			var tip := c + Vector2(-r - UNDO_TIP_EXTRA_PX, -r * UNDO_ARC_RATIO + 1)
			ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(UNDO_HEAD_LEN_PX, -UNDO_HEAD_HALF_PX), tip + Vector2(UNDO_HEAD_LEN_PX, UNDO_HEAD_HALF_PX)]), col)


func set_label(t: String) -> void:
	if t != text:
		text = t
		_fit()
		if fx != null:
			fx.invalidate()
		queue_redraw()


func _draw() -> void:
	_paint(self, Vector2.ZERO)


## STFX1: paints the sticker at rest onto `ci` (itself, or the StickerFx's snapshot) with this control's (0, 0) at `origin`. Hover is a
## peel and a press a lift (StickerFx); no hover glow, no outline.
func _paint(ci: CanvasItem, origin: Vector2) -> void:
	var live: bool = ci == self
	var st: StringName = state() if live else (KitState.DISABLED if disabled else KitState.IDLE)
	ci.draw_set_transform(origin + size * 0.5, deg_to_rad(tilt), Vector2.ONE)
	var rr := Rect2(-size * 0.5, size)
	ci.draw_rect(Rect2(rr.position + SHADOW_OFFSET, rr.size), Palette.SHADOW)
	ci.draw_rect(rr, paper if not disabled else paper.darkened(DISABLED_DARKEN))
	if taped:
		ci.draw_rect(Rect2(Vector2(TAPE_OFFSET_X, rr.position.y - TAPE_RISE_PX), TAPE_SIZE), Palette.NOTE_TAPE)
	var fs := font_px()
	var baseline := rr.position.y + (rr.size.y + Palette.marker().get_ascent(fs) - Palette.marker().get_descent(fs)) * 0.5
	var ink := Palette.INK if not disabled else Color(Palette.INK, DISABLED_INK_ALPHA)
	var text_x := rr.position.x
	var text_w := rr.size.x
	if drawn_icon != "":
		var s := Settings.text_scale
		var ic := Vector2(rr.position.x + ICON_ROOM * 0.5 * s + 4.0, rr.position.y + rr.size.y * 0.5)
		_draw_icon(ci, ic, 7.0 * s, ink)
		text_x += ICON_ROOM * s
		text_w -= ICON_ROOM * s
	elif lock_inside and disabled:
		var s2 := Settings.text_scale
		KitState.draw_lock_badge(ci, Vector2(rr.position.x + ICON_ROOM * 0.5 * s2 + 4.0, rr.position.y + rr.size.y * 0.5))
		text_x += ICON_ROOM * s2
		text_w -= ICON_ROOM * s2
	HighContrast.draw_text(ci, Palette.marker(), Vector2(text_x, baseline), shown_text(), HORIZONTAL_ALIGNMENT_CENTER, text_w, fs, ink)
	# ART-0 F (§6): the disabled lock and the refused mark on the sticker's face; its focus is
	# the lime halo above (a sticker's focus, v2 §2.10), never brackets.
	if not (lock_inside and st == KitState.DISABLED):
		if live:
			KitState.draw_frame(self, rr, st)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
