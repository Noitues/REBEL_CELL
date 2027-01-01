extends GutTest
## Every campaign saved anywhere among the fixtures opens the way the game opens it, takes one more move, and is saved and opened again. Whoever changes a
## rule or a number and forgets the saves of before finds out here. A new save (`tools/raid_b/record_save.gd`) is found by itself.

const ROOT := "res://tests/fixtures"
const PLAYER := preload("res://tools/raid_b/campaign_player.gd")
## So many are there at least: a search that finds none proves nothing.
const AT_LEAST := 8
## Plays of a waiting raid before the bot hands one in. How well it plays says nothing here, but one play alone may put the only runner where nobody comes.
const TRIES := 10

var _was_allowed := false


func before_each() -> void:
	_was_allowed = BCampaignSession.dev_allowed
	BCampaignSession.dev_allowed = true  # some were played by a bot that wins its fights by `dev:win`


func after_each() -> void:
	BCampaignSession.dev_allowed = _was_allowed


func test_every_save_opens_and_goes_on() -> void:
	var paths := _saves(ROOT)
	assert_gte(paths.size(), AT_LEAST)
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		var format := int((JSON.parse_string(text) as Dictionary)["version"])
		if format < BCampaignSave.MIGRATE_FROM:  # too old by ruling: it says so, and is not half opened
			assert_eq((_open(text) as Dictionary).get("why"), BCampaignSave.WHY_OLD, path)
			continue
		var gs := _opened(text, path)
		if gs == null:
			continue
		var player: RefCounted = PLAYER.new()
		player.gs = gs
		player.tries = TRIES
		var had := gs.inputs.size()
		var move: String = player.one_move()
		assert_ne(move, "", "%s: there is a move on %s" % [path, gs.c.screen])
		var got := gs.move(move)
		assert_true(got["ok"], "%s: %s on %s: %s" % [path, move.left(80), gs.c.screen, got])
		assert_gt(gs.inputs.size(), had, path)
		var again := _opened(BCampaignSave.to_text(BCampaignSave.save(gs)), path + ", saved again")
		if again != null:
			assert_eq(_told(again), _told(gs), path)


func _opened(text: String, path: String) -> BCampaignSession:
	var got: Variant = _open(text)
	assert_true(got is BCampaignSession, "%s: %s" % [path, str(got).left(300)])
	if not got is BCampaignSession:
		return null
	var gs: BCampaignSession = got
	return gs


func _open(text: String) -> Variant:
	return BOldRaidSave.open(BCampaignSave.from_text(text), null, null, BCitySource.maker())


static func _told(gs: BCampaignSession) -> String:
	return RaidDigest.canon(BRaidState.normalize(gs.digest()))


## The campaign saves under `folder`, by path. What is no save of a campaign is known by its kind.
static func _saves(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for name_ in DirAccess.get_files_at(folder):
		if name_.get_extension() != "json":
			continue
		var path := folder.path_join(name_)
		var text := FileAccess.get_file_as_string(path)
		if not text.contains(BCampaignSave.KIND):
			continue
		var d: Variant = JSON.parse_string(text)
		if d is Dictionary and (d as Dictionary).get("kind") == BCampaignSave.KIND:
			out.append(path)
	for name_ in DirAccess.get_directories_at(folder):
		out.append_array(_saves(folder.path_join(name_)))
	return out
