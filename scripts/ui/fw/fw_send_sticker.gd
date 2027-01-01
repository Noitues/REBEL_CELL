class_name FwSendSticker
extends Button
## FWB47 / FWB48: SEND IT as the combat plate's sticker (art-pass NF45 kit layers: shadow, body, mottled letters), tilted -3 deg. It is still a Button (pressed, hover, disabled, `text`, its rect is the hit area); only the look changes, in the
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
	if fx != null and fx.state.disabled != disabled:  # a locked sticker lies flat and dim, also under the pointer
		_lock.call_deferred()
	_paint(self, Vector2.ZERO)


func _lock() -> void:
	fx.set_disabled(disabled)
	fx.invalidate()


## STFX1: paints the sticker at rest onto `ci` (itself, or the StickerFx's snapshot), this control's (0, 0) at `origin`. Hover is the
## peel and a press the lift (StickerFx); only the disabled dim is drawn here.
func _paint(ci: CanvasItem, origin: Vector2) -> void:
	var look: Dictionary = FwFightUi.send_look()
	if look.is_empty():
		return
	var s: Dictionary = FwFightUi.data()["send"]
	var dim: float = 1.0
	if disabled:
		dim = float((s["lift"] as Dictionary)["disabled_dim"])
	var tint := Color(dim, dim, dim, 1.0)
	var rect: Rect2 = look["rect"]
	ci.draw_set_transform(origin + size * 0.5, 0.0, Vector2.ONE)   ## the kit layers are rendered already tilted (-3 deg)
	ci.draw_texture_rect(look["shadow"] as Texture2D, rect, false)   ## the kit's gaussian drop shadow
	ci.draw_texture_rect(look["body"] as Texture2D, rect, false, tint)
	ci.draw_texture_rect(look["letters"] as Texture2D, rect, false, tint)   ## the baked letters with the f14_sp1 mottle
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
