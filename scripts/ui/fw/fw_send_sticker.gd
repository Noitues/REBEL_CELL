class_name FwSendSticker
extends Button
## FWB47: SEND IT as the combat plate's sticker (art-pass a5803569 ui.svg): a tilted torn-paper yellow sticker with spray dots and stencil
## letters, drawn by FwFightUi's bake. It is still a Button (pressed, hover, disabled, `text`, its rect is the hit area); only the look changes, in the
## sticker language: lifts and grows on hover, presses down flat, dims its paper when disabled. Stickers never go holo. A painter: it changes no state.

var _text_px: float = 0.0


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
	var look: Dictionary = FwFightUi.send_look()
	if look.is_empty():
		return
	var s: Dictionary = FwFightUi.data()["send"]
	var lift: Dictionary = s["lift"]
	var dy: float = 0.0
	var sc: float = 1.0
	var drop: Vector2 = Vector2(float(s["drop"]["dx"]), float(s["drop"]["dy"]))
	var dim: float = 1.0
	match get_draw_mode():
		DRAW_HOVER:
			dy = float(lift["hover_dy"])
			sc = float(lift["hover_scale"])
			drop = FwFightUi.vec(lift["hover_shadow"])
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			dy = float(lift["press_dy"])
			drop = FwFightUi.vec(lift["press_shadow"])
		DRAW_DISABLED:
			dim = float(lift["disabled_dim"])
	var tint := Color(dim, dim, dim, 1.0)
	draw_set_transform(size * 0.5, deg_to_rad(float(s["rot_deg"])), Vector2(sc, sc))
	draw_texture(look["shadow"] as Texture2D, (look["shadow_off"] as Vector2) + drop)
	draw_texture(look["body"] as Texture2D, (look["off"] as Vector2) + Vector2(0.0, dy), tint)
	var t: Dictionary = s["text"]
	var font: Font = FwFightUi.font(String(t["family"]), int(t["weight"]), int(t["spacing"]))
	var px: int = int(t["size"])
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2(-w * 0.5, float(t["baseline"]) + dy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(FwKit.col(String(t["fill"])), dim))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
