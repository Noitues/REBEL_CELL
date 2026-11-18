class_name HandStamp
extends Control
## Reward A2: a hand-lettered stamp on the notebook page (concept alt_d2nb.hand_stamp): the word in marker caps
## (Permanent Marker, `Palette.hand()`) inside a hand-drawn box, tilted, in the stamp's ink (NotebookLook.stamp_ink:
## ELITE DOWN, ROUTER CLEARED and SITE CLAIMED red; BANKED green), the ink broken up by the grunge pass
## (stamp_ink.gdshader on a CanvasGroup, so the MSDF letters render first). `key` is the stamp's word key (the look's
## ink map); `text` is what is lettered (the caller's translated word). Its size is the box's; it turns about its centre.
## Look: NotebookLook. View only.

const INK_SHADER := preload("res://shaders/notebook/stamp_ink.gdshader")

var look: NotebookLook = NotebookLook.shared()
var key: String = ""
var text: String = ""
var _group: CanvasGroup = null
var _ink: Control = null
## The lettering px (the look's, smaller for a long word).
var px: int = 0


func _init(p_key: String = "", p_text: String = "", seed: int = 0) -> void:
	key = p_key
	text = p_text if p_text != "" else p_key
	name = "Stamp_" + key.replace(" ", "_")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = Palette.hand()
	px = look.stamp_px
	var ts: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	while ts.x > look.stamp_max_w and px > look.stamp_min_px:
		px -= 1
		ts = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	size = Vector2(ts.x, f.get_height(px)) + (look.stamp_pad + Vector2.ONE * look.stamp_inner_px) * 2.0
	custom_minimum_size = size
	pivot_offset = size * 0.5
	rotation = deg_to_rad(look.stamp_tilt)
	_group = CanvasGroup.new()
	_group.name = "Ink"
	var m := ShaderMaterial.new()
	m.shader = INK_SHADER
	m.set_shader_parameter(&"grunge", load(look.grunge_path))
	m.set_shader_parameter(&"grunge_px", look.grunge_px)
	m.set_shader_parameter(&"grunge_k", look.grunge_k)
	m.set_shader_parameter(&"pool_k", look.pool_k)
	m.set_shader_parameter(&"seed", float(seed if seed != 0 else absi(key.hash()) % 97))
	_group.material = m
	add_child(_group)
	_ink = Control.new()
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.size = size
	_ink.draw.connect(_draw_ink)
	_group.add_child(_ink)


func _draw_ink() -> void:
	var col: Color = look.stamp_ink(key)
	col.s *= 1.0 - look.stamp_mute  # r4: quieter than the pick
	var f: Font = Palette.hand()
	var at: Vector2 = look.stamp_pad + Vector2.ONE * look.stamp_inner_px
	_ink.draw_string(f, Vector2(at.x, at.y + f.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	var box := Rect2(Vector2.ONE * look.stamp_box_px, size - Vector2.ONE * look.stamp_box_px * 2.0)
	NotebookInk.hand_box(_ink, box, col, look.stamp_box_px, absi(key.hash()) % 1000, look)
	if look.stamp_inner_px > 0.0:  # r3: the inner rule, as a rubber stamp's double border
		NotebookInk.hand_box(_ink, box.grow(-look.stamp_inner_px), col, look.stamp_box_px * 0.45, absi(key.hash()) % 1000 + 7, look)
