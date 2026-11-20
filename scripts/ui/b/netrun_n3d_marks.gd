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
	var w: float = GreasePencilMark.stroke_width()
	for i in routes.size():
		var r: Dictionary = routes[i]
		var pts: PackedVector2Array = r["pts"]
		if pts.size() < 2:
			continue
		var st: StringName = StringName(String(r["state"]))
		pen.stroke("route_%d" % i, [PencilShapes.hand_route(pts, 11 + i * 7, w)] as Array[PackedVector2Array],
			NetrunB4Marks.pen_ink(st), PencilSet.AUTO, 0.0, NetrunStreetInk.is_dashed(st), 11 + i * 7)
	for i in outlines.size():
		var o: Dictionary = outlines[i]
		var rr: Rect2 = (o["rect"] as Rect2).grow(w * 0.8)
		# a hand box: round the opening once and run on past the first corner (the overrun)
		var loop := PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y),
			rr.position, rr.position + Vector2(rr.size.x * 0.18, -w * 0.4)])
		var pieces: Array[PackedVector2Array] = clip_out(PencilShapes.hand_route(loop, 41 + i * 13, w), sticker_rects(w))
		if pieces.is_empty():
			continue
		pen.stroke("outline_%d" % i, pieces, NetrunB4Marks.pen_ink(StringName(String(o["state"]))), PencilSet.AUTO, 0.0,
			false, 41 + i * 13)
	pen.end()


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
			# spike 4: the ChoiceSticker plate on a die-cut backing (the VinylSticker's white cut edge and shadow), tilted
			# about its centre, alternating by number, so it reads as a sticker, not a plate
			var holder := Control.new()
			holder.name = "PickSticker%d" % int(t["number"])
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.set_meta(&"pick", true)
			holder.set_meta(&"edge", float(t.get("cut_px", 4.0)))
			var back := Panel.new()
			back.name = "CutEdge"
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = t.get("cut_col", Palette.PAPER)
			sb.set_corner_radius_all(int(t.get("cut_radius", 7)))
			sb.shadow_color = Palette.SHADOW
			sb.shadow_size = 4
			sb.shadow_offset = Vector2(2.0, 3.0)
			back.add_theme_stylebox_override(&"panel", sb)
			holder.add_child(back)
			var b := Button.new()
			b.name = "Pick%d" % int(t["number"])
			b.text = String(t["text"])
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.theme = ChoiceSticker.theme_for(Settings.text_scale)
			b.theme_type_variation = ChoiceSticker.TYPE
			b.add_child(ChoiceSticker.new(int(t["number"]), Settings.text_scale))
			holder.add_child(b)
			var tl: float = float(t.get("tilt", -3.0)) * (1.0 if int(t["number"]) % 2 == 1 else -1.0)
			holder.rotation = deg_to_rad(tl)
			return holder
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
