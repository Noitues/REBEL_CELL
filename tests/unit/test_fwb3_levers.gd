extends GutTest
## FWB3: the single-card numbers are config levers (FwConfigData), not constants. Changing them changes the result, and the forecast still
## equals the result under changed levers. HAYWIRE's count drops before the wedge's own take and never goes below 0.

const LEVER_FIGHTS: int = 24
const MAX_TURNS: int = 14
const DECK_SIZE: int = 12
const MAX_PLAYS: int = 6
const STOP_ODDS: int = 5
const LEVERS: Array[String] = ["paint", "bootstrap", "overdrive", "battery", "haywire", "haywire_needle", "firestorm", "blackout", "counter",
		"short_circuit", "feedback", "deadline", "amplifier", "spoils", "lifeline", "focus", "follow", "momentum", "hot", "probe", "cascade",
		"sterile", "boot_jam", "boot_jam_needle"]

var _base: FwContent = null


func before_all() -> void:
	_base = FwContent.shared()


## A copy of the shipped content whose config has `bump` added to each named lever.
func _with(levers: Array[String], bump: int) -> FwContent:
	var c: FwContent = FwContent.new()
	c.cfg = _base.cfg.duplicate(true)
	c.enemies = _base.enemies
	c.cards = _base.cards
	c.status_ids = _base.status_ids
	c.statuses = _base.statuses
	for l in levers:
		c.cfg.set(l, int(c.cfg.get(l)) + bump)
	return c


func test_every_lever_ships_set() -> void:
	for l in LEVERS:
		assert_gt(int(_base.cfg.get(l)), 0, "lever %s is imported" % l)


func test_two_levers_change_the_result_and_the_forecast_still_equals_it() -> void:
	var changed: FwContent = _with(["hot", "focus", "boot_jam"] as Array[String], 1)
	var same: int = 0
	var checked: int = 0
	for n in range(LEVER_FIGHTS):
		var a: Array = _fight(_base, n, [])
		var b: Array = _fight(changed, n, [])
		assert_eq(b[1], [], "forecast = result with changed levers, fight %d" % n)
		checked += 1
		if a[0] == b[0]:
			same += 1
	assert_gt(checked, 0)
	assert_lt(same, LEVER_FIGHTS, "changing hot, focus and boot_jam changes at least one fight")


func test_all_levers_raised_forecast_equals_result_and_haywire_never_negative() -> void:
	var raised: FwContent = _with(LEVERS, 1)
	for n in range(LEVER_FIGHTS):
		var r: Array = _fight(raised, n, [])
		assert_eq(r[1], [], "forecast = result with every lever raised, fight %d" % n)
		assert_eq(r[2], 0, "no HAYWIRE count below 0, fight %d" % n)


func test_a_haywire_wedge_loses_one_count_when_it_acts_and_never_goes_negative() -> void:
	var deck := PackedStringArray(["ATTACK", "ATTACK", "ATTACK", "ATTACK", "ATTACK", "DEFEND", "DEFEND", "DEFEND", "DEFEND", "DEFEND"])
	var s: FwState = FwFight.new_fight(_base, "intake", 3, "virus", deck, "")
	var w: FwWedge = s.wedges[0]
	w.o = FwResolver.P
	w.fl = false
	w.st[FwResolver.HAYWIRE] = 1
	FwResolver.activate(s, _base, 0, FwResolver.P, [])
	assert_eq(int(s.wedges[0].st[FwResolver.HAYWIRE]), 0, "one count spent")
	# Taken during its own action: the flip clears the statuses and nothing is subtracted afterwards.
	var s2: FwState = FwFight.new_fight(_base, "intake", 3, "virus", deck, "")
	var v: FwWedge = s2.wedges[0]
	v.o = FwResolver.P
	v.fl = false
	v.hp = 1
	v.st[FwResolver.HAYWIRE] = 1
	FwResolver.activate(s2, _base, 0, FwResolver.P, [])
	for x in s2.wedges:
		assert_gte(int(x.st[FwResolver.HAYWIRE]), 0)


## Plays fight `n` with a seeded random policy under `content`. Returns [end digest json, forecast problems, lowest HAYWIRE count seen].
func _fight(content: FwContent, n: int, _unused: Array) -> Array:
	var pick: FwRng = FwRng.seeded(n + 1, content.cfg)
	var enemies: Array = content.enemies.keys()
	enemies.sort()
	var cards: Array = content.cards.keys()
	cards.sort()
	var modes: Array[String] = ["", FwState.MODE_CORE, FwState.MODE_BLOCK]
	var deck := PackedStringArray()
	for q in range(DECK_SIZE):
		deck.append(String(cards[pick.next_int(cards.size())]))
	var enemy: String = String(enemies[pick.next_int(enemies.size())])
	var mode: String = modes[pick.next_int(modes.size())]
	var s: FwState = FwFight.new_fight(content, enemy, n + 1, "virus", deck, mode)
	var bad: Array[String] = []
	var low: int = 0
	var turns: int = 0
	while s.outcome == "" and turns < MAX_TURNS:
		for q in range(MAX_PLAYS):
			var moves: Array = FwPlay.moves(s, content)
			if moves.is_empty():
				break
			var m: Dictionary = moves[pick.next_int(moves.size())]
			FwPlay.play(s, content, int(m["h"]), int(m["i"]))
			if s.outcome != "" or pick.next_int(STOP_ODDS) == 0:
				break
		if s.outcome != "":
			break
		var fc: Dictionary = FwResolver.forecast(s, content)
		var real: Dictionary = FwResolver.end_turn(s, content)
		if JSON.stringify(fc["board"]) != JSON.stringify(real["board"]) or JSON.stringify(fc["events"]) != JSON.stringify(real["events"]):
			bad.append("turn %d differs" % s.turn)
			break
		for x in s.wedges:
			low = mini(low, int(x.st[FwResolver.HAYWIRE]))
		turns += 1
	return [JSON.stringify(FwFight.digest(s)), bad, low]
