class_name FwSendSticker
extends Button
## FWB47: SEND IT as the combat plate's sticker (art-pass a5803569 ui.svg): a tilted torn-paper yellow sticker with spray dots and stencil
## letters, drawn by FwFightUi's bake. It is still a Button (pressed, hover, disabled, `text`, its rect is the hit area); only the look changes, in the
## sticker language: lifts and grows on hover, presses down flat, dims its paper when disabled. Stickers never go holo. A painter: it changes no state.

## The room the snapshot keeps round the sticker for its tilt and drop shadow (px).
const SNAP_MARGIN := 40.0

var _text_px: float = 0.0
var _snap_text: String = ""


var fx: StickerFx = null   ## STFX1: hover peels a corner, a press lifts it


func _ready() -> void:
	fx = StickerFx.attach(self)
	fx.set_painter(_paint, Rect2(Vector2.ZERO, size), SNAP_MARGIN)
	fx.set_disabled(disabled)
	_snap_text = text
	resized.connect(func() -> void: fx.set_painter(_paint, Rect2(Vector2.ZERO, size), SNAP_MARGIN))
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(fx.hover_exit)
	button_down.connect(func() -> void: if not disabled: fx.set_lifted(true))
	button_up.connect(func() -> void: fx.set_lifted(false))


func _on_enter() -> void:
	if disabled:
		return
	if text != _snap_text:   # the letters changed since the snapshot: take it again
		_snap_text = text
		fx.invalidate()
	fx.hover_enter(get_local_mouse_position())


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	var clear := Color(FwKit.WHITE, 0.0)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		add_theme_color_override(c, clear)   # the sticker draws its own letters; `text` stays the button's label
	var empty := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(st, empty)


func _draw() -> void:
	_paint(self, Vector2.ZERO)


## STFX1: paints the sticker at rest onto `ci` (itself, or the StickerFx's snapshot), this control's (0, 0) at `origin`. Hover is the
## peel and a press the lift (StickerFx); only the disabled dim is drawn here.
func _paint(ci: CanvasItem, origin: Vector2) -> void:
	var look: Dictionary = FwFightUi.send_look()
	if look.is_empty():
		return
	var s: Dictionary = FwFightUi.data()["send"]
	var lift: Dictionary = s["lift"]
	var dy: float = 0.0
	var sc: float = 1.0
	var drop: Vector2 = Vector2(float(s["drop"]["dx"]), float(s["drop"]["dy"]))
	var dim: float = 1.0
	if disabled:
		dim = float(lift["disabled_dim"])
	var tint := Color(dim, dim, dim, 1.0)
	ci.draw_set_transform(origin + size * 0.5, deg_to_rad(float(s["rot_deg"])), Vector2(sc, sc))
	ci.draw_texture(look["shadow"] as Texture2D, (look["shadow_off"] as Vector2) + drop)
	ci.draw_texture(look["body"] as Texture2D, (look["off"] as Vector2) + Vector2(0.0, dy), tint)
	var t: Dictionary = s["text"]
	var font: Font = FwFightUi.font(String(t["family"]), int(t["weight"]), int(t["spacing"]))
	var px: int = int(t["size"])
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(font, Vector2(-w * 0.5, float(t["baseline"]) + dy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(FwKit.col(String(t["fill"])), dim))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
