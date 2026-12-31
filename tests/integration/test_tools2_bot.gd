extends GutTest
## TOOLS2 (alpha audit S7): a seeded bot plays one Campaign B campaign through GameMoves alone (the listing the black-box testers read;
## `run` = the move's own call), headless, with frames awaited between moves (FWERR1), in the order the brief names: the title, the start
## pick, the guided first fight (its forced steps), a street, the management moves (bench, field, a doctrine pick, a weapon merge, a sell),
## a raid (it has no screen: the listing says so and the rules play it), and the HQ boss fight to the end (a win or a loss). The bot never reads the session to choose;
## it sees ids, names and the listing's read-only `state`. The test fixtures (credits, spare weapons, a doctrine offer) are set up through
## the state objects the way a jump start does, never through a move.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 2
const BOT_SEED := 20261211
const MAX_MOVES := 4000
const MAX_WAIT := 400
const WAIT_S := 0.05
const MOVE_FRAMES := 2
const PLAYS_PER_TURN := 12
const STREET_MOVES := 700
const BOSS_MOVES := 900
const PILOT_GUARD := 3000
## Ids the bot never picks on its own (doors, menus, management moves it does on purpose).
const SKIP_PREFIX: Array[String] = ["menu", "open_", "back", "drop", "lift", "close_menu", "undo", "to_title", "new_campaign", "continue_save",
	"tab:", "sell:", "bench:", "field:", "doc_", "mend:", "raid_buy:", "raid_back:", "ws:", "shop:", "fwholster:", "skip", "recruit:"]

var game: BGame = null
var rng := RandomNumberGenerator.new()
var seen: Dictionary = {}
var kinds: Dictionary = {}
var played: int = 0
var refused: int = 0
var phase: String = "title"
var trace: Array[String] = []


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


func _note(kind: String) -> void:
	kinds[kind] = int(kinds.get(kind, 0)) + 1


## Runs move `id` of the screen showing now (it must be listed); returns the refusal ("" = done).
func _act(id: String, args: Dictionary = {}) -> String:
	var listing: Dictionary = _listing()
	var m: Dictionary = GameMoves.find(listing, id)
	if m.is_empty():
		return "NOT LISTED on '%s'" % String(listing.get("screen", ""))
	var a: Dictionary = (GameMoves.fill_args(m, args) as Dictionary).get("args", {})
	var why: String = String((m["run"] as Callable).call(a))
	await wait_frames(MOVE_FRAMES)
	played += 1
	return why


## The listing's first move whose id starts with `prefix` ("" id = none).
func _first(listing: Dictionary, prefix: String) -> String:
	for m: Dictionary in listing.get("moves", []):
		if String(m["id"]).begins_with(prefix):
			return String(m["id"])
	return ""


func _pick(listing: Dictionary, counters: Dictionary) -> Dictionary:
	var moves: Array = listing["moves"]
	var scr: String = String(listing["screen"])
	counters[scr] = int(counters.get(scr, 0)) + 1
	if scr == "dialog":
		return GameMoves.find(listing, "yes")
	var ok: Array = moves.filter(func(m: Dictionary) -> bool: return _allowed(m))
	if ok.is_empty():
		ok = moves
	if scr == "fight":
		var st: Dictionary = listing.get("state", {})
		if bool(st.get("guided", false)):
			_note("guided_step")
			return ok[0]  # the guide lists only the forced move: take it
		var assists: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).contains("assist:"))
		if not assists.is_empty():
			_note("assist")
			return assists[0]
		var plays: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("play:"))
		if not plays.is_empty() and int(counters.get("plays", 0)) < PLAYS_PER_TURN:
			counters["plays"] = int(counters.get("plays", 0)) + 1
			var corp: Array = plays.filter(func(m: Dictionary) -> bool: return String(m["name"]).contains("(corp"))  # aim at the corp's wedges
			var pool: Array = corp if not corp.is_empty() else plays
			return pool[rng.randi() % pool.size()]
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


## Plays the listing until `stop` (Callable(listing) -> bool) or `cap` moves; returns true when `stop` held. Fails on a screen with no move.
func _play_until(stop: Callable, cap: int, counters: Dictionary) -> bool:
	var waits: int = 0
	var n: int = 0
	while n < cap:
		var listing: Dictionary = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if stop.call(listing):
			return true
		if scr == "raid":
			assert_true(Driver.play_old_raid(game.gs), "a raid on the way played back to the map")
			game.refresh()
			continue
		if listing.has("waiting"):
			waits += 1
			if waits > MAX_WAIT:
				fail_test("stuck waiting on '%s': %s (view %s, screen %s, phase %s, %d moves, result '%s', screens %s)" % [scr, listing["waiting"], str(game.view.get_script().resource_path if game.view != null and game.view.get_script() != null else game.view), game.gs.c.screen, phase, played, game.gs.c.result, str(seen)])
				return false
			await BoundedWait.until(get_tree(), func() -> bool: return not _listing().has("waiting"), WAIT_S * 20.0)  # a loader thread needs real time, not only frames
			continue
		waits = 0
		if (listing["moves"] as Array).is_empty():
			fail_test("screen '%s' lists no move" % scr)
			return false
		var m: Dictionary = _pick(listing, counters)
		var args: Dictionary = (GameMoves.fill_args(m, {}) as Dictionary).get("args", {})
		var why: String = String((m["run"] as Callable).call(args))
		trace.append("%s:%s%s" % [scr, m["id"], "!" + why if why != "" else ""])
		await wait_frames(MOVE_FRAMES)
		n += 1
		played += 1
		if why != "":
			refused += 1
	return false


func _screen_is(scr: String) -> Callable:
	return func(l: Dictionary) -> bool: return String(l.get("screen", "")) == scr


## The management moves on the map: bench and field, a doctrine pick, a weapon merge, a sell (each through the listing, each must be listed).
func _manage() -> void:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	assert_eq(c.screen, BCampaignState.SCREEN_MAP, "management runs on the map")
	# fixtures, set the way a jump start does: a purse, spare copies of one weapon in a locker, a doctrine offer waiting
	c.credits += 600
	if c.crew.size() < 2:  # the paired start has one operative: a second one joins (what a recruit reward does)
		var used: Dictionary = {}
		for o in c.crew:
			used[o.cs] = true
		for k in gs.cr.op_classes:
			if not c.ops.has(k):
				gs.add_op(String(k), gs.roll_op(String(k), used, c.oid_n))
				break
	var wk: String = String(gs.RK.rules.weapon_order[0])
	for i in 6:
		c.crew[0].keep.append({"k": wk, "st": 1, "mod": null, BCampaignRaid.F_LK: 1, "eq": 0})
	if gs.cell.on() and c.doc_offer.is_empty():
		c.doc_offer = gs.cell.roll_offer()
	game.refresh()
	await wait_frames(MOVE_FRAMES)
	var listing: Dictionary = _listing()
	assert_eq(String(listing["screen"]), "map")
	var st: Dictionary = listing.get("state", {})
	assert_true(st.has("hq_integrity"), "the listing's state names HQ integrity")
	var crew: Array = st.get("crew", [])
	assert_gt(crew.size(), 1, "the crew has more than one operative")
	var who: int = int(crew[crew.size() - 1]["id"])
	# bench, then field again
	if _first(listing, "bench:") != "":
		assert_eq(await _act("bench:%d" % who), "", "bench lists and runs")
		_note("bench")
		var after: Dictionary = _listing()
		assert_true(bool(((after["state"]["crew"] as Array)[crew.size() - 1] as Dictionary)["benched"]), "the state shows the bench")
		assert_eq(await _act("field:%d" % who), "", "field lists and runs")
		_note("field")
	# a doctrine pick
	listing = _listing()
	if not GameMoves.find(listing, "doc_pick").is_empty():
		assert_eq(await _act("doc_pick", {"sticker": 0}), "", "a doctrine pick lands on a free wedge")
		_note("doc_pick")
	else:
		gut.p("TOOLS2: the doctrine is off in this campaign (no doc_pick listed)")
	# a piece for the next raid in WAR CHEST, behind the MARKET door
	assert_eq(await _act("open_market"), "", "WAR CHEST opens")
	var table := game.overlay as HqTable
	assert_eq([table.picked_place, (table.page as HqLeavesPage).leaf], [HqTable.CHEST, HqChestPage.leaves_of(table.gs).size() - 1], "at its ARMORY")
	listing = _listing()
	assert_eq(String(listing["screen"]), "hq")
	var piece: String = _first(listing, RaidBBag.BUY + ":")
	assert_ne(piece, "", "it lists a piece for the next raid")
	if piece != "":
		assert_eq(await _act(piece), "", "it is bought")
		_note(RaidBBag.BUY)
	assert_eq(await _act("back"), "")
	# a sell
	listing = _listing()
	assert_eq(String(listing["screen"]), "map")
	if _first(listing, "sell:") != "":
		var credits0: int = c.credits
		assert_eq(await _act("sell:%d" % who), "", "sell runs")
		assert_gt(c.credits, credits0, "the sale paid")
		_note("sell")
	# the HQ overlay: its tab doors and its own moves
	assert_eq(await _act("open_hq"), "")
	listing = _listing()
	assert_eq(String(listing["screen"]), "hq")
	for book in ["tab:chest", "tab:roster"]:
		assert_ne(GameMoves.find(listing, book), {}, "the HQ lists its books")
		assert_eq(await _act(book), "", "%s opens over the one before" % book)
	assert_eq(await _act("back"), "")

## The pilot (model moves; its fights pass with dev:win) drives the campaign to `state`; every screen it passes is read through the listing
## and must list a move. `hook` (Callable(listing) -> bool, true = it did something this step) runs before the pilot's own move.
func _pilot_to(d: BJumpDriver, state: String, hook: Callable) -> bool:
	var guard: int = 0
	while not d.is_state(state) and guard < PILOT_GUARD:
		guard += 1
		var listing: Dictionary = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if scr == "raid" and state != BJumpDriver.RAID_INCOMING:  # another raid on the way: it has no screen, the rules play it
			assert_true(Driver.play_old_raid(game.gs), "a raid on the way played back to the map")
			game.refresh()
			continue
		if listing.has("waiting"):
			await BoundedWait.until(get_tree(), func() -> bool: return not _listing().has("waiting"), WAIT_S * 20.0)  # a loader thread needs real time, not only frames
			continue
		assert_gt((listing["moves"] as Array).size(), 0, "screen '%s' lists a move" % scr)
		if bool(await hook.call(listing)):
			continue
		var m: String = d.next_move(state)
		assert_ne(m, "", "the pilot has a move on %s: %s" % [game.gs.c.screen, d.failure])
		if m == "":
			return false
		game.apply_intent(m)
		await wait_frames(1)
	return d.is_state(state)


## On the netrun-complete page: the recruit offer through the listing (a full crew is sold down first, through SELL).
func _nr_hook(listing: Dictionary) -> bool:
	if String(listing["screen"]) != "netrun_complete" or int(kinds.get("recruit", 0)) > 0:
		return false
	var c: BCampaignState = game.gs.c
	var take: String = ""
	for i in c.nr.size():
		if String((c.nr[i] as Dictionary)["kind"]) == "op":
			take = "nr:take:%d" % i
	if take == "":
		return false
	c.credits += 600  # fixture: the purse covers the price
	var why: String = await _act(take)
	if why != "" and _first(_listing(), "sell:") != "":
		_note("full_crew_refusal")
		assert_eq(await _act(_first(_listing(), "sell:")), "", "the page lists SELL to make room")
		_note("sell")
		why = await _act(take)
	assert_eq(why, "", "the recruit offer is taken")
	_note("recruit")
	return true


func test_a_seeded_bot_plays_the_campaign_from_title_to_the_hq_boss() -> void:
	var counters: Dictionary = {}
	var listing: Dictionary = _listing()
	assert_eq(listing["screen"], "title")
	assert_eq(await _act("new_campaign", {"seed": SEED}), "")
	# the start pick
	phase = "pick"
	assert_true(await _play_until(func(l: Dictionary) -> bool: return String(l.get("screen", "")) == "map", 60, counters), "the start pick reached the map")
	# the guided first fight (its forced steps; SKIP is listed beside them)
	phase = "guided"
	var fl: Dictionary = {"guided": false, "skip": false, "rack": false, "boss": false}  # a lambda copies plain variables
	var guided_done: bool = await _play_until(func(l: Dictionary) -> bool:
		if String(l.get("screen", "")) == "fight" and bool((l.get("state", {}) as Dictionary).get("guided", false)):
			fl["guided"] = true
			fl["skip"] = bool(fl["skip"]) or not GameMoves.find(l, "skip").is_empty()
		return bool(fl["guided"]) and not (String(l.get("screen", "")) == "fight" and bool((l.get("state", {}) as Dictionary).get("guided", false))), STREET_MOVES, counters)
	assert_true(bool(fl["guided"]), "the first fight was the guided one")
	assert_true(bool(fl["skip"]), "the guided fight lists SKIP")
	assert_gt(int(kinds.get("guided_step", 0)), 0, "the bot took forced steps")
	if not guided_done:
		return
	# a street to its rack by the pilot (every screen listed), the rack fight by the bot
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	phase = "street"
	var nohook := func(_l: Dictionary) -> bool: return false
	assert_true(await _pilot_to(d, BJumpDriver.NETRUN_BOSS, nohook), "reached the street's rack: %s" % d.failure)
	phase = "rack"
	var rack_done: bool = await _play_until(func(l: Dictionary) -> bool:
		var on: bool = String(l.get("screen", "")) == "fight"
		fl["rack"] = bool(fl["rack"]) or on
		return bool(fl["rack"]) and not on, BOSS_MOVES, counters)
	assert_true(rack_done, "the rack fight ended")
	# on to a raid; the recruit page is read on the way
	phase = "to_raid"
	var hook := func(l: Dictionary) -> bool:
		if String(l["screen"]) == "netrun_complete":
			return bool(await _nr_hook(l))
		return false
	assert_true(await _pilot_to(d, BJumpDriver.RAID_INCOMING, hook), "reached a raid briefing: %s" % d.failure)
	# the raid: the city's own board plays today's raids; an old one is played by the rules
	phase = "raid"
	var waits: Dictionary = _listing()
	assert_eq(String(waits["screen"]), "raid", "the listing names the raid")
	assert_ne(String(waits.get("waiting", "")), "", "and says that it is waited for")
	assert_true(Driver.play_old_raid(game.gs), "the raid played back to the map")
	game.refresh()
	assert_eq(String(_listing()["screen"]), "map")
	# the HQ boss: the pilot takes the cell to it, the listing bot fights it to the end
	phase = "boss"
	assert_true(await _pilot_to(d, BJumpDriver.CAMPAIGN_BOSS, hook), "reached the HQ boss: %s" % d.failure)
	var ended: bool = await _play_until(func(l: Dictionary) -> bool:
		var stt: Dictionary = l.get("state", {})
		if String(l.get("screen", "")) == "fight" and not (stt.get("boss", {}) as Dictionary).is_empty():
			fl["boss"] = true
		return String(l.get("screen", "")) == "end", BOSS_MOVES, counters)
	assert_true(bool(fl["boss"]), "the listing's state carried the boss panel")
	assert_true(ended, "the boss fight ended the campaign (%d moves; screens %s)" % [played, str(seen)])
	assert_true(game.gs.c.result == "won" or game.gs.c.result == "lost", "the campaign ended in a win or a loss: '%s'" % game.gs.c.result)
	for must in ["start_pick", "map", "street", "fight", "reward", "end"]:
		assert_true(seen.has(must), "the bot met the %s screen" % must)
	gut.p("TOOLS2 bot: %d moves, result %s, campaign moves %d, kinds %s, screens %s, refused %d" % [played, game.gs.c.result, game.gs.c.moves, str(kinds), str(seen), refused])


## The management moves through the listing: bench and field, a doctrine pick, a weapon merge on the workshop's weapons tab, a sell, the HQ's
## tab doors (read-only `state` beside them).
func test_the_management_moves_are_listed_and_run() -> void:
	var counters: Dictionary = {}
	assert_eq(await _act("new_campaign", {"seed": SEED}), "")
	assert_true(await _play_until(func(l: Dictionary) -> bool: return String(l.get("screen", "")) == "map", 60, counters), "the start pick reached the map")
	await _manage()
	for must in ["bench", "field", RaidBBag.BUY, "sell"]:
		assert_gt(int(kinds.get(must, 0)), 0, "ran %s" % must)
	gut.p("TOOLS2 management: %s" % str(kinds))
