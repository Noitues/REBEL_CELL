class_name HqTiltFrame
extends PanelContainer
## HQ B5 (critic alts/hq_cyber alt_B5 "Core Stage", PORT NOTES B5: the counter-skew method): a holo-terminal whose frame
## is a tilted quad (its far edge drawn toward the core, the vanishing point) and whose content is flat. The frame is
## drawn here (halo, translucent glass with scanlines, inner glow, edge, the bright chamfer along its head, the floor
## emitter under it); the children are an ordinary flat layout inside the largest axis-aligned rect the quad contains
## (this container's content margins), so every click target is exactly its art. The frame takes no input of its own
## beyond a PanelContainer's (it stops clicks reaching what lies behind it).
##
## HQ B9a2 (alt_B9a2, A-198 / A-200, PORT NOTES B8 / B9): one frame for every HQ panel. The same chamfer (two opposite
## corners cut; a right-hand panel's mirrored), the same edge and inner rail (the MAINFRAME sign's double stroke) in the
## panel's colour at one intensity (a bright colour's edge is matched to the cyan's luminance), the BUILD plates and
## REPAIR flat (Tilt.FLAT / FLAT_MIRROR). Two children sit under the content (`mouse_filter` IGNORE, never above it):
## - Circuit: the B8b board (hq_panel_board.gdshader), dim at rest, brightest near the wires' entries (`set_entries`),
##   cut out from under every line of content with a soft dark band in its place (`refresh_mask`, from the content's
##   own rects; no plates);
## - Holo: the B9b2 hologram (hq_holo.gdshader), only while the panel is hot: under the pointer or holding the
##   keyboard's focus (mouse and keyboard only; the content stays crisp on top). View only: it changes no state.

## Which edge is far: the right one (a left-hand terminal), the left one (a right-hand terminal), or the head (the
## WORKSHOP console, pitched back); FLAT / FLAT_MIRROR: no tilt (the BUILD plates and REPAIR), cut as a left-hand / a
## right-hand panel.
enum Tilt { FAR_RIGHT, FAR_LEFT, FAR_TOP, FLAT, FLAT_MIRROR }

const BOARD := preload("res://shaders/b_hq/hq_panel_board.gdshader")
const HOLO := preload("res://shaders/b_hq/hq_holo.gdshader")

## The far edge keeps this share of its distance to the vanishing point's height (B5: 0.90) and moves in by this share
## of the width (B5: 0.04); the console's head moves in by its own share on each side.
const KEEP := 0.90
const SQUEEZE := 0.04
const PITCH_SQUEEZE := 0.02
## The cut corners (the head's near corner, the foot's far corner) and the content's inset inside the flat rect (px).
const CUT := 14.0
const PAD := 10.0
## The glass: the fill's alpha (B9a2: the place's grid at about 45 % under every panel), the scanlines' pitch (px) and
## alpha.
const FILL_A := 0.8
const SCAN_PITCH := 3.0
const SCAN_A := 0.05
## The inner glow (steps, depth px, alpha), the halo outside (steps, reach px, alpha), the edge's alpha and width, the
## chamfer's lift and width.
const GLOW_STEPS := 5
const GLOW_PX := 10.0
const GLOW_A := 0.14
const HALO_STEPS := 4
const HALO_PX := 14.0
const HALO_A := 0.16
const EDGE_A := 0.9
const EDGE_PX := 2.2
const CHAMFER_LIFT := 0.4
const CHAMFER_PX := 2.0
## B9a2: one intensity for every panel's edge: a colour brighter than the net cyan is stepped down by its luminance's
## ratio to the cyan's, raised to this power (WORKSHOP's yellow reads as loud as the others), never under the floor.
const EDGE_LUMA_POW := 2.0
const EDGE_STEP_MIN := 0.55
## The inner rail (the sign's second stroke): its inset (px), width (px) and alpha.
const RAIL_IN := 6.0
const RAIL_PX := 1.2
const RAIL_A := 0.7
## The floor emitter under the foot: its width (share of the foot), its depth (px), its alpha and rings; how much
## brighter it burns while the panel is hot.
const EMIT_W := 0.6
const EMIT_H := 9.0
const EMIT_A := 0.18
const EMIT_RINGS := 4
const EMIT_STEPS := 28
const EMIT_HOT := 2.2
## The board: its alpha at rest and at an entry (B9a2: dim, up to about 60 % near the wires), how far an entry lights
## it (px), a content band's growth across and up / down (px; B9a2: 72 x 22 of the 1080 frame), its soft edge (px), the
## dark band's alpha, the most bands and entries.
const BOARD_REST_A := 0.11
const BOARD_PEAK_A := 0.72
const BOARD_ENTRY_R := 113.0
const BAND_GROW := Vector2(24.0, 7.0)
const BAND_SOFT := 6.0
const BAND_HALO_A := 0.4
const MAX_BANDS := 64
const MAX_ENTRIES := 6
## The hologram's fade in and out (s); reduce motion snaps it. While hot the halo burns this much brighter.
const HOT_FADE := 0.18
const HALO_HOT := 1.5

var tilt: Tilt = Tilt.FAR_RIGHT
## The vanishing point's height in this frame's own coordinates (the core's centre; set by the stage's layout).
var vp_y: float = 0.0
var fill: Color = Palette.HQ_SLATE
var edge: Color = Palette.DESK_METAL
var rim: Color = Palette.CELL_PINK
## The halo's strength (REPAIR: a subtle pink glow, so the wheel and REPAIR read first).
var glow_k: float = 1.0
## The hologram's strength now (0..1) and whether the pointer / the focus holds the panel.
var hot: float = 0.0
var hovered: bool = false
var focused: bool = false
var _box := StyleBoxEmpty.new()
var _circuit: Control = null
var _holo: Control = null
var _board_mat := ShaderMaterial.new()
var _holo_mat := ShaderMaterial.new()
var _tween: Tween = null
var _entries := PackedVector2Array()
var _bands := PackedVector4Array()


func _init(p_tilt: Tilt = Tilt.FAR_RIGHT, p_fill: Color = Palette.HQ_SLATE, p_edge: Color = Palette.DESK_METAL,
		p_rim: Color = Palette.CELL_PINK) -> void:
	tilt = p_tilt
	fill = p_fill
	edge = p_edge
	rim = p_rim
	add_theme_stylebox_override("panel", _box)
	resized.connect(_refit)
	_board_mat.shader = BOARD
	_holo_mat.shader = HOLO
	_circuit = _layer("Circuit", _board_mat)
	_holo = _layer("Holo", _holo_mat)
	_holo.visible = false
	set_colours(p_edge)
	sort_children.connect(func() -> void: refresh_mask.call_deferred())


func _layer(nm: String, mat: ShaderMaterial) -> Control:
	var c := Control.new()
	c.name = nm
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = mat
	c.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		for v in outline():
			pts.append(v - c.position)
		if pts.size() >= 3:
			c.draw_colored_polygon(pts, Palette.NO_TINT))
	add_child(c)
	return c


func _enter_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and not vp.gui_focus_changed.is_connected(_on_focus):
		vp.gui_focus_changed.connect(_on_focus)


func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.gui_focus_changed.is_connected(_on_focus):
		vp.gui_focus_changed.disconnect(_on_focus)


## Call Down: the panel's colour (its edge, rail, board and hologram beam); the hologram's tint stays cyan to magenta.
func set_colours(p_edge: Color) -> void:
	edge = p_edge
	_board_mat.set_shader_parameter(&"col_board", p_edge)
	_board_mat.set_shader_parameter(&"col_halo", Palette.NET_BG_OUTER)
	_board_mat.set_shader_parameter(&"rest_a", BOARD_REST_A)
	_board_mat.set_shader_parameter(&"peak_a", BOARD_PEAK_A)
	_board_mat.set_shader_parameter(&"entry_r", BOARD_ENTRY_R)
	_board_mat.set_shader_parameter(&"soft", BAND_SOFT)
	_board_mat.set_shader_parameter(&"halo_a", BAND_HALO_A)
	_board_mat.set_shader_parameter(&"board_seed", float(int(tilt)) + p_edge.h)
	_holo_mat.set_shader_parameter(&"tint_top", Palette.NET_CYAN)
	_holo_mat.set_shader_parameter(&"tint_bottom", Palette.CELL_PINK)
	_holo_mat.set_shader_parameter(&"col_beam", p_edge.lerp(Palette.PAPER, 0.3))
	queue_redraw()


## Call Down: the vanishing point's height in this frame's coordinates; the quad and the content rect follow.
func set_vp(y: float) -> void:
	vp_y = y
	_refit()


## Call Down: where the wires enter this panel (this frame's coordinates); the board is brightest there.
func set_entries(points: PackedVector2Array) -> void:
	var pts := PackedVector2Array()
	for i in mini(points.size(), MAX_ENTRIES):
		pts.append(points[i])
	_board_mat.set_shader_parameter(&"entry_n", pts.size())
	while pts.size() < MAX_ENTRIES:
		pts.append(Vector2.ZERO)
	_board_mat.set_shader_parameter(&"entries", pts)
	_entries = pts.slice(0, mini(points.size(), MAX_ENTRIES))



## Where the wires enter (this frame's coordinates). Read by the tests.
func entries() -> PackedVector2Array:
	return _entries


## Whether a right-hand panel's cut (top-right and bottom-left) applies.
func mirrored() -> bool:
	return tilt == Tilt.FAR_LEFT or tilt == Tilt.FLAT_MIRROR


## The tilted quad's four corners, clockwise from the head's left (this frame's coordinates).
func quad() -> PackedVector2Array:
	var w: float = size.x
	var h: float = size.y
	match tilt:
		Tilt.FAR_RIGHT:
			var fx: float = w * (1.0 - SQUEEZE)
			return PackedVector2Array([Vector2.ZERO, Vector2(fx, _far(0.0)), Vector2(fx, _far(h)), Vector2(0.0, h)])
		Tilt.FAR_LEFT:
			var lx: float = w * SQUEEZE
			return PackedVector2Array([Vector2(lx, _far(0.0)), Vector2(w, 0.0), Vector2(w, h), Vector2(lx, _far(h))])
		Tilt.FAR_TOP:
			var s: float = w * PITCH_SQUEEZE
			return PackedVector2Array([Vector2(s, 0.0), Vector2(w - s, 0.0), Vector2(w, h), Vector2(0.0, h)])
	return PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)])


## The largest axis-aligned rect inside the quad (PORT NOTES B5: top = the lower of the head's ends, bottom = the
## higher of the foot's, left / right the near and the far edge), clamped to this frame.
func content_rect() -> Rect2:
	var q: PackedVector2Array = quad()
	var top: float = clampf(maxf(q[0].y, q[1].y), 0.0, size.y)
	var bottom: float = clampf(minf(q[2].y, q[3].y), top, size.y)
	var left: float = maxf(q[0].x, q[3].x)
	var right: float = minf(q[1].x, q[2].x)
	return Rect2(left, top, maxf(0.0, right - left), bottom - top)


## The outline drawn: the quad with its head's near corner and its foot's far corner cut (a right-hand panel's
## mirrored: its head's right corner and its foot's left one).
func outline() -> PackedVector2Array:
	var q: PackedVector2Array = quad()
	var near_head: int = 1 if mirrored() else 0
	var far_foot: int = 3 if mirrored() else 2
	var out := PackedVector2Array()
	for i in 4:
		if i == near_head or i == far_foot:
			var prev: Vector2 = q[(i + 3) % 4]
			var nxt: Vector2 = q[(i + 1) % 4]
			out.append(q[i] + (prev - q[i]).normalized() * CUT)
			out.append(q[i] + (nxt - q[i]).normalized() * CUT)
		else:
			out.append(q[i])
	return out


## The edge's alpha: one intensity for every panel colour (a colour brighter than the cyan steps down).
func edge_alpha() -> float:
	var ref: float = Palette.NET_CYAN.get_luminance()
	var l: float = maxf(edge.get_luminance(), 0.001)
	return EDGE_A * clampf(pow(minf(1.0, ref / l), EDGE_LUMA_POW), EDGE_STEP_MIN, 1.0)


func _far(y: float) -> float:
	return vp_y + (y - vp_y) * KEEP


func _refit() -> void:
	var r: Rect2 = content_rect()
	_box.content_margin_left = r.position.x + PAD
	_box.content_margin_top = r.position.y + PAD
	_box.content_margin_right = maxf(0.0, size.x - r.end.x) + PAD
	_box.content_margin_bottom = maxf(0.0, size.y - r.end.y) + PAD
	_holo_mat.set_shader_parameter(&"box_size", size)
	queue_redraw()
	for c in [_circuit, _holo]:
		(c as Control).queue_redraw()
	refresh_mask.call_deferred()


## Re-reads the content's rects into the board's bands (every label, button, plate, sticker and tile; a row's items
## join into one band through the growth). Called after a layout.
func refresh_mask() -> void:
	if not is_inside_tree():
		return
	var to_me: Transform2D = get_global_transform().affine_inverse()
	var bands: Array[Rect2] = []
	for c in get_children():
		if c == _circuit or c == _holo:
			continue
		_collect(c, to_me, bands)
	var arr := PackedVector4Array()
	for r in bands:
		if arr.size() >= MAX_BANDS:
			break
		var g: Rect2 = r.grow_individual(BAND_GROW.x, BAND_GROW.y, BAND_GROW.x, BAND_GROW.y)
		arr.append(Vector4(g.position.x, g.position.y, g.end.x, g.end.y))
	_bands = arr.duplicate()
	var n: int = arr.size()
	while arr.size() < MAX_BANDS:
		arr.append(Vector4.ZERO)
	_board_mat.set_shader_parameter(&"rects", arr)
	_board_mat.set_shader_parameter(&"rect_n", n)
	_board_mat.set_shader_parameter(&"origin", _circuit.position)
	_holo_mat.set_shader_parameter(&"origin", _holo.position)



## The board's bands now (x0, y0, x1, y1 in this frame). Read by the tests.
func bands() -> PackedVector4Array:
	return _bands


func _collect(n: Node, to_me: Transform2D, out: Array[Rect2]) -> void:
	var c := n as Control
	if c == null or not c.visible or c.size.x <= 0.0 or c.size.y <= 0.0:
		return
	var drawn: bool = c.draw.get_connections().size() > 0
	var leaf: bool = c is BaseButton or c is Range or drawn
	if c is Label:
		leaf = (c as Label).text.strip_edges() != ""
		if not leaf:
			return
	elif c is PanelContainer:
		# a plate, a pill, a tray (a see-through holder is not: its content is)
		leaf = leaf or not (c.get_theme_stylebox(&"panel") is StyleBoxEmpty)
	elif not leaf and not (c is Container):
		# a drawn control (a sticker, the stars, a bar) is content; a bare spacer or mount is not
		leaf = c is TextureRect or c is ColorRect
	if leaf:
		var g: Rect2 = c.get_global_rect()
		out.append(Rect2(to_me * g.position, g.size * to_me.get_scale()))
		return
	for k in c.get_children():
		_collect(k, to_me, out)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not _inside(get_local_mouse_position()):
		_set_hovered(false)


## The pointer's motion against the frame's own outline (it usually sits on a child, whose enter and exit never reach
## the frame; the event's position, not the OS cursor, so a pushed motion counts too). Never consumes the event.
func _input(e: InputEvent) -> void:
	var m := e as InputEventMouseMotion
	if m == null:
		return
	_set_hovered(_inside(get_global_transform_with_canvas().affine_inverse() * m.position))


func _inside(p: Vector2) -> bool:
	return is_visible_in_tree() and Geometry2D.is_point_in_polygon(p, outline())


func _on_focus(c: Control) -> void:
	var on: bool = c != null and is_ancestor_of(c)
	if on != focused:
		focused = on
		_apply_hot()


func _set_hovered(on: bool) -> void:
	if on != hovered:
		hovered = on
		_apply_hot()


func _apply_hot() -> void:
	var to: float = 1.0 if hovered or focused else 0.0
	if _tween != null:
		_tween.kill()
	if Settings.reduce_motion or not is_inside_tree():
		_set_hot(to)
		return
	_tween = create_tween()
	_tween.tween_method(_set_hot, hot, to, HOT_FADE)


func _set_hot(v: float) -> void:
	hot = v
	_holo.visible = v > 0.0
	_holo_mat.set_shader_parameter(&"hot", v)
	queue_redraw()


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var poly: PackedVector2Array = outline()
	var q: PackedVector2Array = quad()
	var ea: float = edge_alpha()
	var gk: float = glow_k * (1.0 + HALO_HOT * hot)
	for i in HALO_STEPS:
		var t: float = float(i + 1) / float(HALO_STEPS)
		for ring in Geometry2D.offset_polygon(poly, HALO_PX * t * maxf(1.0, gk)):
			_closed(ring, Color(edge.lightened(0.3), HALO_A * gk * ea * (1.0 - t)), HALO_PX / float(HALO_STEPS) + 1.0)
	_emitter(q)
	draw_colored_polygon(poly, Color(fill, FILL_A))
	var y: float = SCAN_PITCH
	while y < size.y:
		for seg in Geometry2D.clip_polyline_with_polygon(PackedVector2Array([Vector2(-1.0, y), Vector2(size.x + 1.0, y)]), poly):
			if seg.size() >= 2:
				draw_line(seg[0], seg[seg.size() - 1], Color(Palette.INK, SCAN_A), 1.0)
		y += SCAN_PITCH
	for i in GLOW_STEPS:
		var t: float = float(i + 1) / float(GLOW_STEPS)
		for ring in Geometry2D.offset_polygon(poly, -GLOW_PX * t):
			_closed(ring, Color(edge.lightened(0.2), GLOW_A * ea * (1.0 - t)), GLOW_PX / float(GLOW_STEPS) + 0.5)
	for ring in Geometry2D.offset_polygon(poly, -RAIL_IN):
		_closed(ring, Color(edge, RAIL_A * ea), RAIL_PX)
	_closed(poly, Color(edge, ea), EDGE_PX)
	draw_line(q[0], q[1], Color(edge.lightened(CHAMFER_LIFT), ea), CHAMFER_PX, true)


## The floor emitter: a flat light pool under the foot's middle (brighter while the panel is hot: the beam's base).
func _emitter(q: PackedVector2Array) -> void:
	var mid: Vector2 = (q[2] + q[3]) * 0.5 + Vector2(0.0, EMIT_H * 0.6)
	var rx: float = absf(q[2].x - q[3].x) * EMIT_W * 0.5
	var a: float = EMIT_A * (1.0 + EMIT_HOT * hot)
	for i in EMIT_RINGS:
		var t: float = float(i + 1) / float(EMIT_RINGS)
		var pts := PackedVector2Array()
		for k in EMIT_STEPS:
			var ang: float = TAU * float(k) / float(EMIT_STEPS)
			pts.append(mid + Vector2(cos(ang) * rx * t, sin(ang) * EMIT_H * t))
		draw_colored_polygon(pts, Color(edge.lightened(0.4), a / float(EMIT_RINGS)))


func _closed(pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, col, w, true)
