class_name BPenNote
extends Control
## PTR1 ST1: a few words in grease pen laid over a page (the stash box's implant name, its short pen description,
## "UPGRADES!!!", "HEAL UP"): one wax word per line, centred on the node, on the kit's one wax material (PencilSet).
## View only.

## Seeds' base and the line step as a share of the word's step.
const SEED := 41
const LINE_SHARE := 1.25
## A short description wraps at about this many letters a line and holds at most this many lines.
const WRAP_CHARS := 16
const MAX_LINES := 3


## Adds the pen `lines` (each laid centred under the last) over `host`, the first line centred on `at`, each `step` big
## (DefaceLook's pencil steps); returns the node.
static func attach(host: Control, node_name: String, lines: PackedStringArray, at: Vector2, step: int,
		ink: GreasePencilMark.Ink = GreasePencilMark.Ink.PEN) -> BPenNote:
	var old: Node = host.get_node_or_null(node_name)
	if old != null:
		host.remove_child(old)
		old.free()
	var n := BPenNote.new()
	n.name = node_name
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = at
	host.add_child(n)
	var pen: PencilSet = PencilSet.under(n)
	pen.begin()
	for i in lines.size():
		pen.word("l%d" % i, lines[i], Vector2(0, float(i) * float(step) * LINE_SHARE), step, ink, 1.0, PencilSet.AUTO, 0.0,
			-0.03 + 0.02 * float(i % 2))
	pen.end()
	n.set_meta("lines", lines)
	return n


## `text` cut to its first sentence, wrapped on word boundaries into at most MAX_LINES short lines (an ellipsis when cut).
static func short_lines(text: String) -> PackedStringArray:
	var first: String = text.strip_edges().split(".")[0].strip_edges()
	var colon: int = first.find(": ")
	if colon >= 0 and colon < WRAP_CHARS * 2:
		first = first.substr(colon + 2)  # "Regulator: the free-sticker limit is gone" -> the name is already on the line above
	var out := PackedStringArray()
	var cur: String = ""
	var cut: bool = false
	for w in first.split(" ", false):
		if cur != "" and cur.length() + 1 + w.length() > WRAP_CHARS:
			if out.size() + 1 >= MAX_LINES:
				cut = true
				break
			out.append(cur)
			cur = w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		out.append(cur + ("..." if cut else ""))
	return out
