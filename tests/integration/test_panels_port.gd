extends GutTest
## Slice 2 (docs/storyboards/PORT_PANELS.md): PAUSE, HQ and CREW over the port's game. Opened on the map, the street, in the fight and in the raid, each
## in the middle of something and left open for three seconds: the same state, the same moment, and no press leaks through
## (docs/storyboards/transitions/group_panels.md, section 5). CREW is the ROSTER, HQ the ARCHIVE, both read from the campaign as it is.

const OPEN_S := 3.0
const SEED := 2
const SAVE := "user://gut_panels_port.save"
const LOGS := "user://gut_panels_port_logs"
## Presses that do something in a mode when they reach it.
const LOUD: Array[int] = [KEY_1, KEY_2, KEY_Q, KEY_E, KEY_X, KEY_Z, KEY_R, KEY_V, KEY_TAB, KEY_SPACE, KEY_ENTER, KEY_M]

var game: BGame
var layer: PanelLayer


func before_each() -> void:
	BJumpDriver.enable()
	game = (load("res://scenes/b/b_game.tscn") as PackedScene).instantiate()
	game.save_path = SAVE
	game.log_dir = LOGS
	add_child_autofree(game)
	layer = WorldPanels.layer()


func after_each() -> void:
	layer.close_now()
	Settings.by_mouse = false
	assert_false(get_tree().paused, "nothing leaves the tree standing")
	BCampaignSession.dev_allowed = false
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## The campaign driven to the first `screen` (in a fight: a four-wedge one), and shown.
func _to(screen: String) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	var d := BJumpDriver.new()
	d.gs = g
	for i in 200:
		if g.c.screen == screen and (screen != BCampaignState.SCREEN_FIGHT or g.ss.fw != null):
			break
		var m: String = d.next_move(BJumpDriver.RAID_INCOMING if screen == BCampaignState.SCREEN_BRIEF else BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	assert_eq(g.c.screen, screen, "driven there")
	game.gs = g
	game.refresh()
	await _frames(3)
	return g


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		get_viewport().push_input(e, true)


func _roster() -> BRosterBook:
	return (layer.page() as PanelRosterPage).book


func _archive() -> BDossierScreen:
	return (layer.page() as PanelArchivePage).book


func _snapshot() -> String:
	return JSON.stringify(game.gs.digest()) + str(game.gs.inputs)


## Opens the panels over `scene` in the middle of a motion, presses everything, closes, and compares.
func _stands(where: StringName) -> void:
	var fired := [0]
	var moved := Node2D.new()
	game.add_child(moved)
	var tw := moved.create_tween()
	tw.tween_property(moved, "position:x", 100.0, 2.0)
	# fixed-wait-ok: nothing waits for it: it must stand still under the panel
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void: fired[0] += 1)
	await _frames(6)
	assert_eq(WorldPanels.place().mode, where)
	var before := _snapshot()
	_key(KEY_C)
	assert_eq(layer.current, &"crew", "%s: C opens CREW" % where)
	assert_true(layer.page() is PanelRosterPage)
	assert_true(get_tree().paused, "%s: the tree stands" % where)
	var x := moved.position.x
	var clock := GameClock.msec()
	assert_between(x, 0.01, 99.0, "%s: opened in the middle of a motion" % where)
	for k in LOUD:
		_key(k)
		await get_tree().process_frame
	var stirred := await BoundedWait.until(get_tree(), func() -> bool: return moved.position.x != x or GameClock.msec() != clock or fired[0] != 0, OPEN_S)
	assert_false(stirred, "%s: nothing of the game stirs while it is open" % where)
	assert_eq(layer.current, &"crew", "%s: a key of the game closes nothing" % where)
	_key(KEY_H)
	assert_eq(layer.current, &"hq", "%s: H turns over without closing" % where)
	assert_true(get_tree().paused, "%s: the game never runs in between" % where)
	assert_eq(moved.position.x, x, "%s: the motion stood" % where)
	assert_eq(GameClock.msec(), clock, "%s: the game's clock stood" % where)
	assert_eq(fired[0], 0, "%s: a timer of the game stood" % where)
	_click(Vector2(4, 716))  # beside everything: it closes, and counts for nothing else
	assert_eq(layer.current, &"", "%s: a press beside closes" % where)
	assert_false(get_tree().paused, "%s: the game goes on" % where)
	assert_almost_eq(float(GameClock.msec()), float(clock), 60.0, "%s: from the same moment" % where)
	assert_eq(_snapshot(), before, "%s: the same state" % where)
	await _frames(4)
	assert_gt(moved.position.x, x, "%s: the motion goes on" % where)
	assert_lt(moved.position.x, 100.0, "%s: from where it stood, not from its end" % where)


func test_the_map_stands_still_under_them() -> void:
	await _to(BCampaignState.SCREEN_MAP)
	await _stands(&"city")


func test_the_street_stands_still_under_them() -> void:
	await _to(BCampaignState.SCREEN_NETRUN)
	await _stands(&"run")


func test_the_fight_stands_still_under_them() -> void:
	await _to(BCampaignState.SCREEN_FIGHT)
	await _stands(&"fight")


func test_the_raid_stands_still_under_them() -> void:
	await _to(BCampaignState.SCREEN_BRIEF)
	await _stands(&"raid")


func test_the_title_has_none_and_pause_leads_back_to_it() -> void:
	assert_null(WorldPanels.place())
	_key(KEY_C)
	assert_eq(layer.current, &"")
	await _to(BCampaignState.SCREEN_MAP)
	assert_true(layer.tabs.visible)
	game.open_menu()
	assert_eq(layer.current, &"pause")
	layer.pause_menu.quit_to_main()
	assert_null(game.gs)
	assert_null(WorldPanels.place())
	assert_true(FileAccess.file_exists(SAVE), "saved on the way")


func test_in_a_fight_crew_reads_as_it_is_and_offers_nothing_refused() -> void:
	var g := await _to(BCampaignState.SCREEN_FIGHT)
	var o: BOperativeState = g.ss.runner()
	g.ss.fw.state.integrity -= 4
	layer.open(&"crew")
	var tag := _roster().find_child("Tag_%d" % o.id, true, false) as Label
	assert_eq(tag.text, "HP %d / %d" % [g.ss.fw.state.integrity, g.ss.fw.scale], "as they are now")
	for q in g.c.crew:
		for b in _roster().find_children("Move_*_%d" % q.id, "", true, false):
			assert_true((b as VerbSticker).disabled, "%s is grey" % b.name)
	for q in g.c.crew:
		q.wheel = {}
		_roster().open_op(q.id)
		assert_eq(q.wheel, {}, "looking at somebody changes nothing about them")
	_roster().open_op(o.id)
	assert_null(_roster().find_child("DeckSticker", true, false), "no deck is laid out in a fight")
	_key(KEY_H)
	assert_eq(_archive().section, BDossierScreen.SEC_CELL, "HQ opens at OUR CELL")
	assert_true(_archive().open_entry(BDossierScreen.KIND_ENEMIES, g.ss.fw.enemy_id))
	assert_eq(_archive().status_of(BDossierScreen.KIND_ENEMIES, g.ss.fw.enemy_id), BArchiveLog.SEEN, "the machine is in the book from now on")


func test_a_move_made_on_the_crew_page_is_made_and_the_page_reads_again() -> void:
	var g := await _to(BCampaignState.SCREEN_MAP)
	var k: String = g.cr.op_classes[1]
	g.add_op(k, g.roll_set(PackedStringArray([k]))[0])  # the last active one cannot sit out
	var id: int = g.c.crew[0].id
	assert_eq(g.crew_why("bench", str(id)), {}, "the campaign takes it")
	layer.open(&"crew")
	assert_eq(_roster().find_children("SmallWheel", "", true, false).size(), g.c.crew.size(), "everybody's wheel in small")
	for pencil: TalentPencil in _roster().find_children("TalentPencil", "", true, false):
		assert_ne(pencil.next_place, "", "the place the next level fills is marked")
		assert_eq(pencil.marked, "", "no level waits")
	assert_eq(_roster().find_children("Empty_*", "", true, false).size(), mini(1, g.roster_cap() - g.c.crew.size()), "and one dashed place while somebody may still come")
	(_roster().find_child("Move_bench_%d" % id, true, false) as VerbSticker).pressed.emit()
	assert_true(g.is_benched(id))
	await _frames(2)
	assert_eq(layer.current, &"crew", "it stays open")
	assert_not_null(_roster().find_child("Move_field_%d" % id, true, false), "and offers the way back")
	(_roster().find_child("Move_sell_%d" % id, true, false) as VerbSticker).pressed.emit()
	assert_true(layer.page().asks())
	_key(KEY_ESCAPE)
	await _frames(2)
	assert_eq(layer.current, &"crew", "Esc answers the question first")
	assert_not_null(g.c.op(id), "nobody was sold")
	_roster().open_op(id)
	(_roster().find_child("DeckSticker", true, false) as VerbSticker).pressed.emit()
	assert_eq(layer.current, &"")
	assert_true(bool(game.view.get("stack_open")), "the map lays the Slap Stack out")


func test_who_did_not_come_back_has_a_leaf_and_the_boss_a_paper() -> void:
	var g := await _to(BCampaignState.SCREEN_FIGHT)
	var o: BOperativeState = g.ss.runner()
	g.c.safety_net = false
	g.add_op(o.cls, o.copy()).cs = "MOTH"  # somebody is left: without anybody the campaign is over, and CREW with it
	g.crew_book.sweep(g)
	layer.open(&"crew")
	assert_null(_roster().find_child("LostSticker", true, false), "nobody is lost yet")
	layer.close_now()
	game.apply_intent(BJumpDriver.DEV_LOSE)
	if g.c.op(o.id) != null:
		game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	layer.open(&"crew")
	_roster().open_lost()
	var cell := _roster().find_child("Lost_%d" % o.id, true, false)
	assert_not_null(cell)
	assert_not_null(cell.find_child("Redacted", true, false))
	_roster().back()
	await _frames(1)
	assert_null(_roster().find_child("Lost_%d" % o.id, true, false), "BACK: the crew")
	assert_eq(layer.current, &"crew")
	layer.open(&"hq")
	_archive().show_section(BDossierScreen.SEC_REPORTS)
	var st := g.boss_state()
	assert_eq(_archive().find_child("BossPaper", true, false) != null, st != null, "the boss's paper, when the boss is a four-wedge one")
	if st != null:
		(_archive().find_child("BossPaper", true, false) as VerbSticker).pressed.emit()
		await _frames(1)
		assert_not_null(_archive().find_child("BossDoc", true, false))
		g.archive.add_report("x", "DEPOT 12")
		_archive().refresh()
		assert_not_null(_archive().find_child("Report_0", true, false), "beside the reports")


func test_a_right_click_opens_the_archive_there() -> void:
	var g := await _to(BCampaignState.SCREEN_MAP)
	var k := String(g.c.crew[0].deck[0].k)
	WorldPanels.place().look_up = func(_at: Vector2) -> PackedStringArray: return PackedStringArray([ArchiveLookup.STICKERS, k])
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = true
	e.position = Vector2(600, 400)
	e.global_position = e.position
	get_viewport().push_input(e, true)
	assert_eq(layer.current, &"hq")
	assert_eq(_archive().kind, BDossierScreen.KIND_STICKERS)
	assert_eq(String(_archive().rows(_archive().kind)[_archive().picked]["id"]), k)


func test_the_archives_post_its_are_readable_and_stand_two_by_two() -> void:
	var d := BDossierScreen.new()
	autofree(d)
	d.gs = BCampaignSession.new_campaign(2)
	var pad: float = BDossierScreen.POST_WIDE.x * 0.07
	for k: String in [BDossierScreen.KIND_WEAPONS, BDossierScreen.KIND_ENEMIES]:
		assert_eq(int((d.pages(k)[0] as Dictionary)["count"]), 8, "%s: two columns of four on a page" % k)
		for r: Dictionary in d.rows(k):
			var px: int = NbPostIt.fit_px(Palette.hand(), String(r["name"]).to_upper() + "\n" + String(r["kind"]), BDossierScreen.POST_WIDE.x - pad * 2.0,
					BDossierScreen.POST_WIDE.y - pad * 1.6, NotebookLook.shared().note_px)
			assert_gte(px, 15, "%s can be read" % r["name"])


func test_pause_starts_the_campaign_again_with_its_seed() -> void:
	var g := await _to(BCampaignState.SCREEN_MAP)
	var seed_was: int = g.c.seed
	WorldPanels.layer().open(&"pause")
	var again := WorldPanels.layer().pause_menu.find_child("RestartCampaign", true, false) as BaseButton
	var note := WorldPanels.layer().pause_menu.find_child("RestartCampaignNote", true, false) as CanvasItem
	assert_false(note.visible)
	assert_eq(WorldPanels.layer().pause_menu.find_children("Crew?", "", true, false).size(), g.c.crew.size(), "the cell's photos hang on the page")
	again.pressed.emit()
	assert_true(note.visible, "the first press only warns")
	assert_same(game.gs, g)
	again.pressed.emit()
	assert_eq(WorldPanels.layer().current, &"", "the panel is gone")
	assert_not_same(game.gs, g, "a new campaign")
	assert_eq(game.gs.c.seed, seed_was)
	assert_eq(game.gs.inputs.size(), 0, "from its beginning")


## For the city's answer: CREW at one person with the pick of their level open, where their photo stands, and what was picked.
func test_crew_opens_at_a_person_with_their_level_waiting() -> void:
	var g := await _to(BCampaignState.SCREEN_BRIEF)
	g.c.screen = BCampaignState.SCREEN_AFTER  # where the rules take a level today
	g.c.after = {"relicTaken": true, "relics": []}
	game.refresh()
	var o: BOperativeState = g.c.crew[0]
	var rec: Dictionary = g.raid.op_seen(o)
	assert_false(WorldPanels.layer().standing())
	WorldPanels.layer().open(&"crew", {"op": o.id, "pick": true})
	WorldPanels.layer().finish()
	var page := WorldPanels.layer().page() as PanelRosterPage
	assert_false(page.asks(), "no level waits: the page alone")
	assert_true(Rect2(0, 0, 1280, 720).encloses(page.photo_rect()) and page.photo_rect().has_area(), "the photo stands at %s" % page.photo_rect())
	var id := ""
	for k: String in g.RK.talents:
		var t: BTalentData = g.RK.talents[k]
		if t.class_id.to_upper() == o.cls.to_upper() and TalentWheel.tier_of(k, g.RK) == BTalentData.TIER_SIGNATURE:
			id = k
	assert_ne(id, "", "a signature to offer")
	o.offers = [[{"k": id, "core": true}]]
	o.wheel = {}
	assert_true(page.open_pick())
	assert_true(page.asks(), "the pick is answered first")
	watch_signals(WorldPanels.layer())
	var pick := page.book.get_node("TalentPickPanel") as TalentPickPanel
	pick.intent.emit(pick.move_text())
	assert_signal_emitted_with_parameters(WorldPanels.layer(), "picked", [&"talent", o.id, "talent:%d@0" % o.id])
	assert_true(o.offers.is_empty())


## The mouse as it comes from outside, held down while the panel opens under it: the release of that press is not the panel's, each one after it is.
func test_opened_with_the_mouse_its_stickers_hear_every_press() -> void:
	await _to(BCampaignState.SCREEN_MAP)
	var tab := layer.tabs.tab_rect(PanelTabs.IDS.find(&"crew")).get_center()
	await _mouse_from_outside(layer.tabs.get_global_transform() * tab)
	layer.finish()
	assert_eq(layer.current, &"crew")
	for i in 2:  # BACK from a person's page to the list, then out of the panel
		if i == 0:
			assert_true(_roster().open_op(game.gs.c.crew[0].id))
			await _frames(2)
		var back := _roster().find_child("BackSticker", true, false) as VerbSticker
		await _mouse_from_outside(back.get_global_rect().get_center())
		layer.finish()
	assert_false(layer.standing(), "BACK was heard")


func _mouse_from_outside(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed = down
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


## A level of the cell's pool: LEVEL UP on a person's page opens the pick, the pick takes the level; with none left the sticker is grey and says why.
func test_a_level_of_the_pool_is_given_on_the_crew_page() -> void:
	var g := await _to(BCampaignState.SCREEN_MAP)
	var o: BOperativeState = g.c.crew[0]
	var was := o.lv
	g.c.levels = 1
	WorldPanels.layer().open(&"crew", o.id)
	WorldPanels.layer().finish()
	var page := WorldPanels.layer().page() as PanelRosterPage
	var up := page.book.find_child("LevelSticker", true, false) as VerbSticker
	assert_false(up.disabled)
	var pencil := page.book.find_child("TalentPencil", true, false) as TalentPencil
	var seen: Array = []
	for ids: Array in pencil.talents.values():
		seen.append_array(ids)
	assert_eq(seen, g.levels.offer(o.id).map(func(e: Dictionary) -> String: return e["k"]), "each talent of the offer once, in pencil")
	for id: String in seen:
		assert_not_null(TalentWheelLook.stencil(id), "%s has its stencil" % id)
	assert_true(pencil.talents.has(pencil.marked), "the mark stands where the level goes")
	up.pressed.emit()
	var pick := page.book.get_node_or_null("TalentPickPanel") as TalentPickPanel
	assert_not_null(pick, "the pick lies over the page")
	page.book._show_rule("", "A note", Vector2.ZERO, page.book._book.left_page)
	await _frames(1)
	assert_eq(page.book.find_children("RulePostIt*", "", true, false).size(), 0, "no note of the page under it covers it")
	assert_eq(pick.entries(), g.levels.offer(o.id), "what the rules offer")
	pick.select(0)
	pick.wheel.place_in_order()
	assert_ne(pick.move_text(), "", "placed")
	pick.intent.emit(pick.move_text())
	assert_eq([o.lv, g.c.levels], [was + 1, 0], "the level is given")
	await wait_process_frames(2)
	up = page.book.find_child("LevelSticker", true, false) as VerbSticker
	assert_true(up.disabled, "none left")
	assert_eq((page.book.find_child("TalentPencil", true, false) as TalentPencil).marked, "", "no level, no mark")
	assert_eq(BHqWhy.text(g.levels.why(o.id)), "No level to give: a won run brings one.")
	WorldPanels.layer().close_now()
	g.c.levels = 1
	var by_bot: Array = (MovesB.list(game)["moves"] as Array).filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("talent:%d@" % o.id))
	assert_eq(by_bot.size(), g.levels.offer(o.id).size(), "the test bot can give it too")
	assert_eq(str((by_bot[0]["run"] as Callable).call({})), "")
	assert_eq([o.lv, g.c.levels], [was + 2, 0])


func test_no_hq_and_no_crew_before_the_first_operative() -> void:
	game.gs = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	game.refresh()
	await _frames(3)
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_OPS)
	assert_eq(layer.tabs.shown, [&"pause"] as Array[StringName], "nobody and nothing is ours yet")
	for k: int in [KEY_H, KEY_C]:
		_key(k)
		await _frames(2)
		assert_false(layer.standing(), "its key opens nothing")
	assert_true(bool(game.gs.move("op:" + game.gs.c.cand[0].cls)["ok"]))
	game.gs.move("start")
	game.refresh()
	await _frames(3)
	assert_eq(layer.tabs.shown, PanelTabs.IDS, "with the first operative all three")
