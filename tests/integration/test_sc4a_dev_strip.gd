extends GutTest
## SC4a: the dev strip (SEED text, SAVE / LOAD / RESTART FIGHT / LOG) toggles with F3 and starts from the config; the status
## label stays in the tree so the credit flights still land; the WORM panel prompt numbers the picks like the wheel.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = "user://gut_sc4a.save"


func after_each() -> void:
	BView.free_buried()


func _hidden_names() -> Array[String]:
	var out: Array[String] = []
	for n in ["Menu_SAVE", "Menu_LOAD", "Menu_RESTART", "Menu_LOG"]:
		var b: Control = game.find_child(n, true, false) as Control
		assert_not_null(b, n)
		if b != null and not b.visible:
			out.append(n)
	return out



## The raid's upper cards lie under this bar.
func test_the_empty_bar_takes_no_press() -> void:
	assert_eq((game.get_node("TopBar") as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_dev_strip_defaults_from_the_config_and_f3_toggles_it() -> void:
	var cc: CampaignConfigData = load("res://content/config/campaign_config.tres")
	assert_eq(game.dev_strip, cc.b_dev_strip, "starts from the config")
	assert_false(game.dev_strip, "hidden by default")
	game.set_dev_strip(true)
	game.new_campaign(SEED)
	var status: Label = game.get_node("TopBar/Status") as Label
	assert_string_contains(status.text, "SEED %d" % SEED)
	assert_eq(_hidden_names().size(), 0)
	var before: Array[Vector2] = game._reward_targets()
	var f3 := InputEventKey.new()
	f3.keycode = KEY_F2
	f3.pressed = true
	game._unhandled_key_input(f3)
	assert_false(game.dev_strip)
	assert_eq(_hidden_names().size(), 4, "SAVE, LOAD, RESTART FIGHT and LOG hide")
	assert_true(WorldPanels.layer().tabs.visible, "PAUSE, HQ and CREW stay")
	assert_false(status.text.contains("SEED"), "no SEED in the player view")
	# HUD1: the Heat / HQ / credits facts are the HUD bar's now; the label only carries the dev SEED words
	assert_eq(status.text, "", "the status label is empty without the dev strip")
	assert_true(game.hud.stats.items.size() >= 3, "the HUD bar carries HQ, credits and crew")
	assert_false(game.hud.visible, "but not over the page of the first operative: it is whole")
	assert_true(status.is_inside_tree(), "the status label still anchors the credit flights")
	assert_eq(game._reward_targets(), before, "the flights land at the same purse")
	game._unhandled_key_input(f3)
	assert_true(game.dev_strip)
	assert_eq(_hidden_names().size(), 0)
	assert_string_contains(status.text, "SEED %d" % SEED)


func test_worm_prompt_uses_the_wheels_pick_numbers() -> void:
	var gs := TakeoverCampaign.new_campaign(SEED)
	var Driver := preload("res://tests/helpers/b_flow_driver.gd")
	var found: bool = false
	for n in 1500:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			var fs := TakeoverSession.make(gs.c.fight.copy(), gs.K)
			for c in fs.s.deck.hand:
				if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target):
					continue
				for i in fs.s.segs.size():
					if not fs.can_target(c, i):
						continue
					var a: Dictionary = DefaceMarks.aim(fs, c, i)
					var words: PackedStringArray = DefaceMarks.pick_words(a, fs.s.segs)
					assert_eq(words.size(), (a["picks"] as Array).size())
					for k in words.size():
						var p: Dictionary = a["picks"][k]
						assert_eq(words[k], "%s %d" % [fs.s.segs[int(p["seg"])].type, int(p["n"])], "type + the wheel's pick number")
						assert_eq(int(p["n"]), k + 1, "pick order = list order")
						found = found or words.size() > 1
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
		if found:
			break
	assert_true(found, "a multi-pick program (WORM) was checked")


## DV1: flag off (the shipped default) = no dev strip node visible on any screen; F2 shows it, F2 hides it again.
func test_flag_off_hides_every_dev_node_on_each_screen_and_f2_shows_it() -> void:
	assert_false(game.dev_strip)
	var f2 := InputEventKey.new()
	f2.keycode = KEY_F2
	f2.pressed = true
	var shot: Dictionary = {}
	game.new_campaign(SEED)
	for n in 600:
		var screen: String = game.gs.c.screen
		if not shot.has(screen):
			shot[screen] = true
			assert_eq(_hidden_names().size(), 4, "%s: no dev buttons in player view" % screen)
			assert_false((game.get_node("LogPanel") as Control).visible, "%s: no log panel" % screen)
			assert_eq((game.get_node("TopBar/Status") as Label).text, "", "%s: no SEED text" % screen)
		var m: String = preload("res://tests/helpers/b_flow_driver.gd").next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m).get("ok", false)):
			break
	assert_gt(shot.size(), 1, "more than one screen was checked")
	game._unhandled_key_input(f2)
	assert_true(game.dev_strip)
	assert_eq(_hidden_names().size(), 0, "F2 shows the strip")
	game._unhandled_key_input(f2)
	assert_false(game.dev_strip)
