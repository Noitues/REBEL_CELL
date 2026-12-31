extends GutTest
## PNC1 (designer review 2026-11-28): pen links cut at room outlines, the notebook stage's states and its swappable open motion, the
## archive's splayed pages the same size with cells clear of the margin lines, the implant post-it pages, the netrun-complete
## documents' offers and the HQ's right-hand stack (REPAIR, BUILD, DEPOT, CITY SERVICES; no WEAPON ORDER).


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func test_a_pen_link_keeps_only_what_is_between_the_rooms() -> void:
	var a := Rect2(0, 0, 100, 60)
	var b := Rect2(300, 0, 100, 60)
	var mid := Rect2(150, 0, 100, 60)
	var line := PackedVector2Array()
	for i in 31:
		line.append(Vector2(50.0 + 10.0 * i, 30.0))  # from a's middle to b's middle, straight through the room between
	var runs: Array[PackedVector2Array] = NetrunN3dMarks.clip_out(line, [a, b, mid] as Array[Rect2])
	assert_eq(runs.size(), 2, "cut where it would cross the room in between")
	for r in runs:
		for p in r:
			assert_false(a.has_point(p) or b.has_point(p) or mid.has_point(p), "no point of a link lies inside a room")
	assert_almost_eq(runs[0][0].x, 100.0, 3.5, "it starts at the first room's outline")


func test_the_open_motion_ends_open_and_closes_home_without_motion() -> void:
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var content := Control.new()
	content.size = Vector2(500, 300)
	host.add_child(content)
	var cover := ClosedNotebook.new("ROSTER")
	var home := Rect2(Vector2(10, 400), cover.size)
	var park := Rect2(Vector2(150, 200), cover.size)
	var stage := NotebookStage.new()
	host.add_child(stage)
	stage.attach(cover, content, NotebookStage.style_of(&"SLAP_STACK_SHOP"), home, park)
	assert_eq(stage.state, NotebookStage.State.PARKED)
	assert_false(content.visible, "the book is shut")
	assert_eq(stage.style, NotebookOpenMotion.Style.FOLD, "the slap stack folds its cover back")
	assert_eq(NotebookStage.style_of(&"ROSTER"), NotebookOpenMotion.Style.SPLAY, "the roster splays two pages")
	var opened: Array[int] = [0]
	var closed: Array[int] = [0]
	stage.opened.connect(func() -> void: opened[0] += 1)
	stage.closed.connect(func() -> void: closed[0] += 1)
	stage.open()  # headless: the motion is not live, so it ends at once
	assert_eq(stage.state, NotebookStage.State.OPEN)
	assert_eq(opened[0], 1)
	assert_true(content.visible)
	assert_false(cover.visible, "the cover is gone behind the open book")
	assert_eq(cover.position, park.position, "parked where the stage says")
	stage.open()
	assert_eq(opened[0], 1, "an open book is not opened again")
	stage.close()
	assert_eq(stage.state, NotebookStage.State.PARKED)
	assert_eq(closed[0], 1)
	assert_false(content.visible)
	assert_true(cover.visible)
	assert_eq(cover.position, home.position, "back at home")


func test_a_book_parked_at_the_bottom_shows_only_its_top() -> void:
	var r: Rect2 = NotebookStage.bottom_home(Vector2(1280, 720), Vector2(150, 200), 100.0, 54.0)
	assert_eq(r.position.y, 720.0 - 54.0, "only the top peek shows above the edge")
	assert_eq(r.end.y, 720.0 - 54.0 + 200.0, "the rest is below the screen")


func test_the_archive_pages_are_equal_and_clear_of_the_margin_lines() -> void:
	var nb := NotebookBook.new(BDossierScreen.BOOK_H, true)
	add_child_autofree(nb)
	assert_almost_eq(nb.left_page_rect().size.x, nb.right_page_rect().size.x, 0.01, "both splayed pages the same size")
	var look := NotebookLook.shared()
	for left in [true, false]:
		var page: Vector2 = nb.left_page_rect().size
		var span: Vector2 = BDossierScreen.x_span(page, left)
		assert_gt(span.y - span.x, 0.0)
		if left:
			assert_lt(span.y, page.x - look.margin_x - look.margin_gap, "left page: cells end before its margin line")
		else:
			assert_gt(span.x, look.margin_x + look.margin_gap, "right page: cells start after its margin line")


func test_every_sticker_cell_of_a_page_lies_between_the_margin_lines() -> void:
	var g := _session()
	var d := BDossierScreen.new()
	add_child_autofree(d)
	d.setup(g)
	d.show_kind(BDossierScreen.KIND_STICKERS)
	for side in 2:
		var page: Control = d._book.left_page if side == 0 else d._book.right_page
		var span: Vector2 = BDossierScreen.x_span(page.size, side == 0)
		for ch in page.get_children():
			if String(ch.name).begins_with("Entry_"):
				var c := ch as Control
				assert_gte(c.position.x, span.x - 0.5, "%s is right of the left bound" % c.name)
				assert_lte(c.position.x + c.size.x, span.y + 0.5, "%s is left of the right bound" % c.name)
	BView.free_buried()


func test_implant_text_is_split_into_post_it_pages_that_fit() -> void:
	var short: PackedStringArray = NotebookPieces.implant_pages("CHIP\nDraw a card.", 160.0, 80.0, 13)
	assert_eq(short.size(), 1, "a short text is one note")
	var long_text: String = "CHIP\n" + "alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu nu xi omicron pi rho sigma tau upsilon phi chi psi omega alpha beta gamma delta epsilon zeta eta theta iota kappa"
	var pages: PackedStringArray = NotebookPieces.implant_pages(long_text, 120.0, 60.0, 13)
	assert_gt(pages.size(), 1, "a long text needs a stack")
	for pg in pages:
		assert_true(NbPostIt.fits(Palette.hand(), pg, 120.0, 60.0, 13), "every page fits its note")
	assert_true(pages[0].begins_with("CHIP"), "the name is on the first note")
	var joined: String = " ".join(pages).replace("\n", " ")
	assert_true(joined.contains("kappa") and joined.contains("omega"), "no word is lost")


func test_a_post_it_stack_flips_through_its_pages() -> void:
	var pages := PackedStringArray(["one", "two"])
	var stack: Control = NotebookPieces.implant_stack(pages, Vector2(160, 80), 0, 1.0, 13)
	add_child_autofree(stack)
	var flip: Button = stack.find_child("NoteFlip", true, false) as Button
	assert_not_null(flip, "a stack of two has the flip arrow")
	assert_true(flip.text.begins_with("1/2"))
	flip.pressed.emit()
	assert_true(flip.text.begins_with("2/2"), "the top note is up: the second shows")
	assert_eq((stack.find_child("Note_0", true, false) as Control).modulate.a, 0.0, "the first note is lifted away")
	flip.pressed.emit()
	assert_true(flip.text.begins_with("1/2"), "and it starts over")
	var one: Control = NotebookPieces.implant_stack(PackedStringArray(["only"]), Vector2(160, 80), 0, 1.0, 13)
	add_child_autofree(one)
	assert_null(one.find_child("NoteFlip", true, false), "a single note has no arrow")


func test_the_netrun_complete_page_is_the_stolen_documents() -> void:
	var g := _session()
	g.c.credits = 500
	g.roll_netrun_reward()
	var v := BNetrunRewardView.new()
	v.size = Vector2(1280, 720)
	add_child_autofree(v)
	v.refresh(g)
	assert_not_null(v.find_child("ReportSheet", true, false), "the corporation's incident report")
	assert_not_null(v.find_child("Letterhead", true, false), "on its letterhead")
	assert_eq((v.find_child("CorpName", true, false) as Label).text, "SOLACE BIO", "from the one enemy")
	assert_gt(v.find_children("Redaction", "ColorRect", true, false).size(), 0, "with redaction bars")
	assert_not_null(v.find_child("GoodsHeader", true, false), "the stolen goods list")
	assert_not_null(v.find_child("ConspiratorsHeader", true, false), "and the suspected conspirators")
	assert_null(v.find_child("NotebookBook", true, false), "no composition notebook")
	for i in g.c.nr.size():
		assert_not_null(v.find_child("Offer_%d" % i, true, false), "offer %d is on a sheet" % i)
	var has_op: bool = false
	for e in g.c.nr:
		has_op = has_op or String((e as Dictionary)["kind"]) == "op"
	assert_true(has_op, "an operative is always offered")
	assert_not_null(v.find_child("Move_nr_skip", true, false), "SKIP stays")
	BView.free_buried()


func test_the_stolen_goods_cost_red_dollars_and_what_is_given_has_no_price() -> void:
	var g := _session()
	g.c.credits = 500
	g.roll_netrun_reward()
	var v := BNetrunRewardView.new()
	v.size = Vector2(1280, 720)
	add_child_autofree(v)
	v.refresh(g)
	for i in g.c.nr.size():
		var price := int((g.c.nr[i] as Dictionary)["price"])
		var shown := v.find_child("Offer_%d" % i, true, false).find_child("Price", true, false) as Label
		if price > 0:
			assert_eq(shown.text, "$%d" % price)
		else:
			assert_null(shown, "offer %d is given: no price" % i)
	BView.free_buried()


func test_the_report_carries_the_photo_of_the_site_on_free_paper() -> void:
	var g := _session()
	g.roll_netrun_reward()
	var v := BNetrunRewardView.new()
	v.size = Vector2(1280, 720)
	add_child_autofree(v)
	v.refresh(g)
	var sheet := v.find_child("ReportSheet", true, false) as Control
	var photo := v.find_child("SitePhoto", true, false) as SitePhoto
	var words := v.find_child("Ledger", true, false) as Control
	assert_gt(photo.position.y, words.position.y + words.size.y, "under the last line")
	assert_lt(photo.position.y + photo.size.y, sheet.size.y, "on the sheet")
	assert_gt(photo.position.x, (v.find_child("Move_nr_skip", true, false) as Control).position.x + 60.0, "beside SKIP")
	var print_of := photo.get_node("Print") as TextureRect
	assert_gt(float((print_of.material as ShaderMaterial).get_shader_parameter(&"mark")), 0.0, "a street of elsewhere has our mark sprayed over it")
	var street := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGB8))
	v.show_site(street)
	photo = (v.find_child("ReportSheet", true, false) as Control).find_child("SitePhoto", true, false)
	print_of = photo.get_node("Print")
	assert_eq(print_of.texture, street)
	assert_eq(float((print_of.material as ShaderMaterial).get_shader_parameter(&"mark")), 0.0, "the house itself wears it already")
	BView.free_buried()


func test_the_site_photo_is_cut_round_the_mark_and_stays_in_the_picture() -> void:
	var on := Rect2(0, 90, 1280, 630)
	var r := SitePhoto.cut(Rect2(400, 100, 80, 80), on, Vector2(300, 200))
	assert_true(r.encloses(Rect2(400, 100, 80, 80)))
	assert_almost_eq(r.size.x / r.size.y, 1.5, 0.01)
	assert_true(on.encloses(SitePhoto.cut(Rect2(0, 0, 80, 80), on, Vector2(300, 200))))


func test_healing_is_told_in_the_integrity_the_fight_counts() -> void:
	var s := StreetState.new()
	s.max_hp = 30
	var one := FwStreetAdapter.integrity_per_health(s)
	assert_almost_eq(one, FwSeamConfigData.shipped().integrity_scale / 30.0, 0.0001)
	assert_eq(BEventPage.effect_text({"verb": "HEAL", "n": 6}, one), "heal %d" % roundi(6 * one))
	assert_eq(BEventPage.effect_text({"verb": "CREDITS", "n": 6}, one), "+$6")
