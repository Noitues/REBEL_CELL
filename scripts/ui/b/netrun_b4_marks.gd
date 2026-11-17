class_name NetrunB4Marks
extends Control
## Art lane A (netrun street B4 "Down the wet street", designer pick A-169): the route marks over the real 3D street, drawn in
## screen space from points the street view projects (Camera3D.unproject_position): each room's sticker by state (walked lime
## ring, next orange ring and frame, hovered pink ring and frame, ahead a thin white ring, cut off the grey `past` sticker under
## a hatch), the links (walked lime solid, next orange, the hovered room's onward links pink, ahead white dashes; cut-off links
## omitted), the L1..Ln ticks on the road, the neutral pencil labels (YOU, JACK IN, THE VAULT) and the vault's red loop.
## Colours are NetrunStreetInk's (shared with build's ROUTE KEY); sizes are CityConfig zr_b4_*. Draw only: it never takes a
## pick (mouse ignored) and never changes state. `marks_of` is the pure part (tests).

const LABEL_YOU := "YOU" # TR
const LABEL_JACK_IN := "JACK IN" # TR
const LABEL_VAULT := "THE VAULT" # TR
const TICK_WORD := "L%d" # TR
## The vault loop's hand wobble seed (fixed: the same loop every frame).
const VAULT_SEED := 4242
## Bezier steps per link.
const CURVE_STEPS := 16

var data: Dictionary = {}
## The searchlight's own canvas item: additive, behind the marks.
var _beam_ci: Control = null


func _init() -> void:
	name = "B4Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_beam_ci = Control.new()
	_beam_ci.name = "VaultBeam"
	_beam_ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam_ci.set_anchors_preset(Control.PRESET_FULL_RECT)
	_beam_ci.show_behind_parent = true
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam_ci.material = mat
	_beam_ci.draw.connect(_draw_beam)
	add_child(_beam_ci)


## Shows marks `d` (marks_of's result plus `ticks`: [{p: Vector2, layer: int (1-based)}]); {} clears.
func show_marks(d: Dictionary) -> void:
	data = d
	queue_redraw()
	_beam_ci.queue_redraw()


## The B4 state of room `id` (NetrunStreetInk.STATE_*): walked (the path or where the run stands), hovered (the hovered next
## room), next, ahead (still reachable: `reach` from BStreetStage.reach) or cut. Pure.
static func state_of(s: StreetState, id: int, reach: Dictionary, hover: int) -> StringName:
	var rg: int = BStreetStage.ring(s, id, reach)
	match rg:
		BStreetStage.Ring.YOU, BStreetStage.Ring.WALKED:
			return NetrunStreetInk.STATE_WALKED
		BStreetStage.Ring.NEXT:
			return NetrunStreetInk.STATE_HOVERED if id == hover else NetrunStreetInk.STATE_NEXT
		BStreetStage.Ring.AHEAD:
			return NetrunStreetInk.STATE_AHEAD
	return NetrunStreetInk.STATE_CUT


## The B4 state of the link `a` -> `b` (NetrunStreetInk.STATE_*), or &"" when it is not drawn (cut-off links are omitted):
## walked between two walked rooms, from where the run stands to the hovered option (and on from the hovered room) hovered,
## from where the run stands to another option next, between two reachable rooms ahead. Pure.
static func link_state(s: StreetState, a: int, b: int, reach: Dictionary, hover: int) -> StringName:
	var wa: bool = a == s.pos or s.path.has(a)
	var wb: bool = b == s.pos or s.path.has(b)
	if wa and wb:
		return NetrunStreetInk.STATE_WALKED
	if a == s.pos and reach.has(b) and _is_next(s, b):
		return NetrunStreetInk.STATE_HOVERED if b == hover else NetrunStreetInk.STATE_NEXT
	if hover >= 0 and a == hover and reach.has(b):
		return NetrunStreetInk.STATE_HOVERED
	if reach.has(a) and reach.has(b):
		return NetrunStreetInk.STATE_AHEAD
	return &""


static func _is_next(s: StreetState, id: int) -> bool:
	for n in s.next_nodes():
		if n.id == id:
			return true
	return false


## The marks of street `s` on screen (pure): rooms [{id, rect, state, kind (node type), layer (0-based)}] in id order for
## every room with a rect in `rects` (id -> Rect2), links [{a, b: Vector2 (the rooms' stickers, sticker_at), state}] in draw order (ahead,
## next, walked, hovered: the loudest last), the vault (the last layer's room, its rect), and the label anchors (YOU: where
## the run stands; JACK IN: the first walked room).
static func marks_of(cfg: CityConfig, s: StreetState, rects: Dictionary, hover: int) -> Dictionary:
	var reach: Dictionary = BStreetStage.reach(s)
	var rooms: Array[Dictionary] = []
	var ids: Array = rects.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var n: StreetNodeState = s.node(int(id))
		var r: Rect2 = rects[id]
		if n == null or not r.has_area():
			continue
		rooms.append({"id": int(id), "rect": r, "state": state_of(s, int(id), reach, hover), "kind": n.type,
			"layer": BStreetStage.layer_of(s, int(id))})
	var order: Array[StringName] = [NetrunStreetInk.STATE_AHEAD, NetrunStreetInk.STATE_NEXT, NetrunStreetInk.STATE_WALKED,
		NetrunStreetInk.STATE_HOVERED]
	var by: Dictionary = {}
	for st in order:
		by[st] = []
	for id in ids:
		var n: StreetNodeState = s.node(int(id))
		if n == null:
			continue
		var outs: Array = n.links.duplicate()
		IdSort.sort_ids(outs)
		for l in outs:
			if not rects.has(l):
				continue
			var st: StringName = link_state(s, int(id), int(l), reach, hover)
			if st == &"":
				continue
			(by[st] as Array).append({"a": sticker_at(cfg, rects[id]), "b": sticker_at(cfg, rects[l]), "state": st})
	var links: Array[Dictionary] = []
	for st in order:
		for e: Dictionary in by[st]:
			links.append(e)
	var out: Dictionary = {"rooms": rooms, "links": links}
	if not s.layers.is_empty():
		var last: Array = s.layers[s.layers.size() - 1]
		if last.size() == 1 and rects.has((last[0] as StreetNodeState).id):
			out["vault"] = rects[(last[0] as StreetNodeState).id]
	if s.pos >= 0 and rects.has(s.pos):
		out["you"] = rects[s.pos]
	if not s.path.is_empty() and rects.has(int(s.path[0])) and int(s.path[0]) != s.pos:
		out["jack_in"] = rects[int(s.path[0])]
	return out


## The sticker size (px) for a room rect `r`: zr_b4_sticker_k of its height, clamped to [zr_b4_sticker_min_px,
## zr_b4_sticker_max_px] (the far layers never shrink under the minimum). Pure.
static func sticker_px(cfg: CityConfig, r: Rect2) -> float:
	return clampf(r.size.y * cfg.zr_b4_sticker_k, cfg.zr_b4_sticker_min_px, cfg.zr_b4_sticker_max_px)


## Where room rect `r`'s sticker sits (its centre): over the room's lintel, zr_b4_sticker_lift_px above the rect, so the lit
## room stays in sight under it (B4: stickers on the lintels). Pure.
static func sticker_at(cfg: CityConfig, r: Rect2) -> Vector2:
	return Vector2(r.get_center().x, r.position.y - sticker_px(cfg, r) * 0.5 - cfg.zr_b4_sticker_lift_px)


## The points of the link from `a` to `b`: a quadratic curve bowed up by zr_b4_curve_k of its length. Pure.
static func curve(cfg: CityConfig, a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c: Vector2 = (a + b) * 0.5 + Vector2.UP * a.distance_to(b) * cfg.zr_b4_curve_k
	for i in CURVE_STEPS + 1:
		var t: float = float(i) / float(CURVE_STEPS)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out


## The hatch's segments over `r` (pairs of points): 45-degree lines `gap` px apart, clipped to the rect. Pure.
static func hatch(r: Rect2, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not r.has_area() or gap <= 0.0:
		return out
	var k: float = -r.size.y
	while k < r.size.x:
		# the line x = k + y (rect-local), y over [0, h], x clipped to [0, w]
		var y0: float = maxf(0.0, -k)
		var y1: float = minf(r.size.y, r.size.x - k)
		if y1 > y0:
			out.append(r.position + Vector2(k + y0, y0))
			out.append(r.position + Vector2(k + y1, y1))
		k += gap
	return out


func _draw() -> void:
	if data.is_empty():
		return
	var cfg: CityConfig = CityView3D.CONFIG
	var shadow: Color = NetrunStreetInk.STROKE_SHADOW
	# cut-off rooms: the hatch over the dark room
	for rm: Dictionary in data.get("rooms", []):
		if StringName(rm["state"]) == NetrunStreetInk.STATE_CUT:
			var r: Rect2 = rm["rect"]
			var hs: PackedVector2Array = hatch(r, cfg.zr_b4_hatch_px.x)
			if not hs.is_empty():
				draw_multiline(hs, Color(NetrunStreetInk.CUT_HATCH, NetrunStreetInk.CUT_HATCH_ALPHA), cfg.zr_b4_hatch_px.y)
	# links: under-shadow, then the stroke
	for e: Dictionary in data.get("links", []):
		var st: StringName = e["state"]
		var pts: PackedVector2Array = curve(cfg, e["a"], e["b"])
		var w: float = _stroke_w(cfg, st)
		var col: Color = NetrunStreetInk.color_of(st)
		if NetrunStreetInk.is_dashed(st):
			_dashed(pts, shadow, w + cfg.zr_b4_shadow_px, cfg.zr_b4_dash_px)
			_dashed(pts, col, w, cfg.zr_b4_dash_px)
		else:
			draw_polyline(pts, shadow, w + cfg.zr_b4_shadow_px, true)
			draw_polyline(pts, col, w, true)
	# the road ticks L1..Ln
	var mono: Font = Palette.mono()
	for t: Dictionary in data.get("ticks", []):
		var p: Vector2 = t["p"]
		var h: float = cfg.zr_b4_tick_px.x
		draw_line(p, p - Vector2(0, h), shadow, 4.0)
		draw_line(p, p - Vector2(0, h), NetrunStreetInk.ROAD_TICK, 2.0)
		var word: String = tr(TICK_WORD) % int(t["layer"])
		var fs: int = roundi(cfg.zr_b4_tick_px.y)
		var tw: float = mono.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := Vector2(p.x - tw * 0.5, p.y + fs)
		draw_string_outline(mono, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, shadow)
		draw_string(mono, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NetrunStreetInk.ROAD_TICK)
	# frames on the next and hovered rooms, then the stickers
	for rm: Dictionary in data.get("rooms", []):
		var st: StringName = rm["state"]
		if st == NetrunStreetInk.STATE_NEXT or st == NetrunStreetInk.STATE_HOVERED:
			var r: Rect2 = rm["rect"]
			draw_rect(r, shadow, false, 6.0)
			draw_rect(r, NetrunStreetInk.color_of(st), false, 3.0)
	for rm: Dictionary in data.get("rooms", []):
		_sticker(cfg, rm)
	# the neutral pencil labels and the vault's loop
	var pen: Font = Palette.pencil()
	var lp: int = roundi(cfg.zr_b4_label_px)
	if data.has("vault"):
		var vr: Rect2 = _with_sticker(cfg, data["vault"])
		var rr: float = maxf(vr.size.x, vr.size.y) * 0.5 + cfg.zr_b4_vault_ring_px
		var loop: Array[PackedVector2Array] = RouteOverlay.target_loop(vr.get_center(), rr, VAULT_SEED)
		for pl: PackedVector2Array in loop:
			draw_polyline(pl, shadow, 6.0, true)
			draw_polyline(pl, NetrunStreetInk.LABEL_TARGET, 3.5, true)
		_label(pen, lp, tr(LABEL_VAULT), vr.get_center() + Vector2(0, rr * RouteOverlay.TARGET_SQUASH + lp), NetrunStreetInk.LABEL_TARGET)
	if data.has("you"):
		var yr: Rect2 = data["you"]
		var ys: Vector2 = sticker_at(cfg, yr)
		_label(pen, lp, tr(LABEL_YOU), Vector2(ys.x, ys.y - sticker_px(cfg, yr) * 0.5 - lp * 0.25), NetrunStreetInk.LABEL_WALKED)
	if data.has("jack_in"):
		var jr: Rect2 = data["jack_in"]
		var jw: float = pen.get_string_size(tr(LABEL_JACK_IN), HORIZONTAL_ALIGNMENT_LEFT, -1, lp).x
		_label(pen, lp, tr(LABEL_JACK_IN), Vector2(jr.position.x - jw * 0.5 - cfg.zr_b4_sticker_lift_px * 2.0, jr.end.y), NetrunStreetInk.LABEL_WALKED)


## The vault's searchlight from `bm`.a (the roof) to `bm`.b (its end), zr_b4_beam_w_px.x wide at the roof widening to .y,
## bright at the roof and fading out along and across it (additive, three strips: the hot core and two soft flanks).
func _draw_beam() -> void:
	if data.has("vault"):
		var cfg: CityConfig = CityView3D.CONFIG
		var vr: Rect2 = data["vault"]
		var a: Vector2 = sticker_at(cfg, vr)
		var tl: float = deg_to_rad(cfg.zr_b4_beam_tilt_deg)
		_beam(cfg, {"a": a, "b": a + Vector2(sin(tl), -cos(tl)) * cfg.zr_b4_beam_len_px})


## Room rect `r` grown to hold its sticker (the vault loop goes round both).
static func _with_sticker(cfg: CityConfig, r: Rect2) -> Rect2:
	var px: float = sticker_px(cfg, r)
	return r.merge(Rect2(sticker_at(cfg, r) - Vector2(px, px) * 0.5, Vector2(px, px)))


func _beam(cfg: CityConfig, bm: Dictionary) -> void:
	var a: Vector2 = bm["a"]
	var b: Vector2 = bm["b"]
	var d: Vector2 = b - a
	if d.length() < 1.0:
		return
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	var w0: float = cfg.zr_b4_beam_w_px.x * 0.5
	var w1: float = cfg.zr_b4_beam_w_px.y * 0.5
	var col: Color = cfg.zr_beam_colors[clampi(cfg.zr_b4_beam_col, 0, cfg.zr_beam_colors.size() - 1)]
	var hot := Color(col, cfg.zr_b4_beam_alpha)
	var off := Color(col, 0.0)
	# the flanks: transparent at the edge, the core colour at the centre line, gone at the far end
	for sd: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([a, a + n * w0 * sd, b + n * w1 * sd, b])
		var cols := PackedColorArray([hot, off, off, off])
		_beam_ci.draw_polygon(pts, cols)
	var core := PackedVector2Array([a - n * w0 * 0.3, a + n * w0 * 0.3, b + n * w1 * 0.15, b - n * w1 * 0.15])
	_beam_ci.draw_polygon(core, PackedColorArray([hot, hot, off, off]))


func _stroke_w(cfg: CityConfig, st: StringName) -> float:
	match st:
		NetrunStreetInk.STATE_WALKED:
			return cfg.zr_b4_stroke_px.x
		NetrunStreetInk.STATE_NEXT:
			return cfg.zr_b4_stroke_px.y
		NetrunStreetInk.STATE_HOVERED:
			return cfg.zr_b4_stroke_px.z
	return cfg.zr_b4_stroke_px.w


## A dashed polyline along `pts`: `dash` (x on, y off) px.
func _dashed(pts: PackedVector2Array, col: Color, w: float, dash: Vector2) -> void:
	var on := true
	var left: float = dash.x
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg: float = a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step: float = minf(left, seg - pos)
			var p0: Vector2 = a.lerp(b, pos / seg)
			var p1: Vector2 = a.lerp(b, (pos + step) / seg)
			if on:
				draw_line(p0, p1, col, w, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = dash.x if on else dash.y


## Room `rm`'s sticker by state: the kind's sticker (the grey `past` one when cut off) in a state ring.
func _sticker(cfg: CityConfig, rm: Dictionary) -> void:
	var st: StringName = rm["state"]
	var r: Rect2 = rm["rect"]
	var px: float = sticker_px(cfg, r)
	var c: Vector2 = sticker_at(cfg, r)
	var kind: String = String(rm["kind"])
	if kind == StreetNodeState.T_BOSS:
		kind = StreetNodeState.T_RACK
	var cut: bool = st == NetrunStreetInk.STATE_CUT
	var tex: Texture2D = RouteOverlay.sticker_art(kind, cut)
	var ring_r: float = px * 0.5 + 2.0
	if not cut:
		var rw: float = 2.0 if st == NetrunStreetInk.STATE_AHEAD else 4.0
		draw_circle(c, ring_r + rw, NetrunStreetInk.STROKE_SHADOW)
		draw_arc(c, ring_r, 0.0, TAU, 40, NetrunStreetInk.color_of(st), rw, true)
	if tex != null:
		var a: float = NetrunStreetInk.CUT_HATCH_ALPHA if cut else 1.0
		draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(Palette.NO_TINT, a))


## A pencil word centred on `at` (its baseline), with the dark under-shadow.
func _label(font: Font, fs: int, word: String, at: Vector2, col: Color) -> void:
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - tw * 0.5, at.y)
	draw_string_outline(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, NetrunStreetInk.STROKE_SHADOW)
	draw_string(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
