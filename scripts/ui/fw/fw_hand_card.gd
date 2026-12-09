class_name FwHandCard
extends Control
## FWB7: one card in the fight's HAND. A card with kit art shows its baked face (FwCardView.baked_texture); a card without (most of
## the phase-1 set) shows a plain placeholder face: name, cost, readings, on paper with a kind-coloured rim. A click emits `pressed`
## (Signal Up); the card never plays itself. Dimmed when it cannot be played this turn, lifted when picked.

signal pressed(index: int)

const CARD_PX := 136.0
const PICK_LIFT_PX := 22.0
const DIM_ALPHA := 0.42
const RIM_PX := 5.0
const CORNER_PX := 14.0
const NAME_FS := 17
const SMALL_FS := 13
const KEY_FS := 18
const COST_R := 14.0

var index: int = -1
var card_id: String = ""
var display_name: String = ""
var cost: int = 0
var readings: PackedStringArray = PackedStringArray()
var kind: String = ""
var is_picked: bool = false
var is_playable: bool = true
var face: Texture2D = null


## Sets the card's data; `tex` = its kit face, null for the placeholder.
func setup(p_index: int, p_id: String, p_name: String, p_cost: int, p_kind: String, p_readings: PackedStringArray, p_picked: bool,
		p_playable: bool, tex: Texture2D) -> void:
	index = p_index
	card_id = p_id
	display_name = p_name
	cost = p_cost
	kind = p_kind
	readings = p_readings
	is_picked = p_picked
	is_playable = p_playable
	face = tex
	custom_minimum_size = Vector2(CARD_PX, CARD_PX + PICK_LIFT_PX)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 1.0 if is_playable or is_picked else DIM_ALPHA
	queue_redraw()


## True when the card shows the placeholder face (no kit art yet).
func is_placeholder() -> bool:
	return face == null


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(index)
		accept_event()


func _draw() -> void:
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var top: float = 0.0 if is_picked else PICK_LIFT_PX
	var r := Rect2(Vector2(0, top), Vector2(CARD_PX, CARD_PX))
	if face != null:
		draw_texture_rect(face, r, false)
	else:
		_draw_placeholder(r, wv)
	var mono: Font = FwKit.font_for("IBM Plex Mono", 700)
	draw_string(mono, r.position + Vector2(6, -4 + KEY_FS), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS, Color(String(wv["dim"])))
	if is_picked:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_border_width_all(4)
		sb.border_color = Color(String(wv["you"]))
		sb.set_corner_radius_all(int(CORNER_PX))
		draw_style_box(sb, r.grow(4))


func _draw_placeholder(r: Rect2, wv: Dictionary) -> void:
	var rim: Color = Color(String(wv["you"]))
	match kind:
		"KIND_NOW":
			rim = Color(String(wv["corp"]))
		"KIND_POWER":
			rim = Color(String(wv["bad"]))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(String(wv["plate2"]))
	sb.border_color = rim
	sb.set_border_width_all(int(RIM_PX))
	sb.set_corner_radius_all(int(CORNER_PX))
	draw_style_box(sb, r)
	var title: Font = FwKit.font_for("Bungee")
	var mono: Font = FwKit.font_for("IBM Plex Mono", 600)
	var paper := Color(String(wv["paper"]))
	draw_string(title, Vector2(r.position.x, r.get_center().y + NAME_FS * 0.35), display_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			NAME_FS, paper)
	var uniq := PackedStringArray()
	for rd: String in readings:
		if rd != "" and not uniq.has(rd):
			uniq.append(rd)
	var line: String = " ".join(uniq)
	draw_string(mono, Vector2(r.position.x, r.end.y - 18), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, SMALL_FS, Color(String(wv["dim"])))
	var cp := Vector2(r.end.x - COST_R - 8, r.position.y + COST_R + 8)
	draw_circle(cp, COST_R, rim)
	draw_string(mono, cp + Vector2(-COST_R, SMALL_FS * 0.4), str(cost), HORIZONTAL_ALIGNMENT_CENTER, COST_R * 2, SMALL_FS + 2,
			Color(String(wv["ink"])))
