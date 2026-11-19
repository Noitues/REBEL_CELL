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
	var old: Node = host.get_node_or_null(NodePath(String(NODE)))
	if old != null:
		host.remove_child(old)
		old.queue_free()
	if not on:
		return
	var m := GreasePencilMark.new()
	m.name = NODE
	m.ink = GreasePencilMark.Ink.PLAN
	m.seed = seed
	m.z_index = PencilSet.LIFT_Z
	host.add_child(m)
	for st in strokes(rect, seed):
		m.add_stroke(st)


## The loop on `host`, or null.
static func of(host: Node) -> GreasePencilMark:
	return host.get_node_or_null(NodePath(String(NODE))) as GreasePencilMark


## The loop's strokes round `rect` (one hand loop with its overlap and tail).
static func strokes(rect: Rect2, seed: int) -> Array[PackedVector2Array]:
	var pad: float = NotebookLook.shared().halo_pad
	var radii: Vector2 = rect.size * 0.5 + Vector2.ONE * pad
	return HandMarks.loop_strokes(rect.get_center(), radii, seed)
