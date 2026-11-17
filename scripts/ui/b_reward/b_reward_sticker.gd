class_name BRewardSticker
extends Button
## SC5b: a program as the fight hand's die-cut sticker (kind silhouette, pictogram, name, type plate, cost coin) on a
## notebook page: the same DefaceDraw / DefaceLook / CardIcons drawing as the hand, larger. A press selects (the page
## decides); the picked one lifts and carries the page's single halo. The rules text lives beside it on the page.

## The card's content key, its upgrade level and its data (read only).
var k: String = ""
var up: int = 0
var d: BCardData = null
## Selected on the page (lifted, one halo).
var selected: bool = false
var _hot: bool = false
var _paint: Control = null
## The sticker body inside its box (share), its resting tilt (deg), the halo's rings (px each) and alpha.
const BODY_SHARE := 0.8
const TILT := -3.0
const HALO_STEP := 5.0
const HALO_RINGS := 3
const HALO_ALPHA := 0.16
const HALO_ALPHA_STEP := 0.12
## A box narrower than this drops the type plate.
const COMPACT_W := 110.0


## Builds the sticker of card `key` at upgrade `p_up` in a box of `p_size`.
func setup(key: String, p_up: int, data: BCardData, p_size: Vector2) -> BRewardSticker:
	k = key
	up = p_up
	d = data
	size = p_size
	custom_minimum_size = p_size
	flat = true
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_paint = Control.new()
	_paint.name = "Paint"
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.size = p_size
	_paint.draw.connect(_draw_sticker)
	add_child(_paint)
	mouse_entered.connect(func() -> void: _set_hot(true))
	mouse_exited.connect(func() -> void: _set_hot(false))
	return self


## Re-reads `selected` (the page set it) and redraws.
func set_selected(on: bool) -> void:
	selected = on
	if _paint != null:
		_paint.queue_redraw()


func _set_hot(on: bool) -> void:
	_hot = on
	if _paint != null:
		_paint.queue_redraw()


func _name_text() -> String:
	return (TextDb.t(d, "display_name") if d != null else k) + "+".repeat(up)


func _cost_text() -> String:
	if d == null:
		return "?"
	if (d.cost_x and up == 0) or (d.cost_x_up1 and up >= 1):
		return "X"
	return str(d.cost_up1 if up >= 1 and d.cost_up1 > 0 else d.cost)


func _plate_text() -> String:
	if d == null:
		return ""
	if d.kind == "POWER":
		return tr("POWER")
	return (d.archetype_name if d.archetype_name != "" else d.kind).to_upper()


func _draw_sticker() -> void:
	var look: DefaceLook = DefaceLook.shared()
	var lit: bool = selected or _hot
	var lift: float = look.held_lift * 0.5 if lit else 0.0
	var body: Vector2 = size * BODY_SHARE
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(d.kind if d != null else ""), body)
	var ci: Control = _paint
	ci.draw_set_transform(size * 0.5 + Vector2(0, -lift), deg_to_rad(TILT), Vector2.ONE)
	var border: float = look.die_cut_for(look.name_px)
	if selected:
		for i in HALO_RINGS:
			var g: float = border + HALO_STEP * (HALO_RINGS - i)
			for p in Geometry2D.offset_polygon(shape, g, Geometry2D.JOIN_ROUND):
				ci.draw_colored_polygon(p, Color(BRewardLook.LIME, HALO_ALPHA + HALO_ALPHA_STEP * i))
	var kc: Color = look.kind_color(d.kind if d != null else "")
	DefaceDraw.die_cut(ci, shape, kc, look, border, false, lift)
	var icons: CardIconLook = CardIconLook.shared()
	CardIcons.draw(ci, icons, k, body * icons.hand_at, body.y * icons.hand_share, icons.hand_keyline_share, Palette.NO_TINT)
	var disp: Font = Palette.display()
	var nm: String = _name_text()
	var npx: int = look.name_px
	while npx > look.plate_px and disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x > body.x * 0.9:
		npx -= 1
	var nw: float = disp.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x
	var base := Vector2(-nw * 0.5, npx * 0.3)
	ci.draw_string_outline(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, int(look.keyline_px * 3.0), look.keyline)
	ci.draw_string(disp, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, npx, look.die_cut)
	if size.x >= COMPACT_W:
		var plate: String = _plate_text()
		var pw: float = disp.get_string_size(plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px).x + 8.0
		var pr := Rect2(Vector2(-pw * 0.5, npx * 0.45), Vector2(pw, look.plate_px + 4.0))
		var aimed: bool = d != null and TakeoverSession.TARGETED.has(d.target)
		ci.draw_rect(pr, look.plate_aimed if aimed else look.plate_free)
		ci.draw_string(disp, pr.position + Vector2(4, look.plate_px + 1.0), plate, HORIZONTAL_ALIGNMENT_LEFT, -1, look.plate_px,
			look.keyline)
	var dot: Vector2 = -body * 0.5 + Vector2(look.cost_dot_px * 0.4, look.cost_dot_px * 0.4)
	ci.draw_circle(dot, look.cost_dot_px + 2.0, look.die_cut)
	ci.draw_circle(dot, look.cost_dot_px, look.cost_dot)
	var cost: String = _cost_text()
	var cw: float = disp.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, look.name_px - 4).x
	ci.draw_string(disp, dot + Vector2(-cw * 0.5, (look.name_px - 4) * 0.36), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, look.name_px - 4,
		look.keyline)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
