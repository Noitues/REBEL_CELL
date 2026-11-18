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
## r3: the acid halo drawn on the die-cut outline (AcidHalo.frame_on hands it here) and its breath (0..1).
var _halo: bool = false
var _pulse: float = 0.0
## The sticker body inside its box (share). Its tilt, border, shadow and lift: NotebookLook's Sticker group (r3).
const BODY_SHARE := 0.8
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


## AcidHalo (r3): this sticker carries the page's one halo on its own outline.
func set_halo(on: bool) -> void:
	_halo = on
	if _paint != null:
		_paint.queue_redraw()


## AcidHalo (r3): the halo's breath (0 at rest, 1 at its peak).
func halo_pulse(p: float) -> void:
	_pulse = p
	if _paint != null:
		_paint.queue_redraw()


## The resting tilt (degrees): the look's, turned by a jitter fixed by the card key (deterministic, no RNG).
func tilt_deg() -> float:
	var nb: NotebookLook = NotebookLook.shared()
	var h: int = absi(k.hash()) % 2001
	return nb.sticker_tilt + nb.sticker_tilt_jitter * (float(h) / 1000.0 - 1.0)


## r4: the bevel's light: the outline's top run (the points above the centre, in order round it), just inside it.
static func _rim(ci: CanvasItem, p: PackedVector2Array, ink: Color) -> void:
	var n: int = p.size()
	var start: int = -1
	for i in n:
		if p[i].y >= 0.0 and p[(i + 1) % n].y < 0.0:
			start = (i + 1) % n
			break
	if start < 0:
		return
	var run := PackedVector2Array()
	var i: int = start
	while p[i].y < 0.0 and run.size() < n:
		run.append(p[i] + Vector2(0, 1.2))
		i = (i + 1) % n
	if run.size() > 1:
		ci.draw_polyline(run, ink, 1.4, true)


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
	var nb: NotebookLook = NotebookLook.shared()
	var lift: float = nb.sticker_lift_px if selected else (nb.sticker_lift_px * 0.4 if _hot else 0.0)
	var body: Vector2 = size * BODY_SHARE
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(d.kind if d != null else ""), body)
	var ci: Control = _paint
	var scale_k: float = clampf(size.x / 180.0, 0.4, 1.0)  # a mini sticker keeps its border in proportion
	var border: float = look.die_cut_for(look.name_px) * nb.sticker_border_k * scale_k
	var outline: Array = Geometry2D.offset_polygon(shape, border, Geometry2D.JOIN_ROUND)
	# r3: the soft shadow the vinyl lays on the paper (it grows and falls away as the sticker lifts)
	var pick_k: float = nb.sticker_pick_scale if selected else 1.0  # r4: the pick reads first
	var turn: float = deg_to_rad(tilt_deg() + (nb.sticker_pick_tilt if selected else 0.0))
	ci.draw_set_transform(size * 0.5, turn, Vector2.ONE * pick_k)
	var sh_off: Vector2 = nb.sticker_shadow_offset * scale_k + Vector2(0, lift * 0.5)
	var n_sh: int = maxi(1, nb.sticker_shadow_passes)
	for i in n_sh:
		var grow: float = (nb.sticker_shadow_blur * scale_k + lift * 0.4) * float(i + 1) / float(n_sh)
		var sc: Color = nb.sticker_shadow
		sc.a *= (1.0 - lift / maxf(1.0, nb.sticker_lift_px) * 0.35) / float(n_sh)
		for p in Geometry2D.offset_polygon(shape, border + grow, Geometry2D.JOIN_ROUND):
			var moved := PackedVector2Array()
			for v in p:
				moved.append(v + sh_off)
			ci.draw_colored_polygon(moved, sc)
	ci.draw_set_transform(size * 0.5 + Vector2(0, -lift), turn, Vector2.ONE * pick_k)
	# r3: the one acid halo on the die-cut outline (a soft glow round it, a crisp core line on it), no box
	if _halo:
		var steps: int = 5
		for i in range(steps, 0, -1):
			var g: float = nb.halo_glow_px * (1.0 + 0.25 * _pulse) * float(i) / float(steps)
			var gc: Color = nb.acid
			gc.a = nb.halo_glow_a * 0.32 * (1.0 - float(i - 1) / float(steps))
			for p in Geometry2D.offset_polygon(shape, border + g, Geometry2D.JOIN_ROUND):
				ci.draw_colored_polygon(p, gc)
	# A2 art: the selected sticker's halo is the page's one AcidHalo (BRewardScreen._dress_notebook), not rings here
	var kc: Color = look.kind_color(d.kind if d != null else "")
	# r4: the vinyl's thickness: the die-cut edge's side showing under it
	var side: Color = look.die_cut.darkened(nb.sticker_side_shade)
	for p in outline:
		for j in range(int(ceil(nb.sticker_thick_px * scale_k)), 0, -1):
			var dn := PackedVector2Array()
			for v in p:
				dn.append(v + Vector2(0, float(j)))
			ci.draw_colored_polygon(dn, side)
	DefaceDraw.die_cut(ci, shape, kc, look, border, false, lift)
	# r4: the bevel's light along the die-cut's top rim
	for p in outline:
		_rim(ci, p, nb.sticker_bevel)
	if _halo:
		for p in outline:
			var ring := PackedVector2Array(p)
			ring.append(p[0])
			ci.draw_polyline(ring, nb.acid, nb.halo_core_px, true)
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
