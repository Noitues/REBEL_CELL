extends GutTest
## HQ4 (designer 2026-11-29): the right-hand panel stack (REPAIR, BUILD, DEPOT / VAULT, CITY SERVICES) never overlaps itself: each panel's
## frame (with its halo's reach) stays inside its own stage band and no two cross, at 1920 x 1080 and 1280 x 720. The combo seam is a thin line.

var gs: BCampaignSession = null
var screen: BHqScreen = null


func after_each() -> void:
	BView.free_buried()


func _mount(view: Vector2) -> void:
	gs = BCampaignSession.new_campaign(2)
	gs.move("op:" + gs.cr.op_classes[0])
	gs.move("op:" + gs.cr.op_classes[1])
	gs.move("start")
	screen = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = view
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(gs)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _check(view: Vector2) -> void:
	await _mount(view)
	var rects: Dictionary = {}
	for nm in ["REPAIR", "BUILD", "BUILD_R", "SERVICES"]:
		var f: HqTiltFrame = screen._frame_of(nm)
		assert_not_null(f, "%s has its frame" % nm)
		if f == null:
			return
		var band: Rect2 = (screen._slots[nm] as Control).get_global_rect()
		var fr: Rect2 = f.get_global_rect()
		assert_lte(absf(fr.position.y - band.position.y), 1.0, "%s: frame is its band" % nm)
		rects[nm] = fr
		assert_lte(fr.end.y, screen._body.get_global_rect().end.y + 1.0, "%s: inside the stage at %s" % [nm, str(view)])
	var names: Array = rects.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Rect2 = (rects[names[i]] as Rect2).grow(BHqScreen.STACK_GAP * 0.5)
			var b: Rect2 = (rects[names[j]] as Rect2).grow(BHqScreen.STACK_GAP * 0.5)
			assert_false(a.intersects(b), "%s and %s do not overlap (half the gap each side) at %s: %s %s" % [names[i], names[j], str(view), str(a), str(b)])


func test_right_stack_does_not_overlap_1280() -> void:
	await _check(Vector2(1280, 720))


func test_right_stack_does_not_overlap_1920() -> void:
	await _check(Vector2(1920, 1080))


func test_combo_seam_is_thin() -> void:
	assert_lte(RootDoctrineLayer.SEAM_W, 0.015, "the combo seam is a thin line")


## HQ5 (designer 2026-11-29): the /root wheel is centred on the screen horizontally.
func test_wheel_is_centred_on_the_screen() -> void:
	var r: Rect2 = BHqScreen.STAGE_RECTS["CORE"]
	assert_almost_eq(r.position.x + r.size.x * 0.5, 0.5, 0.001, "the core's centre is the stage's centre")
	var cr: Rect2 = BHqScreen.STAGE_RECTS["CREW"]
	var rp: Rect2 = BHqScreen.STAGE_RECTS["REPAIR"]
	assert_gte(r.position.x, cr.end.x, "the wheel clears the crew panel")
	assert_lte(r.end.x, rp.position.x, "and the right stack")


## For the city's answer: where /root and its wedges stand, what is picked before the move goes, the wheel as a picture.
func test_the_screen_says_where_root_stands_and_what_is_picked() -> void:
	await _mount(Vector2(1280, 720))
	gs.c.doc_runs = 5
	gs.cell_step()
	assert_false(gs.c.doc_offer.is_empty(), "a doctrine waits")
	screen.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var r := screen.root_rect()
	assert_true(Rect2(0, 0, 1280, 720).encloses(r) and r.has_area(), "on the screen: %s" % r)
	var wheel := screen.platter_slot.get_child(0) as HqPlatter
	for w in gs.c.hq_max:
		var mid := screen.wedge_middle(w)
		assert_true(Geometry2D.is_point_in_polygon(mid, screen.wedge_outline(w)), "wedge %d round its middle" % w)
		assert_eq(wheel.wedge_at(wheel.get_global_transform().affine_inverse() * mid), w, "a press there is a press on it")
	screen.refresh()
	assert_eq(screen.root_rect(), r, "while the new page is not laid out yet")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(screen.root_rect(), r, "and after")
	var sent: Array[String] = []
	screen.intent.connect(func(m: String) -> void: sent.append(m))
	var said: Array = []
	screen.picked.connect(func(n: int, w: int, from: Vector2, radius: float) -> void: said.assign([n, w, from, radius, sent.size()]))
	var free := 0
	while gs.c.doc.has(free):
		free += 1
	screen.doc_sel = 1
	screen._on_wedge(free)
	assert_eq(said.slice(0, 2), [1, free])
	assert_true((screen.buttons["doc:pick:1"] as Control).get_global_rect().has_point(said[2]) and float(said[3]) > 0.0, "from the sticker")
	assert_eq(said[4], 0, "said before the move goes")
	assert_eq(sent, ["doc:pick:1@%d" % free] as Array[String])
	var pic := screen.root_picture({free: gs.c.doc_offer[1]})
	screen.add_child(pic)
	assert_eq((pic.get_node("DoctrineLayer") as RootDoctrineLayer).doc, {free: gs.c.doc_offer[1]})
	assert_false(gs.c.doc.has(free), "a picture changes nothing")
	screen.root_visible(false)
	screen.refresh()
	assert_false(screen.platter_slot.visible, "hidden through a redraw")
	screen.root_visible(true)
	assert_true(screen.platter_slot.visible)
