extends GutTest
## Where raid upgrades and the pieces for one raid are seen: the sheet over the city (`RaidGainSheet`), WAR CHEST's two leaves, and nobody's pages keep
## a weapon or an HP promise.


func _campaign() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[i].cls)
	g.move("start")
	return g


func _words(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for q: Node in n.find_children("*", "", true, false):
		if "text" in q:
			out.append(String(q.get("text")).to_upper())
	return out


func test_the_first_pick_waits_for_the_first_run_and_every_pick_is_a_move() -> void:
	var g := _campaign()
	assert_false(RaidGainSheet.due(g), "a new campaign shows the city first")
	g.streets_started = 1
	RaidBGains.won_site(g, 3)
	assert_eq(g.c.raid_wins.owed, 2)
	assert_true(RaidGainSheet.due(g))
	var sheet := RaidGainSheet.new(g)
	sheet.size = Vector2(1280, 720)
	var sent: Array[String] = []
	sheet.intent.connect(func(m: String) -> void:
		sent.append(m)
		assert_true(g.move(m)["ok"], m))
	watch_signals(sheet)
	add_child_autofree(sheet)
	await wait_process_frames(3)
	var first: String = g.c.raid_wins.offer[0]
	sheet.pick.picked.emit(first, "")
	assert_eq(sent, ["raid_up:" + first] as Array[String])
	assert_signal_not_emitted(sheet, "done", "one more is owed")
	await wait_for_signal(sheet.pick.over, 5.0)
	await wait_process_frames(2)
	sheet.none.pressed.emit()
	assert_eq(sent[-1], "raid_up:none")
	assert_signal_emitted(sheet, "done")
	assert_false(RaidGainSheet.due(g))


func test_war_chest_sells_for_one_raid_and_shows_what_we_carry() -> void:
	var g := _campaign()
	g.c.credits = 100
	g.move(RaidBGains.move_of(g.c.raid_wins.offer[0]))
	var leaves := HqChestPage.leaves_of(g)
	assert_eq(leaves.map(func(q: HqLeaf) -> String: return q.title()), ["WORKSHOP", "ARMORY"])
	var page := HqChestPage.new()
	page.gs = g
	page.leaves = leaves
	page.intent.connect(func(m: String) -> void: assert_true(g.move(m)["ok"], m))
	add_child_autofree(page)
	for leaf in leaves:
		var left := Control.new()
		var right := Control.new()
		for side: Control in [left, right]:
			side.size = Vector2(500, 660)
			add_child_autofree(side)
		leaf.gs = g
		leaf.lay(left, right)
		var words := _words(left) + _words(right)
		for gone: String in ["DEVICES", "INVENTORY", "DEPOT", "VAULT", "ORDER", "BARRICADE", "SENTRY"]:
			assert_false(gone in words, "%s: %s" % [leaf.title(), gone])
		if leaf is HqChestPieces:
			assert_eq(leaf.buttons.size(), RaidBBag.kinds().size())
			assert_eq(right.find_children("Free_*", "", true, false).size(), 5, "a place for each of 3 roadblocks and 2 traps")
			assert_true(g.move("raid_buy:WALL")["ok"])
			for n in right.get_children():
				n.free()
			leaf.lay(left, right)
			assert_eq(right.find_children("Free_*", "", true, false).size(), 4, "what is bought lies in its place")
			assert_true(leaf.buttons.has("raid_back:WALL"), "and goes back with a press")
		else:
			var patch := left.find_child("Patch_" + String(g.c.raid_b.upgrades[0]), true, false) as UpgradePatch
			assert_eq([patch.rank, patch.ranks], [1, 3], "one stitch sewn, two to come")
			assert_true(leaf.buttons.has("shop:hq") and leaf.buttons.has("shop:heat"))
	g.old_raid_out = false
	assert_eq(HqChestPage.leaves_of(g).size(), 3, "a campaign of the old raid keeps its leaves")


func test_no_page_promises_health() -> void:
	var g := _campaign()
	var book := BRosterBook.new()
	add_child_autofree(book)
	book.setup(g)
	book.open_op(g.c.crew[0].id)
	var dossier := BDossierScreen.new()
	add_child_autofree(dossier)
	dossier.gs = g
	dossier.refresh()
	for word in _words(book) + _words(dossier):
		assert_false(word.contains(" HP"), word)


func test_every_upgrade_has_its_few_words_for_the_patch() -> void:
	for q: Dictionary in RaidBoardBook.read(RaidBoardBook.PATH).upgrades:
		var says: String = HqTable.LOOK.patch_says.get(q["id"], "")
		assert_between(says.split(" ", false).size(), 2, 7, "%s: %s" % [q["id"], says])
