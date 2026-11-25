class_name BCostPen
extends Control
## PTS1 RW13 / PTO1 PN1: a sticker never changes face, so its cost is not printed on it: it is the number alone, big, in
## cobalt grease pen (DefaceLook.cost_pen_color / cost_pen_step), no circle, over the sticker's corner. One pen number per
## sticker, laid once on the kit's wax. View only.

const NODE_NAME := "CostPen"


## Adds the cobalt `text` centred on `at` (host px) over `host`; replaces an earlier one. `radius` and `ink` are kept for
## the callers' sake and unused (PTO1: no circle, one ink).
static func attach(host: Control, text: String, at: Vector2, _radius: float = 0.0, _ink: GreasePencilMark.Ink = GreasePencilMark.Ink.COST) -> BCostPen:
	var old: Node = host.get_node_or_null(NODE_NAME)
	if old != null:
		host.remove_child(old)
		old.free()
	var c := BCostPen.new()
	c.name = NODE_NAME
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = at
	host.add_child(c)
	var pen: PencilSet = PencilSet.under(c)
	var look: DefaceLook = DefaceLook.shared()
	pen.begin()
	pen.word("n", text, Vector2.ZERO, look.cost_pen_step, GreasePencilMark.Ink.COST)
	pen.end()
	return c
