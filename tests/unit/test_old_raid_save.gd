extends GutTest
## A save made in the middle of an old raid, or on the page after one, opens without them (`BOldRaidSave`). The saves were played and recorded
## by `tools/raid_b/old_raid_saves.gd`.

const SAVES := "res://tests/fixtures/saves/old_raid/%s.json"
const PLACE := "user://test_old_raid.save"


func after_each() -> void:
	for ending: String in ["", BSaveFile.COPY_SUFFIX, BSaveFile.COPY_SUFFIX + "2"]:
		if FileAccess.file_exists(PLACE + ending):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PLACE + ending))


func _text(named: String) -> String:
	return FileAccess.get_file_as_string(SAVES % named)


func _save(named: String) -> Dictionary:
	return BCampaignSave.from_text(_text(named))


func _open(d: Dictionary) -> Variant:
	return BOldRaidSave.open(d, null, null, BCitySource.maker())


func _as_saved(d: Dictionary) -> BCampaignSession:
	return BCampaignSave.load_save(d, null, null, BCitySource.maker())


## The campaign can be saved as it is now, and that save opens as the same campaign.
func _goes_round(gs: BCampaignSession) -> void:
	var again: Variant = _open(BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(gs))))
	assert_true(again is BCampaignSession)
	assert_eq(RaidDigest.canon(BRaidState.normalize(again.digest())), RaidDigest.canon(BRaidState.normalize(gs.digest())))


func test_a_raid_in_the_middle_opens_at_its_brief() -> void:
	for named: String in ["raid", "later_stop"]:
		var d := _save(named)
		var was: BCampaignSession = _as_saved(d)
		assert_eq(was.c.screen, BCampaignState.SCREEN_RAID)
		var gs: BCampaignSession = _open(d)
		assert_eq(gs.c.screen, BCampaignState.SCREEN_BRIEF, named)
		assert_false(gs.raid.later_stop())
		assert_eq(d["inputs"][gs.inputs.size()], "deploy", "all moves up to the one that began the raid")
		assert_eq(gs.inputs, (d["inputs"] as Array).slice(0, gs.inputs.size()))
		assert_eq(gs.c.rctx["thr"], was.c.rctx["thr"], "the same raid waits")
		assert_eq(gs.c.raids.size(), was.c.raids.size())
		for site: String in was.c.rctx["fell"]:
			assert_eq(String(gs.c.site(site)["state"]), "claimed", "a site that fell in it is ours again")
		assert_true(gs.left_old_raid)
		_goes_round(gs)


func test_the_waiting_raid_is_one_of_today() -> void:
	var gs: BCampaignSession = _open(_save("later_stop"))
	assert_not_null(RaidBCampaign.in_the_city().waiting(gs, RaidBNext.new(RaidBFought.ground()).rules.last_kind))


func test_the_page_after_a_raid_is_finished() -> void:
	var d := _save("after")
	var was: BCampaignSession = _as_saved(d)
	assert_eq(was.c.screen, BCampaignState.SCREEN_AFTER)
	var gs: BCampaignSession = _open(d)
	assert_false(BOldRaidSave.is_inside(gs))
	assert_eq(gs.c.raids.size(), was.c.raids.size(), "the raid is over and counted")
	assert_eq([gs.c.credits, gs.c.hq_hp, gs.c.kit], [was.c.credits, was.c.hq_hp, was.c.kit])
	for i in was.c.crew.size():
		assert_eq(gs.c.crew[i].offers, was.c.crew[i].offers, "a level that waits stays")
	var waits: BOperativeState = gs.c.crew[gs.c.crew.find_custom(func(o: BOperativeState) -> bool: return not o.offers.is_empty())]
	assert_eq(gs.levels.why(waits.id), {}, "CREW can give it")
	_goes_round(gs)


func test_a_relic_nobody_answered_is_left() -> void:
	var gs: BCampaignSession = _as_saved(_save("after"))
	gs.c.after["relics"] = ["ARMORER"]
	gs.c.after["relicTaken"] = false
	BOldRaidSave.finish(gs)
	assert_false(gs.c.kit.has("ARMORER"))
	assert_eq(gs.inputs.slice(-2), ["relic:skip", "continue"])
	assert_false(BOldRaidSave.is_inside(gs))


func test_other_saves_open_as_they_are() -> void:
	var before: BCampaignSession = _open(_save("raid"))
	var d := BCampaignSave.save(before)
	var again: BCampaignSession = _open(d)
	assert_eq(again.inputs, before.inputs)
	assert_false(again.left_old_raid)
	d["seed"] = 99
	assert_eq(_open(d)["ok"], false, "one that cannot be loaded says so")


func test_the_file_is_kept_beside() -> void:
	assert_true(BSaveFile.write_atomic(PLACE, _text("raid")))
	assert_true(BSaveFile.keep_copy(PLACE))
	assert_true(BSaveFile.keep_copy(PLACE), "once is enough")
	assert_eq(FileAccess.get_file_as_string(PLACE + BSaveFile.COPY_SUFFIX), _text("raid"))
	assert_false(FileAccess.file_exists(PLACE + BSaveFile.COPY_SUFFIX + "2"))
	BSaveFile.write_atomic(PLACE, _text("after"))
	assert_true(BSaveFile.keep_copy(PLACE))
	assert_eq(FileAccess.get_file_as_string(PLACE + BSaveFile.COPY_SUFFIX), _text("raid"), "the first copy is not lost")
	assert_eq(FileAccess.get_file_as_string(PLACE + BSaveFile.COPY_SUFFIX + "2"), _text("after"))


func test_the_game_opens_it_and_keeps_the_file() -> void:
	for named: String in ["raid", "after"]:
		BSaveFile.write_atomic(PLACE, _text(named))
		var game: BGame = add_child_autofree(BGame.new())
		game.save_path = PLACE
		assert_true(game.load_game())
		assert_false(BOldRaidSave.is_inside(game.gs))
		assert_eq(FileAccess.get_file_as_string(PLACE + BSaveFile.COPY_SUFFIX + ("" if named == "raid" else "2")), _text(named))
		await get_tree().process_frame
