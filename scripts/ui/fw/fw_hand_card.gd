class_name FwHandCard
extends Control
## FWB7: one card in the fight's HAND. A card with kit art shows its baked face (FwCardView.baked_texture); a card without (most of
## the phase-1 set) shows a plain placeholder face: name, cost, readings, on paper with a kind-coloured rim. A click emits `pressed`
## (Signal Up); the card never plays itself. A card that cannot be played this turn fades, only its cost stays; its number key lies under
## it; picked and hovered cards are lifted with a drop shadow and NO outline or rim (designer 2026-12-11, standing rule).
## STFX1: the card wears a StickerFx (art NF43): hover peels a corner, a picked card lifts, a played one slams and dissolves (`play_dissolve`).

signal pressed(index: int)

const CARD_PX := FwHandLayout.CARD_PX
const PICK_LIFT_PX := 22.0
const FADE_SHADER := preload("res://shaders/hand_fade.gdshader")
## The key that plays it, on a cap under the sticker: how far the cap's middle lies under the face, its size, its lettering.
const KEY_DY := -4.0
const KEY_BOX := Vector2(31.0, 28.0)
const KEY_FS := 21
const KEYS := 9
const SHADOW_OFFSET := Vector2(3.0, 6.0)    ## the lift's drop shadow (the stickers' own offset, scaled to the card)
const SHADOW_ALPHA := 0.38
const SHADOW_STEPS := 5                     ## corner segments of the shadow's rounded shape
const RIM_PX := 5.0
const CORNER_PX := 14.0
const NAME_FS := 17
const SMALL_FS := 13
const COST_R := 14.0
## FWB18a: a hovered card is drawn HOVER_SCALE times as large as a card of a short hand, whatever its own size: its bottom edge on the row's, its centre on the card's, clamped inside
## the 1920x1080 frame; the row layout (this control's rect) never changes, and HOVER_Z puts it over its neighbours.
const HOVER_SCALE := 1.2
const HOVER_Z := 20
const HOVER_EDGE_PX := 6.0
const FRAME_RECT := Rect2(0, 0, 1920, 1080)

var index: int = -1
var card_id: String = ""
var display_name: String = ""
var cost: int = 0
var readings: PackedStringArray = PackedStringArray()
var kind: String = ""
## How large its face is here, and how wide (about its middle) it hears the mouse: of two that overlap the nearer one answers.
var px := CARD_PX
var hears := CARD_PX
## Its face is a close one: the cost that stays when it fades stands further in.
var is_close := false
var is_picked: bool = false
var is_playable: bool = true
var face: Texture2D = null
var is_awaited: bool = false        ## its face is still being made: the place stays empty until then, no plate stands in for it
var is_hovered: bool = false
var _key: Control = null
var fx: StickerFx = null            ## STFX1: the peel / lift / slam / dissolve overlay (it draws the card while it has anything to show)


## Sets the card's data; `tex` = its kit face, null for the placeholder.
func setup(p_index: int, p_id: String, p_name: String, p_cost: int, p_kind: String, p_readings: PackedStringArray, p_picked: bool,
		p_playable: bool, tex: Texture2D) -> void:
	index = p_index
	card_id = p_id
	ArchiveLookup.tag(self, ArchiveLookup.STICKERS, p_id)  # a right click looks it up
	display_name = p_name
	cost = p_cost
	kind = p_kind
	readings = p_readings
	is_picked = p_picked
	is_playable = p_playable
	face = tex
	custom_minimum_size = Vector2(px, CARD_PX + PICK_LIFT_PX)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 1.0
	material = _fade_material() if not (is_playable or is_picked) else null
	if _key == null:
		_key = Control.new()
		_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_key.show_behind_parent = true
		_key.draw.connect(_draw_key)
		add_child(_key)
	if fx == null:
		fx = StickerFx.attach(self)
		fx.hides_host = false
		fx.visibility_changed.connect(queue_redraw)
	_sync_fx()
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
	queue_redraw()


func _fade_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FADE_SHADER
	m.set_shader_parameter(&"red", Palette.PENCIL_THREAT)
	m.set_shader_parameter(&"cost_in", FwCardView.COST_IN if is_close else 0.0)
	return m


func _draw_key() -> void:
	if index < 0 or index >= KEYS:
		return
	var r := Rect2(Vector2(px * 0.5, PICK_LIFT_PX + CARD_PX + KEY_DY) - KEY_BOX * 0.5, KEY_BOX)
	_key.draw_rect(r, Palette.INK)
	_key.draw_rect(r.grow(-2.0), Color(String(FwWheelSvg.glyphs()["WV"]["dim"])))
	_key.draw_string(FwKit.font_for("IBM Plex Mono", 700), Vector2(r.position.x, r.get_center().y + KEY_FS * 0.36), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER,
		KEY_BOX.x, KEY_FS, Palette.INK)


## Where its face lies in this control: on the row's foot, lifted while it is picked.
func face_rect() -> Rect2:
	return Rect2(0.0, CARD_PX - px + (0.0 if is_picked else PICK_LIFT_PX), px, px)


func _has_point(p: Vector2) -> bool:
	return absf(p.x - size.x * 0.5) <= hears * 0.5 and p.y >= 0.0 and p.y < size.y


## True when the card is faded: it cannot be played now.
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


## The face that was awaited.
func take_face(tex: Texture2D, close: bool = false) -> void:
	face = tex
	is_close = close
	if is_muted():
		material = _fade_material()
	is_awaited = false
	_sync_fx()
	queue_redraw()


## True when the card shows the placeholder face (no kit art yet).
func is_placeholder() -> bool:
	return face == null


## Sets the hover state (the mouse signals call it); a hovered card draws enlarged above its neighbours.
func set_hovered(on: bool) -> void:
	if on == is_hovered:
		return
	is_hovered = on
	z_index = HOVER_Z if on else 0
	_sync_fx()
	if fx != null:
		if on:
			fx.hover_enter(get_local_mouse_position())
		else:
			fx.hover_exit()
	queue_redraw()


## After the row is rebuilt under a resting mouse: takes the hover if the mouse is over this card.
func sync_hover() -> void:
	set_hovered(is_inside_tree() and _has_point(get_local_mouse_position()))


## STFX1: the fx's art, rect, lift and disabled state follow the card (a card without kit art paints its placeholder into the fx).
func _sync_fx() -> void:
	if fx == null:
		return
	var r := face_rect()
	var e: Rect2 = hover_rect(r) if is_hovered else r
	if face != null:
		fx.set_texture(face, e)
	else:
		fx.set_painter(_paint_placeholder, e, 0.0)
	fx.set_disabled(not (is_playable or is_picked))
	fx.set_lifted(is_picked)


## STFX1: paints the placeholder face into the fx's snapshot (the host's (0, 0) at `origin`).
func _paint_placeholder(ci: CanvasItem, origin: Vector2) -> void:
	var r := face_rect()
	var e: Rect2 = hover_rect(r) if is_hovered else r
	var k := e.size.x / r.size.x
	ci.draw_set_transform(origin + e.position - r.position * k, 0.0, Vector2.ONE * k)
	if not is_awaited:
		_draw_placeholder(r, FwWheelSvg.glyphs()["WV"], ci)


## STFX1: the played card slams and dissolves; `dissolved` is the fx's.
func play_dissolve() -> bool:
	return fx != null and fx.execute()


func _on_mouse_entered() -> void:
	set_hovered(true)


func _on_mouse_exited() -> void:
	set_hovered(false)


## The hovered card's enlarged rect in this control's local space (the unscaled face `r` grown, clamped inside FRAME_RECT).
func hover_rect(r: Rect2) -> Rect2:
	var big := Vector2.ONE * CARD_PX * HOVER_SCALE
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
	var r := face_rect()
	if is_hovered:
		var e: Rect2 = hover_rect(r)
		var k := e.size.x / r.size.x
		draw_set_transform(e.position - r.position * k, 0.0, Vector2.ONE * k)
	var fx_draws: bool = fx != null and fx.visible   # STFX1: the fx draws the card and its shadow while it has anything to show
	if is_awaited:
		return
	if is_lifted() and face == null and not fx_draws:
		var sh := rounded_rect_poly(Rect2(r.position + SHADOW_OFFSET, r.size), CORNER_PX)
		draw_colored_polygon(sh, Color(FwKit.BLACK, SHADOW_ALPHA))
	if face != null:
		if not fx_draws:
			draw_texture_rect(face, r, false)
	elif not fx_draws:
		_draw_placeholder(r, wv)


func _draw_placeholder(r: Rect2, wv: Dictionary, ci: CanvasItem = null) -> void:
	if ci == null:
		ci = self
	var rim: Color = Color(String(wv["you"]))
	match kind:
		"KIND_NOW":
			rim = Color(String(wv["corp"]))
		"KIND_POWER":
			rim = Color(String(wv["bad"]))
	# STFX1 (no outline or rim on a sticker): the kind's colour is a filled band on the plate, not a border.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(String(wv["plate2"]))
	sb.set_corner_radius_all(int(CORNER_PX))
	ci.draw_style_box(sb, r)
	var band := StyleBoxFlat.new()
	band.bg_color = rim
	band.corner_radius_top_left = int(CORNER_PX)
	band.corner_radius_top_right = int(CORNER_PX)
	ci.draw_style_box(band, Rect2(r.position, Vector2(r.size.x, RIM_PX * 2.0)))
	var title: Font = FwKit.font_for("Bungee")
	var mono: Font = FwKit.font_for("IBM Plex Mono", 600)
	var paper := Color(String(wv["paper"]))
	ci.draw_string(title, Vector2(r.position.x, r.get_center().y + NAME_FS * 0.35), display_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			NAME_FS, paper)
	var uniq := PackedStringArray()
	for rd: String in readings:
		if rd != "" and not uniq.has(rd):
			uniq.append(rd)
	var line: String = " ".join(uniq)
	ci.draw_string(mono, Vector2(r.position.x, r.end.y - 18), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, SMALL_FS, Color(String(wv["dim"])))
	var cp := Vector2(r.end.x - COST_R - 8, r.position.y + COST_R + 8)
	ci.draw_circle(cp, COST_R, rim)
	ci.draw_string(mono, cp + Vector2(-COST_R, SMALL_FS * 0.4), str(cost), HORIZONTAL_ALIGNMENT_CENTER, COST_R * 2, SMALL_FS + 2,
			Color(String(wv["ink"])))
