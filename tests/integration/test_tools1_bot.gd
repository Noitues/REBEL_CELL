extends GutTest
## TOOLS1 (alpha audit S7): a seeded bot plays a whole Campaign B campaign through GameMoves only (the listing the black-box testers
## read, `act` = the move's own run), headless, to a win or a loss; every screen it meets lists at least one move (a screen with
## nothing to decide may say `waiting`, never for long). The bot never reads the session to choose: it sees ids and names only.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const BOT_SEED := 20261210
const MAX_MOVES := 6000
const MAX_WAIT := 40
## Frames awaited after each move.
const MOVE_FRAMES := 2
## Fight plays before the bot ends its turn.
const PLAYS_PER_TURN := 3
## Ids the bot never picks on its own (doors, menus, pure view moves).
const SKIP_PREFIX: Array[String] = ["menu", "open_", "back", "drop", "lift", "close_menu", "undo", "to_title", "new_campaign", "continue_save"]

var game: BGame = null
var rng := RandomNumberGenerator.new()
var seen: Dictionary = {}
var empty_screens: Array[String] = []


func before_each() -> void:
	BCampaignSession.dev_allowed = false
	game = load(SCENE).instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child_autofree(game)
	rng.seed = BOT_SEED


func _listing() -> Dictionary:
	return GameMoves.read(game)


func _allowed(m: Dictionary) -> bool:
	var id: String = String(m["id"])
	for p in SKIP_PREFIX:
		if id.begins_with(p):
			return false
	return true


## The bot's pick from `listing`'s moves: ids and names only.
func _pick(listing: Dictionary, counters: Dictionary) -> Dictionary:
	var moves: Array = listing["moves"]
	var scr: String = String(listing["screen"])
	counters[scr] = int(counters.get(scr, 0)) + 1
	if scr == "dialog":
		return GameMoves.find(listing, "yes")
	var ok: Array = []
	for m in moves:
		if _allowed(m):
			ok.append(m)
	if ok.is_empty():
		ok = moves
	if scr == "fight":
		var plays: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("play:"))
		if not plays.is_empty() and int(counters.get("plays", 0)) < PLAYS_PER_TURN:
			counters["plays"] = int(counters.get("plays", 0)) + 1
			return plays[rng.randi() % plays.size()]
		counters["plays"] = 0
		for want in ["send", "end", "continue"]:
			for m in ok:
				if String(m["id"]) == want:
					return m
	if scr == "map":
		var sites: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("site:"))
		if not sites.is_empty():
			return sites[0]
	return ok[rng.randi() % ok.size()]


func test_a_seeded_bot_plays_a_whole_campaign_through_game_moves() -> void:
	var counters: Dictionary = {}
	var waits: int = 0
	var played: int = 0
	var listing: Dictionary = _listing()
	assert_eq(listing["screen"], "title")
	assert_not_null(GameMoves.find(listing, "new_campaign"), "the title lists NEW CAMPAIGN")
	var new_m: Dictionary = GameMoves.find(listing, "new_campaign")
	assert_eq(String((new_m["run"] as Callable).call({"seed": SEED})), "")
	var finished: bool = false
	while played < MAX_MOVES:
		listing = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if listing.has("waiting"):
			waits += 1
			if waits > MAX_WAIT:
				fail_test("stuck waiting on '%s': %s" % [scr, listing["waiting"]])
				return
			await wait_frames(2)
			continue
		waits = 0
		if (listing["moves"] as Array).is_empty():
			empty_screens.append(scr)
			fail_test("screen '%s' lists no move" % scr)
			return
		if scr == "end":
			finished = true
			break
		var m: Dictionary = _pick(listing, counters)
		var args: Dictionary = (GameMoves.fill_args(m, {}) as Dictionary).get("args", {})
		var why: String = String((m["run"] as Callable).call(args))
		await wait_frames(MOVE_FRAMES)  # FWERR1: a real tester lets frames run after each move (the four-wedge view bake used to print engine errors)
		played += 1
		if why != "":
			counters["refused"] = int(counters.get("refused", 0)) + 1
	assert_true(finished, "the bot reached the end screen (%d moves; screens %s)" % [played, str(seen)])
	assert_true(game.gs.c.result == "won" or game.gs.c.result == "lost", "the campaign ended in a win or a loss: '%s'" % game.gs.c.result)
	for must in ["start_pick", "map", "street", "fight", "reward", "end"]:
		assert_true(seen.has(must), "the bot met the %s screen" % must)
	assert_eq(empty_screens.size(), 0)
	gut.p("TOOLS1 bot: %d moves, result %s, screens %s, refused %d" % [played, game.gs.c.result, str(seen), int(counters.get("refused", 0))])


## The pilot (model moves, fights passed with dev:win) takes the campaign to a raid briefing; on every step the listing of the screen
## shown is read and must list a move. Then the rules play the raid back to the map (it has no screen, and the listing says so), and the
## HQ overlay is opened and closed through its moves.
func test_the_pilot_route_lists_a_move_on_every_screen_up_to_the_raid() -> void:
	var listing: Dictionary = _listing()
	var new_m: Dictionary = GameMoves.find(listing, "new_campaign")
	assert_eq(String((new_m["run"] as Callable).call({"seed": SEED})), "")
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	var guard: int = 0
	var hq_read: bool = false
	while not d.is_state(BJumpDriver.RAID_INCOMING) and guard < 3000:
		guard += 1
		listing = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if not listing.has("waiting"):
			assert_gt((listing["moves"] as Array).size(), 0, "screen '%s' lists a move" % scr)
		if scr == "map" and not listing.has("waiting") and not hq_read and game.gs.c.adv.is_empty():
			hq_read = true
			_read_hq()
		var m: String = d.next_move(BJumpDriver.RAID_INCOMING)
		assert_ne(m, "", "the pilot has a move on %s: %s" % [game.gs.c.screen, d.failure])
		if m == "":
			return
		game.apply_intent(m)
	assert_true(d.is_state(BJumpDriver.RAID_INCOMING), "reached the raid briefing")
	listing = _listing()
	assert_eq(String(listing["screen"]), "raid", "the listing names the raid")
	assert_true(listing.has("waiting"), "and says that it is waited for")
	assert_true(Driver.play_old_raid(game.gs), "the raid played back to the map")
	game.refresh()
	assert_true(game.gs.c.screen in [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_END], "the raid is over")
	assert_true(hq_read, "the HQ was opened from the map")
	gut.p("TOOLS1 pilot route screens: %s" % str(seen))


## The HQ door on the map: it opens and closes through its moves.
func _read_hq() -> void:
	var hq: Dictionary = GameMoves.find(_listing(), "open_hq")
	assert_false(hq.is_empty(), "the map lists the HQ door")
	if hq.is_empty():
		return
	(hq["run"] as Callable).call({})
	var listing: Dictionary = _listing()
	assert_eq(listing["screen"], "hq")
	assert_false(GameMoves.find(listing, "back").is_empty(), "the HQ lists BACK")
	((GameMoves.find(listing, "back"))["run"] as Callable).call({})
	assert_eq(_listing()["screen"], "map")
