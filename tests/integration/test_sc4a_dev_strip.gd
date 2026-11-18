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


func test_dev_strip_defaults_from_the_config_and_f3_toggles_it() -> void:
	var cc: CampaignConfigData = load("res://content/config/campaign_config.tres")
	assert_eq(game.dev_strip, cc.b_dev_strip, "starts from the config")
	assert_true(game.dev_strip, "shown by default")
	game.new_campaign(SEED)
	var status: Label = game.get_node("TopBar/Status") as Label
	assert_string_contains(status.text, "SEED %d" % SEED)
	assert_eq(_hidden_names().size(), 0)
	var before: Array[Vector2] = game._reward_targets()
	var f3 := InputEventKey.new()
	f3.keycode = KEY_F3
	f3.pressed = true
	game._unhandled_key_input(f3)
	assert_false(game.dev_strip)
	assert_eq(_hidden_names().size(), 4, "SAVE, LOAD, RESTART FIGHT and LOG hide")
	assert_true((game.find_child("Menu_MENU", true, false) as Control).visible, "MENU stays")
	assert_false(status.text.contains("SEED"), "no SEED in the player view")
	# HUD1: the Heat / HQ / credits facts are the HUD bar's now; the label only carries the dev SEED words
	assert_eq(status.text, "", "the status label is empty without the dev strip")
	assert_true(game.hud.visible and game.hud.stats.items.size() >= 3, "the HUD bar carries HQ, credits and crew")
	assert_true(status.is_inside_tree(), "the status label still anchors the credit flights")
	assert_eq(game._reward_targets(), before, "the flights land at the same purse")
	game._unhandled_key_input(f3)
	assert_true(game.dev_strip)
	assert_eq(_hidden_names().size(), 0)
	assert_string_contains(status.text, "SEED %d" % SEED)


func test_worm_prompt_uses_the_wheels_pick_numbers() -> void:
	var gs := BCampaignSession.new_campaign(SEED)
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
