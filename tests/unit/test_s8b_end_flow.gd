extends GutTest
## Slice S8b flow test (CP-001.1): the end screen (the dossier folder placeholder) on a real campaign won by its golden
## (seed 2, replayed from move 0 to the end) and on each way to lose; it shows the campaign facts from the session,
## and NEW CAMPAIGN / MAIN MENU emit the flow's signals; the folder fits 1280 x 720 at text 1.0.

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
	assert_true(s.seed_text.text.contains(str(g.c.seed)), "SC8a: the footer shows the run's seed: %s" % s.seed_text.text)
	assert_false(s.buttons.has("replay"), "SC8a: no SAME SEED AGAIN")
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
	for k in ["new", "close"]:
		assert_true(view.encloses((s.buttons[k] as Button).get_global_rect()), "%s inside the screen" % k)
	(s.buttons["new"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(s, "new_campaign", [g.c.seed + 1])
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
	# SC8a: and three different verdict words (the stamp): boss loss, cell loss, HQ overrun
	var stamps: Dictionary = {}
	for k in ["boss", "cell", "hq"]:
		g.c.end_kind = k
		stamps[_mount(g).stamp_word()] = true
	assert_eq(stamps.size(), 3, "SC8a: three different verdict words")


func test_sc8a_a_ledger_value_sits_on_its_captions_line() -> void:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	var s := _mount(rp["session"])
	await get_tree().process_frame
	await get_tree().process_frame
	var right: float = -1.0
	for k in s.memo_values:
		var val: Label = s.memo_values[k]
		var cap: Label = val.get_parent().get_child(val.get_index() - 1)
		assert_eq(val.position.y, cap.position.y, "%s: value and caption share a line" % k)
		assert_almost_eq(val.position.x, cap.position.x + cap.size.x, 0.5, "%s: the value follows its caption" % k)
		assert_eq(val.get_parent().get_child_count(), 2, "%s: one row is one caption and one value" % k)
		var edge: float = val.position.x + val.size.x
		if right >= 0.0:
			assert_almost_eq(edge, right, 8.0, "%s: every value ends at the same column" % k)
		right = edge


func test_sc8a_the_street_fight_count_is_labeled_for_what_it_counts() -> void:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	var g: BCampaignSession = rp["session"]
	var s := _mount(g)
	assert_eq(_fact(s, "Street fights fought"), str(g.c.fights.size()), "every fight of every street, not the sites")
	assert_eq(_fact(s, "Fights"), "<missing Fights>", "the bare caption is gone")


func test_sc8a_a_loss_at_the_hq_shows_the_hq_after_the_last_raid() -> void:
	var g := BCampaignSession.new_campaign(5)
	g.c.screen = BCampaignState.SCREEN_END
	g.c.result = "lost"
	g.c.end_kind = "hq"
	g.c.hq_hp = g.c.hq_max  # a stale value must not show full
	var s := _mount(g)
	assert_eq(s.hq_integrity(), 0)
	for r in s.facts:
		if String(r[0]) == tr("HQ INTEGRITY"):
			assert_eq(String(r[1]), "0 / %d" % g.c.hq_max)
	g.c.end_kind = "boss"
	g.c.hq_hp = 7
	assert_eq(_mount(g).hq_integrity(), 7, "a boss loss keeps the HQ as it stood")


func test_sc8a_an_operative_is_listed_once() -> void:
	var g: BCampaignSession = Golden.replay("01_seed2_won.json")["session"]
	assert_false(g.c.crew.is_empty(), "the golden ends with a crew")
	g.c.result = "lost"
	g.c.end_kind = "boss"
	g.c.lost_ops.append(g.c.crew[0].cs)
	g.c.lost_ops.append("ZED")
	var s := _mount(g)
	var names: Dictionary = {}
	for r in s.op_log.rows:
		assert_false(names.has(r["name"]), "%s listed twice" % r["name"])
		names[r["name"]] = true
	assert_true(names.has("ZED"))
