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
	c.perks = _base.perks
	c.families = _base.families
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
	var enemies: Array = content.enemies.keys().filter(func(e: Variant) -> bool: return not ((content.enemies[e] as FwEnemyData).guide or (content.enemies[e] as FwEnemyData).boss != ""))   # v25: the guided wheel forces its moves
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


## A copy of the shipped content with lever `lever` set to `value`.
func _with_one(lever: String, value: int) -> FwContent:
	var c: FwContent = _with([] as Array[String], 0)
	c.cfg.set(lever, value)
	return c


func _info(type_name: String, ofs: bool) -> FwActInfo:
	var f := FwActInfo.new()
	f.type_name = type_name
	f.ofs = ofs
	f.val = 1
	f.reach = 1
	return f


func _corp_hp(s: FwState) -> int:
	var sum: int = 0
	for w in s.wedges:
		if w.o == FwResolver.C:
			sum += w.hp
	return sum


## HOT is additive: with hot = 2 the wedge's actions after the first hit each target for 1 + (n + 2): n = 0 -> 1, n = 1 -> 4, n = 2 -> 5.
func test_hot_adds_n_plus_the_lever_from_the_second_action() -> void:
	var c: FwContent = _with_one("hot", 2)
	var expected: Array[int] = [1, 4, 5]
	for n in range(3):
		var s: FwState = FwFight.new_fight(c, "purge", 3, "virus", PackedStringArray(["ATTACK", "ATTACK", "ATTACK", "ATTACK", "ATTACK"]), "")
		var inf: FwActInfo = _info(FwResolver.ATTACK, true)
		inf.hot = true
		var hit: int = FwResolver.act_targets(s, c, 0, inf).size()
		assert_gt(hit, 0)
		var before: int = _corp_hp(s)
		FwResolver.act(s, c, 0, inf, [], false, n)
		assert_eq(before - _corp_hp(s), expected[n] * hit, "action %d of a HOT wedge on %d targets" % [n, hit])


## PROBE: an ATTACK draws probe per hit on other wedges (3 x 1 hit = 3); a DEFEND draws probe once for the action, whatever its targets.
func test_probe_per_hit_for_attack_and_once_for_defend() -> void:
	var c: FwContent = _with_one("probe", 3)
	var s: FwState = FwFight.new_fight(c, "purge", 3, "virus", PackedStringArray(["ATTACK"]), "")
	var a: FwActInfo = _info(FwResolver.ATTACK, true)
	a.probe = true
	var hits: int = FwResolver.act_targets(s, c, 0, a).size()
	FwResolver.act(s, c, 0, a, [], false, 0)
	assert_eq(s.draw_bonus, 3 * hits, "probe 3 x %d hits on other wedges" % hits)
	var s2: FwState = FwFight.new_fight(c, "purge", 3, "virus", PackedStringArray(["ATTACK"]), "")
	var d: FwActInfo = _info(FwResolver.DEFEND, false)
	d.probe = true
	d.all = true
	FwResolver.act(s2, c, 0, d, [], false, 0)
	assert_eq(s2.draw_bonus, 3, "DEFEND on several wedges draws probe once")


## FIRESTORM spills per corp wedge: with firestorm 5, block 2 / hp 10 -> block 0 / hp 7; block 7 / hp 10 -> block 2 / hp 10.
func test_firestorm_spills_what_block_does_not_soak() -> void:
	var c: FwContent = _with_one("firestorm", 5)
	var s: FwState = FwFight.new_fight(c, "purge", 3, "virus", PackedStringArray(["ATTACK"]), "")
	var corp: Array[int] = []
	for i in range(s.wedges.size()):
		if s.wedges[i].o == FwResolver.C:
			corp.append(i)
			s.wedges[i].hp = 10
			s.wedges[i].max_hp = 10
			s.wedges[i].blk = 2 if corp.size() == 1 else 7
	FwPlay._now(s, c, "FIRESTORM", 0)
	assert_eq(s.wedges[corp[0]].blk, 0)
	assert_eq(s.wedges[corp[0]].hp, 7)
	assert_eq(s.wedges[corp[1]].blk, 2)
	assert_eq(s.wedges[corp[1]].hp, 10)


## STERILE: a corp HEAL takes VIRUS, JAM and MARK on each target down by the lever (5 - 3 = 2, floor 0); HAYWIRE stays.
func test_sterile_strips_three_statuses_not_haywire() -> void:
	var c: FwContent = _with_one("sterile", 3)
	var s: FwState = FwFight.new_fight(c, "purge", 3, "virus", PackedStringArray(["ATTACK"]), "")
	var actor: int = 1
	assert_eq(s.wedges[actor].o, FwResolver.C)
	for i in range(s.wedges.size()):
		var w: FwWedge = s.wedges[i]
		w.st[FwResolver.VIRUS] = 5
		w.st[FwResolver.JAM] = 2
		w.st[FwResolver.MARK] = 5
		w.st[FwResolver.HAYWIRE] = 0 if i == actor else 4
	var inf: FwActInfo = _info(FwResolver.HEAL, false)
	inf.all = true
	FwResolver.act(s, c, actor, inf, [], false, 0)
	var stripped: int = 0
	for i in range(s.wedges.size()):
		var w2: FwWedge = s.wedges[i]
		if i == actor or w2.o != FwResolver.C or int(w2.st[FwResolver.VIRUS]) == 5:
			continue
		stripped += 1
		assert_eq(int(w2.st[FwResolver.VIRUS]), 2)
		assert_eq(int(w2.st[FwResolver.JAM]), 0, "2 - 3 floors at 0")
		assert_eq(int(w2.st[FwResolver.MARK]), 2)
		assert_eq(int(w2.st[FwResolver.HAYWIRE]), 4, "HAYWIRE untouched")
	assert_gt(stripped, 0, "the HEAL reached another corp wedge")
