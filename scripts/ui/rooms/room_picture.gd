class_name RoomPicture
extends SubViewport
## A flat picture that a hall of the World shows in its back wall (`WorldRoom`, `route_room.gdshader`): the shop's back alley with its live MAINFRAME
## sign and its rain, seen through the opening, or a word of ours in grease pencil on the plates. A child of its hall, gone with it. View only.

## The alley in it, null in a written word.
var alley: MainframeFacade = null


## The back alley, laid out like a page `page` large (the canvas' own pixels) and drawn `pixels` large. `key` = the visit: which of its nights; `hangs`: how far its sign
## hangs below the page's top, under the run's bar, and how large it is on its plate, over the shop's counter.
static func of_alley(key: String, page: Vector2, pixels: Vector2i, hangs: Vector2) -> RoomPicture:
	var out := RoomPicture.new()
	out.name = "Alley"
	out.size = pixels.max(Vector2i.ONE)
	out.size_2d_override = Vector2i(page)
	out.size_2d_override_stretch = true
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The World stands at night: never the alley by day.
	var state := MainframeFacade.state_for(key)
	out.alley = MainframeFacade.new(&"night" if state == &"day" else state)
	out.alley.top_clear = hangs.x
	out.alley.sign.sequence_index = absi(key.hash()) % MainframeSign.SEQUENCE_ORDER.size()
	out.alley.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	out.add_child(out.alley)
	# Once it is in the tree, or the sign takes its own least size again.
	out.alley.ready.connect(func() -> void:
		out.alley.sign.custom_minimum_size = Vector2.ZERO
		out.alley.sign_share = hangs.y)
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
