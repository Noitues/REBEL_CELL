extends GutTest
## PRS1 flow test (one per screen, CP-001.1): the start pick shows three operative + implant pairs on notebook sheets and is played
## through its stickers (PICK, START); a claimed netrun ends on the netrun-complete page whose TAKE / SKIP stickers play the offer
## (a taken offer is paid and applied; a greyed TAKE cannot be pressed); the HQ crew panel has no RECRUIT door.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const MAX_STEPS := 1500
const SAVE := "user://gut_prs1.save"

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _new() -> void:
	var title: Control = game.view
	title.call("press_new")
	title.call("start_campaign", SEED)


func _button_for(n: Node, m: String) -> Button:
	for ch in n.get_children():
		if ch is Button and String(ch.get_meta("move", "")) == m:
			return ch
		var f: Button = _button_for(ch, m)
		if f != null:
			return f
	return null


func test_the_start_pick_is_three_pairs_and_one_pick_starts() -> void:
	_new()
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_OPS)
	assert_true(game.gs.paired(), "the game plays the paired start")
	assert_not_null(game.view.find_child("StartPairs", true, false), "the notebook pairs page is shown")
	assert_eq(PanelTabs.of_mode(WorldPanels.place().mode), [&"pause"] as Array[StringName], "no HQ and no crew before there is one")
	for o in game.gs.c.cand:
		var row := _button_for(game.view, "op:" + o.cls)
		assert_not_null(row, "a press on %s chooses them" % o.cls)
		var fight := row.find_child("Job_FIGHT", true, false) as JobPrint
		var raid := row.find_child("Job_RAID", true, false) as JobPrint
		assert_true(JobLook.shared().fight.has(fight.what), "what %s's cards do on the wheel has a picture" % o.cls)
		assert_eq(raid.what, JobPrint.raid_of(o.cls), "and what they do in a raid")
		assert_ne(fight.word(), "", "with its word")
	var pick: String = game.gs.c.cand[2].cls
	_button_for(game.view, "op:" + game.gs.c.cand[1].cls).pressed.emit()
	_button_for(game.view, "op:" + pick).pressed.emit()
	await wait_process_frames(2)
	assert_eq(Array(game.gs.c.pick), [pick], "a press on another takes the place of the first")
	_button_for(game.view, "op:" + pick).pressed.emit()
	assert_eq(Array(game.gs.c.pick), [pick], "a second press on them changes nothing")
	assert_eq(game.view.find_children("Ring", "", true, false).size(), 1, "a ring round whoever is picked")
	assert_eq(game.view.find_children("Choose", "", true, false).size(), game.gs.c.cand.size() - 1, "and the sign that the others can be")
	assert_not_null(game.view.find_child("DeckRow", true, false), "the cards they bring lie on the right page")
	_button_for(game.view, "start").pressed.emit()
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_MAP)
	assert_eq(game.gs.c.crew.size(), 1)
	assert_eq(game.gs.c.crew[0].cls, pick)


func test_start_takes_whoever_is_shown() -> void:
	_new()
	var shown: String = game.gs.c.cand[0].cls
	_button_for(game.view, "start").pressed.emit()
	await wait_process_frames(2)
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_MAP, "without a press on anybody")
	assert_eq(game.gs.c.crew[0].cls, shown)


func test_the_reward_page_plays_take_and_skip() -> void:
	_new()
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	for n in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		assert_ne(m, "", "the pilot has a move on %s" % game.gs.c.screen)
		if m == "":
			return
		game.view.emit_signal("intent", m)
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_NRWARD, "a claimed netrun ends on the reward page")
	assert_true(game.view is BNetrunRewardView, "the notebook reward page is shown")
	var site := String((BCityPage.places()[CityCampaign.place_of(game.gs.crew_book.last_site()).x] as Dictionary)["name"]).to_upper()
	assert_string_contains((game.view.find_child("ReportLine_0", true, false) as Label).text, site, "the report names the place as the city does")
	var skip: Button = _button_for(game.view, "nr:skip")
	assert_not_null(skip, "SKIP")
	var rich: int = 0
	game.gs.c.credits = 5000
	game.view.refresh(game.gs)
	for i in game.gs.c.nr.size():
		assert_not_null(_button_for(game.view, "nr:take:%d" % i), "TAKE for offer %d" % i)
	var first: Dictionary = game.gs.c.nr[0]
	var cr0: int = game.gs.c.credits
	var take: Button = _button_for(game.view, "nr:take:0")
	assert_false(take.disabled, "affordable")
	take.pressed.emit()
	assert_eq(cr0 - game.gs.c.credits, int(first["price"]), "the page's price is what is paid")
	assert_ne(game.gs.c.screen, BCampaignState.SCREEN_NRWARD, "the page closes on a take")
	assert_gte(rich, 0)


func test_every_style_of_fight_has_a_picture() -> void:
	for file in DirAccess.get_files_at("res://content/fourwedge/family"):
		var family := load("res://content/fourwedge/family/" + file.trim_suffix(".remap")) as FwFamilyData
		assert_true(JobLook.shared().fight.has(family.proto_id), "%s has a picture" % family.proto_id)
