class_name RoomPicture
extends SubViewport
## A flat picture that a hall of the World shows on its back wall (`WorldRoom`, `route_room.gdshader`): the shop's MAINFRAME sign in light, or a word of ours
## in grease pencil on the plates. A child of its hall, gone with it. View only.

## The sign in it, null in a written word.
var sign: MainframeSign = null


## The shop's sign, lit, its plate `high` px high. `key` = the visit: which of its takeovers it would play.
static func of_sign(key: String, high: int) -> RoomPicture:
	var out := RoomPicture.new()
	out.name = "Sign"
	var plate := MainframeSign.plate_rect()
	out.size = Vector2i(roundi(plate.size.x * high / plate.size.y), high)
	out.sign = MainframeSign.new()
	out.sign.sequence_index = absi(key.hash()) % MainframeSign.SEQUENCE_ORDER.size()
	out.add_child(out.sign)
	out.sign.ready.connect(func() -> void:  # once it is in the tree, or it takes its own least size again
		out.sign.custom_minimum_size = Vector2.ZERO
		out.sign.fit_plate(Rect2(Vector2.ZERO, out.size))
		out.sign.settle())
	return out


## `text` in our pencil, `step` high, turned by `tilt` (rad); the picture is as large as the word asks.
static func of_word(text: String, step: int, tilt: float) -> RoomPicture:
	var out := RoomPicture.new()
	out.name = "Word"
	out.transparent_bg = true
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var word := GreasePencilWord.new()
	word.ink = GreasePencilMark.Ink.PLAN
	word.text_step = step
	word.text = text
	var font := Palette.pencil()
	var px := word.font_px()
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var air := Vector2(px, absf(tilt) * box.x + px)
	out.size = Vector2i((box + air).ceil())
	out.add_child(word)
	word.rotation = tilt
	word.position = Vector2(out.size) * 0.5 - Vector2(box.x * 0.5, box.y * 0.5 - font.get_ascent(px)).rotated(tilt)
	return out
