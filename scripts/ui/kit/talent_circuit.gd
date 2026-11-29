class_name TalentCircuit
extends Control
## PNA1 NB6: an operative's talents as a pen-drawn circuit on a notebook page (designer reference nb_ref_6): a chip (a hub) per
## group, colored traces running from its pins in 45-degree bends to the talents' labels, a highlighter swipe behind the taken
## ones. A taken talent's trace is lit (a glow and a bright core, the label filled); one not taken yet is a thin gray pencil
## line to an outlined label. A label's rule text is its tip; the mouse on a label sends `leaf_hovered`. View only.
## Look: NotebookLook (Notebook pieces group).

## The mouse is on leaf `leaf` (its text and rule); `rect` is the label in this control's px.
signal leaf_hovered(leaf: Dictionary, rect: Rect2)

## The hub chip's size (px), its pin spacing, the label's width share of the control, its height, the first bend's distance out
## from the hub, the bend's step per pin, and the group's gap.
const HUB := Vector2(104.0, 92.0)
## PCW1: the BENCH tag sticker on a leaf (font px, padding, ink border).
const BENCH_PX := 13
const BENCH_PAD := Vector2(4.0, 2.0)
const BENCH_BORDER := 1.5
const PIN_GAP := 14.0
const LABEL_W := 0.36
const LABEL_H := 30.0
const BEND_OUT := 22.0
const BEND_STEP := 7.0
const GROUP_GAP := 18.0
const PIN_LEN := 9.0
const FILL_A := 0.9
## The pen's joints: the cut length of a run (px) and how far a joint may stray (px).
const WOBBLE_STEP := 14.0
const WOBBLE := 1.6
const SHADOW_A := 0.2
const UNTAKEN_A := 0.55

var look: NotebookLook = NotebookLook.shared()
## The groups: [{"name": hub word, "ink": index into the look's cover inks, "leaves": [{"text": label, "tip": rule, "taken": bool}]}].
var groups: Array = []
var _rects: Array[Rect2] = []


## Sets the groups and lays the labels' hit areas.
func setup(p_groups: Array) -> TalentCircuit:
	groups = p_groups
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lay()
	return self


## The label rectangles (px in this control), in order over all groups' leaves.
func leaf_rects() -> Array[Rect2]:
	return _rects


## The height one group wants (px): its leaves stacked, at least the hub.
func _band(g: Dictionary) -> float:
	var n: int = (g["leaves"] as Array).size()
	return maxf(HUB.y, float(n) * (LABEL_H + 6.0))


## The group's band tops and heights, stacked from the top and centred in this control's height when there is room.
func _bands() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var total: float = 0.0
	for g in groups:
		total += _band(g)
	total += GROUP_GAP * maxf(0.0, float(groups.size() - 1))
	var y: float = maxf(0.0, (size.y - total) * 0.5)
	for g in groups:
		var h: float = _band(g)
		out.append(Rect2(0.0, y, size.x, h))
		y += h + GROUP_GAP
	return out


func _lay() -> void:
	for ch in get_children():
		ch.queue_free()
	_rects.clear()
	var bands: Array[Rect2] = _bands()
	var lx: float = size.x * (1.0 - LABEL_W)
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var leaves: Array = g["leaves"]
		var b: Rect2 = bands[gi]
		var step: float = b.size.y / maxf(1.0, float(leaves.size()))
		for j in leaves.size():
			var leaf: Dictionary = leaves[j]
			var r := Rect2(Vector2(lx, b.position.y + step * (j + 0.5) - LABEL_H * 0.5), Vector2(size.x * LABEL_W, LABEL_H))
			_rects.append(r)
			var hit := Control.new()
			hit.name = "Leaf_%d_%d" % [gi, j]
			hit.position = r.position
			hit.size = r.size
			hit.mouse_filter = Control.MOUSE_FILTER_STOP
			var rr: Rect2 = r
			hit.mouse_entered.connect(func() -> void: leaf_hovered.emit(leaf, rr))
			add_child(hit)
	queue_redraw()


## A hand-drawn run through `pts`: each leg cut into short pieces, every joint nudged sideways a little (the pen wobbles).
func _wobble(pts: PackedVector2Array, seed: int, amp: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = 0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps: int = maxi(1, int(a.distance_to(b) / WOBBLE_STEP))
		var nrm: Vector2 = (b - a).orthogonal().normalized()
		for k in steps:
			var t: float = float(k) / float(steps)
			out.append(a.lerp(b, t) + nrm * NotebookInk.jitter(seed, n) * amp)
			n += 1
	out.append(pts[pts.size() - 1])
	return out


func _draw() -> void:
	var bands: Array[Rect2] = _bands()
	var inks: Array[Color] = look.cover_inks
	var idx: int = 0
	var hand: Font = Palette.hand()
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var leaves: Array = g["leaves"]
		var b: Rect2 = bands[gi]
		var hub := Rect2(Vector2(size.x * 0.04, b.position.y + (b.size.y - HUB.y) * 0.5), HUB)
		var hub_ink: Color = inks[int(g["ink"]) % inks.size()].darkened(0.1)
		var n: int = leaves.size()
		for j in n:
			var leaf: Dictionary = leaves[j]
			var lr: Rect2 = _rects[idx + j]
			var taken: bool = bool(leaf["taken"])
			var ink: Color = inks[(j + gi) % inks.size()].darkened(0.1)
			var seed: int = (gi * 17 + j) * 31
			var pin_y: float = hub.get_center().y + (float(j) - float(n - 1) * 0.5) * PIN_GAP
			var p0 := Vector2(hub.end.x + PIN_LEN, pin_y)
			var mid_x: float = hub.end.x + BEND_OUT + BEND_STEP * absf(float(j) - float(n - 1) * 0.5)
			var dy: float = lr.get_center().y - pin_y
			var p1 := Vector2(mid_x, pin_y)
			var p2 := Vector2(mid_x + absf(dy), lr.get_center().y)
			var p3 := Vector2(lr.position.x - 4.0, lr.get_center().y)
			if p2.x > p3.x:
				p2.x = p3.x
			var pts := PackedVector2Array([Vector2(hub.end.x, pin_y), p0, p1, p2, p3])
			if taken:
				# the highlighter swipe under the label, then the trace drawn twice, as a pen goes over a line it means
				draw_rect(Rect2(lr.position + Vector2(-2.0, 3.0), lr.size - Vector2(0.0, 6.0)), look.highlight_inks[(gi + j) % look.highlight_inks.size()])
				draw_polyline(_wobble(pts, seed, WOBBLE), ink, look.trace_px, true)
				draw_polyline(_wobble(pts, seed + 7, WOBBLE), Color(ink, 0.6), look.trace_px * 0.6, true)
			else:
				draw_polyline(_wobble(pts, seed, WOBBLE * 0.6), Color(look.grey_pen, UNTAKEN_A), 1.3, true)
			var px: int = 15
			var txt: String = String(leaf["text"])
			while hand.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > lr.size.x - 8.0 and px > 8:
				px -= 1
			var tw: float = hand.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(hand, Vector2(lr.position.x + 4.0, lr.get_center().y + px * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 6.0, px,
				NotebookPieces.PEN if taken else look.grey_pen)
			if taken:
				NotebookInk.underline(self, lr.position.x + 4.0, lr.position.x + 4.0 + tw, lr.get_center().y + px * 0.6, ink, look.mark_px * 0.8, seed, look)
			if bool(leaf.get("bench", false)):
				# PCW1: the BENCH tag sticker on the leaf's top right corner (yellow paper, ink border, the word)
				var bw: String = tr("BENCH")
				var bs: Vector2 = Palette.display().get_string_size(bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX) + BENCH_PAD * 2.0
				var br := Rect2(Vector2(lr.end.x - bs.x * 0.7, lr.position.y - bs.y * 0.6), bs)
				draw_rect(br, NotebookPieces.PEN)
				draw_rect(br.grow(-BENCH_BORDER), Palette.CRT_AMBER)
				draw_string(Palette.display(), Vector2(br.position.x + BENCH_PAD.x, br.end.y - BENCH_PAD.y - 1.0), bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX, NotebookPieces.PEN)
		# the hub: a pen-drawn chip (a box in a box, pins down both sides), its name written inside
		var hseed: int = gi * 101 + 3
		NotebookInk.hand_box(self, hub, hub_ink, look.trace_px, hseed, look)
		NotebookInk.hand_box(self, hub.grow(-9.0), Color(hub_ink, 0.6), look.mark_px * 0.7, hseed + 1, look)
		for k in 6:
			var yy: float = hub.position.y + hub.size.y * (float(k) + 0.5) / 6.0
			NotebookInk.stroke(self, Vector2(hub.position.x - PIN_LEN * 0.8, yy), Vector2(hub.position.x, yy), hub_ink, look.mark_px, hseed + k, look)
			NotebookInk.stroke(self, Vector2(hub.end.x, yy), Vector2(hub.end.x + PIN_LEN * 0.6, yy), hub_ink, look.mark_px, hseed + k + 9, look)
		var name_px: int = 14
		var nm: String = String(g["name"])
		while Palette.marker().get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x > hub.size.x - 24.0 and name_px > 8:
			name_px -= 1
		draw_string(Palette.marker(), Vector2(hub.position.x + 12.0, hub.get_center().y + name_px * 0.36), nm, HORIZONTAL_ALIGNMENT_LEFT,
			hub.size.x - 20.0, name_px, NotebookPieces.PEN)
		# pen doodles in the gaps: a resistor and a capacitor along a stub, a ground mark
		var dy0: float = b.position.y + b.size.y + GROUP_GAP * 0.5
		var zig := PackedVector2Array()
		for z in 9:
			zig.append(Vector2(hub.position.x + 8.0 + z * 8.0, dy0 + (4.0 if z % 2 == 0 else -4.0)))
		draw_polyline(zig, Color(look.grey_pen, 0.8), 1.4, true)
		draw_line(Vector2(hub.position.x + 90.0, dy0 - 6.0), Vector2(hub.position.x + 90.0, dy0 + 6.0), Color(look.grey_pen, 0.8), 1.4, true)
		draw_line(Vector2(hub.position.x + 96.0, dy0 - 6.0), Vector2(hub.position.x + 96.0, dy0 + 6.0), Color(look.grey_pen, 0.8), 1.4, true)
		idx += n
