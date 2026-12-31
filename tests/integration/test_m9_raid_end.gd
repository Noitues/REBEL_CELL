extends GutTest
## M9RAIDEND: the raid's end moment (BRaidEnd) tells the raid's own result: the outcome is a pure reading of the aftermath
## record (held, breached, HQ hit), the stamp word follows it, the marks come from the record (sites lost, HQ damage, leaks),
## a press lands the stamp at once, and the report page still opens.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const LOST_FILE := "01_seed2_won.json"
const HELD_FILE := "02_seed3_won.json"
const AT_LOST := 2147
const AT_HELD := 888

static var _saves: Dictionary = {}
var game: BGame = null


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true
	if _saves.is_empty():
		_saves = _record(LOST_FILE, [AT_LOST])
		_saves.merge(_record(HELD_FILE, [AT_HELD]))


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	BView.free_buried()


static func _record(file: String, at: Array) -> Dictionary:
	var out: Dictionary = {}
	var keep := func(i: int, gs: BCampaignSession) -> String:
		if at.has(i):
			out["%s@%d" % [file, i]] = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(file, [], int(at.max()) + 1, keep)
	return out


func _open(file: String, at: int) -> BRaidView:
	var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(String(_saves["%s@%d" % [file, at]])))
	game.gs = ld
	game.refresh()
	assert_true(game.view is BRaidView, "the raid view")
	return game.view as BRaidView


func test_outcome_reads_the_record() -> void:
	assert_eq(BRaidEnd.outcome({"grade": BCampaignRaid.GRADE_HELD, "hqDmg": 0}), BRaidEnd.OUT_HELD)
	assert_eq(BRaidEnd.outcome({"grade": BCampaignRaid.GRADE_OVERRUN, "hqDmg": 0}), BRaidEnd.OUT_BREACHED)
	assert_eq(BRaidEnd.outcome({"grade": BCampaignRaid.GRADE_REACHED, "hqDmg": 0}), BRaidEnd.OUT_BREACHED)
	assert_eq(BRaidEnd.outcome({"grade": BCampaignRaid.GRADE_OVERRUN, "hqDmg": 3}), BRaidEnd.OUT_HQ_HIT)
	assert_eq(BRaidEnd.outcome({"grade": BCampaignRaid.GRADE_REACHED, "hqDmg": 1}), BRaidEnd.OUT_HQ_HIT)
	assert_eq(BRaidEnd.stamp_word(BRaidEnd.OUT_HELD), "VICTORY")
	assert_eq(BRaidEnd.stamp_word(BRaidEnd.OUT_BREACHED), "DEFEAT")
	assert_eq(BRaidEnd.stamp_word(BRaidEnd.OUT_HQ_HIT), "DEFEAT")


func test_held_raid_stamps_held() -> void:
	var v: BRaidView = _open(HELD_FILE, AT_HELD)
	var e: BRaidEnd = v.end_moment
	assert_not_null(e, "the end moment is laid at the aftermath")
	assert_eq(e.outcome_laid, BRaidEnd.outcome(game.gs.c.after))
	assert_eq(e.outcome_laid, BRaidEnd.OUT_HELD)
	assert_eq(e.stamp.word, "VICTORY")
	assert_not_null(v.find_child("FactsPanel", true, false), "the report still opens")


func test_lost_raid_stamps_breached_or_hq_hit() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_LOST)
	var a: Dictionary = game.gs.c.after
	var e: BRaidEnd = v.end_moment
	assert_eq(e.outcome_laid, BRaidEnd.outcome(a))
	assert_ne(e.outcome_laid, BRaidEnd.OUT_HELD)
	assert_eq(e.stamp.word, "DEFEAT")
	for id in BRaidFacts.lost_sites(a):
		assert_true(e.marks_laid.has("lost_%s" % String(id)), "a cross on lost site %s" % String(id))
	assert_eq(e.marks_laid.has("hq_dmg"), int(a.get("hqDmg", 0)) > 0, "HQ damage rides on its mark")
	assert_eq(e.marks_laid.has("leaked"), int(a.get("leaked", 0)) > 0, "leaks ride on their mark")
	assert_not_null(v.find_child("FactsPanel", true, false), "the report still opens")


func test_hq_hit_record_stamps_hq_hit() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_LOST)
	var a: Dictionary = (game.gs.c.after as Dictionary).duplicate(true)
	a["hqDmg"] = 4
	a["leaked"] = 2
	var e := BRaidEnd.new()
	e.after = a
	e.board = Rect2(Vector2.ZERO, Vector2(1280, 720))
	e.stops = ["A3", "HQ"]
	e.size = Vector2(1280, 720)
	v.add_child(e)
	e.build(false)
	assert_eq(e.outcome_laid, BRaidEnd.OUT_HQ_HIT)
	assert_true(e.marks_laid.has("hq_dmg"))
	assert_true(e.marks_laid.has("leaked"))
	assert_eq(e.stamp.word, "DEFEAT")


func test_a_press_lands_the_stamp_at_once() -> void:
	var e := BRaidEnd.new()
	e.after = {"grade": BCampaignRaid.GRADE_OVERRUN, "hqDmg": 0}
	e.board = Rect2(Vector2.ZERO, Vector2(1280, 720))
	e.size = Vector2(1280, 720)
	add_child_autofree(e)
	var landed: Array = [false]
	e.landed.connect(func() -> void: landed[0] = true)
	e.build(true)
	assert_true(e.is_running(), "the stamp plays")
	assert_false(landed[0])
	e.stamp.complete_motion()
	assert_false(e.is_running())
	assert_true(landed[0], "the end state is at once")
