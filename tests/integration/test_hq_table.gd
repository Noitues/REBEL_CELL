extends GutTest
## HQ as a table of notebooks (docs/storyboards/HQ_TABLE.md): one flow from the four closed books through each of them and back.

var table: HqTable
var g: BCampaignSession


func before_each() -> void:
	g = BCampaignSession.new_campaign(2)
	for i in 2:
		g.move("op:" + g.cr.op_classes[i])
	g.move("start")
	table = HqTable.new()
	var over := CanvasLayer.new()  # above the test runner's own window
	over.layer = 200
	add_child_autofree(over)
	over.add_child(table)
	table.setup(g)
	table.intent.connect(func(m: String) -> void: table.show_result(m, g.move(m)))
	await wait_process_frames(2)


func after_each() -> void:
	Settings.by_mouse = false  # the clicks set it
	BView.free_buried()


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _click(at: Vector2) -> void:
	var to := InputEventMouseMotion.new()
	to.position = at
	to.global_position = at
	get_viewport().push_input(to, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		get_viewport().push_input(e, true)


func _settled() -> void:
	await wait_process_frames(3)
	table.finish()
	await wait_process_frames(3)


func test_each_book_opens_and_goes_back() -> void:
	var lay := {}
	for b in table.books:
		lay[b] = [b.position, b.rotation_degrees, b.get_index()]
	for i in 4:
		if i % 2 == 0:
			_key(KEY_1 + HqTable.LOOK.reading.find(i) as Key)
		else:
			_click(table.books[i].get_global_transform() * Vector2(150, 70))
		assert_eq(table.picked_place, i, "%s is taken" % table.books[i].title)
		assert_false(table.pick((i + 1) % 4), "one at a time")
		await _settled()
		assert_eq(table.stage.state, NotebookStage.State.OPEN)
		assert_true(table.page.is_visible_in_tree())
		assert_true(Rect2(Vector2.ZERO, HqTable.LOOK.area).encloses(table.page.paper()), "%s: %s" % [table.books[i].title, table.page.paper()])
		_key(KEY_ESCAPE)
		await _settled()
		assert_eq(table.picked_place, -1, "%s is back" % table.books[i].title)
	for b in table.books:
		assert_eq([b.position, b.rotation_degrees, b.get_index()], lay[b], "%s lies as it did" % b.title)
	watch_signals(table)
	_key(KEY_ESCAPE)
	assert_signal_emitted(table, "closed")


func test_the_mouse_alone_finds_the_way_back() -> void:
	watch_signals(table)
	var sticker := table.find_child("Back", true, false) as Control
	var beside := Vector2(1270, 710)
	for way: Vector2 in [sticker.get_global_rect().get_center(), beside]:
		_click(table.books[HqTable.CHEST].get_global_transform() * Vector2(150, 70))
		await _settled()
		assert_eq(table.picked_place, HqTable.CHEST)
		var closed: int = get_signal_emit_count(table, "closed")
		_click(way)
		await _settled()
		assert_eq(table.picked_place, -1, "the open book goes back first")
		assert_signal_emit_count(table, "closed", closed)
		_click(way)
		assert_signal_emit_count(table, "closed", closed + 1, "then HQ closes")


func test_the_strips_and_the_wheel_say_what_the_campaign_says() -> void:
	var said := table.strips.map(func(s: HqStrip) -> String: return s.words)
	assert_eq(said, ["HEAT %d" % g.c.heat, "HQ %d/%d" % [g.c.hq_hp, g.c.hq_max], "$%d" % g.c.credits, "CREW %d/%d" % [g.c.crew.size(), g.roster_cap()]])
	assert_eq(HqWheel.seats({}, 8, 20), [0, 1, 2, 3, 4, 5, 6, 7] as Array[int])
	assert_eq(HqWheel.seats({11: "leak", 3: "ghost"}, 8, 20), [0, 1, 2, 3, 4, 5, 6, 11] as Array[int], "a doctrine is never left out")
	var w := HqWheel.new()
	autofree(w)
	w.size = Vector2(300, 300)
	w.show_state({11: "leak", 3: "ghost"}, [11] as Array[int], [], 20)
	assert_true(w.touching(0))
	assert_false(w.touching(6), "6 and 11 lie side by side here, not in the rules")
	assert_false(w.touching(7), "nor the last and the first")
	for p in 8:
		assert_eq(w.place_at(w.size * 0.5 + Vector2.UP.rotated(w.turn_of(p)) * w.radius() * 0.7), p)


func test_every_doctrine_has_its_paint_and_stencil() -> void:
	for paint: String in HqTable.LOOK.paint_of.values():
		assert_true(HqTable.LOOK.paint_glow.has(paint), "%s glows" % paint)
	for paint: String in HqTable.LOOK.paint_of.values():
		assert_true(HqTable.LOOK.paint_glow.has(paint), "%s glows" % paint)
	for id: String in BCellDoctrine.ids():
		assert_true(HqTable.LOOK.paint_of.has(HqStickerKit.motif_key(id)), id)
		assert_not_null(HqWheel.paint_of(id), id)
	var twice := {}
	for paint: String in HqTable.LOOK.paint_of.values():
		twice[paint] = int(twice.get(paint, 0)) + 1
	assert_eq(twice.values(), [2, 2, 2, 2, 2, 2], "six colours, two doctrines each")


func test_a_doctrine_is_put_on_and_a_wedge_mended() -> void:
	g.c.doc_runs = 5
	g.c.hq_hp -= 3
	g.c.credits = 200
	g.cell_step()
	table.refresh()
	assert_eq(g.c.doc_offer.size(), 3, "three wait")
	table.pick(HqTable.ROOT)
	await _settled()
	var page := table.page as HqRootPage
	assert_eq(page.pieces.size(), 3)
	watch_signals(table)
	_click(table.wedge_middle(2))
	assert_signal_not_emitted(table, "intent", "nothing is picked up yet")
	var id := g.c.doc_offer[1]
	var piece := page.pieces[1] as HqPiece
	var from := piece.get_global_transform() * (piece.size * 0.5)
	_click(from)
	assert_eq(page.held, 1)
	assert_eq(page.wheel.brush, HqTable.LOOK.paint_glow[HqRootPage._paint(id)], "a free place glows in the colour of the piece")
	assert_eq(page.wheel.brush, HqTable.LOOK.paint_glow[HqRootPage._paint(id)], "a free place glows in the colour of the piece")
	assert_true(Geometry2D.is_point_in_polygon(table.wedge_middle(2), table.wedge_outline(2)))
	_click(table.wedge_middle(2))
	assert_eq(g.c.doc.get(2), id, "it lies where it was put")
	assert_eq((table.page as HqRootPage).wheel.brush.a, 0.0, "nothing is held any more")
	assert_eq((table.page as HqRootPage).wheel.brush.a, 0.0, "nothing is held any more")
	assert_signal_emitted(table, "picked")
	var said: Array = get_signal_parameters(table, "picked")
	assert_eq([said[0], said[1]], [1, 2])
	assert_almost_eq((said[2] as Vector2).distance_to(from), 0.0, 1.0)
	assert_eq(page.pieces.size(), 0, "no other waits: what the wheel does is written there")
	var deeds := page.find_children("Next*", "Label", true, false).size() - 1
	assert_eq(deeds, g.cell.cfg.milestones.size() - g.c.doc_ms.size(), "and under it what still brings another")
	assert_gt(page.find_children("Sketch_*", "", true, false).size(), 0, "in pencil what there is to win")
	assert_null(page.find_child("Sketch_" + HqStickerKit.motif_key(id), true, false), "not the one we have")
	assert_eq(page.wheel.doc, g.c.doc)
	var hp := g.c.hq_hp
	page.repair.pressed.emit()
	assert_gt(g.c.hq_hp, hp, "mended")
	assert_eq(page.wheel.dmg, g.c.root_dmg)
	assert_eq(table.strips[1].words, "HQ %d/%d" % [g.c.hq_hp, g.c.hq_max])
	g.c.credits = 0
	table.refresh()
	assert_true(page.repair.disabled, "no money, no repair")
	assert_not_null(page.find_child("Why", true, false), "and the page says why")


func test_the_words_of_a_doctrine_pick_it_up_and_a_press_on_the_paper_keeps_the_book_open() -> void:
	g.c.doc_runs = 5
	g.cell_step()
	table.refresh()
	table.pick(HqTable.ROOT)
	await _settled()
	var page := table.page as HqRootPage
	var words := page.find_child("WordsOffer1", true, false) as Control
	_click(words.get_global_transform() * (words.size * 0.5))
	assert_eq(page.held, 1, "the words pick up their piece")
	var paper := page.paper()
	_click(paper.position + Vector2(paper.size.x * 0.75, paper.size.y - 30.0))
	await _settled()
	assert_eq(table.page, page, "a press on empty paper does not put the book away")
	assert_eq(table.stage.state, NotebookStage.State.OPEN)
	_click(Vector2(6.0, HqTable.LOOK.area.y - 6.0))
	await _settled()
	assert_lt(table.picked_place, 0, "a press beside it does")


func test_two_of_one_colour_lie_apart() -> void:
	var a := PackedStringArray(["b_cell_doctrine_ghost", "b_cell_doctrine_early_warning", "b_cell_doctrine_leak"])
	assert_eq(HqRootPage.apart(a), [0, 2, 1] as Array[int])
	assert_eq(HqRootPage.apart(PackedStringArray([a[2], a[0], a[1]])), [1, 0, 2] as Array[int])
	assert_eq(HqRootPage.apart(PackedStringArray([a[0], a[1]])), [0, 1] as Array[int], "it cannot be avoided")


func test_the_war_chest_sells_what_the_neon_screen_sells() -> void:
	table.pick(HqTable.CHEST)
	await _settled()
	var chest := table.page as HqChestPage
	g.c.credits = 1000
	g.c.hq_hp -= 5
	g.c.heat = 40
	table.refresh()
	var u := g.c.up
	var shop := chest.leaves[0]
	for k in g.cr.workshop_devices:
		_buys(shop, "ws:dev:" + k)
		assert_true((u["dev"] as Dictionary).has(k), k)
		assert_true((shop.buttons["ws:dev:" + k] as VerbSticker).disabled, "two stars are the most")
	for k: String in ["inv", "depot", "vault"]:
		_buys(shop, "ws:" + k)
		assert_eq(int(u[k]), 1, k)
	assert_true((shop.buttons["ws:vault"] as VerbSticker).disabled)
	var hp := g.c.hq_hp
	_buys(shop, "shop:hq")
	assert_gt(g.c.hq_hp, hp)
	var heat := g.c.heat
	_buys(shop, "shop:heat")
	assert_lt(g.c.heat, heat)
	_key(KEY_2)
	assert_eq(chest.leaf, 1)
	var order := chest.leaves[1] as HqChestOrder
	assert_eq(order.weapons().size(), 34)
	_click((chest.find_child("Weapon_SMG", true, false) as Control).get_global_rect().get_center())
	_click((chest.find_child("Star_2", true, false) as Control).get_global_rect().get_center())
	_buys(order, "ws:order:SMG:2")
	assert_eq(u["order"], {"k": "SMG", "st": 2})
	assert_true((order.buttons["ws:order:SMG:2"] as VerbSticker).disabled, "one order at a time")
	chest.turn(2)
	var armory := chest.leaves[2] as HqChestArmory
	var o := g.c.crew[0]
	_buys(armory, "ws:slot:%d" % o.id)
	assert_eq(int((u["slots"] as Dictionary)[o.id]), 1)
	_click((chest.find_child("Offer_w_1", true, false) as Control).get_global_rect().get_center())
	var had := o.keep.size()
	_buys(armory, "arm:w:HQ:1@%d" % o.id)
	assert_eq(o.keep.size(), had + 1)
	assert_true((armory.buttons["arm:w:HQ:1@%d" % o.id] as VerbSticker).disabled, "sold")
	_click((chest.find_child("Offer_d_0", true, false) as Control).get_global_rect().get_center())
	_buys(armory, "arm:d:HQ:0")
	assert_eq(g.armory.stock_of("HQ").size(), 1)
	g.c.credits = 0
	chest.turn(0)
	for m: String in shop.buttons:
		assert_true((shop.buttons[m] as VerbSticker).disabled, m + ": no money")


func test_a_price_is_the_one_the_move_charges() -> void:
	g.c.doc = {0: "b_cell_doctrine_black_budget"}
	g.cell.refresh()
	g.c.credits = 1000
	assert_lt(g.ws_cost("inv"), g.K.lv("buyInv"), "BLACK BUDGET lowers it")
	table.pick(HqTable.CHEST)
	await _settled()
	var shop := (table.page as HqChestPage).leaves[0]
	for k: String in ["inv", "depot", "vault"]:
		var cost := g.ws_cost(k)
		var said := table.page.find_children("*", "GreasePencilWord", true, false).map(func(n: Node) -> String: return (n as GreasePencilWord).text)
		assert_has(said, BCostPen.credit_text(cost), "the price of %s is on the page" % k)
		var had := g.c.credits
		_buys(shop, "ws:" + k)
		assert_eq(had - g.c.credits, cost, k)


func _buys(leaf: HqLeaf, move: String) -> void:
	assert_true(leaf.buttons.has(move), move)
	if leaf.buttons.has(move):
		assert_false((leaf.buttons[move] as VerbSticker).disabled, move + " can be pressed")
		(leaf.buttons[move] as VerbSticker).pressed.emit()


func test_the_roster_posts_people_and_keeps_the_net() -> void:
	var site := g.c.sites.filter(func(s: Dictionary) -> bool: return String(s["id"]) != BCampaignState.HQ)[0] as Dictionary
	site["state"] = "claimed"
	g.c.safety_net = false
	g.c.credits = 200
	table.refresh()
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	assert_true(page.roster.visible)
	assert_eq(page.tabs.size(), 2, "no second holster, no leaf for it")
	page.roster.open_op(g.c.crew[0].id)
	assert_false(page.tabs[1].visible, "one person's pages have no leaves over them")
	page.roster.back()
	assert_true(page.tabs[1].visible)
	_key(KEY_2)
	assert_eq(page.leaf, 1)
	assert_false(page.roster.visible)
	var posts := page.leaves[1]
	_buys(posts, "shop:net")
	assert_true(g.c.safety_net)
	assert_true((posts.buttons["shop:net"] as VerbSticker).disabled)
	var o := g.c.crew[0]
	var there := String(site["id"])
	var go := ""
	for w in HqRosterPosts.PAYS:
		var why := g.station_why(o, there, w)
		if why.is_empty():
			go = "station:%d@%s:%s" % [o.id, there, w]
			assert_true(posts.buttons.has(go), "every way the rules take is there: " + w)
	if go == "":
		assert_true((posts.buttons["station:%d@%s:free" % [o.id, there]] as VerbSticker).disabled)
		pass_test("the rules move nobody now")
		return
	_buys(posts, go)
	assert_eq(g.c.station_of(o.id), there)


func test_a_second_holster_has_its_leaf() -> void:
	g.c.w2 = 1
	var o := g.c.crew[0]
	o.wheel = TalentWheel2.empty()
	(o.wheel["seg"] as Array)[0] = TalentWheel2.HOLSTER
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	assert_eq(page.tabs.size(), 3)
	page.turn(2)
	var keys := g.fw_holster_keys(o)
	assert_gt(keys.size(), 1)
	_click((page.find_child("Holster_" + String(keys[-1]), true, false) as Control).get_global_rect().get_center())
	assert_eq(o.fw_holster, String(keys[-1]))


func test_a_new_number_is_slapped_on() -> void:
	await _settled()
	var strip := table.strips[2]
	var before := table.get_child_count()
	g.c.credits += 7
	table.refresh()
	assert_eq(strip.words, "$%d" % g.c.credits)
	assert_eq(table.get_child_count(), before + 1, "the old one is still there, going to bits")
	await wait_until(func() -> bool: return table.get_child_count() == before, 5.0)
	assert_eq(table.get_child_count(), before)


## A campaign never holds more doctrines than the wheel has places, so none is ever unseen; and a thick line says why it is thick.
func test_every_doctrine_has_a_place_and_a_thick_line_says_why() -> void:
	var cfg := BCellDoctrine.make(BCampaignSession.new_campaign(3)).cfg
	assert_true(cfg.slots_max <= HqTable.LOOK.wheel_places, "%d doctrines at most" % cfg.slots_max)
	assert_true(cfg.milestones.size() <= cfg.slots_max, "one doctrine for each milestone")
	var wheel := HqWheel.new()
	wheel.size = Vector2(300, 300)
	add_child_autofree(wheel)
	wheel.show_state({0: "b_cell_doctrine_discipline", 12: "b_cell_doctrine_ghost"}, [] as Array[int], [], 20)
	var told := 0
	for p in wheel.wedge_of.size():
		var on_line := wheel.size * 0.5 + Vector2.UP.rotated((p + 1) * wheel.span()) * wheel.radius() * 0.8
		assert_eq(wheel._get_tooltip(on_line) == HqWheel.APART, not wheel.touching(p), "line %d" % p)
		told += int(not wheel.touching(p))
	assert_gt(told, 0)


func test_the_carvings_are_straight_and_the_tally_counts_the_raids_held_off() -> void:
	var look := HqTable.LOOK
	for c in look.carved:
		var points: PackedVector2Array = look.carved_shapes[c["what"]]
		assert_eq(points.size() % 2, 0, "%s: two points for each cut" % c["what"])
		assert_between(points.size() / 2, 4, 9, "%s: 4 to 9 cuts" % c["what"])
	var wood := table._desk
	table.refresh()
	assert_same(table._desk, wood, "the table is painted once")
	g.c.doc_held += 1
	table.refresh()
	assert_ne(table._desk, wood, "one more raid held off is one more stroke")
	assert_eq(table._desk.get_index(), 0, "under the books")
	assert_eq((table._desk.get_node("Bake").get_child(0) as HqSurface).held, g.c.doc_held)


func test_the_tables_back_leaves_somebodys_pages_first() -> void:
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	page.roster.op_id = g.c.crew[0].id
	page.again()
	assert_null(page.find_child("BackSticker", true, false), "one BACK on the screen, the table's")
	table.back()
	assert_eq([table.picked_place, page.roster.op_id], [HqTable.ROSTER, -1], "first to the crew")
	table.back()
	await _settled()
	assert_eq(table.picked_place, -1, "then the book goes back")


func test_posts_says_what_a_place_does_and_who_is_there() -> void:
	g.old_raid_out = true
	for s in g.c.sites:
		s["state"] = "claimed" if String(s["id"]) == "A1" else "open" if int(s["tier"]) == 1 or String(s["id"]) == "A2" else "locked"
	var o := g.c.crew[0]
	g.c.stn_at[o.id] = BCampaignState.HQ
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	page.turn(1)
	var cards := page.find_children("Place_*", "HqPostCard", true, false)
	assert_eq(cards.size(), HqTable.LOOK.post_rows, "HQ, ours, and those to take next")
	assert_eq(cards.filter(func(c: HqPostCard) -> bool: return c.fact["ours"]).size(), 2)
	assert_false((cards[1] as HqPostCard).works(), "nobody is there: no colour on its stub")
	for c: HqPostCard in cards:
		assert_true(String(c.fact["says"]).split(" ").size() in range(2, 7), "what it does, in few words: " + c.fact["name"])
	g.c.stn_at[o.id] = "A1"
	page.again()
	cards = page.find_children("Place_*", "HqPostCard", true, false)
	assert_true((cards[1] as HqPostCard).works(), "somebody is there")
	assert_eq((cards[1] as HqPostCard).fact["people"], [{"cls": o.cls, "cs": o.cs}])


## Everything of the first tier and three more is ours, as late in a campaign.
func _late() -> void:
	g.old_raid_out = true
	for w: String in g.cr.op_classes:
		if g.c.crew.size() < 3 and w != g.c.crew[0].cls:
			g.add_op(w, g.roll_set(PackedStringArray([w]))[0])
	var n := 0
	for s in g.c.sites:
		if String(s["id"]) != BCampaignState.HQ and n < 6:
			n += 1
			s["state"] = "claimed"
			s["claimedAt"] = n
			g.crew_book.won_by[String(s["id"])] = g.c.crew[0].id


func test_seven_places_say_their_words_whole_and_why_somebody_stays_once() -> void:
	_late()
	var o := g.c.crew[0]
	g.c.stn_at[o.id] = g.claimed_ids()[0]
	g.c.stn_last = o.id
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	page.turn(1)
	(page.leaves[1] as HqRosterPosts)._pick(o.id)
	page.again()
	var cards := page.find_children("Place_*", "HqPostCard", true, false)
	assert_eq(cards.size(), 7)
	for c: HqPostCard in cards:
		for says: String in HqTable.LOOK.post_says.values():
			assert_lte(Palette.hand().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, HqTable.LOOK.rule_px).x, c.words_wide(), says)
	assert_eq(g.station_why(o, g.claimed_ids()[1], "cr").get("rule"), "pinned", "who ran last stays")
	assert_eq(page.find_children("ReasonSlip*", "", true, false).size(), 1, "said once")
	for p: String in g.claimed_ids():
		assert_false(page.leaves[1].buttons.has("station:%d@%s:free" % [o.id, p]), "and no grey GO at " + p)
	(page.leaves[1] as HqRosterPosts)._pick(g.c.crew[1].id)
	page.again()
	assert_eq(page.find_children("ReasonSlip*", "", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size(), 0, "somebody else may go")


func test_heat_is_an_amount_on_its_card() -> void:
	var less := ServiceCard.new(65, 5, 0, 0.0, 75)
	var more := ServiceCard.new(70, 5, 0, 0.0, 75)
	assert_lt(less.stroke_x(64), more.stroke_x(69), "more Heat reaches further")
	assert_lt(more.stroke_x(69), more.stroke_x(75), "the raid's line is ahead of it")
	assert_lt(more.stroke_x(ServiceCard.HEAT_MOST - 1), more.size.x, "and all of it has room")
	less.free()
	more.free()


func test_levels_to_give_are_counted_and_the_sign_on_the_wheel_gives_one() -> void:
	_late()
	g.c.levels = 3
	table.pick(HqTable.ROSTER)
	await _settled()
	var page := table.page as HqRosterPage
	assert_eq((page.find_child("LevelsToGive", true, false) as Label).text, "3 levels to give")
	assert_eq((page.find_child("MoreTaken", true, false) as Label).text, "+%d" % (TakenTicket.taken(g).size() - page.find_children("Ticket_*", "", true, false).size()), "what has no room is counted")
	var who := g.c.crew[1]
	var sign_of := page.roster.find_child("Crew_%d" % who.id, true, false).find_child("LevelSign", true, false) as LevelSign
	assert_not_null(sign_of)
	_click(sign_of.get_global_rect().get_center())
	await wait_process_frames(2)
	assert_eq(page.roster.op_id, who.id)
	assert_not_null(page.roster.get_node_or_null("TalentPickPanel"), "the sign opens their level")
