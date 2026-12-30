class_name VinylButton
extends Button
## ART-11 4D: a verb as a vinyl sticker you press (ART_BIBLE v2 §1.2 "buttons and verbs",
## §2.10: pink = the committing verb, yellow = the safe or back-out choice; a focused sticker
## gets a lime die-cut halo, never brackets). The words are the Button's own text (a key); 1B's
## VinylSticker letters them in upper case and follows the button's states (REST / HOVER /
## PRESSED / DISABLED); the Button draws no text itself. The button's rect is the sticker's
## body (its shadow pad takes no room). The screen decides what a press means (Signal Up).

var sticker: VinylSticker = null
var _hot: bool = false
var _gone: bool = false
var _slam: Tween = null

## The halo round a focused or hovered sticker's body (px at 1.0) and its corner radius share.
const HALO := 4.0
const HALO_RADIUS_SHARE := 0.42
## Pressed for good (`slam_away`): it slows down at the top and hits hard.
const LIFT_EASE := Tween.EASE_OUT
const SLAM_EASE := Tween.EASE_IN


func _init(p_text: String = "", p_fill: VinylSticker.Fill = VinylSticker.Fill.PINK, p_step: int = UiTheme.TITLE) -> void:
	text = p_text
	flat = true
	clip_text = true
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(key, Palette.AUTO)  # the sticker draws its own words
	sticker = VinylSticker.new()
	sticker.name = "Sticker"
	sticker.text = tr(p_text).to_upper()
	sticker.fill = p_fill
	sticker.font_step = p_step
	add_child(sticker)
	sticker.resized.connect(refit)
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))
	focus_entered.connect(_set_hot.bind(true))
	focus_exited.connect(_set_hot.bind(false))
	button_down.connect(_sync_state)
	button_up.connect(_sync_state)
	KitState.track(self)


## Sizes the button to the sticker's body (once the sticker has built its art).
func refit() -> void:
	if sticker.body_rect.size == Vector2.ZERO:
		return
	custom_minimum_size = sticker.body_rect.size
	size = custom_minimum_size
	sticker.position = -sticker.body_rect.position
	queue_redraw()


## Pressed for good: it lifts, slams down and dissolves into bits (`emitter`), which fall to `floor_at` (global px). `lift_s`, `slam_s`:
## seconds up and down; `grow`: how large it is at the top. For the eye only; at once at its end under reduce effects.
func slam_away(emitter: BinaryBits, floor_at: Vector2, lift_s: float, slam_s: float, grow: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gone = true
	if not Motion.animating():
		sticker.dissolve()
		return
	sticker.set_state(VinylSticker.State.REST)  # its own hover would pull at it on the way
	sticker.complete_motion()
	MotionSkip.register_passive(self)
	var tw := create_tween()
	_slam = tw
	tw.tween_property(sticker, "scale", Vector2.ONE * grow, lift_s).set_ease(LIFT_EASE)
	tw.parallel().tween_property(sticker, "lift", 1.0, lift_s)
	tw.tween_property(sticker, "scale", Vector2.ONE, slam_s).set_ease(SLAM_EASE)
	tw.parallel().tween_property(sticker, "lift", 0.0, slam_s)
	tw.tween_callback(func() -> void: sticker.dissolve(emitter, floor_at))


## True while it lifts and slams (MotionSkip); the falling apart is the sticker's own.
func motion_running() -> bool:
	return _slam != null and _slam.is_running()


## Down and falling apart at once.
func complete_motion() -> void:
	if motion_running():
		_slam.custom_step(INF)


func _set_hot(on: bool) -> void:
	_hot = on
	_sync_state()
	queue_redraw()


func _sync_state() -> void:
	if _gone or not sticker.is_inside_tree():
		return
	var s := VinylSticker.State.REST
	if disabled:
		s = VinylSticker.State.DISABLED
	elif button_pressed or is_pressed():
		s = VinylSticker.State.PRESSED
	elif _hot:
		s = VinylSticker.State.HOVER
	if sticker.state != s:
		sticker.set_state(s)


func _draw() -> void:
	if _hot and not disabled and sticker.outlined:
		var box := StyleBoxFlat.new()
		box.bg_color = Palette.FOCUS
		box.set_corner_radius_all(roundi(size.y * HALO_RADIUS_SHARE))
		draw_style_box(box, Rect2(Vector2.ZERO, size).grow(HALO * Settings.text_scale))
	KitState.draw_frame(self, Rect2(Vector2.ZERO, size), KitState.of(self), false)
