class_name SelectionLoop
extends RefCounted
## CO2 batch 1 (pencil: one wax pencil for state outlines, STYLE_GUIDE 5.6): the ONE selection mark on a notebook page
## and on the shop's deck roll is a grease pencil hand loop (the kit's GreasePencilMark: opaque wax, edge nibbles, a
## hand loop with its overrun, written on when it first shows) round the picked thing, in plan ink, lifted over the
## host's later siblings so no UI covers it (PencilLint). It replaced the acid glow halo (a glow plate, not pencil).
## Seeded by the caller (a card key's hash), so the same pick draws the same loop. The mark is the host's own child
## (added at once, freed with the host). View only.

## The loop's node name on its host.
const NODE := &"SelectionLoop"


## Shows (`on`) or removes the loop round `rect` (host-local px) on `host`, seeded by `seed`. The loop's radii are the
## rect's half size grown by the notebook look's `halo_pad`.
static func show(host: CanvasItem, rect: Rect2, seed: int, on: bool) -> void:
	if not on:
		_drop(host)
		return
	show_strokes(host, strokes(rect, seed), seed)


## Shows `loop` (host-local strokes, e.g. `text_strokes`) as the host's one selection loop, replacing any old one; fitted
## inside the nearest clipping ancestor like `show`.
static func show_strokes(host: CanvasItem, loop: Array[PackedVector2Array], seed: int) -> void:
	_drop(host)
	var m := GreasePencilMark.new()
	m.name = NODE
	m.ink = GreasePencilMark.Ink.PLAN
	m.seed = seed
	m.z_index = PencilSet.LIFT_Z
	host.add_child(m)
	for st in fit(loop, _clip_rect(host), GreasePencilMark.stroke_width()):
		m.add_stroke(st)


static func _drop(host: CanvasItem) -> void:
	var old: Node = host.get_node_or_null(NodePath(String(NODE)))
	if old != null:
		host.remove_child(old)
		old.queue_free()


## CO2 (a sticker at a scrolled roll's edge): `loop` pulled in so its strokes (grown by the wax `width`) stay inside `clip`
## (host-local; an empty rect = no clip): scaled about its own centre to fit, then moved inside. Unchanged when it fits.
static func fit(loop: Array[PackedVector2Array], clip: Rect2, width: float) -> Array[PackedVector2Array]:
	if not clip.has_area() or loop.is_empty():
		return loop
	var all := PackedVector2Array()
	for st in loop:
		all.append_array(st)
	var b: Rect2 = PencilShapes.bounds(all)
	if clip.encloses(b.grow(width)):
		return loop
	clip = clip.grow(-width)  # the points' room: the wax spreads `width` past them
	if not clip.has_area():
		return loop
	var c: Vector2 = b.get_center()
	var k: float = minf(1.0, minf(clip.size.x / maxf(b.size.x, 1.0), clip.size.y / maxf(b.size.y, 1.0)))
	var nb := Rect2(c - b.size * k * 0.5, b.size * k)
	var shift := Vector2(maxf(0.0, clip.position.x - nb.position.x) - maxf(0.0, nb.end.x - clip.end.x),
		maxf(0.0, clip.position.y - nb.position.y) - maxf(0.0, nb.end.y - clip.end.y))
	var out: Array[PackedVector2Array] = []
	for st in loop:
		var p := PackedVector2Array()
		for v in st:
			p.append(c + (v - c) * k + shift)
		out.append(p)
	return out


## The nearest clipping ancestor's rect in `host`'s local space (empty when nothing clips it).
static func _clip_rect(host: CanvasItem) -> Rect2:
	if not host.is_inside_tree():
		return Rect2()
	var n: Node = host.get_parent()
	while n != null:
		var c := n as Control
		if c != null and c.clip_contents:
			return host.get_global_transform().affine_inverse() * c.get_global_rect()
		n = n.get_parent()
	return Rect2()


## CO2 batch 2 (a terminal page's choice is a whole tall column): the column's title line in `target`'s space, i.e. the
## union of its direct Label / Panel children on the first label's line (the number circle and the title words), so the
## loop rings the chosen title and never runs over the column's body or a neighbour's text. Only for a choice column (a
## flat Button with no text of its own); an empty rect otherwise (the loop then rings the whole target).
static func title_box(target: Control) -> Rect2:
	var b := target as Button
	if b == null or not b.flat or b.text != "":
		return Rect2()
	var first: Label = null
	for c in target.get_children():
		var l := c as Label
		if l != null and l.visible and (first == null or l.position.y < first.position.y):
			first = l
	if first == null:
		return Rect2()
	var line_end: float = first.position.y + first.get_minimum_size().y
	var out := Rect2()
	for c in target.get_children():
		var k := c as Control
		if k == null or not k.visible or not (k is Label or k is Panel) or k.position.y >= line_end:
			continue
		var r := Rect2(k.position, k.size if k is Panel else k.get_minimum_size())
		out = r if not out.has_area() else out.merge(r)
	return out


## CO2 batch 2: the loop round a text box `box` (host-local px), its radii from `text_radii` with the look's `halo_pad`.
static func text_strokes(box: Rect2, seed: int) -> Array[PackedVector2Array]:
	return HandMarks.loop_strokes(box.get_center(), text_radii(box.size, NotebookLook.shared().halo_pad), seed)


## The radii of an ellipse round a `size` box: the long axis is the half size plus `pad`, the short axis grows until the
## box's corners sit inside, so no stroke crosses the words.
static func text_radii(size: Vector2, pad: float) -> Vector2:
	var h: Vector2 = size * 0.5
	var long_x: bool = h.x >= h.y
	var lng: float = h.x if long_x else h.y
	var short: float = h.y if long_x else h.x
	var a: float = lng + pad
	var u: float = lng / a
	var b: float = maxf(short + pad, short / sqrt(maxf(1.0 - u * u, 0.01)))
	return Vector2(a, b) if long_x else Vector2(b, a)


## The loop on `host`, or null.
static func of(host: Node) -> GreasePencilMark:
	return host.get_node_or_null(NodePath(String(NODE))) as GreasePencilMark


## The loop's strokes round `rect` (one hand loop with its overlap and tail).
static func strokes(rect: Rect2, seed: int) -> Array[PackedVector2Array]:
	var pad: float = NotebookLook.shared().halo_pad
	var radii: Vector2 = rect.size * 0.5 + Vector2.ONE * pad
	return HandMarks.loop_strokes(rect.get_center(), radii, seed)
