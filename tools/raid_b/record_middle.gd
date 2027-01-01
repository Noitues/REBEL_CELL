extends SceneTree
## Records four saves of the code as it is now, for `tests/fixtures/raid_b`: in the middle of a run, of a fight and of a raid, and at their HQ with three
## hacks. Nobody has to play well for them: fights before are settled by `dev:win`, and every state is made by the same few moves (`BJumpDriver`).
##   godot --headless --path . -s tools/raid_b/record_middle.gd -- <name of the batch, as in batch_33>

const CITY := "res://scripts/city3d/b_city_source.gd"
const WAITING := "res://tests/helpers/raid_waiting.gd"
const OUT := "res://tests/fixtures/raid_b/saved_in_%s_%s.json"
const SEED := 2
const MOST_MOVES := 2000
## The run is left in this room of its street, the fight in its second turn with a card played, the raid after so many steps.
const ROOM := 3
const STEPS := 4
const CREW := 3

var _driver := BJumpDriver.new()
var _gs: BCampaignSession


func _initialize() -> void:
	await process_frame  # the city needs the autoloads
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("record_middle: name the batch")
		quit(1)
		return
	BJumpDriver.enable()
	var made := {"run": _run, "fight": _fight, "raid": _raid, "their_hq": _their_hq}
	for what: String in made:
		_driver = BJumpDriver.new()
		_gs = BCampaignSession.new_campaign(SEED, null, null, (load(CITY) as GDScript).call("maker"), true)
		_driver.gs = _gs
		var why: String = (made[what] as Callable).call()
		if why != "":
			printerr("record_middle: %s: %s" % [what, why])
			quit(1)
			return
		var file := FileAccess.open(OUT % [args[0], what], FileAccess.WRITE)
		file.store_string(BCampaignSave.to_text(BCampaignSave.save(_gs)))
		file.close()
		print("%s: %s, %d moves, hacks %d" % [what, _gs.c.screen, _gs.inputs.size(), _gs.c.hacks.size()])
	quit()


## On until `there`; "" or why not.
func _until(there: Callable, state: String = "") -> String:
	for i in MOST_MOVES:
		if there.call():
			return ""
		var move := _driver.next_move(state)
		if move == "":
			return _driver.failure
		var got := _gs.move(move)
		if not got["ok"]:
			return "%s on %s: %s" % [move, _gs.c.screen, got]
	return "not reached"


func _run() -> String:
	return _until(func() -> bool: return _gs.c.screen == BCampaignState.SCREEN_NETRUN and _gs.c.street.cur >= 0 and _gs.c.street.node(_gs.c.street.cur).layer == ROOM)


func _fight() -> String:
	var why := _run()
	if why == "":
		why = _until(func() -> bool: return _gs.c.screen == BCampaignState.SCREEN_FIGHT)
	if why != "":
		return why
	for turn in 2:
		if turn > 0 and not _gs.move(FwStreetAdapter.MOVE_SEND)["ok"]:
			return "the turn does not end"
		var card := _a_card()
		if card == "" or not _gs.move(card)["ok"]:
			return "no card can be played"
	return "it is over" if _gs.ss.fw.is_over() else ""


## The first card of the hand that can be played, on the first wedge that takes it.
func _a_card() -> String:
	var can := FwPlay.moves(_gs.ss.fw.state, _gs.ss.fw.content)
	return FwStreetAdapter.play_move(can[0]["h"], can[0]["i"]) if not can.is_empty() else ""


func _raid() -> String:
	var why := _until(func() -> bool: return _driver.is_state(BJumpDriver.RAID_INCOMING), BJumpDriver.RAID_INCOMING)
	if why != "":
		return why
	_gs.move("dev:crew:%d" % CREW)
	var waiting: GDScript = load(WAITING)
	var raid: RaidB = waiting.call("open", _gs)
	var done: Array[Dictionary] = []
	for q in raid.state.crew:
		for place in raid.state.order.held.size() + 1:
			if raid.state.phase == RaidBState.Phase.CREW and not raid.state.at.has(q.sign) and not raid.state.at.values().has(_place(raid, place)):
				waiting.call("act", raid, {"do": "post", "sign": q.sign, "site": place}, done)
	for kind: String in RaidBState.TRAPS:
		for corner in raid.state.map.city_corner.size():
			if waiting.call("act", raid, {"do": "trap", "corner": corner, "kind": kind}, done) == "":
				break
	why = waiting.call("act", raid, {"do": "start"}, done)
	for i in STEPS:
		if why == "":
			why = waiting.call("act", raid, {"do": "step"}, done)
	_gs.raid_left = {"moves": JSON.stringify(done), "asked": false}
	return why if why != "" or raid.state.phase == RaidBState.Phase.RUN else "they do not walk"


static func _place(raid: RaidB, number: int) -> int:
	return raid.state.order.world.home if number == 0 else raid.state.order.held[number - 1]


func _their_hq() -> String:
	return _until(func() -> bool: return _driver.is_state(BJumpDriver.CAMPAIGN_BOSS), BJumpDriver.CAMPAIGN_BOSS)
