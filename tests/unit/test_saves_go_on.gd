extends GutTest
## Every campaign saved anywhere among the fixtures opens the way the game opens it, takes one more move, and is saved and opened again. Whoever changes a
## rule or a number and forgets the saves of before finds out here. A new save (`tools/raid_b/record_save.gd`, `record_middle.gd`) is found by itself.

const ROOT := "res://tests/fixtures"
const PLAYER := preload("res://tools/raid_b/campaign_player.gd")
## So many are there at least: a search that finds none proves nothing.
const AT_LEAST := 13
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
	var seen: Dictionary[String, bool] = {}
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		var format := int((JSON.parse_string(text) as Dictionary)["version"])
		if format < BCampaignSave.MIGRATE_FROM:  # too old by ruling: it says so, and is not half opened
			assert_eq((_open(text) as Dictionary).get("why"), BCampaignSave.WHY_OLD, path)
			continue
		var gs := _opened(text, path)
		if gs == null:
			continue
		seen[_where(gs)] = true
		_cards_are_played_again(text, path)
		if not gs.raid_left.is_empty():
			var same := _opened(BCampaignSave.to_text(BCampaignSave.save(gs)), path + ", saved again in the middle")
			assert_eq(same.raid_left if same != null else {}, gs.raid_left, path)
		var had := gs.inputs.size()
		var move := _next(gs, path)
		assert_ne(move, "", "%s: there is a move on %s" % [path, gs.c.screen])
		var got := gs.move(move)
		assert_true(got["ok"], "%s: %s on %s: %s" % [path, move.left(80), gs.c.screen, got])
		assert_gt(gs.inputs.size(), had, path)
		var again := _opened(BCampaignSave.to_text(BCampaignSave.save(gs)), path + ", saved again")
		if again != null:
			assert_eq(_told(again), _told(gs), path)
	for where: String in ["the city", "a run", "a fight", "the fight at their HQ", "a raid that waits", "the middle of a raid"]:
		assert_true(seen.has(where), "a save in %s" % where)


## The digest says nothing of a fight that goes on, and a card that is refused now is passed over: so every card of that fight is asked for by itself.
func _cards_are_played_again(text: String, path: String) -> void:
	var d: Dictionary = BCampaignSave.from_text(text)
	var inputs: Array = d["inputs"]
	var at := inputs.size() - 1
	while at >= 0 and inputs[at] is String and FwStreetAdapter.is_move(inputs[at]):
		if (inputs[at] as String).begins_with(FwStreetAdapter.MOVE_PLAY):
			var before := _opened(BCampaignSave.to_text(BCampaignSave.shortened(d, at)), path)
			var card := (inputs[at] as String).trim_prefix(FwStreetAdapter.MOVE_PLAY).split(FwStreetAdapter.SLOT_SEP)
			assert_true(before != null and FwPlay.can_play(before.ss.fw.state, before.ss.fw.content, int(card[0]), int(card[1])), "%s: %s is played again" % [path, inputs[at]])
		at -= 1


## The move after the save: a turn of the fight, the raid that was left to its end, else what the bot would do.
func _next(gs: BCampaignSession, path: String) -> String:
	if _where(gs) in ["a fight", "the fight at their HQ"]:
		return FwStreetAdapter.MOVE_SEND
	if not gs.raid_left.is_empty():
		var raid := RaidWaiting.open(gs)
		var done := RaidBFought.moves_of(String(gs.raid_left["moves"]))
		assert_eq(RaidBInput.replay(raid, done), "", "%s: what was done in the raid is done again" % path)
		assert_eq(raid.state.phase, RaidBState.Phase.RUN, path)
		assert_eq(RaidWaiting.finish(raid, done), "", path)
		return "%s:%s" % [RaidBFought.MOVE, JSON.stringify(done)]
	var player: RefCounted = PLAYER.new()
	player.gs = gs
	player.tries = TRIES
	return player.one_move()


static func _where(gs: BCampaignSession) -> String:
	match gs.c.screen:
		BCampaignState.SCREEN_MAP:
			return "the city"
		BCampaignState.SCREEN_NETRUN:
			return "a run"
		BCampaignState.SCREEN_FIGHT:
			return "the fight at their HQ" if gs.c.street.boss else "a fight"
		BCampaignState.SCREEN_BRIEF:
			return "a raid that waits" if gs.raid_left.is_empty() else "the middle of a raid"
	return gs.c.screen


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
