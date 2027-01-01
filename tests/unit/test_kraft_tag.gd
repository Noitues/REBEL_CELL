extends GutTest
## CO2-b6 item 2: the kit's kraft price tag (KraftTag, look KraftTagLook at content/config/kraft_tag_look.tres; the
## house spec's kraft tags for the shop). The look loads from its file; the tag is kraft stock with its hole end's
## corners clipped, the hole and its ring inside the stock and straight under the knot, the price inside the stock
## past the hole, the knot on the control's own rect; it takes no mouse and no focus; SHORT fades it (no red), SOLD
## stamps a box in the price's place (the stock grows to hold it); a seed always hangs it the same way; the drawn object stops growing at the look's cap while
## the price keeps growing.

const SCALES: Array[float] = [1.0, 1.6, 2.0]


func after_each() -> void:
	Settings.set_text_scale(1.0)


func _tag(text: String = "30 CR", seed: int = 3) -> KraftTag:
	var t := KraftTag.new(text, seed)
	add_child_autofree(t)
	return t


func test_the_look_is_the_content_file() -> void:
	assert_true(ResourceLoader.exists(KraftTagLook.PATH), "the look's file")
	var look := KraftTagLook.shared()
	assert_eq(look.resource_path, KraftTagLook.PATH, "loaded from its file")
	assert_true(look.font() != null)


func test_the_tag_is_kraft_stock_with_its_hole_and_price_inside() -> void:
	for scale in SCALES:
		Settings.set_text_scale(scale)
		var t := _tag()
		await wait_physics_frames(1)
		var body := t.body_rect()
		var poly := t.body_polygon()
		assert_eq(poly.size(), 6, "%.1f: a rect with two clipped corners" % scale)
		var ring := (t.look.hole_r + t.look.ring_w) * t.object_scale()
		var hc := t.hole_center()
		assert_almost_eq(hc.x, 0.0, 0.001, "%.1f: the hole hangs straight under the knot" % scale)
		for i in 12:
			var p := hc + Vector2.from_angle(TAU * i / 12.0) * ring
			assert_true(Geometry2D.is_point_in_polygon(p, poly), "%.1f: the ring %s inside the stock" % [scale, p])
		var pr := t.price_rect()
		assert_true(body.encloses(pr), "%.1f: the price %s on the stock %s" % [scale, pr, body])
		assert_gt(pr.position.x, hc.x + ring, "%.1f: the price past the hole" % scale)
		var own := Rect2(Vector2.ZERO, t.size).grow(0.5)
		var tr2 := t.tag_transform()
		assert_true(own.has_point(tr2 * Vector2.ZERO), "%.1f: the knot on the control" % scale)
		for p in poly:
			assert_true(own.has_point(tr2 * p), "%.1f: the turned stock inside the control" % scale)
		t.queue_free()


func test_it_takes_no_mouse_and_no_focus() -> void:
	var t := _tag()
	assert_eq(t.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(t.focus_mode, Control.FOCUS_NONE)


func test_a_seed_always_hangs_the_same_and_within_the_tilt() -> void:
	var a := _tag("30 CR", 7)
	var b := _tag("30 CR", 7)
	assert_eq(a.turn(), b.turn(), "the same seed, the same hang")
	assert_eq(a.size, b.size)
	for s in 20:
		var t := _tag("12", s)
		assert_lte(absf(rad_to_deg(t.turn())), t.look.tilt_deg + 0.001, "seed %d within the tilt" % s)


func test_the_states_fade_or_stamp_and_never_go_red() -> void:
	var t := _tag()
	t.state = KraftTag.State.SHORT
	assert_lt(t.look.short_alpha, 1.0, "out of reach fades the tag")
	t.state = KraftTag.State.SOLD
	await wait_physics_frames(1)
	var src := FileAccess.get_file_as_string("res://scripts/ui/kit/kraft_tag.gd")
	for red in ["KRAFT_RED", "HARM", "CELL_PINK"]:
		assert_false(src.contains(red), "no red on the tag (%s)" % red)
	var sc := t.sold_center()
	assert_true(t.body_rect().has_point(sc), "the SOLD stamp on the stock")
	var room := t.body_rect().end.x - (t.body_rect().position.x + t.look.hole_room * t.object_scale())
	assert_gte(room, t.sold_width(), "the stock holds the stamp's box")


func test_the_object_stops_growing_but_the_price_grows() -> void:
	Settings.set_text_scale(1.0)
	var small := _tag()
	var h1 := small.body_rect().size.y
	var p1 := small.price_px()
	Settings.set_text_scale(2.0)
	var big := _tag()
	assert_eq(big.object_scale(), big.look.scale_max, "the drawn parts stop at the cap")
	assert_gt(big.price_px(), p1, "the price keeps growing (it is words)")
	assert_gt(big.body_rect().size.y, h1, "the stock grows round its price")
