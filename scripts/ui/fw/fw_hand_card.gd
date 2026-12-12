class_name FwHandCard
extends Control
## FWB7: one card in the fight's HAND. A card with kit art shows its baked face (FwCardView.baked_texture); a card without (most of
## the phase-1 set) shows a plain placeholder face: name, cost, readings, on paper with a kind-coloured rim. A click emits `pressed`
## (Signal Up); the card never plays itself. KVG4: a card that cannot be played this turn is the kit's wvMute grey (saturate 0.2, no
## fade); picked and hovered cards are lifted with a drop shadow and NO outline or rim (designer 2026-12-11, standing rule).

signal pressed(index: int)

const CARD_PX := 136.0
const PICK_LIFT_PX := 22.0
const MUTE_GREY := 0.8                      ## wvMute is feColorMatrix saturate 0.2: the mix toward luminance is 1 - 0.2
const MUTE_DIM := 0.0                       ## no darkening: the kit's mute only drains the colour
const MUTE_SHADER := preload("res://shaders/card_grey.gdshader")
const SHADOW_OFFSET := Vector2(3.0, 6.0)    ## the lift's drop shadow (the stickers' own offset, scaled to the card)
const SHADOW_ALPHA := 0.38
const SHADOW_STEPS := 5                     ## corner segments of the shadow's rounded shape
const RIM_PX := 5.0
const CORNER_PX := 14.0
const NAME_FS := 17
const SMALL_FS := 13
const KEY_FS := 18
const COST_R := 14.0
## FWB18a: a hovered card is drawn HOVER_SCALE times larger, its bottom edge on the row's, its centre on the card's, clamped inside
## the 1920x1080 frame; the row layout (this control's rect) never changes, and HOVER_Z puts it over its neighbours.
const HOVER_SCALE := 2.5
const HOVER_Z := 20
const HOVER_EDGE_PX := 6.0
const FRAME_RECT := Rect2(0, 0, 1920, 1080)

var index: int = -1
var card_id: String = ""
var display_name: String = ""
var cost: int = 0
var readings: PackedStringArray = PackedStringArray()
var kind: String = ""
var is_picked: bool = false
var is_playable: bool = true
var face: Texture2D = null
var is_hovered: bool = false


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
	modulate.a = 1.0
	material = _mute_material() if not (is_playable or is_picked) else null
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
	queue_redraw()


func _mute_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MUTE_SHADER
	m.set_shader_parameter("grey", MUTE_GREY)
	m.set_shader_parameter("dim", MUTE_DIM)
	return m


## True when the card is drawn in the kit's mute grey.
func is_muted() -> bool:
	return material != null


## A rounded rectangle as a polygon (the drop shadow's shape).
static func rounded_rect_poly(r: Rect2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cs: Array[Vector2] = [Vector2(r.end.x - radius, r.position.y + radius), Vector2(r.end.x - radius, r.end.y - radius),
			Vector2(r.position.x + radius, r.end.y - radius), Vector2(r.position.x + radius, r.position.y + radius)]
	for c in 4:
		for k in SHADOW_STEPS + 1:
			var a: float = deg_to_rad(-90.0 + 90.0 * (c + float(k) / SHADOW_STEPS))
			out.append(cs[c] + Vector2(cos(a), sin(a)) * radius)
	return out


## True when the card is lifted off the row (picked or hovered): it draws a drop shadow and nothing round its edge.
func is_lifted() -> bool:
	return is_picked or is_hovered


## True when the card shows the placeholder face (no kit art yet).
func is_placeholder() -> bool:
	return face == null


## Sets the hover state (the mouse signals call it); a hovered card draws enlarged above its neighbours.
func set_hovered(on: bool) -> void:
	if on == is_hovered:
		return
	is_hovered = on
	z_index = HOVER_Z if on else 0
	queue_redraw()


## After the row is rebuilt under a resting mouse: takes the hover if the mouse is over this card.
func sync_hover() -> void:
	set_hovered(is_inside_tree() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()))


func _on_mouse_entered() -> void:
	set_hovered(true)


func _on_mouse_exited() -> void:
	set_hovered(false)


## The hovered card's enlarged rect in this control's local space (the unscaled face `r` grown, clamped inside FRAME_RECT).
func hover_rect(r: Rect2) -> Rect2:
	var big: Vector2 = r.size * HOVER_SCALE
	var origin := Vector2.ZERO
	var par := get_parent() as Control
	if par != null:
		origin = par.position + position
	var pos := Vector2(r.get_center().x - big.x * 0.5, r.end.y - big.y)
	var fr: Rect2 = FRAME_RECT.grow(-HOVER_EDGE_PX)
	pos.x = clampf(pos.x + origin.x, fr.position.x, fr.end.x - big.x) - origin.x
	pos.y = clampf(pos.y + origin.y, fr.position.y, fr.end.y - big.y) - origin.y
	return Rect2(pos, big)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(index)
		accept_event()


func _draw() -> void:
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	var top: float = 0.0 if is_picked else PICK_LIFT_PX
	var r := Rect2(Vector2(0, top), Vector2(CARD_PX, CARD_PX))
	if is_hovered:
		var e: Rect2 = hover_rect(r)
		draw_set_transform(e.position - r.position * HOVER_SCALE, 0.0, Vector2(HOVER_SCALE, HOVER_SCALE))
	if is_lifted():
		var sh := rounded_rect_poly(Rect2(r.position + SHADOW_OFFSET, r.size), CORNER_PX)
		draw_colored_polygon(sh, Color(FwKit.BLACK, SHADOW_ALPHA))
	if face != null:
		if is_hovered:   # the baked face is transparent: a plate keeps the cards behind it from showing through
			var pl := StyleBoxFlat.new()
			pl.bg_color = Color(String(wv["plate"]))
			pl.set_corner_radius_all(int(CORNER_PX))
			draw_style_box(pl, r)
		draw_texture_rect(face, r, false)
	else:
		_draw_placeholder(r, wv)
	var mono: Font = FwKit.font_for("IBM Plex Mono", 700)
	draw_string(mono, r.position + Vector2(6, -4 + KEY_FS), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS, Color(String(wv["dim"])))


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
