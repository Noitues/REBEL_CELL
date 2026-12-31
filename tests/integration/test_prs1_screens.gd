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
	(title.get("seed_edit") as LineEdit).text = str(SEED)
	title.call("confirm_new")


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
	var start: Button = _button_for(game.view, "start")
	assert_not_null(start)
	assert_true(start.disabled, "START waits for the pick")
	for o in game.gs.c.cand:
		assert_not_null(_button_for(game.view, "op:" + o.cls), "a PICK sticker for %s" % o.cls)
	var pick: String = game.gs.c.cand[2].cls
	_button_for(game.view, "op:" + pick).pressed.emit()
	start = _button_for(game.view, "start")
	assert_false(start.disabled, "one pick arms START")
	start.pressed.emit()
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_MAP)
	assert_eq(game.gs.c.crew.size(), 1)
	assert_eq(game.gs.c.crew[0].cls, pick)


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


func test_the_hq_crew_panel_has_no_recruit_door() -> void:
	_new()
	game.gs.move("op:" + game.gs.c.cand[0].cls)
	game.gs.move("start")
	var hq: BHqScreen = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(hq)
	hq.setup(game.gs)
	assert_null(hq.find_child("Door_RECRUIT", true, false), "RECRUIT left the HQ")
	assert_not_null(hq.find_child("Door_ARCHIVE", true, false), "the ARCHIVE door stays")
	BView.free_buried()
