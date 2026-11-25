class_name BHoverPen
extends RefCounted
## PTC1 (CY4, NR2, NR3): the grease pen's hover mark. A hand loop round the thing under the mouse, its word written beside the loop
## and a pen arrow from the word to the loop. The marks live in one PencilSet pass under the keys `<tag>_loop`, `<tag>_word`,
## `<tag>_arrow`, so an unhover (`clear`) wipes only that pen and every other mark of the set stays. View only.

## The key prefix of the hover pen in its set.
const TAG := "hover"


## Lays the hover pen of `word` round `centre` (host px) with loop radii `radii`, in `bounds` (the frame the word stays inside),
## into `pen` as one pass: `keep` is every other mark's key the set holds (they are laid again by `begin`/`end`: pass the keys so
## a caller with other marks can lay its own first; an empty list means the hover is the set's only owner).
static func lay(pen: PencilSet, tag: String, word: String, centre: Vector2, radii: Vector2, bounds: Rect2, ink: GreasePencilMark.Ink, loop: bool = true) -> void:
	var look: DefaceLook = DefaceLook.shared()
	var r2 := Vector2(radii.x + look.hover_loop_pad_px, radii.y + look.hover_loop_pad_px)
	if loop:  # PTN1 NR19: a street room is already outlined as a rectangle: its hover is the word and the arrow only
		pen.circle("%s_loop" % tag, centre, r2, ink, look.hover_seed)
	var sz: Vector2 = PencilSet.word_size(word, look.hover_word_step)
	var geo: Dictionary = layout(centre, r2, sz, bounds, look)
	pen.word("%s_word" % tag, word, geo["word_at"], look.hover_word_step, ink)
	var tip: Vector2 = geo["tip"]
	var from: Vector2 = geo["from"]
	var ctrl: Vector2 = (from + tip) * 0.5 + (tip - from).orthogonal() * look.hover_bend
	var curve := PackedVector2Array()
	var steps: int = 10
	for i in steps + 1:
		var t: float = float(i) / float(steps)
		curve.append(from.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t))
	var hd: Vector2 = (tip - curve[curve.size() - 2]).normalized()
	var head := PackedVector2Array([tip - hd * look.hover_head_px + hd.orthogonal() * look.hover_head_px * 0.6, tip,
		tip - hd * look.hover_head_px - hd.orthogonal() * look.hover_head_px * 0.6])
	pen.stroke("%s_arrow" % tag, [curve, head] as Array[PackedVector2Array], ink, PencilSet.AUTO, 0.0, false, look.hover_seed)


## Where the word and the arrow stand (pure): the word's centre `word_at` (right of the loop, left when the right edge of
## `bounds` leaves no room, then above), the arrow's `from` (beside the word, facing the loop) and `tip` (on the loop's edge).
static func layout(centre: Vector2, radii: Vector2, size: Vector2, bounds: Rect2, look: DefaceLook) -> Dictionary:
	var edge: float = look.hover_edge_px
	var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var pick: Vector2 = Vector2.RIGHT
	var at: Vector2 = centre
	for d in dirs:
		var c: Vector2 = centre + Vector2(d.x * (radii.x + look.hover_gap_px + size.x * 0.5), d.y * (radii.y + look.hover_gap_px + size.y * 0.5))
		var box := Rect2(c - size * 0.5, size)
		pick = d
		at = c
		if bounds.grow(-edge).encloses(box):
			break
	if not bounds.grow(-edge).encloses(Rect2(at - size * 0.5, size)):
		var lo: Vector2 = bounds.position + size * 0.5 + Vector2(edge, edge)
		var hi: Vector2 = bounds.end - size * 0.5 - Vector2(edge, edge)
		at = Vector2(clampf(at.x, lo.x, maxf(lo.x, hi.x)), clampf(at.y, lo.y, maxf(lo.y, hi.y)))
	# the arrow leaves the word's near side and ends on the loop's edge toward the word
	var from: Vector2 = at - Vector2(pick.x * (size.x * 0.5 + 4.0), pick.y * (size.y * 0.5 + 4.0))
	var to_word: Vector2 = (from - centre)
	var u: Vector2 = to_word.normalized() if to_word.length() > 0.001 else Vector2.RIGHT
	var edge_pt: Vector2 = centre + Vector2(u.x * radii.x, u.y * radii.y)
	var tip: Vector2 = edge_pt + u * 3.0
	return {"word_at": at, "from": from, "tip": tip, "dir": pick}


## Wipes the hover pen's marks off `pen` (a pass that lays none of them; every other key stays: the caller lays those in the
## same pass through `keep_all`). Used when the set holds only the hover.
static func clear(pen: PencilSet) -> void:
	if pen == null or not is_instance_valid(pen):
		return
	pen.begin()
	pen.end()
