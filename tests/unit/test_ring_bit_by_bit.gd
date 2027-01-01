extends GutTest
## The ring that comes on a room's door is made piece after piece; it is the ring that would have been made at once, and nobody gets half of it.


func _model() -> Dictionary:
	return FwFightController.start(FwFightController.DEFAULT_ENEMY, FwFightController.DEFAULT_SEED, FwFightController.DEFAULT_FAMILY, FwFightController.DEFAULT_MODE, PackedStringArray()).model()


func _told(ring: RingPicture) -> PackedStringArray:
	var out := PackedStringArray([str(ring.size)])
	for n: Node in ring.find_children("*", "CanvasItem", true, false):
		var c := n as CanvasItem
		out.append("%s %s %s %s" % [c.get_class(), c.visible, c.get_global_transform(), c.modulate])
		if c is GreasePencilMark:
			out.append("%.3f" % (c as GreasePencilMark).width())
	return out


func test_it_is_the_ring_that_is_made_at_once() -> void:
	var model := _model()
	var host := Node.new()
	add_child_autofree(host)
	var begun := Engine.get_process_frames()
	var ring := await RingPicture.bit_by_bit(model, "bits", host, func() -> bool: return true)
	assert_gt(Engine.get_process_frames() - begun, 1, "over several pictures")
	assert_eq(ring.get_parent(), host)
	var other := RingPicture.of(model, "once")
	add_child_autofree(other)
	await wait_process_frames(2)
	assert_eq(_told(ring), _told(other))
	assert_eq(str(ring._ring.painted_model()["wedges"]), str(other._ring.painted_model()["wedges"]))


func test_nothing_its_drawing_needs_is_left_to_be_read() -> void:
	var host := Node.new()
	add_child_autofree(host)
	var ring := await RingPicture.bit_by_bit(_model(), "warm", host, func() -> bool: return true)
	for rel in ring._ring._drawn_rels():
		assert_not_null(FwKit.svg_texture(rel), rel)
	assert_gt(ring._ring._drawn_rels().size(), 5)
	assert_false(ring._ring._drawn_rels().has("vector/wheel/warm/backdrop.svg"), "it hangs in a room")


func test_nobody_waits_for_it_any_more() -> void:
	var host := Node.new()
	add_child_autofree(host)
	var ring := await RingPicture.bit_by_bit(_model(), "gone", host, func() -> bool: return false)
	assert_null(ring)
	assert_eq(host.get_child_count(), 0)
