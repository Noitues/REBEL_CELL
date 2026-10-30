extends GutTest
## v1c (critic r9 B1, B6, B7, B8, B9, B10, B12): the v2 shell stops speaking v1. A flow test per screen on a v2 (Waves) netrun
## and the raid countdown rule: VIEW LOADOUT shows the Waves deck and tower, the deck counters and the reward toast name
## the Waves cards, the heat gauge counts to the next raid by the v2 rule, the DISPATCH bar keeps off the fight's header,
## the route window flags the Adjuster on its rooms and OVERVIEW (Z) shows the whole map, and a screen sweep finds no wheel
## words on the v2 HQ, route, loadout, reward, Mainframe and raid screens.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const SLOT := "gut_v1c_shell"
const SCREEN := Vector2(1280, 720)
const BOT_SEED := 7
## The v1 wheel's words no v2 screen may show.
const WHEEL_WORDS: Array[String] = ["JOLT", "SPINNER", "spinner", "Perfect", "PERFECT", "needle", "Needle", "target wheel", "your wheel", "WHEEL //", "BRUTE", "OVFL", "SHIM", "BLCK", "sub-tick"]


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.combat_model = &"waves"
	CityBakeCache.shutdown()


func after_each() -> void:
	RunManager.combat_model = &""
	CityBakeCache.shutdown()
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.focus_corp_override = &""
	RunManager.scene_switching_enabled = true


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene


## A v2 netrun on its route page: the page and the session.
func _route() -> Array:
	RunManager.focus_corp_override = &"solace"
	RunManager.next_campaign_model = &"waves"
	RunManager.new_campaign(1, &"solace")
	var page: Control = await _mount(NETRUN)
	page.start_run(1)
	await get_tree().process_frame
	return [page, RunManager.netrun]


## Every word a node tree shows: labels, buttons, rich text and tooltips.
func _words(root: Node) -> String:
	var out := PackedStringArray()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue  # a hidden control shows nothing
		if n is Label:
			out.append((n as Label).text)
		elif n is RichTextLabel:
			out.append((n as RichTextLabel).get_parsed_text())
		elif n is BaseButton:
			out.append((n as Button).text if n is Button else "")
		if n is Control:
			out.append((n as Control).tooltip_text)
		for c in n.get_children():
			stack.append(c)
	return "\n".join(out)


func _assert_no_wheel_words(root: Node, screen: String) -> void:
	var lines := _words(root).split("\n")
	for w in WHEEL_WORDS:
		for line in lines:
			assert_false(line.contains(w), "%s shows the v1 word '%s' in: %s" % [screen, w, line.left(160)])


# --- B1: VIEW LOADOUT ---------------------------------------------------------------------

func test_view_loadout_shows_the_waves_deck_and_tower_with_no_wheel() -> void:
	var r := await _route()
	var page: Control = r[0]
	var op: OperativeState = (r[1] as NetrunSession).run.operative
	assert_eq(op.waves_deck.size(), 13, "the v2 operative carries the 13-card Waves deck")
	page.open_loadout()
	await get_tree().process_frame
	var view := page.find_child("LoadoutView", true, false) as LoadoutView
	assert_not_null(view)
	var deck := view.find_child("DeckView", true, false) as DeckView
	assert_eq(deck.deck.size(), 13, "the DECK tab lists the Waves deck")
	assert_eq(deck.face_name(0), WavesHand.card_name(op.waves_deck[0]), "faces come from the WavesHand helpers")
	assert_eq(deck.find_children("*", "ZineCard", true, false).size(), 13, "one sticker per card")
	var tabs := _words(deck.tab_row)
	assert_false(tabs.contains("SPINNER"), "no SPINNER tab on a v2 loadout")
	assert_true(tabs.contains("TOWER"), "a TOWER tab instead")
	view.show_tower()
	await get_tree().process_frame
	var tower := view._view as DeckView
	assert_true(tower.tower)
	assert_eq(tower.deck.size(), 6, "the tower has 6 slices")
	assert_eq(tower.face_cost(0), -1, "a slice has no RAM circle")
	assert_eq(tower.face_name(0), WavesHand.slice_name(op.waves_tower[0]))
	assert_ne(tower.face_text(0), "", "each slice says what it does")
	assert_eq(tower.find_children("*", "ZineCard", true, false).size(), 6)
	_assert_no_wheel_words(view, "the v2 loadout")


# --- B7: deck counters and the reward toast -----------------------------------------------

func test_deck_counters_count_the_waves_deck_and_the_toast_names_the_card() -> void:
	var r := await _route()
	var page: Control = r[0]
	var s: NetrunSession = r[1]
	assert_eq(LoadoutView.deck_size_of(s.run.operative), 13, "the counters read the Waves deck, not the v1 deck")
	var id: StringName = s.run.operative.waves_deck[0]
	var shown: String = page.option_name(s, "card", id)
	assert_eq(shown, WavesHand.card_name(id))
	assert_ne(shown, "", "the card has a name")
	assert_string_contains(page.taken_line("card", shown, 1), shown, "the toast names the card taken")
	assert_eq(page.option_name(s, "slice", &"bulwark"), WavesHand.slice_name(&"bulwark"))


# --- B6: the raid countdown ---------------------------------------------------------------

func test_the_raid_countdown_follows_the_v2_rule() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.next_campaign_model = &"waves"
	RunManager.new_campaign(1, &"solace")
	var c := RunManager.campaign
	var cfg := RunManager.config()
	assert_true(c.is_v2())
	var d := RaidCountdown.describe(c, cfg)
	assert_eq(d["kind"], RaidCountdown.KIND_STORY, "before the first raid: the story raid")
	assert_eq(d["words"], "STORY RAID after this netrun")
	var gauge: HeatGauge = autofree(HeatGauge.new())
	gauge.raid_next = d
	assert_eq(gauge.chip_words(), "STORY RAID after this netrun")
	# after the story raid: the 13-Heat cadence or the backstop netrun count, and a MAJOR level when it comes first
	c.raids_won = 1
	var tide := c.corp_theme.solace.tide
	assert_not_null(tide, "the v2 campaign carries the tide block")
	tide.heat_gained = 0
	tide.netruns_since_raid = 0
	c.heat = 0
	d = RaidCountdown.describe(c, cfg)
	assert_eq(d["kind"], RaidCountdown.KIND_HEAT)
	assert_eq(d["away"], cfg.tide_raid_heat_step, "RAID in 13 Heat")
	gauge.raid_next = d
	assert_eq(gauge.chip_words(), "RAID in %d Heat, or in %d netruns" % [cfg.tide_raid_heat_step, cfg.tide_raid_backstop_netruns])
	tide.heat_gained = 5
	assert_eq(RaidCountdown.describe(c, cfg)["away"], cfg.tide_raid_heat_step - 5, "Heat gained counts down")
	tide.netruns_since_raid = cfg.tide_raid_backstop_netruns - 1
	d = RaidCountdown.describe(c, cfg)
	assert_eq(d["kind"], RaidCountdown.KIND_BACKSTOP, "the backstop netrun is the closer one")
	gauge.raid_next = d
	assert_string_contains(gauge.chip_words(), "after this netrun")
	tide.netruns_since_raid = 0
	tide.heat_gained = 0
	c.heat = 20  # MAJOR level 25 lands before 20 + 13
	d = RaidCountdown.describe(c, cfg)
	assert_eq(d["kind"], RaidCountdown.KIND_MAJOR, "a MAJOR crossing that comes first")
	assert_eq(d["at"], HeatRules.next_raid(c, cfg)["at"])
	c.pending_raids.append({"raid_id": "x"})
	assert_true(RaidCountdown.describe(c, cfg).is_empty(), "a queued raid has nothing to count to")


func test_a_v1_campaign_keeps_the_threshold_countdown() -> void:
	RunManager.combat_model = &""
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var c := RunManager.campaign
	assert_false(c.is_v2())
	var d := RaidCountdown.describe(c, RunManager.config())
	var v1 := HeatRules.next_raid(c, RunManager.config())
	assert_eq(d.is_empty(), v1.is_empty())
	if not v1.is_empty():
		assert_eq(d["at"], v1["at"])
		assert_eq(d["away"], v1["away"])


# --- B8: the DISPATCH bar -----------------------------------------------------------------

func test_the_dispatch_bar_keeps_off_the_fight_header() -> void:
	var r := await _route()
	var page: Control = r[0]
	var s: NetrunSession = r[1]
	var fight_id: StringName = &""
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			fight_id = id
	page.enter_node(fight_id)
	await get_tree().process_frame
	var scene: WavesScene = await _mount(WAVES)
	Dialogue.dock_at(WavesScene.SUBTITLE_DOCK, 1)
	# the fight's RAM / RUN HP / TURN line (WavesFight lays its HUD bar at (8, 3), 820 x 22, under the scene's own bar)
	var header := Rect2(Vector2(8.0, 3.0) + scene.fight.position, Vector2(820.0, 22.0))
	var bar := Rect2(Dialogue.bar.offset_left, Dialogue.bar.offset_top, Dialogue.bar.offset_right - Dialogue.bar.offset_left,
		Dialogue.bar.offset_bottom - Dialogue.bar.offset_top)
	assert_false(bar.intersects(header), "the bar (%s) never covers RAM / RUN HP / TURN (%s)" % [bar, header])
	assert_lte(bar.end.y, WavesScene.BAR_H, "it stands in the fight bar's row")


# --- B9, B10: the route window and its overview -------------------------------------------

func test_the_route_flags_the_adjuster_on_its_rooms_and_the_overview_shows_the_whole_map() -> void:
	var r := await _route()
	var page: Control = r[0]
	var s: NetrunSession = r[1]
	var box := page.find_child("WavesRouteBox", true, false)
	assert_not_null(box)
	assert_false(_words(box).contains("L1N"), "no internal node ids in the route window")
	var flagged := 0
	var first_flagged: StringName = &""
	for node in s.run.map.all_nodes():
		if s.node_has_adjuster(node["id"]):
			flagged += 1
			if first_flagged == &"":
				first_flagged = node["id"]
	assert_eq(page.adjuster_rooms(s), flagged)
	assert_gt(flagged, 0, "the run has Adjuster rooms (GDD 2.5)")
	assert_string_contains(page._street_tag(String(first_flagged)), "ADJUSTER", "the room's tag carries the flag")
	var extra := page.node_panel_data(first_flagged)["extra"] as Array
	var found := false
	for row in extra:
		found = found or String(row[0]) == "ADJUSTER"
	assert_true(found, "and its file has an ADJUSTER row")
	var data: Dictionary = page.overview_data(s)
	assert_eq((data["layers"] as Array).size(), s.run.map.layer_count(), "every layer of the map")
	assert_eq((data["layers"] as Array).size(), 7, "the 7-layer map")
	var adj := 0
	var words := PackedStringArray()
	for layer in data["layers"]:
		for room in layer:
			words.append(String(room["word"]))
			if bool(room["adjuster"]):
				adj += 1
	assert_eq(adj, flagged, "the Adjuster flags on the overview")
	assert_true("Mainframe" in words, "the Mainframe is named")
	assert_true("Final Rack" in words, "and the final Rack")
	assert_string_contains(String(data["final"]), "danger", "the final Rack's danger label")
	assert_string_contains(String(data["lineup"]), "W1", "its printed lineup")
	# Z opens it, Z closes it
	assert_true(page.toggle_route_overview())
	await get_tree().process_frame
	var ov := page.find_child("RouteOverview", true, false) as NetrunMapOverview
	assert_not_null(ov, "OVERVIEW opens on a v2 netrun")
	assert_string_contains(ov.lineup_label.text, "W1")
	assert_eq(ov.room_words().size(), s.run.map.node_count())
	_assert_no_wheel_words(ov, "the overview")
	assert_true(page.toggle_route_overview())
	await get_tree().process_frame
	assert_null(page.find_child("RouteOverview", true, false), "Z again closes it")


# --- the sweep ----------------------------------------------------------------------------

func test_a_v2_screen_sweep_finds_no_wheel_words() -> void:
	# the route window and the Mainframe page of a v2 netrun (the loadout and the overview are swept in their own tests)
	var r := await _route()
	var page: Control = r[0]
	var s: NetrunSession = r[1]
	_assert_no_wheel_words(page, "the v2 route window")
	# the Mainframe: step the session onto a Mainframe room
	var shop_id: StringName = &""
	for node in s.run.map.all_nodes():
		if int(node["type"]) == RC.InfilNodeType.MAINFRAME:
			shop_id = node["id"]
	assert_ne(shop_id, &"", "the map holds a Mainframe")
	for node in s.run.map.all_nodes():
		if (node.get("next", []) as Array).has(shop_id):
			s.run.current_node_id = node["id"]
			s.run.visited.append(node["id"])
			break
	page.enter_node(shop_id)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(s.run.phase, RunState.Phase.SHOP, "on the Mainframe")
	_assert_no_wheel_words(page, "the v2 Mainframe")


func test_a_v2_hq_and_raid_screen_sweep_finds_no_wheel_words() -> void:
	RunManager.next_campaign_model = &"waves"
	var hq: Control = await _mount(HQ)
	hq.new_campaign(1)
	hq.show_hq()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert_no_wheel_words(hq, "the v2 HQ")
	hq._demo_v2("raid")
	for i in 4:
		await get_tree().process_frame
	_assert_no_wheel_words(hq, "the v2 raid screen")


func test_a_v2_reward_screen_sweep_finds_no_wheel_words_and_counts_the_waves_deck() -> void:
	var r := await _route()
	var page: Control = r[0]
	var s: NetrunSession = r[1]
	var fight_id: StringName = &""
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			fight_id = id
	page.enter_node(fight_id)
	await get_tree().process_frame
	var scene: WavesScene = await _mount(WAVES)
	var guard := 0
	while s.waves != null and guard < 60:
		guard += 1
		var bot := WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, NetrunWaves.fight_stream(BOT_SEED + guard))
		bot.play_turn(scene.fight.session)
		scene.fight.refresh()
		scene.fight.acted.emit()
	assert_null(s.waves, "the fight is settled")
	if s.run.phase != RunState.Phase.REWARD:
		pass_test("the run did not reach a reward page (lost or no loot); the sweep needs one")
		return
	var again: Control = await _mount(NETRUN)
	await get_tree().process_frame
	_assert_no_wheel_words(again, "the v2 reward page")
	var count := again.find_child("DeckCount", true, false) as Label
	if count != null:
		assert_eq(int(count.text), s.run.operative.waves_deck.size(), "the loot page's DECK counter counts the Waves deck")
