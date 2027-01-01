extends GutTest
## HUD1 (designer 2026-11-17: the HUD shows the same things on every screen): one flow test takes a golden campaign through
## every Campaign B screen (class pick, city map, street, fight, reward, shop, terminal, the raid's briefing / plan / playback /
## after, the HQ screens over the map, the end) and asserts the one HUD bar is visible with the same fact set, its values equal
## to the session's, and that no screen keeps a copy of those facts of its own (HQ tape, Heat chip, hud tape).

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
## The golden campaign the screens are taken from, and how many of its moves are replayed (through the first raid).
const GOLDEN := "01_seed2_won.json"
const REPLAY_MOVES := 2150
## The facts every screen shows (names as the bar's tags carry them); OPERATIVE replaces HQ while a netrun is on (M4FIX: one health number per mode).
const FACTS: Array[String] = ["CREDITS", "CREW"]
## Nodes the screens used to build for the facts the bar now owns.
const DUPLICATES: Array[String] = ["HqTape", "HeatChip", "HudTape"]

static var _saves: Dictionary = {}
var game: BGame = null


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: golden moves use the prototype draw rule
	if _saves.is_empty():
		_saves = _record()


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	BView.free_buried()


## Replays the golden campaign and keeps one save per distinct screen state (screen, offer kind, unbanked or not).
static func _record() -> Dictionary:
	var out: Dictionary = {}
	var keep := func(_i: int, gs: BCampaignSession) -> String:
		var c: BCampaignState = gs.c
		var key: String = c.screen
		if c.offer != null and c.screen in [BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_EVENT, BCampaignState.SCREEN_SAFE]:
			key += ":" + String(c.offer.kind)
		if c.street != null and c.street.unb_credits > 0:
			key += ":unbanked"
		if not out.has(key):
			out[key] = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(GOLDEN, [], REPLAY_MOVES, keep)
	return out


func _bar() -> HudBar:
	# the end screen carries its own bar (filled by the same BGame.fill_hud); every other screen shows the host's
	if game.gs.c.screen == BCampaignState.SCREEN_END and game.view != null:
		var own: HudBar = game.view.find_child("HudBar", true, false) as HudBar
		if own != null:
			return own
	return game.hud


func _tag(bar: HudBar, tag_name: String) -> Array:
	for it in bar.stats.items:
		if String(it[0]) == tag_name:
			return it
	return []


## A netrun has no bar: the runner's card stands there, with the session's numbers; in the four-wedge fight, the fight's own.
func _check_card(where: String) -> void:
	assert_false(game.hud.visible, "%s: no bar in a netrun" % where)
	assert_eq(game.card.visible, not game.view is FwFightScreen, "%s: the runner's card" % where)
	assert_eq((game.card.find_child("Integrity", true, false) as Label).text, str(int(game.gs.run_health()["hp"])), "%s: integrity" % where)
	if game.gs.c.screen in [BCampaignState.SCREEN_SAFE, BCampaignState.SCREEN_EVENT, BCampaignState.SCREEN_REWARD]:
		assert_eq([game.card._credits, game.card._loose], [game.gs.c.purse(), 0], "%s: one sum where a price is paid, all of it can be spent" % where)
	else:
		assert_eq([game.card._credits, game.card._loose], [game.gs.c.credits, game.gs.c.street.unb_credits], "%s: credits" % where)


## Asserts the bar of the shown screen: visible, the Heat gauge shows the session's Heat, each fact present with the session's value.
func _check(where: String) -> void:
	var c: BCampaignState = game.gs.c
	if c.street != null and c.screen != BCampaignState.SCREEN_END:
		_check_card(where)
		return
	var bar: HudBar = _bar()
	assert_true(bar.is_visible_in_tree(), "%s: the HUD bar is visible" % where)
	assert_true(bar.heat_gauge.visible, "%s: the Heat gauge shows" % where)
	assert_eq(bar.heat_gauge.heat, c.heat, "%s: Heat is the session's" % where)
	for f in FACTS:
		assert_false(_tag(bar, f).is_empty(), "%s: the bar carries %s" % [where, f])
	assert_eq(String(_tag(bar, "CREDITS")[1]), str(c.credits), "%s: banked credits" % where)
	assert_eq(String(_tag(bar, "CREW")[1]), str(c.crew.size()), "%s: crew alive" % where)
	assert_eq(String(_tag(bar, "CREW")[2]), "/%d" % game.gs.K.lv("crewPlaces"), "%s: crew places" % where)
	assert_true(_tag(bar, "OPERATIVE").is_empty(), "%s: no operative block outside a run" % where)
	assert_false(_tag(bar, "HQ").is_empty(), "%s: HQ integrity outside a run" % where)
	assert_eq(String(_tag(bar, "HQ")[1]), str(c.hq_hp), "%s: HQ integrity" % where)
	assert_eq(String(_tag(bar, "HQ")[2]), "/%d" % c.hq_max, "%s: HQ max" % where)
	for d in DUPLICATES:
		assert_null(game.find_child(d, true, false), "%s: no %s of the screen's own" % [where, d])


func test_the_bar_is_the_same_on_every_screen() -> void:
	for need in [BCampaignState.SCREEN_OPS, BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_NETRUN, BCampaignState.SCREEN_FIGHT,
			BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID]:
		var found: bool = false
		for k in _saves.keys():
			found = found or String(k).begins_with(need)
		assert_true(found, "the golden walk reaches %s" % need)
	var keys: Array = _saves.keys()
	keys.sort()
	for k in keys:
		var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(String(_saves[k])))
		assert_true(ld is BCampaignSession, "%s loads" % k)
		game.gs = ld
		game.refresh()
		if String(k).begins_with(BCampaignState.SCREEN_OPS):
			assert_false(game.hud.visible, "nothing to count before the campaign has begun: no bar over the first operative")
			continue
		_check(String(k))
		if String(k) == BCampaignState.SCREEN_MAP:
			game.open_hq()
			_check("hq (Disk Map)")
			for tab in ["weapons", "dossier"]:
				game.open_workshop(tab)
				_check("hq " + tab)
			game._close_overlay()
	# the end screen (its own bar, the same fill)
	game.gs.c.screen = BCampaignState.SCREEN_END
	game.gs.c.result = "lost"
	game.gs.c.end_kind = "boss"
	game.refresh()
	assert_false(game.hud.visible, "the host's bar yields to the end screen's own")
	_check("end")


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
