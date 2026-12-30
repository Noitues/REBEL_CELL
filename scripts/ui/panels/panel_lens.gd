class_name PanelLens
extends Control
## The thing under the pointer, large and at once: its picture, its name and all of its words, beside it and inside the screen.

const WIDE := 330.0
const PAD := 18.0
const GAP := 14.0
const PICTURE := 104.0
const RADIUS := 12
const BORDER := 4
const NAME_PX := 30
const WORDS_PX := 18
const SIGN_R := 40.0

var thing: Dictionary = {}
## What is shown in place of the sign, when the thing has a picture of its own.
var _own: Control = null
var _high := 0.0


func _init() -> void:
	name = "Lens"
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 60
	hide()


## Shows `p_thing` ({"sign", "name", "says"}) beside `on` (screen px). `own` is a picture of its own, this frees it.
func tell(on: Rect2, p_thing: Dictionary, own: Control = null) -> void:
	drop()
	thing = p_thing
	_own = own
	var pic := 0.0
	if own != null:
		own.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(own)
		var s := own.size * own.scale
		own.position = Vector2((WIDE - s.x) * 0.5, PAD)
		pic = s.y + PAD
	elif not (thing.get("sign", {}) as Dictionary).is_empty():
		pic = PICTURE
	var words := tr(String(thing.get("says", "")))
	var font := Palette.body_medium()
	var text_high := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, WIDE - PAD * 2.0, WORDS_PX).y if words != "" else 0.0
	_high = pic
	var name_high := NAME_PX + PAD * 1.6 if own == null else PAD  # a picture of its own carries the name
	size = Vector2(WIDE, pic + name_high + text_high + (PAD * 0.5 if words != "" else 0.0))
	var room := get_viewport_rect().size
	var x := on.end.x + GAP if on.get_center().x < room.x * 0.5 else on.position.x - size.x - GAP
	global_position = Vector2(x, on.get_center().y - size.y * 0.5).clamp(Vector2.ONE * GAP, (room - size - Vector2.ONE * GAP).max(Vector2.ONE * GAP))
	show()
	queue_redraw()


## Nothing is under the pointer.
func drop() -> void:
	thing = {}
	if _own != null and is_instance_valid(_own):
		_own.queue_free()
	_own = null
	hide()


func _draw() -> void:
	if thing.is_empty():
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.VINYL_INK
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.set_border_width_all(BORDER)
	sb.set_corner_radius_all(RADIUS)
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 6)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	if _own == null and _high > 0.0:
		PanelKit.sign(self, thing["sign"], Vector2(WIDE * 0.5, PAD + SIGN_R), SIGN_R)
	var y := _high + PAD + NAME_PX * 0.72
	if _own == null:
		PanelKit.fit(self, tr(String(thing.get("name", ""))), Vector2(PAD, y), WIDE - PAD * 2.0, NAME_PX, Palette.STICKER_FILL_YELLOW[0])
	else:
		y = _high
	var words := tr(String(thing.get("says", "")))
	if words != "":
		PanelKit.block(self, words, Vector2(PAD, y + PAD * 0.5 + WORDS_PX), WIDE - PAD * 2.0, WORDS_PX, Palette.TEXT_HI)
