class_name BCostPen
extends Control
## PTS1 RW13: a sticker never changes face, so its cost is not printed on it: it is a number circled in grease pen
## over the sticker's corner (the spot the printed coin held). One pen number per sticker, laid once on the kit's wax.
## View only.

const NODE_NAME := "CostPen"
## Seeds of the loop's hand.
const SEED := 29


## Adds a circled `text` centred on `at` (host px) over `host`; replaces an earlier one. `radius` is the loop's (px).
## `ink`: PEN (black) on paper; a light ink (PLAN) on dark glass.
static func attach(host: Control, text: String, at: Vector2, radius: float, ink: GreasePencilMark.Ink = GreasePencilMark.Ink.PEN) -> BCostPen:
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
	pen.circle("loop", Vector2.ZERO, Vector2(radius, radius * 0.92), ink, SEED)
	pen.word("n", text, Vector2.ZERO, look.pencil_num_step, ink)
	pen.end()
	return c
