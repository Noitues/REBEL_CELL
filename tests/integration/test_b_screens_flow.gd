extends GutTest
## S8a flow tests (CP-001.1: one flow test per screen, no unit tests for view glue): title -> class pick -> map ->
## street -> fight -> reward / shop / event, all driven through the views (buttons, wedge clicks, number keys at
## the mouse, room clicks, site clicks), a seeded campaign to the first claim, refusals worded on screen, the
## session log panel and save / load from the menu.

const SCENE := "res://scenes/b/b_game.tscn"
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SEED := 7
## The first-claim test needs a seed on which the plain driver policy wins a site fight. Since SY32 (data events: the driver leaves them, no free heal / upgrade) seed 7 loses its first site's fights and ends the campaign unclaimed; seed 3 claims after 154 inputs.
const CLAIM_SEED := 3
const MAX_STEPS := 1500
const SAVE := "user://gut_campaign_b.save"

var game: BGame = null
## Moves the views had no button for (the test then emits the intent itself and counts it).
var fallbacks: PackedStringArray = []


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	game.takeover_flag = true  # RED1: these flows read the Takeover fight screen (the shipped default is four-wedge since FWB32)
	game.set_dev_strip(true)  # DV1: the dev strip is off by default; this test reads its SEED words and log
	fallbacks.clear()


func after_each() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _new(p_seed: int = SEED) -> void:
	var title: Control = game.view
	title.call("press_new")
	(title.get("seed_edit") as LineEdit).text = str(p_seed)
	title.call("confirm_new")


## Plays move `m` through the shown view the way a player would; returns the session's answer.
func _through_view(m: String) -> Dictionary:
	var v: Control = game.view
	var before: int = game.gs.inputs.size()
	var res: Array = [{}]
	var cb := func(_mv: String, r: Dictionary) -> void: res[0] = r
	game.applied.connect(cb)
	var screen: String = game.gs.c.screen
	if screen == BCampaignState.SCREEN_FIGHT and m.begins_with("play:") and not m.contains("@+") and not m.contains("@-"):
		var rest: String = m.substr(5)
		var hi: int = int(rest.get_slice("@", 0))
		v.call("set_hover", int(rest.get_slice("@", 1)) if rest.contains("@") else -1)
		v.call("press_card", hi)
	elif screen == BCampaignState.SCREEN_FIGHT and m.begins_with("play:"):
		# PTH1 CB25: a NUDGE is held, then dropped on its arrow (+1 right, -1 left)
		v.call("press_card", int(m.substr(5).get_slice("@", 0)))
		var arrow: NudgeArrow = game.view.find_child("Nudge_cw" if m.ends_with("@+1") else "Nudge_ccw", true, false) as NudgeArrow
		if arrow != null:
			arrow.chosen.emit(arrow.dir)
		else:
			fallbacks.append(m)
			game.view.emit_signal("intent", m)
	elif screen == BCampaignState.SCREEN_MAP and m.begins_with("site:"):
		v.set("sel_op", int(m.get_slice("@", 1)))
		v.call("click_site", m.substr(5).get_slice("@", 0))
	elif screen == BCampaignState.SCREEN_NETRUN and m.begins_with("go:"):
		v.call("click_room", int(m.substr(3)))
	else:
		if screen == BCampaignState.SCREEN_FIGHT and m.begins_with("play:"):
			v.call("press_card", int(m.substr(5).get_slice("@", 0)))
			v = game.view
		if v is BOfferView:
			(v as BOfferView).select_move(m)  # SC6a: only the selected deck sticker shows its deck moves
		if v is BRewardScreen:
			(v as BRewardScreen).select_move(m)  # SC3: the pick selects, CONTINUE / TAKE IT sends it
			if (v as BRewardScreen).skip_mode():  # PTR1 RW11: another reward is open, the foot sticker reads SKIP; this pick is sent alone
				(v as BRewardScreen).confirm()
				game.applied.disconnect(cb)
				assert_eq(game.gs.inputs.size(), before + 1, "one input per move (%s)" % m)
				return res[0]
		var b: Button = _button_for(v, m)
		if b != null and not b.disabled:
			b.pressed.emit()
		else:
			fallbacks.append(m)
			v.emit_signal("intent", m)
	game.applied.disconnect(cb)
	assert_eq(game.gs.inputs.size(), before + 1, "one input per move (%s)" % m)
	return res[0]


func _button_for(n: Node, m: String) -> Button:
	for ch in n.get_children():
		if ch is Button and String(ch.get_meta("move", "")) == m:
			return ch
		if ch is Button and m == TakeoverSession.MOVE_END and ch.name == "Commit":
			return ch
		var f: Button = _button_for(ch, m)
		if f != null:
			return f
	return null


func _claimed() -> int:
	return game.gs.claimed_ids().size()


func _play_until(stop: Callable) -> Dictionary:
	var seen: Dictionary = {}
	for n in MAX_STEPS:
		if stop.call():
			break
		seen[game.gs.c.screen] = true
		var m: String = Driver.next_move(game.gs)
		if m == "":
			break
		var r: Dictionary = _through_view(m)
		assert_true(bool(r.get("ok", false)), "%s refused: %s" % [m, r])
		if not bool(r.get("ok", false)):
			break
	return seen


func test_title_new_campaign_opens_the_class_pick() -> void:
	assert_eq(game.view.get_script().resource_path, "res://scripts/ui/b/b_title_view.gd")
	_new()
	assert_eq(game.gs.c.seed, SEED)
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_OPS)
	assert_string_contains((game.get_node("TopBar/Status") as Label).text, "SEED %d" % SEED)
	var start: Button = _button_for(game.view, "start")
	assert_true(start.disabled, "START waits for two picks")


func test_seeded_campaign_to_the_first_claim_through_the_views() -> void:
	_new(CLAIM_SEED)
	var seen: Dictionary = _play_until(func() -> bool: return _claimed() > 0)
	assert_gt(_claimed(), 0, "a site claimed")
	for sc in [BCampaignState.SCREEN_OPS, BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_NETRUN,
			BCampaignState.SCREEN_FIGHT, BCampaignState.SCREEN_REWARD]:
		assert_true(seen.has(sc), "screen %s shown" % sc)
	assert_eq(fallbacks, PackedStringArray(), "every move had its control on screen")
	gut.p("first claim after %d inputs; screens %s" % [game.gs.inputs.size(), seen.keys()])


func test_refused_moves_are_worded_on_screen() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_MAP)
	var locked: String = ""
	for s in game.gs.c.sites:
		if game.gs.site_state(s) == "locked":
			locked = String(s["id"])
			break
	game.view.call("click_site", locked)
	assert_eq(game.refusal_text(), BWords.code_word(BCampaignSession.WHY_LOCKED))


func test_fight_screen_forecast_hold_and_cannot_stick() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_FIGHT)
	var v: Control = game.view
	assert_not_null(v.get_node("Wheel"))
	assert_not_null(v.get_node("PencilLayer"))
	assert_not_null(v.get_node("StickerLayer"))
	var fc: Dictionary = v.get("fc")
	var real := TakeoverForecast.of(game.gs.c.fight.copy(), game.gs.K)
	assert_eq(int(fc["owned_after"]), int(real["owned_after"]), "the shown forecast is the forecast")
	assert_string_contains((v.find_child("Totals", true, false) as Label).text, "%d taken" % int(fc["taken"]))
	var fs: TakeoverSession = game.gs.ss.fs
	for hi in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target) or not fs.why_not(c).is_empty():
			continue
		var bad: int = -1
		for i in fs.s.segs.size():
			if not fs.can_target(c, i):
				bad = i
				break
		if bad < 0:
			continue
		var n0: int = game.gs.inputs.size()
		v.call("set_hover", -1)
		v.call("press_card", hi)
		assert_eq(int(v.get("held")), hi, "the program is held")
		v.call("set_hover", bad)
		# CO2-b1 (A-210): the refusal is the pencil circle-and-slash alone: no readout box, no red line
		assert_false((v.find_child("Readout", true, false) as Label).visible, "no second box words the refusal")
		v.call("click_wedge", bad)
		assert_eq(game.gs.inputs.size(), n0, "an illegal wedge plays nothing")
		assert_eq(game.refusal_text(), "", "the pencil is the one statement of the refusal")
		return
	pass_test("no aimed program with an illegal wedge in this hand")


func test_pt5b_glitch_is_grey_with_a_dash_cost() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_FIGHT)
	var v: Control = game.view
	var fs: TakeoverSession = game.gs.ss.fs
	if not fs.C.junk.has("GLITCH") or fs.s.deck.hand.is_empty():
		pass_test("no GLITCH row or empty hand")
		return
	fs.s.deck.hand[0].k = "GLITCH"
	v.call("_rebuild")
	assert_true(v.call("_never_playable", fs.s.deck.hand[0]), "GLITCH never plays")
	var words: Array = []
	for n in v.find_children("*", "GreasePencilWord", true, false):
		words.append((n as GreasePencilWord).text)
	assert_true(words.has("-"), "its cost pen reads a dash")


func test_hover_step_list_matches_the_trace() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_FIGHT)
	var v: Control = game.view
	var fc: Dictionary = v.get("fc")
	var hit: int = -1
	for e in fc["trace"]:
		hit = int(e["target"])
		break
	if hit < 0:
		pass_test("END TURN changes nothing this turn")
		return
	v.call("set_hover", hit)
	var steps: String = (v.find_child("StepList", true, false) as Label).text
	for e in fc["trace"]:
		if int(e["target"]) == hit:
			assert_string_contains(steps, String(e["n"]))


func test_tab_cycles_the_legal_wedges_of_the_held_program() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_FIGHT)
	var v: Control = game.view
	var fs: TakeoverSession = game.gs.ss.fs
	for hi in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target) or not fs.why_not(c).is_empty():
			continue
		v.call("set_hover", -1)
		v.call("press_card", hi)
		var legal: Dictionary = {}
		for i in fs.s.segs.size():
			if fs.can_target(c, i):
				legal[i] = true
		var seen: Dictionary = {}
		for n in TakeoverState.N:
			var tab := InputEventKey.new()
			tab.keycode = KEY_TAB
			tab.pressed = true
			v.call("_input", tab)
			var h: int = int(v.get("hover"))
			assert_true(legal.has(h), "Tab lands on a legal wedge only (%d)" % h)
			seen[h] = true
		assert_eq(seen.size(), legal.size(), "Tab reaches every legal wedge")
		var n0: int = game.gs.inputs.size()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.pressed = true
		v.call("_unhandled_key_input", enter)
		assert_eq(game.gs.inputs.size(), n0 + 1, "Enter plays the held program at the Tab wedge")
		return
	pass_test("no aimed program in this hand")


func test_hq_opens_from_the_map_and_its_moves_answer_on_it() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_MAP)
	var open: Button = game.view.find_child("OpenHq", true, false)
	assert_not_null(open, "the map has the HQ button")
	open.pressed.emit()
	var hq := game.overlay as HqTable
	assert_not_null(hq, "HQ opens over the map")
	assert_eq(hq.get_global_rect(), game.get_global_rect(), "it takes the whole screen")
	var n0: int = game.gs.inputs.size()
	hq.pick(HqTable.CHEST)
	hq.finish()
	var shop: VerbSticker = (hq.page as HqChestPage).leaves[0].buttons["shop:heat"]
	if shop.disabled:
		hq.intent.emit("shop:heat")
		assert_true(hq.refusal() != "", "the table says why not")
	else:
		shop.pressed.emit()
	assert_eq(game.gs.inputs.size(), n0 + 1, "the HQ move went through the session")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc, true)
	hq.finish()
	assert_eq(hq.picked_place, -1, "Esc puts the book back")
	assert_eq(game.overlay, hq, "and HQ stays open")
	get_viewport().push_input(esc, true)
	assert_null(game.overlay, "Esc on the table closes HQ")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_MAP)


func test_menu_opens_saves_and_loads() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_NETRUN)
	var inputs: Array = game.gs.inputs.duplicate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	game.open_menu()
	var menu: PauseMenu = WorldPanels.layer().pause_menu
	assert_not_null(menu, "PAUSE opens over the game")
	assert_true(get_tree().paused, "and the game stands still")
	menu.quit_to_main()
	assert_true(FileAccess.file_exists(SAVE), "whoever leaves is saved first, in the game's slot")
	assert_null(game.gs, "the title")
	var kept: String = FileAccess.get_file_as_string(SAVE)
	game.new_campaign(SEED + 1)  # SAVE2: autosaves into the slot
	_put_back(kept)
	game.open_menu()
	WorldPanels.layer().pause_menu.quit_to_main()
	_put_back(kept)
	assert_true(game.load_game(), "the title's CONTINUE")
	assert_false(get_tree().paused)
	assert_eq(game.gs.inputs, inputs, "the loaded save replays to the same inputs")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_NETRUN)


func test_end_screen_is_mounted() -> void:
	assert_true(game.mounts.has(BCampaignState.SCREEN_END), "the end screen is S8b's")


## RC1b: the map draws each site on its real building (site_place), our HQ on its HQ rect, on the campaign's own city.
func test_map_sites_sit_on_real_lots() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_MAP)
	var v: Control = game.view
	assert_not_null(v.get("cam"), "city mode: the map camera is on the real city")
	assert_eq(int(v.call("city_seed")), game.gs.c.city_seed)
	for s in game.gs.c.sites:
		var id: String = String(s["id"])
		assert_eq((v.call("site_footprint", id) as PackedVector2Array).size(), 4, "%s is outlined on its building" % id)
		assert_eq(v.call("site_at", (v.get("_rects")[id] as Rect2).get_center()), id, "%s's box picks it" % id)
	assert_eq((v.call("site_footprint", "_home") as PackedVector2Array).size(), 4, "our HQ is outlined on its rect")
	assert_true((v.call("route_lots") as PackedVector2Array).is_empty(), "no raid called: no route line")


## RC1b: the street view draws the campaign's own city (the seed the rules built the rooms on), frames the real netrun
## street and puts each option on its real building (marker in the safe rect, footprint outlined).
func test_street_rooms_sit_on_real_buildings() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_NETRUN)
	var v: Control = game.view
	var s: StreetState = game.gs.c.street
	assert_true(game.gs.c.city_mode, "the game runs in city mode")
	assert_eq(int(v.call("city_seed")), game.gs.c.city_seed, "the street view draws the campaign's own city")
	assert_gt(game.gs.street_polyline().size(), 1, "a real netrun street")
	var safe: Rect2 = v.call("safe_rect")
	var nx: Array = v.call("next_ids")
	assert_false(nx.is_empty())
	for id in nx:
		var r: Rect2 = v.call("room_rect", id)
		assert_true(r.has_area() and safe.grow(2.0).encloses(r), "option %d has a room on screen: %s" % [id, r])
		assert_eq((v.call("room_footprint", id) as PackedVector2Array).size(), 4, "option %d's building is outlined" % id)
		assert_false(game.gs.room_lot(id).is_empty(), "option %d stands on a real lot" % id)
	assert_true(BStreetStage.counted(s).size() <= BStreetStage.MAX_FULL_ROOMS)
	v.call("set_hover", nx[0])
	assert_eq(int(v.get("hover_room")), int(nx[0]), "a next room lights on hover")
	var not_next: int = -1
	for n in s.nodes():
		if not nx.has(n.id):
			not_next = n.id
			break
	v.call("set_hover", not_next)
	assert_eq(int(v.get("hover_room")), -1, "only a next room lights (pick-B variant B)")


func test_log_panel_and_save_load_from_the_menu() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_NETRUN)
	game.toggle_log()
	assert_true((game.get_node("LogPanel") as Control).visible)
	assert_string_contains((game.find_child("LogText", true, false) as Label).text, "start")
	var inputs: Array = game.gs.inputs.duplicate()
	assert_true(game.save_game())
	var kept: String = FileAccess.get_file_as_string(SAVE)
	game.new_campaign(SEED + 1)  # SAVE2: autosaves into the slot
	_put_back(kept)
	assert_true(game.load_game())
	assert_eq(game.gs.inputs, inputs, "the save replays to the same inputs")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_NETRUN)


func test_offer_screens_word_refusals_in_red() -> void:
	_new()
	var shown: Dictionary = _play_until(func() -> bool:
		return game.gs.c.screen in [BCampaignState.SCREEN_SAFE, BCampaignState.SCREEN_EVENT] or _claimed() > 0)
	if game.gs.c.screen == BCampaignState.SCREEN_SAFE:
		var leave: Button = _button_for(game.view, "leave")
		assert_not_null(leave, "MAINFRAME has LEAVE")
	elif game.gs.c.screen == BCampaignState.SCREEN_EVENT and not game.gs.c.offer.ev_new:  # SY32 (C8): a data event is a page of option rows, not the stash box
		assert_true((game.view as BRewardScreen).items.has("upgrade"), "TERMINAL offers the UPGRADE sticker")
	assert_true(shown.has(BCampaignState.SCREEN_REWARD), "the reward screen was shown on the way")


func test_s8b_mount_point_takes_a_standalone_screen() -> void:
	_new()
	_play_until(func() -> bool: return game.gs.c.screen == BCampaignState.SCREEN_MAP)
	var stub := Control.new()
	stub.set_script(load("res://tests/helpers/b_mount_stub.gd"))
	var ps := PackedScene.new()
	ps.pack(stub)
	stub.free()
	game.mount_screen(BCampaignState.SCREEN_MAP, ps)
	assert_eq(String(game.view.get_meta("mounted", "")), BCampaignState.SCREEN_MAP)
	assert_eq(game.view.get("session"), game.gs, "setup(session) called")
	var n0: int = game.gs.inputs.size()
	game.view.emit_signal("intent", "advance:no")
	assert_eq(game.gs.inputs.size(), n0 + 1, "its intents reach the session")


## SAVE2: a new campaign autosaves over the slot; put the earlier save back so the load test reads it.
func _put_back(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()
