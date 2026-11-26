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
const PIN_GAP := 14.0
const LABEL_W := 0.36
const LABEL_H := 30.0
const BEND_OUT := 22.0
const BEND_STEP := 7.0
const GROUP_GAP := 18.0
const PIN_LEN := 9.0
const FILL_A := 0.9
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


func _draw() -> void:
	var bands: Array[Rect2] = _bands()
	var inks: Array[Color] = look.cover_inks
	var idx: int = 0
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var leaves: Array = g["leaves"]
		var b: Rect2 = bands[gi]
		var hub := Rect2(Vector2(size.x * 0.04, b.position.y + (b.size.y - HUB.y) * 0.5), HUB)
		var hub_ink: Color = inks[int(g["ink"]) % inks.size()]
		var n: int = leaves.size()
		var any_taken: bool = false
		for lf in leaves:
			any_taken = any_taken or bool(lf["taken"])
		# the highlighter swipe behind the taken talents
		if any_taken:
			var top: float = INF
			var bot: float = -INF
			for j in n:
				if bool(leaves[j]["taken"]):
					top = minf(top, _rects[idx + j].position.y)
					bot = maxf(bot, _rects[idx + j].end.y)
			draw_rect(Rect2(size.x * (1.0 - LABEL_W) - 10.0, top - 4.0, size.x * LABEL_W + 18.0, bot - top + 8.0), look.highlight_inks[0])
		for j in n:
			var leaf: Dictionary = leaves[j]
			var lr: Rect2 = _rects[idx + j]
			var taken: bool = bool(leaf["taken"])
			var ink: Color = inks[(j + gi) % inks.size()]
			var pin_y: float = hub.get_center().y + (float(j) - float(n - 1) * 0.5) * PIN_GAP
			var p0 := Vector2(hub.end.x + PIN_LEN, pin_y)
			var mid_x: float = hub.end.x + BEND_OUT + BEND_STEP * absf(float(j) - float(n - 1) * 0.5)
			var dy: float = lr.get_center().y - pin_y
			var p1 := Vector2(mid_x, pin_y)
			var p2 := Vector2(mid_x + absf(dy), lr.get_center().y)
			var p3 := Vector2(lr.position.x, lr.get_center().y)
			if p2.x > p3.x:
				p2.x = p3.x
			var pts := PackedVector2Array([Vector2(hub.end.x, pin_y), p0, p1, p2, p3])
			if taken:
				draw_polyline(pts, Color(ink, 0.28), look.trace_glow_px, true)
				draw_polyline(pts, ink, look.trace_px, true)
			else:
				draw_polyline(pts, Color(look.grey_pen, UNTAKEN_A), 1.4, true)
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(3)
			if taken:
				box.bg_color = Color(ink, FILL_A)
				box.set_border_width_all(2)
				box.border_color = look.pen
			else:
				box.bg_color = Color(look.paper, 0.0)
				box.set_border_width_all(1)
				box.border_color = Color(look.grey_pen, UNTAKEN_A)
			draw_style_box(box, lr)
			var px: int = 13
			var f: Font = Palette.mono()
			var txt: String = String(leaf["text"])
			var tw: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			while tw > lr.size.x - 10.0 and px > 8:
				px -= 1
				tw = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(f, Vector2(lr.position.x + 6.0, lr.get_center().y + px * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 8.0, px,
				look.pen if taken else look.grey_pen)
		# the hub chip: a body with pins down both long edges and its name
		draw_rect(Rect2(hub.position + Vector2(2.0, 3.0), hub.size), Color(Palette.SHADOW, SHADOW_A))
		draw_rect(hub, Color(hub_ink, 0.35))
		draw_rect(hub, look.pen, false, 2.0)
		for k in 6:
			var yy: float = hub.position.y + hub.size.y * (float(k) + 0.5) / 6.0
			draw_line(Vector2(hub.position.x - PIN_LEN * 0.6, yy), Vector2(hub.position.x, yy), look.pen, 1.6)
		var name_px: int = 14
		var nm: String = String(g["name"])
		while Palette.marker().get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x > hub.size.x - 10.0 and name_px > 8:
			name_px -= 1
		draw_string(Palette.marker(), Vector2(hub.position.x + 6.0, hub.get_center().y + name_px * 0.36), nm, HORIZONTAL_ALIGNMENT_LEFT,
			hub.size.x - 8.0, name_px, look.pen)
		idx += n
