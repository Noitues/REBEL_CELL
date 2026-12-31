extends GutTest
## Spike 8b (cohesion sweep 4): the netrun-3D overlay's hovered room outline never runs over a sticker. A pick sticker
## that overhangs its small room's top edge was struck through by the hover outline (the pencil draws above every
## sticker), which read as garbled, doubled text while hovering. The outline now breaks under every sticker, and a
## re-lay leaves one sticker per tag.

var marks: NetrunN3dMarks = null


func before_each() -> void:
	marks = NetrunN3dMarks.new()
	marks.size = Vector2(1280, 720)
	add_child_autofree(marks)


func _pick(room: Rect2) -> Dictionary:
	return {"kind": "pick", "number": 1, "text": "ELITE ROUTER", "side": "inside", "pad": 6.0, "min_k": 0.8,
		"tilt": -3.5, "cut_px": 4.0, "room": room, "at": room.position}


func _outline_marks() -> Array[GreasePencilMark]:
	var out: Array[GreasePencilMark] = []
	for n in marks.get_tree().get_nodes_in_group(GreasePencilMark.GROUP):
		if marks.pen.is_ancestor_of(n):
			out.append(n as GreasePencilMark)
	return out


func test_clip_out_cuts_a_line_round_a_hole() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(100, 0)])
	var pieces: Array[PackedVector2Array] = NetrunN3dMarks.clip_out(pts, [Rect2(40, -5, 20, 10)] as Array[Rect2])
	assert_eq(pieces.size(), 2, "one line, one hole: two runs")
	for pc: PackedVector2Array in pieces:
		for q: Vector2 in pc:
			assert_false(Rect2(40, -5, 20, 10).has_point(q), "no point inside the hole")
	assert_eq(NetrunN3dMarks.clip_out(pts, [] as Array[Rect2]).size(), 1, "no hole: the line whole")


func test_hover_outline_breaks_under_an_overhanging_sticker() -> void:
	# a room smaller than the sticker: the sticker overhangs the room's top edge, where the outline runs
	var room := Rect2(400, 300, 150, 60)
	var outlines: Array = [{"state": "next", "rect": room}]
	for i in 3:  # the hover loop lays the marks again every frame
		marks.lay([], outlines, [_pick(room)], Rect2(Vector2.ZERO, marks.size))
		await wait_frames(2)
	var live: Array[Control] = []
	for c in marks.stickers:
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			live.append(c)
	assert_eq(live.size(), 1, "one sticker for one tag after re-lays")
	var picks: int = 0
	for ch in marks.get_children():
		if String(ch.name).begins_with("PickSticker") and not ch.is_queued_for_deletion():
			picks += 1
	assert_eq(picks, 1, "no stacked pick stickers")
	var srs: Array[Rect2] = marks.sticker_rects()
	assert_eq(srs.size(), 1, "the sticker has a rect")
	assert_true(srs[0].intersects(room.grow(GreasePencilMark.stroke_width())), "the sticker sits on the room's edge (the case)")
	var oms: Array[GreasePencilMark] = _outline_marks()
	assert_gt(oms.size(), 0, "the hovered room keeps its outline")
	var xf: Transform2D = marks.get_global_transform()
	var hit: int = 0
	for m in oms:
		for r: Rect2 in m.segment_rects():
			for s: Rect2 in srs:
				var sg := Rect2(xf * s.position, s.size)
				if r.intersects(sg.grow(-1.0)):
					hit += 1
	assert_eq(hit, 0, "no outline segment runs over the sticker")


func test_stickers_for_rooms_above_the_frame_stay_on_screen() -> void:
	# spike 8b (seed 11 close view): upper-floor rooms project above the frame (y -229 px) and past its right edge; a
	# tag anchored on one is clamped into the sticker safe rect, never clipped by the screen's top
	var screen := Rect2(Vector2.ZERO, marks.size)
	var above := Rect2(723, -229, 176, 116)
	var off_right := Rect2(1426, -229, 176, 116)
	var tags: Array = [_pick(above), {"kind": "vault", "text": "THE VAULT", "side": "edge", "pad": 6.0, "room": off_right,
		"at": off_right.position}]
	marks.lay([], [], tags, screen)
	await wait_frames(2)
	var srs: Array[Rect2] = marks.sticker_rects()
	assert_eq(srs.size(), 2, "both tags placed")
	for r: Rect2 in srs:
		assert_true(screen.encloses(r), "sticker %s inside the screen %s" % [str(r), str(screen)])
