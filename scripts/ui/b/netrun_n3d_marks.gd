class_name NetrunN3dMarks
extends Control
## N3D spike 2 (A-214, the house UI over the layered 3D netrun): L4, the 2D overlay where every route and tag mark lives.
## No route or tag geometry in the 3D scene. Paths and state outlines are grease pencil on the kit's one wax (PencilSet,
## PencilShapes.hand_route / hand_path, GreasePencilMark inks as NetrunB4Marks.pen_ink: walked lime, next orange, ahead
## white dashed); user-designated tags are stickers from the kit: YOU and the vault on VinylSticker (with the peel's
## lifted corner), the next rooms' picks 1 / 2 on ChoiceSticker plates. Each sticker shows once (A-210), inside
## Fx.sticker_safe_rect, and never over a pencil stroke (PencilLint). Draw only: it never takes a pick and never changes
## state. Points come from the stack's projection (3D stage metres -> overlay px).

var pen: PencilSet = null
var stickers: Array[Control] = []
## PCN1 (CY5 beat 10, NR14 beat 1): the pen's reveal the street view drives. -1: every mark writes itself on (AUTO, as
## before); 0..1: every route and outline traced to this share, from the street's start (left) to its end (right), each mark
## over `pcn1_pen_trace`'s amplitude (a share) of the trace. `pen_wiped`: the share wiped off every mark (the jack-out).
var pen_k: float = -1.0
var pen_wiped: float = 0.0
## PCN1 (CY5 beat 11): false lays the stickers hidden until `slap_stickers` slaps them on.
var stickers_on: bool = true
## The pen's marks in tracing order: [key, start share 0..1 by their leftmost x].
var _order: Array = []


func _init() -> void:
	name = "N3DMarks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pen = PencilSet.new()
	pen.name = "Pen"
	add_child(pen)


## Lays the marks: `routes` [{state, pts: PackedVector2Array (px)}], `outlines` [{state, rect: Rect2 (px)}] (spike 3: the
## hovered room's only), `tags` [{kind: "you" / "pick" / "vault", text, number, at: Vector2 (px, the anchor), side
## (above / left / right / inside / edge), pad}] on a `screen` of this size; `_rooms` the rooms' px rects (reserved).
func lay(routes: Array, outlines: Array, tags: Array, screen: Rect2, _rooms: Array[Rect2] = []) -> void:
	for s in stickers:
		s.queue_free()
	stickers.clear()
	var safe: Rect2 = Fx.sticker_safe_rect(screen)
	for t: Dictionary in tags:
		var c: Control = _sticker(t)
		c.set_meta(&"min_k", float(t.get("min_k", 0.6)))
		c.set_meta(&"room_rect", t.get("room", Rect2()))  # PCN2: the room a sticker names (its dissolve at a room pick)
		c.visible = stickers_on
		add_child(c)
		stickers.append(c)
		_place.call_deferred(c, t["at"] as Vector2, String(t.get("side", "above")), safe, float(t.get("pad", 8.0)),
			t.get("room", Rect2()) as Rect2)
	move_child(pen, -1)  # the pencil draws above every sticker (ART_BIBLE §1.2: no UI covers grease pencil)
	# spike 8b (cohesion sweep 4): the pencil is laid after the stickers are placed, so the hovered room's outline can
	# break where a sticker sits on it (an overhanging pick sticker's text was struck through by the outline drawn over
	# it, which read as garbled, doubled text while hovering)
	_lay_pen.call_deferred(routes, outlines)


## The pencil pass (after the stickers' placement): the routes, then the hovered room's outline with a gap under every
## sticker it would cross.
func _lay_pen(routes: Array, outlines: Array) -> void:
	pen.begin()
	_order.clear()
	var lefts: Dictionary = {}
	var prog: float = PencilSet.AUTO if pen_k < 0.0 and pen_wiped <= 0.0 else 0.0
	var w: float = GreasePencilMark.stroke_width()
	var room_holes: Array[Rect2] = []
	for o0: Dictionary in outlines:
		room_holes.append((o0["rect"] as Rect2).grow(w * 0.8))
	for i in routes.size():
		var r: Dictionary = routes[i]
		var pts: PackedVector2Array = r["pts"]
		if pts.size() < 2:
			continue
		var st: StringName = StringName(String(r["state"]))
		# PNC1 (2.1): a link starts at a room's drawn outline and never crosses a room: cut where it runs inside one
		var pieces_r: Array[PackedVector2Array] = []
		for run_pts: PackedVector2Array in clip_out(pts, room_holes):
			pieces_r.append(PencilShapes.hand_route(run_pts, 11 + i * 7, w))
		if pieces_r.is_empty():
			continue
		pen.stroke("route_%d" % i, pieces_r, ink_of(st), prog, 0.0, NetrunStreetInk.is_dashed(st), 11 + i * 7)
		lefts["route_%d" % i] = _left_of(pts)
	for i in outlines.size():
		var o: Dictionary = outlines[i]
		var rr: Rect2 = (o["rect"] as Rect2).grow(w * 0.8)
		# a hand box: round the opening once and run on past the first corner (the overrun)
		var loop := PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y),
			rr.position, rr.position + Vector2(rr.size.x * 0.18, -w * 0.4)])
		var pieces: Array[PackedVector2Array] = clip_out(PencilShapes.hand_route(loop, 41 + i * 13, w), sticker_rects(w))
		if pieces.is_empty():
			continue
		pen.stroke("outline_%d" % i, pieces, ink_of(StringName(String(o["state"]))), prog, 0.0,
			false, 41 + i * 13)
		lefts["outline_%d" % i] = (o["rect"] as Rect2).position.x
	pen.end()
	_order_marks(lefts)
	_apply_reveal()


static func _left_of(pts: PackedVector2Array) -> float:
	var x: float = INF
	for p: Vector2 in pts:
		x = minf(x, p.x)
	return x


## The marks' tracing order: by their leftmost x (the street runs from its start at the left), ties by key.
func _order_marks(lefts: Dictionary) -> void:
	var keys: Array = lefts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return a < b if is_equal_approx(float(lefts[a]), float(lefts[b])) else float(lefts[a]) < float(lefts[b]))
	var x0: float = INF
	var x1: float = -INF
	for k: String in keys:
		x0 = minf(x0, float(lefts[k]))
		x1 = maxf(x1, float(lefts[k]))
	for k: String in keys:
		_order.append([k, (float(lefts[k]) - x0) / maxf(x1 - x0, 1.0)])


## PCN1: the pen traced to share `k` (-1: back to AUTO, every mark whole) and wiped `wiped`; `show_stickers` false hides the
## stickers (true only lets them show: `slap_stickers` brings them on).
func set_reveal(k: float, wiped: float, show_stickers: bool) -> void:
	pen_k = k
	pen_wiped = wiped
	stickers_on = show_stickers
	if not show_stickers:
		for c in stickers:
			if is_instance_valid(c):
				c.visible = false
	_apply_reveal()


## Mark progress at trace share `k` for a mark starting at share `start`, each mark drawn over `window` of the trace (k 1
## draws every mark whole). Pure.
static func trace_progress(k: float, start: float, window: float) -> float:
	var w: float = clampf(window, 0.01, 1.0)
	return clampf((k - clampf(start, 0.0, 1.0) * (1.0 - w)) / w, 0.0, 1.0)


func _apply_reveal() -> void:
	if pen_k < 0.0 and pen_wiped <= 0.0:
		return
	var win: float = Motion.amplitude(&"pcn1_pen_trace")
	for o: Array in _order:
		var m: GreasePencilMark = pen.mark(String(o[0]))
		if m == null or not is_instance_valid(m):
			continue
		if m.motion_running():
			m.complete_motion()
		m.auto_write = false
		var p: float = 1.0 if pen_k < 0.0 else trace_progress(pen_k, float(o[1]), win)
		m.progress = p
		m.wiped_share = pen_wiped
		m.visible = p > pen_wiped


## PCN1 (CY5 beat 11): the hidden stickers slap on one after another, `stagger` s apart, left to right. Returns the seconds
## until the last has landed (0: shown at once).
func slap_stickers(stagger: float) -> float:
	stickers_on = true
	var live: Array[Control] = []
	for c in stickers:
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			live.append(c)
	live.sort_custom(func(a: Control, b: Control) -> bool: return a.position.x < b.position.x)
	var total: float = 0.0
	for i in live.size():
		var c: Control = live[i]
		var rest: Vector2 = c.scale
		if not (c is VinylSticker) or stagger <= 0.0 or not is_inside_tree():
			_slap_one(c, rest)
			continue
		c.visible = false
		var d: float = stagger * float(i)
		get_tree().create_timer(d).timeout.connect(_slap_one.bind(c, rest))
		total = maxf(total, d + Motion.seconds_live(VinylSticker.SLAP))
	return total


func _slap_one(c: Control, rest: Vector2) -> void:
	if not is_instance_valid(c) or c.is_queued_for_deletion():
		return
	if c is VinylSticker:
		var v := c as VinylSticker
		v.motion_finished.connect(func(_k: StringName) -> void:
			if is_instance_valid(v):
				v.scale = rest, CONNECT_ONE_SHOT)
		v.slap()
	else:
		c.visible = true


## PCN1 (CY5 beat 11 skipped): every sticker on and at rest at once.
func land_stickers() -> void:
	stickers_on = true
	for c in stickers:
		if not is_instance_valid(c):
			continue
		if c is VinylSticker and (c as VinylSticker).motion_running():
			(c as VinylSticker).complete_motion()
		c.visible = true
		c.modulate.a = 1.0


## PCN1 (NR14 beat 1): every sticker peels off. Returns its seconds.
func peel_stickers() -> float:
	var d: float = 0.0
	for c in stickers:
		if is_instance_valid(c) and c.visible and c is VinylSticker:
			d = maxf(d, (c as VinylSticker).peel())
		elif is_instance_valid(c):
			c.visible = false
	return d


## PTN1 NR19: the pen ink of a route / outline state: visited yellow, past (behind us, unreachable) gray, next orange, ahead
## white. Pure.
static func ink_of(st: StringName) -> GreasePencilMark.Ink:
	match st:
		&"visited":
			return GreasePencilMark.Ink.PLAN
		&"past":
			return GreasePencilMark.Ink.GRAY
		&"next":
			return GreasePencilMark.Ink.PLAN_NETRUN
	return GreasePencilMark.Ink.NOTE


## The placed stickers' rects in this overlay's px (their turned and scaled corners' bounds), grown `grow` px.
func sticker_rects(grow: float = 0.0) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in stickers:
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		var xf: Transform2D = c.get_transform()
		var body := Rect2(Vector2.ZERO, c.get_combined_minimum_size().max(c.size))
		if c is VinylSticker and (c as VinylSticker).body_rect.has_area():
			body = (c as VinylSticker).body_rect  # a vinyl's margin round its body is see-through
		var r := Rect2(xf * body.position, Vector2.ZERO)
		for q: Vector2 in [Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)]:
			r = r.expand(xf * q)
		out.append(r.grow(grow))
	return out


## Polyline `pts` cut where it runs inside any of `holes`: the runs outside them (each 2+ points), in order. The line is
## walked in steps of at most `step` px so a cut lands near the hole's edge. Pure.
static func clip_out(pts: PackedVector2Array, holes: Array[Rect2], step: float = 3.0) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var run := PackedVector2Array()
	for i in pts.size():
		var a: Vector2 = pts[i]
		var n: int = 1
		if i > 0:
			n = maxi(int(ceil(pts[i - 1].distance_to(a) / step)), 1)
		for k in n:
			var q: Vector2 = a if i == 0 else pts[i - 1].lerp(a, float(k + 1) / float(n))
			var inside: bool = false
			for h: Rect2 in holes:
				if h.has_point(q):
					inside = true
					break
			if inside:
				if run.size() >= 2:
					out.append(run)
				run = PackedVector2Array()
			else:
				run.append(q)
	if run.size() >= 2:
		out.append(run)
	return out


func _sticker(t: Dictionary) -> Control:
	match String(t["kind"]):
		"pick":
			# PTN1 NR16: the room's word only (no number), black on yellow vinyl, tilted about its centre alternating by number
			var pv := VinylSticker.new()
			pv.name = "PickSticker%d" % int(t["number"])
			pv.text = String(t["text"])
			pv.fill = VinylSticker.Fill.YELLOW
			pv.font_step = int(t.get("step", UiTheme.HEADING))
			pv.seed = int(t.get("seed", 1)) + int(t["number"])
			pv.lifted_corner = VinylSticker.Lift.TOP_RIGHT
			pv.rest_curl = float(t.get("curl", 0.0))  # flat: a peeled corner would cover the last letter
			pv.tilt_deg = float(t.get("tilt", -3.0)) * (1.0 if int(t["number"]) % 2 == 1 else -1.0)
			pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return pv
		_:
			var v := VinylSticker.new()
			v.name = "Sticker_" + String(t["text"]).replace(" ", "_")
			v.text = String(t["text"])
			v.fill = int(t.get("fill", VinylSticker.Fill.YELLOW))
			v.font_step = int(t.get("step", UiTheme.HEADING))
			v.seed = int(t.get("seed", 1))
			v.lifted_corner = int(t.get("corner", VinylSticker.Lift.TOP_RIGHT)) as VinylSticker.Lift
			v.rest_curl = float(t.get("curl", 0.2))
			v.tilt_deg = float(t.get("tilt", -4.0))
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return v


## Puts sticker `c` beside anchor `at` (above it, or left / right) and inside `safe`.
func _place(c: Control, at: Vector2, side: String, safe: Rect2, pad: float = 8.0, room: Rect2 = Rect2()) -> void:
	if not is_instance_valid(c):
		return
	if c.has_meta(&"pick"):
		_fit_pick(c)
	var sz: Vector2 = c.get_combined_minimum_size().max(c.size)
	# a vinyl sticker's rect has a margin round its body: place and clamp the body (what the eye reads as the sticker)
	var bo := Vector2.ZERO
	if c is VinylSticker and (c as VinylSticker).body_rect.has_area():
		bo = (c as VinylSticker).body_rect.position
		sz = (c as VinylSticker).body_rect.size
	var p: Vector2 = at - Vector2(sz.x * 0.5, sz.y)
	# spike 5 (seed 7 clarity): an inside tag stays inside its own room's rect; wider than the room, it shrinks to fit
	# (never below `min_k`), never moving onto the room above
	var k: float = 1.0
	if side == "inside" and room.has_area():
		var fit: float = minf((room.size.x - pad * 2.0) / maxf(sz.x, 1.0), (room.size.y - pad * 2.0) / maxf(sz.y, 1.0))
		k = clampf(fit, float(c.get_meta(&"min_k", 0.6)), 1.0)
		sz *= k
	match side:
		"left":
			p = at - Vector2(sz.x, sz.y * 0.5)
		"right":
			p = at - Vector2(0.0, sz.y * 0.5)
		"inside":
			p = at + Vector2(pad, pad)  # spike 3: on its room (the anchor is the room's top-left), not floating by it
			if room.has_area():
				p.x = clampf(p.x, room.position.x + pad, maxf(room.end.x - pad - sz.x, room.position.x + pad))
				p.y = clampf(p.y, room.position.y + pad, maxf(room.end.y - pad - sz.y, room.position.y + pad))
				if sz.x > room.size.x - pad * 2.0 or sz.y > room.size.y - pad * 2.0:
					# spike 6: still too big at min_k: it overhangs its own room's top edge (centred on the room), never
					# moving onto another room
					p = Vector2(room.get_center().x - sz.x * 0.5, room.position.y - sz.y * 0.5)
		"edge":
			p = at + Vector2(pad, -sz.y * 0.5)  # spike 3: stuck across its room's top edge
	p.x = clampf(p.x, safe.position.x, safe.end.x - sz.x)
	p.y = clampf(p.y, safe.position.y, safe.end.y - sz.y)
	# the control scales about its pivot: offset so the scaled body's top-left lands on p
	c.scale = Vector2(k, k)
	c.position = p - bo * k - c.pivot_offset * (1.0 - k)


## Sizes a pick sticker's holder round its button with the cut edge, the tilt pivot at its centre.
func _fit_pick(holder: Control) -> void:
	var e: float = float(holder.get_meta(&"edge", 4.0))
	var b: Button = null
	var back: Panel = null
	for ch in holder.get_children():
		if ch is Button:
			b = ch as Button
		elif ch is Panel:
			back = ch as Panel
	if b == null:
		return
	var bs: Vector2 = b.get_combined_minimum_size().max(b.size)
	b.position = Vector2(e, e)
	holder.custom_minimum_size = bs + Vector2(e, e) * 2.0
	holder.size = holder.custom_minimum_size
	holder.pivot_offset = holder.size * 0.5
	if back != null:
		back.position = Vector2.ZERO
		back.size = holder.size


## PencilLint over this overlay (no UI rect over a pencil stroke): the violations found.
func lint() -> Array[Dictionary]:
	return PencilLint.violations(self)
