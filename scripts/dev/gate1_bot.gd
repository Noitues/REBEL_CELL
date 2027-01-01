extends Node
## GATE1 (alpha gate step 1): a seeded bot plays one Campaign B campaign from the title to the end screen inside an exported build, through
## GameMoves alone (the TOOLS2 listing; the port of `test_tools2_bot`), frames awaited between moves, then quits with one summary line.
## Run as the main scene of a throwaway export: `rebel_cell.exe [--headless] -- <result file> <seed> [reduce]`. Dev-only; reads nothing under res://tools.
## Summary: `GATE1 seed=<n> end=<bool> result=<won|lost|-> moves=<n> campaign_moves=<n> errors=<n> [why]`.

const SCENE := "res://scenes/b/b_game.tscn"
const BOT_SEED := 20261211
const MAX_WAIT := 400
const WAIT_S := 0.05
const MOVE_FRAMES := 2
const PLAYS_PER_TURN := 12
const PLAN_MOVES := 4
const STREET_MOVES := 700
const RAID_MOVES := 1200
const BOSS_MOVES := 900
const PILOT_GUARD := 3000
const PICK_MOVES := 60
const PROGRESS_EVERY := 10
const SKIP_PREFIX: Array[String] = ["menu", "open_", "back", "drop", "lift", "close_menu", "undo", "to_title", "new_campaign", "continue_save",
	"tab:", "sell:", "bench:", "field:", "doc_", "mend:", "lmerge:", "arm:", "ws:", "shop:", "fwholster:", "skip", "recruit:"]

var game: BGame = null
var rng := RandomNumberGenerator.new()
var seed_n: int = 2
var out_path: String = ""
var seen: Dictionary = {}
var kinds: Dictionary = {}
var played: int = 0
var refused: int = 0
var errors: Array[String] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		seed_n = int(args[1])
	if args.size() > 2 and args[2] == "reduce":  ## animations land at once (end states); the property only, never saved
		Settings.reduce_effects = true
	rng.seed = BOT_SEED
	BCampaignSession.dev_allowed = false
	game = (load(SCENE) as PackedScene).instantiate() as BGame
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	await get_tree().process_frame
	await _run()
	_finish()


func _fail(msg: String) -> void:
	errors.append(msg)


func _finish() -> void:
	var c: BCampaignState = game.gs.c if game != null and game.gs != null else null
	var ended: bool = c != null and (c.result == "won" or c.result == "lost") and seen.has("end")
	var line: String = "GATE1 seed=%d end=%s result=%s moves=%d campaign_moves=%d refused=%d errors=%d kinds=%s screens=%s" % [seed_n, str(ended),
		c.result if c != null and c.result != "" else "-", played, c.moves if c != null else 0, refused, errors.size(), str(kinds), str(seen)]
	if not errors.is_empty():
		line += " why=" + " | ".join(errors)
	print("GATE1 " + line.trim_prefix("GATE1 "))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(line)
	get_tree().quit(0 if ended and errors.is_empty() else 1)


func _listing() -> Dictionary:
	return GameMoves.read(game)


func _allowed(m: Dictionary) -> bool:
	var id: String = String(m["id"])
	for p in SKIP_PREFIX:
		if id.begins_with(p):
			return false
	return true


## A progress line every PROGRESS_EVERY moves (a hung windowed run still says where it stopped).
func _progress() -> void:
	if played % PROGRESS_EVERY == 0:
		print("GATE1 progress moves=%d screen=%s" % [played, String(_listing().get("screen", ""))])


func _note(kind: String) -> void:
	kinds[kind] = int(kinds.get(kind, 0)) + 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Waits (a bounded number of frames) until `done` holds.
func _until(done: Callable, limit_s: float) -> void:
	var waited: float = 0.0
	var frames: int = 0
	while not bool(done.call()):
		if waited >= limit_s and frames >= 60:
			return
		await get_tree().process_frame
		waited += get_tree().root.get_process_delta_time()
		frames += 1


func _act(id: String, args: Dictionary = {}) -> String:
	var listing: Dictionary = _listing()
	var m: Dictionary = GameMoves.find(listing, id)
	if m.is_empty():
		return "NOT LISTED on '%s'" % String(listing.get("screen", ""))
	var a: Dictionary = (GameMoves.fill_args(m, args) as Dictionary).get("args", {})
	var why: String = String((m["run"] as Callable).call(a))
	await _frames(MOVE_FRAMES)
	played += 1
	return why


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
			return ok[0]
		var assists: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).contains("assist:"))
		if not assists.is_empty():
			_note("assist")
			return assists[0]
		var plays: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("play:"))
		if not plays.is_empty() and int(counters.get("plays", 0)) < PLAYS_PER_TURN:
			counters["plays"] = int(counters.get("plays", 0)) + 1
			var corp: Array = plays.filter(func(m: Dictionary) -> bool: return String(m["name"]).contains("(corp"))
			var pool: Array = corp if not corp.is_empty() else plays
			return pool[rng.randi() % pool.size()]
		counters["plays"] = 0
		for want in ["send", "end", "continue"]:
			for m in ok:
				if String(m["id"]) == want:
					return m
	if scr == "raid_plan" and int(counters["raid_plan"]) > PLAN_MOVES:
		counters["raid_plan"] = 0
		for m in moves:
			if String(m["id"]) in ["send_it", "continue"]:
				return m
	if scr == "map":
		var sites: Array = ok.filter(func(m: Dictionary) -> bool: return String(m["id"]).begins_with("site:"))
		if not sites.is_empty():
			return sites[0]
	return ok[rng.randi() % ok.size()]


func _play_until(stop: Callable, cap: int, counters: Dictionary, what: String) -> bool:
	var waits: int = 0
	var n: int = 0
	while n < cap:
		var listing: Dictionary = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if bool(stop.call(listing)):
			return true
		if listing.has("waiting"):
			waits += 1
			if waits > MAX_WAIT:
				_fail("%s: stuck waiting on '%s'" % [what, scr])
				return false
			await _until(func() -> bool: return not _listing().has("waiting"), WAIT_S * 20.0)
			continue
		waits = 0
		if (listing["moves"] as Array).is_empty():
			_fail("%s: screen '%s' lists no move" % [what, scr])
			return false
		var m: Dictionary = _pick(listing, counters)
		var args: Dictionary = (GameMoves.fill_args(m, {}) as Dictionary).get("args", {})
		var why: String = String((m["run"] as Callable).call(args))
		await _frames(MOVE_FRAMES)
		n += 1
		played += 1
		_progress()
		if why != "":
			refused += 1
	_fail("%s: cap of %d moves reached on '%s'" % [what, cap, String(_listing().get("screen", ""))])
	return false


func _pilot_to(d: BJumpDriver, state: String, hook: Callable) -> bool:
	var guard: int = 0
	while not d.is_state(state) and guard < PILOT_GUARD:
		guard += 1
		if guard % PROGRESS_EVERY == 0:
			print("GATE1 progress pilot=%s guard=%d screen=%s" % [state, guard, String(_listing().get("screen", ""))])
		var listing: Dictionary = _listing()
		var scr: String = String(listing["screen"])
		seen[scr] = int(seen.get(scr, 0)) + 1
		if listing.has("waiting"):
			await _until(func() -> bool: return not _listing().has("waiting"), WAIT_S * 20.0)
			continue
		if (listing["moves"] as Array).is_empty():
			_fail("pilot %s: screen '%s' lists no move" % [state, scr])
			return false
		if bool(await hook.call(listing)):
			continue
		var m: String = d.next_move(state)
		if m == "":
			_fail("pilot %s: no move on %s: %s" % [state, game.gs.c.screen, d.failure])
			return false
		game.apply_intent(m)
		await _frames(1)
	if not d.is_state(state):
		_fail("pilot %s: guard hit" % state)
	return d.is_state(state)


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
	c.credits += 600
	var why: String = await _act(take)
	if why != "":
		var sell: String = ""
		for m: Dictionary in _listing().get("moves", []):
			if String(m["id"]).begins_with("sell:"):
				sell = String(m["id"])
				break
		if sell != "":
			_note("full_crew_refusal")
			await _act(sell)
			_note("sell")
			why = await _act(take)
	if why != "":
		_fail("recruit offer refused: " + why)
	_note("recruit")
	return true


func _run() -> void:
	var counters: Dictionary = {}
	if String(_listing().get("screen", "")) != "title":
		_fail("not at the title: " + String(_listing().get("screen", "")))
		return
	var why: String = await _act("new_campaign", {"seed": seed_n})
	if why != "":
		_fail("new_campaign: " + why)
		return
	if not await _play_until(func(l: Dictionary) -> bool: return String(l.get("screen", "")) == "map", PICK_MOVES, counters, "pick"):
		return
	var fl: Dictionary = {"guided": false}
	var guided_done: bool = await _play_until(func(l: Dictionary) -> bool:
		if String(l.get("screen", "")) == "fight" and bool((l.get("state", {}) as Dictionary).get("guided", false)):
			fl["guided"] = true
		return bool(fl["guided"]) and not (String(l.get("screen", "")) == "fight" and bool((l.get("state", {}) as Dictionary).get("guided", false))), STREET_MOVES, counters, "guided")
	if not guided_done:
		return
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	var nohook := func(_l: Dictionary) -> bool: return false
	if not await _pilot_to(d, BJumpDriver.NETRUN_BOSS, nohook):
		return
	var rack: Dictionary = {"on": false}
	if not await _play_until(func(l: Dictionary) -> bool:
		var on: bool = String(l.get("screen", "")) == "fight"
		rack["on"] = bool(rack["on"]) or on
		return bool(rack["on"]) and not on, BOSS_MOVES, counters, "rack"):
		return
	var hook := func(l: Dictionary) -> bool:
		if String(l["screen"]) == "netrun_complete":
			return bool(await _nr_hook(l))
		return false
	if not await _pilot_to(d, BJumpDriver.RAID_INCOMING, hook):
		return
	if not await _play_until(func(l: Dictionary) -> bool: return String(l.get("screen", "")) == "map", RAID_MOVES, counters, "raid"):
		return
	if not await _pilot_to(d, BJumpDriver.CAMPAIGN_BOSS, hook):
		return
	await _play_until(func(l: Dictionary) -> bool: return String(l.get("screen", "")) == "end", BOSS_MOVES, counters, "boss")
	if String(_listing().get("screen", "")) == "end":
		seen["end"] = int(seen.get("end", 0)) + 1
