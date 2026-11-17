extends GutTest
## Slice S8b flow test (CP-001.1): the end screen (the dossier folder placeholder) on a real campaign won by its golden
## (seed 2, replayed from move 0 to the end) and on each way to lose; it shows the campaign facts from the session,
## and NEW CAMPAIGN / SAME SEED AGAIN / MAIN MENU emit the flow's signals; the folder fits 1280 x 720 at text 1.0.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SCENE := "res://scenes/b/b_end.tscn"
const VIEW := Vector2(1280, 720)


## Frees the nodes the screens buried on refresh (BView.bury; BGame frees them before a move, these tests have no BGame).
func after_each() -> void:
	BView.free_buried()


func _mount(g: BCampaignSession) -> BEndScreen:
	var s := (load(SCENE) as PackedScene).instantiate() as BEndScreen
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(g)
	return s


func _fact(s: BEndScreen, caption: String) -> String:
	for row in s.facts:
		if String(row[0]) == caption:
			return String(row[1])
	return "<missing %s>" % caption


func test_a_won_campaign_shows_its_facts_and_starts_a_new_one() -> void:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	assert_eq(String(rp["diff"]), "", "the golden replays")
	var g: BCampaignSession = rp["session"]
	assert_eq(g.c.screen, BCampaignState.SCREEN_END)
	assert_eq(g.c.result, "won")
	var s := _mount(g)
	assert_true(s.headline().contains("FELL TO THE CELL"), s.headline())
	assert_eq(int(s.seed_box.value), g.c.seed + 1, "critic end r1: the seed lives in the footer, not the memo")
	assert_eq(_fact(s, "HQ integrity"), "%d / %d" % [g.c.hq_hp, g.c.hq_max])
	assert_true(_fact(s, "Raids").begins_with(str(g.c.raids.size())), "raids counted: %s" % _fact(s, "Raids"))
	var claimed: int = 0
	for st in g.c.sites:
		if String(st["state"]) == "claimed":
			claimed += 1
	assert_true(_fact(s, "Sites claimed").begins_with(str(claimed)), _fact(s, "Sites claimed"))
	assert_ne(_fact(s, "Operatives lost"), "", "lost operatives listed (or none)")
	watch_signals(s)
	await get_tree().process_frame
	var view := Rect2(Vector2.ZERO, VIEW)
	for k in ["new", "replay", "close"]:
		assert_true(view.encloses((s.buttons[k] as Button).get_global_rect()), "%s inside the screen" % k)
	s.seed_box.value = 77
	(s.buttons["new"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(s, "new_campaign", [77])
	(s.buttons["replay"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(s, "new_campaign", [g.c.seed])
	(s.buttons["close"] as Button).pressed.emit()
	assert_signal_emitted(s, "closed")


func test_each_way_to_lose_has_its_headline() -> void:
	var g := BCampaignSession.new_campaign(5)
	# the test stands in for the rules' end of a campaign (StreetSession / BCampaignRaid.after_done set these)
	g.c.screen = BCampaignState.SCREEN_END
	g.c.result = "lost"
	var seen: Dictionary = {}
	for k in ["boss", "cell", "hq"]:
		g.c.end_kind = k
		var s := _mount(g)
		assert_false(s.headline().contains("FELL TO THE CELL"), "%s is not a win" % k)
		seen[s.headline()] = true
	assert_eq(seen.size(), 3, "three different headlines")
