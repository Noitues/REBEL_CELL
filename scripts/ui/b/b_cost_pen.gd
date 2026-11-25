class_name BCostPen
extends Control
## PTS1 RW13 / PTO1 PN1: a sticker never changes face, so its cost is not printed on it: it is the number alone, big, in
## cobalt grease pen (DefaceLook.cost_pen_color / cost_pen_step), no circle, over the sticker's corner. One pen number per
## sticker, laid once on the kit's wax. View only.

const NODE_NAME := "CostPen"


## PTK2 CR1: a credit price as the pen writes it: "$" in front, "$0" when free (never the word FREE).
static func credit_text(price: int) -> String:
	return "%s%d" % [DefaceLook.shared().credit_prefix, maxi(0, price)]


## Adds `text` centred on `at` (host px) over `host`; replaces an earlier one. The default ink is the cobalt RAM number (PTO1);
## a credit price passes Ink.CREDIT (red, `credit_text`). `radius` is kept for the callers' sake and unused (no circle).
static func attach(host: Control, text: String, at: Vector2, _radius: float = 0.0, ink: GreasePencilMark.Ink = GreasePencilMark.Ink.COST) -> BCostPen:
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
	pen.word("n", text, Vector2.ZERO, look.cost_pen_step, ink)
	pen.end()
	return c
