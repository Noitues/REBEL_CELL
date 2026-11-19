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
		pen.stroke("outline_%d" % i, [PencilShapes.hand_route(loop, 41 + i * 13, w)] as Array[PackedVector2Array],
			NetrunB4Marks.pen_ink(StringName(String(o["state"]))), PencilSet.AUTO, 0.0, false, 41 + i * 13)
	pen.end()
	for s in stickers:
		s.queue_free()
	stickers.clear()
	var safe: Rect2 = Fx.sticker_safe_rect(screen)
	for t: Dictionary in tags:
		var c: Control = _sticker(t)
		add_child(c)
		stickers.append(c)
		_place.call_deferred(c, t["at"] as Vector2, String(t.get("side", "above")), safe, float(t.get("pad", 8.0)),
			t.get("room", Rect2()) as Rect2)
	move_child(pen, -1)  # the pencil draws above every sticker (ART_BIBLE §1.2: no UI covers grease pencil)


func _sticker(t: Dictionary) -> Control:
	match String(t["kind"]):
		"pick":
			var b := Button.new()
			b.name = "Pick%d" % int(t["number"])
			b.text = String(t["text"])
			b.focus_mode = Control.FOCUS_NONE
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.theme = ChoiceSticker.theme_for(Settings.text_scale)
			b.theme_type_variation = ChoiceSticker.TYPE
			b.add_child(ChoiceSticker.new(int(t["number"]), Settings.text_scale))
			b.rotation = deg_to_rad(float(t.get("tilt", -2.0)))
			return b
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
	var sz: Vector2 = c.get_combined_minimum_size().max(c.size)
	# a vinyl sticker's rect has a margin round its body: place and clamp the body (what the eye reads as the sticker)
	var bo := Vector2.ZERO
	if c is VinylSticker and (c as VinylSticker).body_rect.has_area():
		bo = (c as VinylSticker).body_rect.position
		sz = (c as VinylSticker).body_rect.size
	var p: Vector2 = at - Vector2(sz.x * 0.5, sz.y)
	match side:
		"left":
			p = at - Vector2(sz.x, sz.y * 0.5)
		"right":
			p = at - Vector2(0.0, sz.y * 0.5)
		"inside":
			p = at + Vector2(pad, pad)  # spike 3: on its room (the anchor is the room's top-left), not floating by it
			if room.has_area() and sz.x > room.size.x - pad * 2.0:
				# wider than its room (the overview): just above it, clear of the hovered room's pencil box
				p = Vector2(room.get_center().x - sz.x * 0.5, room.position.y - sz.y - pad)
		"edge":
			p = at + Vector2(pad, -sz.y * 0.5)  # spike 3: stuck across its room's top edge
	p.x = clampf(p.x, safe.position.x, safe.end.x - sz.x)
	p.y = clampf(p.y, safe.position.y, safe.end.y - sz.y)
	c.position = p - bo


## PencilLint over this overlay (no UI rect over a pencil stroke): the violations found.
func lint() -> Array[Dictionary]:
	return PencilLint.violations(self)
