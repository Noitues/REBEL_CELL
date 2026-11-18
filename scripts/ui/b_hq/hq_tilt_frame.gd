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
## - Halo, Glow, Circuit, Bits: the B8b board (A-202: the concept's own generator, HqBoard, at the panel's real size,
##   seeded by its id): the traces, pads and vias, their glow near the wires' entries (`set_entries`) and the bits on
##   the traces nearest the entries, lit by hq_panel_board.gdshader as the concept composes them; none of it inside the
##   row bands grown from the real laid-out content (`refresh_mask`), with a soft dark halo under the content (no
##   plates);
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
## The board, with the concept's numbers (b8_parts draw_panel8, B9 r2; px of its 1920 frame, scaled by
## HqBoard.KIT_SCALE): a trace's width, an end pad's radius and ring, a via's and a start dot's radius; the glow's width;
## the entries' reach; the row bands' growth (72 x 22) and soft edge (8); the halo's growth (14 x 8) and soft edge (10);
## how far a trace's start may sit from an entry to carry bits (120) and its least length (40), the most bit streams
## (7), their speeds and gaps (ACT_BITS), the bit's tail and head (30, 9) and their widths; the most bands and entries.
const B_TRACE_PX := 1.5
const B_PAD_R := 2.4
const B_PAD_W := 1.1
const B_VIA_R := 1.5
const B_DOT_R := 1.4
const B_GLOW_PX := 6.0
const B_ENTRY_R := 170.0
const B_BAND_GROW := Vector2(72.0, 22.0)
const B_BAND_SOFT := 8.0
const B_HALO_GROW := Vector2(14.0, 8.0)
const B_HALO_SOFT := 10.0
const B_LIVE_REACH := 120.0
const B_LIVE_LEN := 40.0
const B_STREAMS := 7
const B_BITS: Array[Vector2] = [Vector2(120, 80), Vector2(135, 90), Vector2(150, 100), Vector2(180, 120)]
const B_TAIL := 30.0
const B_HEAD := 9.0
const B_TAIL_GLOW_PX := 7.0
const B_TAIL_PX := 2.6
const B_HEAD_GLOW_PX := 11.0
const B_HEAD_PX := 4.2
const B_TAIL_GLOW_A := 0.51
const B_TAIL_A := 0.67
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
## The panel's id (its board's seed: HqBoard.SEEDS).
var panel_id: String = ""
## The bits' clock (s) and whether it runs (false under reduce effects / reduce motion).
var clock: float = 0.0
var moving: bool = true
var _box := StyleBoxEmpty.new()
var _halo: Control = null
var _glow: Control = null
var _circuit: Control = null
var _bits: Control = null
var _holo: Control = null
var _halo_mat := ShaderMaterial.new()
var _glow_mat := ShaderMaterial.new()
var _board_mat := ShaderMaterial.new()
var _bits_mat := ShaderMaterial.new()
var _holo_mat := ShaderMaterial.new()
var _paths: Array = []
var _paths_key: String = ""
var _live: Array = []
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
	for m in [_halo_mat, _glow_mat, _board_mat, _bits_mat]:
		(m as ShaderMaterial).shader = BOARD
	_holo_mat.shader = HOLO
	_halo = _layer("Halo", _halo_mat, _draw_ground)
	_glow = _layer("Glow", _glow_mat, _draw_glow)
	_circuit = _layer("Circuit", _board_mat, _draw_board)
	_bits = _layer("Bits", _bits_mat, _draw_bits)
	_holo = _layer("Holo", _holo_mat, _draw_ground)
	_holo.visible = false
	moving = not (Settings.reduce_effects or Settings.reduce_motion)
	set_colours(p_edge)
	sort_children.connect(func() -> void: refresh_mask.call_deferred())
	# ANIM-R6 D7: the hologram's short fade completes with any press another helper takes.
	MotionSkip.register_passive(self)


func _layer(nm: String, mat: ShaderMaterial, drawer: Callable) -> Control:
	var c := Control.new()
	c.name = nm
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = mat
	c.draw.connect(drawer.bind(c))
	add_child(c)
	return c


## The frame's ground (the halo's and the hologram's polygon).
func _draw_ground(c: Control) -> void:
	var pts := PackedVector2Array()
	for v in outline():
		pts.append(v - c.position)
	if pts.size() >= 3:
		c.draw_colored_polygon(pts, Palette.NO_TINT)


## The board's traces, inside the frame's inner rail (HqBoard: the concept's router at this panel's size).
func board_paths() -> Array:
	var key: String = "%s|%s|%s" % [panel_id, str(size), str(int(tilt))]
	if key == _paths_key:
		return _paths
	_paths_key = key
	_paths = []
	var inner: Array = Geometry2D.offset_polygon(outline(), -RAIL_IN)
	if inner.is_empty() or size.x <= 0.0:
		return _paths
	for pl in HqBoard.paths(Rect2(Vector2.ZERO, size), panel_id):
		var ok: bool = true
		for v in pl[0] as PackedVector2Array:
			ok = ok and Geometry2D.is_point_in_polygon(v, inner[0])
		if ok:
			_paths.append(pl)
	_pick_live()
	return _paths


func _draw_board(c: Control) -> void:
	var k: float = HqBoard.KIT_SCALE
	for pl in board_paths():
		var pts := PackedVector2Array()
		for v in pl[0] as PackedVector2Array:
			pts.append(v - c.position)
		c.draw_polyline(pts, edge, B_TRACE_PX * k, true)
		var e: Vector2 = pts[pts.size() - 1]
		if bool(pl[1]):
			c.draw_arc(e, B_PAD_R * k, 0.0, TAU, 12, edge, B_PAD_W * k, true)
		else:
			c.draw_circle(e, B_VIA_R * k, edge)
		c.draw_circle(pts[0], B_DOT_R * k, edge)


func _draw_glow(c: Control) -> void:
	for pl in board_paths():
		var pts := PackedVector2Array()
		for v in pl[0] as PackedVector2Array:
			pts.append(v - c.position)
		c.draw_polyline(pts, edge, B_GLOW_PX * HqBoard.KIT_SCALE, true)


## The concept's live traces: the B_STREAMS nearest the entries (their start within B_LIVE_REACH, at least B_LIVE_LEN
## long), each with a stream, alternating out and in.
func _pick_live() -> void:
	_live = []
	var k: float = HqBoard.KIT_SCALE
	var near: Array = []
	for pl in _paths:
		var pts: PackedVector2Array = pl[0]
		var dj: float = INF
		for e in _entries:
			dj = minf(dj, pts[0].distance_to(e))
		if dj < B_LIVE_REACH * k and _len(pts) > B_LIVE_LEN * k:
			near.append([dj, pts])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(B_STREAMS, near.size()):
		var sp: Vector2 = B_BITS[i % B_BITS.size()] * k
		# the concept's phase: a fixed draw per stream (a hash here, never an RNG stream)
		var ph: float = fposmod(sin(float(i * 7 + 3) * 12.9898) * 43758.5453, 1.0) * sp.y
		_live.append({"pts": near[i][1], "dir": 1.0 if i % 2 == 0 else -1.0, "spd": sp.x, "gap": sp.y, "ph": ph})


func _draw_bits(c: Control) -> void:
	var k: float = HqBoard.KIT_SCALE
	for st in _live:
		var pts := PackedVector2Array()
		for v in st["pts"] as PackedVector2Array:
			pts.append(v - c.position)
		var tot: float = _len(pts)
		var sp: float = fposmod(float(st["ph"]) + float(st["spd"]) * clock, float(st["gap"]))
		while sp < tot:
			var at: float = sp if float(st["dir"]) > 0.0 else tot - sp
			var back: float = -float(st["dir"])
			var tail := PackedVector2Array([_point(pts, at), _point(pts, clampf(at + back * B_TAIL * k, 0.0, tot))])
			var head := PackedVector2Array([_point(pts, at), _point(pts, clampf(at + back * B_HEAD * k, 0.0, tot))])
			c.draw_polyline(tail, Color(edge, B_TAIL_GLOW_A), B_TAIL_GLOW_PX * k, true)
			c.draw_polyline(tail, Color(edge, B_TAIL_A), B_TAIL_PX * k, true)
			c.draw_polyline(head, edge, B_HEAD_GLOW_PX * k, true)
			c.draw_polyline(head, Palette.PAPER, B_HEAD_PX * k, true)
			sp += float(st["gap"])


static func _len(pts: PackedVector2Array) -> float:
	var t: float = 0.0
	for i in range(1, pts.size()):
		t += pts[i - 1].distance_to(pts[i])
	return t


static func _point(pts: PackedVector2Array, d: float) -> Vector2:
	var t: float = 0.0
	for i in range(1, pts.size()):
		var seg: float = pts[i - 1].distance_to(pts[i])
		if d <= t + seg:
			return pts[i - 1].lerp(pts[i], 0.0 if seg <= 0.0 else (d - t) / seg)
		t += seg
	return pts[pts.size() - 1]


func _process(delta: float) -> void:
	if moving and not _live.is_empty() and is_visible_in_tree():
		clock += delta
		_bits.queue_redraw()
	# a focus that left without a new owner (released) lets the panel go
	if focused:
		var fo: Control = get_viewport().gui_get_focus_owner() if get_viewport() != null else null
		if fo == null or not is_ancestor_of(fo):
			focused = false
			_apply_hot()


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
	var k: float = HqBoard.KIT_SCALE
	var modes: Array = [[_halo_mat, 0], [_board_mat, 1], [_glow_mat, 2], [_bits_mat, 3]]
	for mm in modes:
		var m: ShaderMaterial = mm[0]
		m.set_shader_parameter(&"mode", int(mm[1]))
		m.set_shader_parameter(&"col_halo", Palette.NET_BG_OUTER)
		m.set_shader_parameter(&"entry_r", B_ENTRY_R * k)
		m.set_shader_parameter(&"band_grow", B_BAND_GROW * k)
		m.set_shader_parameter(&"band_soft", B_BAND_SOFT * k)
		m.set_shader_parameter(&"halo_grow", B_HALO_GROW * k)
		m.set_shader_parameter(&"halo_soft", B_HALO_SOFT * k)
	for c in [_glow, _circuit, _bits]:
		(c as Control).queue_redraw()
	_holo_mat.set_shader_parameter(&"tint_top", BHqLook.cyan())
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
	_entries = pts.duplicate()
	var n: int = pts.size()
	while pts.size() < MAX_ENTRIES:
		pts.append(Vector2.ZERO)
	for m in [_halo_mat, _glow_mat, _board_mat, _bits_mat]:
		(m as ShaderMaterial).set_shader_parameter(&"entry_n", n)
		(m as ShaderMaterial).set_shader_parameter(&"entries", pts)
	_paths_key = ""
	for c in [_glow, _circuit, _bits]:
		(c as Control).queue_redraw()


## Call Down: the panel's id (its board's seed); the board redraws.
func set_board(p_id: String) -> void:
	panel_id = p_id
	_paths_key = ""
	for c in [_glow, _circuit, _bits]:
		(c as Control).queue_redraw()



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
	var ref: float = BHqLook.cyan().get_luminance()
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
	for c in _layers():
		(c as Control).queue_redraw()
	refresh_mask.call_deferred()


func _layers() -> Array:
	return [_halo, _glow, _circuit, _bits, _holo]


## Re-reads the real laid-out content's rects (every label, button, plate, sticker and tile) into the board's masks;
## the shader grows them into the concept's row bands and halo (a row's items join into one band). After a layout.
func refresh_mask() -> void:
	if not is_inside_tree():
		return
	var to_me: Transform2D = get_global_transform().affine_inverse()
	var bands: Array[Rect2] = []
	for c in get_children():
		if c in _layers():
			continue
		_collect(c, to_me, bands)
	var arr := PackedVector4Array()
	for r in bands:
		if arr.size() >= MAX_BANDS:
			break
		arr.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	_bands = arr.duplicate()
	var n: int = arr.size()
	while arr.size() < MAX_BANDS:
		arr.append(Vector4.ZERO)
	var mats: Array = [[_halo_mat, _halo], [_glow_mat, _glow], [_board_mat, _circuit], [_bits_mat, _bits], [_holo_mat, _holo]]
	for mc in mats:
		var m: ShaderMaterial = mc[0]
		m.set_shader_parameter(&"origin", (mc[1] as Control).position)
		if m != _holo_mat:
			m.set_shader_parameter(&"rects", arr)
			m.set_shader_parameter(&"rect_n", n)



## The board's bands now (x0, y0, x1, y1 in this frame). Read by the tests.
func bands() -> PackedVector4Array:
	return _bands


func _collect(n: Node, to_me: Transform2D, out: Array[Rect2], inside: Rect2 = Rect2()) -> void:
	var c := n as Control
	if c == null or not c.visible or c.size.x <= 0.0 or c.size.y <= 0.0:
		return
	var g: Rect2 = c.get_global_rect()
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
	if leaf and not (inside.has_area() and inside.grow(0.5).encloses(g)):
		out.append(Rect2(to_me * g.position, g.size * to_me.get_scale()))
	if leaf and not (c is BaseButton):
		return
	# a button's content may stand out of its rect (a wrapped line, a pill): those parts are content too
	for k in c.get_children():
		_collect(k, to_me, out, g if c is BaseButton else inside)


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


## MotionSkip (ANIM-R6 D7): whether the hologram's fade in or out is running.
func motion_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## MotionSkip (ANIM-R6 D7): the hologram at its end state at once.
func complete_motion() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_set_hot(1.0 if hovered or focused else 0.0)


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
