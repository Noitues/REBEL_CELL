extends GutTest
## RAIDUX1 (alpha audit M8): the raid planner leads the player. A refused click returns the rules' reason and the view
## shows it at the cursor; an undocked weapon is counted (the mark, and SEND IT asks once) iff one is undocked; the cells
## that light on pick are exactly the rules' placement check over the grid. Moment: golden seed 2's HQ stop plan, loaded
## from a save the golden replay wrote (as test_raid_marks_flow).

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FILE := "01_seed2_won.json"
const AT_PLAN := 2144

static var _save: String = ""
var game: BGame = null


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true
	if _save == "":
		var out: Array[String] = [""]
		var keep := func(i: int, gs: BCampaignSession) -> String:
			if i == AT_PLAN:
				out[0] = BCampaignSave.to_text(BCampaignSave.save(gs))
			return ""
		Golden.replay(FILE, [], AT_PLAN + 1, keep)
		_save = out[0]


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false  # or every script after this one plays by the old rules


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.autosave = false  # a campaign under the prototype's rules is nobody's save: the game cannot replay it
	var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(_save))
	game.gs = ld
	game.refresh()
	var v: BRaidView = game.view as BRaidView
	if v != null and v.step() == BRaidView.STEP_PLAYBACK:
		v.close_playback()  # the saved moment shows the round just played: DONE, back to planning


func after_each() -> void:
	BView.free_buried()


func _view() -> BRaidView:
	var v: BRaidView = game.view as BRaidView
	assert_not_null(v, "the raid view")
	assert_eq(v.step(), BRaidView.STEP_PLAN, "a planning step")
	return v


## The ids of the weapons of fielded operatives on no slot, read straight from the raid state.
func _undocked_from_state(v: BRaidView) -> Array[String]:
	var out: Array[String] = []
	for o in v.model.s.d["ops"]:
		if o.get("spot") == null:
			continue
		for w in RaidActs.make(v.model.s, v.gs.RK).in_hand(o):
			if w.get("sock") == null:
				out.append("w:%d" % int(w["id"]))
	out.sort()
	return out


func test_a_refused_click_says_why_at_the_cursor() -> void:
	var v: BRaidView = _view()
	var pid: String = ""
	var bad: int = -1
	for p in v.model.pieces():
		for c in v.model.s.grid.cells.size():
			if not v.model.why(String(p["id"]), c).is_empty() and int(p["at"]) != c:
				pid = String(p["id"])
				bad = c
				break
		if pid != "":
			break
	assert_ne(pid, "", "some piece has a refused cell")
	v.hold(pid)
	var why: Dictionary = v.model.why(pid, bad)
	var heard: Array[String] = []
	v.refused.connect(func(t: String) -> void: heard.append(t))
	v.click_cell(bad)
	assert_ne(v.refusal_text, "", "the click says why")
	assert_eq(heard.size(), 1, "the status line hears it too")
	assert_eq(v.refusal_text, heard[0], "the cursor chip and the status line say the same")
	if String(why.get("text", "")) != "":
		assert_eq(v.refusal_text, BWords.why(why), "the words are the rules' own refusal")
	var tip: Control = v.get_node("RefusalTip") as Control
	assert_true(tip.visible, "the chip shows")
	assert_eq(v.held, pid, "a refused click keeps the piece in hand")
	v.click_cell(-1)
	assert_eq(v.refusal_text, tr(BRaidView.WORDS_OFF_GRID), "a press off the grid says so")
	v.hold("")
	v.refusal_text = ""
	v.click_cell(-1)
	assert_eq(v.refusal_text, "", "nothing held: no refusal")


func test_the_chip_fades_after_its_time() -> void:
	var v: BRaidView = _view()
	v.say_refusal("Not there.")
	v._process(BRaidView.REFUSAL_SECS + 0.1)
	assert_eq(v.refusal_text, "", "the words are gone")
	assert_false((v.get_node("RefusalTip") as Control).visible)


func test_the_lit_cells_equal_the_rules_check_over_the_grid() -> void:
	var v: BRaidView = _view()
	var n: int = 0
	for p in v.model.pieces():
		var pid: String = String(p["id"])
		var legal: Array[int] = []
		for c in v.model.s.grid.cells.size():
			var ok: bool = false
			match String(p["kind"]):
				"w":
					ok = (RaidDock.why_dock(v.model.s, v.gs.RK, int(p["ref"]), c) as Dictionary).is_empty()
				"d":
					ok = RaidPlacement.why_dev(v.model.s, v.gs.RK, int(p["ref"]), c) == null
				_:
					ok = RaidPlacement.why_place(v.model.s, v.gs.RK, int(p["ref"]), c) == null
			if ok:
				legal.append(c)
		var lit_legal: Array[int] = []
		for c in v.model.slots(pid):
			if v.model.why(pid, c).is_empty():
				lit_legal.append(c)
		lit_legal.sort()
		assert_eq(lit_legal, legal, "%s: the legal lit cells are the rules' legal cells" % pid)
		n += 1
	assert_gt(n, 0, "pieces were checked")


func test_the_warning_fires_iff_a_weapon_is_undocked() -> void:
	var v: BRaidView = _view()
	assert_eq(v.model.undocked(), _undocked_from_state(v), "the view's list is the state's")
	var asked: int = 0
	if v.undocked_count() > 0:
		var seen: Array[String] = []
		v.intent.connect(func(m: String) -> void: seen.append(m))
		assert_false(v.send_it(), "undocked weapons: SEND IT asks first")
		assert_not_null(v.send_dialog, "the question shows")
		assert_eq(seen.size(), 0, "nothing was sent")
		assert_false(v.send_it(), "a second press while it shows asks nothing more")
		v.send_dialog.confirmed.emit()
		assert_eq(seen, ["round"] as Array[String], "SEND in the question sends the round")
		asked += 1
		BView.bury(v.send_dialog)
		v.send_dialog = null
	# dock every undocked weapon on its first legal slot, through the session's own moves
	var guard: int = 0
	while v.undocked_count() > 0 and guard < 20:
		guard += 1
		var pid: String = v.model.undocked()[0]
		var to: int = -1
		for c in v.model.slots(pid):
			if v.model.why(pid, c).is_empty():
				to = c
				break
		if to < 0:
			break
		game.apply_intent(v.model.move_for(pid, to))
		v = _view()
	var intents: Array[String] = []
	v.intent.connect(func(m: String) -> void: intents.append(m))
	if v.undocked_count() > 0:
		assert_gt(asked, 0, "a weapon with no legal slot stays undocked and was asked about")
		return
	assert_true(v.send_it(), "nothing undocked: SEND IT goes straight")
	assert_null(v.send_dialog, "no question")
	assert_eq(intents, ["round"] as Array[String], "the round was sent")
