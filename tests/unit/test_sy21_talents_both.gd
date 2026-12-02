extends GutTest
## SY21 (prototype C2, page v63-1, master lever talentBoth): every talent acts in both modes. Netrun face = the family's fight opening
## bonus (SIGNATURE 2 stacks, others 1, at most c2StackMax); bench face = benchTalentPct points a fight toward a stack and that percent of
## the active value as percent damage in a raid. talentBoth 0 = SY20 exactly. Nothing draws from a stream (preview == result).

const SEED: int = 2
const RAID_FIX := "res://tests/fixtures/b_raid/crafted.json"

var _maker: Callable = Callable()
var _moves_cache: Array = []
var _talents: Dictionary = {}


func before_all() -> void:
	_maker = BCitySource.maker()
	_talents = RaidContent.shared().talents


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _op(id: int, tal: Array) -> BOperativeState:
	var o := BOperativeState.new()
	o.id = id
	o.tal = PackedStringArray(tal)
	return o


func _state(net: int, pct: int = 10, band: int = 0, stack_max: int = 3) -> BCampaignState:
	var c := BCampaignState.new()
	c.tal_net = net
	c.tal_bench_pct = pct
	c.tal_band = band
	c.tal_stack_max = stack_max
	return c


func _to_map(levers: Dictionary = {}) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	var lv: Dictionary = levers.duplicate()
	lv["wheel2"] = 0  # SY28: the C2 faces are the wheel2 0 talents (page `!C.w2`); the shipped wheel2 1 turns them off
	g.apply_levers(lv)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 50:
		if g.c.screen == BCampaignState.SCREEN_MAP:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


func _moves(g: BCampaignSession) -> Array:
	if _moves_cache.is_empty():
		var d := BJumpDriver.new()
		d.gs = g
		for i in 400:
			if g.c.screen == BCampaignState.SCREEN_FIGHT:
				break
			var m: String = d.next_move(BJumpDriver.NETRUN_BOSS)
			if m == "" or not bool(g.move(m)["ok"]):
				_moves_cache = []
				return _moves_cache
			_moves_cache.append(m)
	return _moves_cache


## The first fight of a campaign at `levers` whose whole crew holds the talents `tal` (null when it never opens).
func _fight(tal: Array, levers: Dictionary, moves_from: BCampaignSession) -> TakeoverState:
	var g: BCampaignSession = _to_map(levers)
	if g == null:
		return null
	for o in g.c.crew:
		o.tal = PackedStringArray(tal)
	for m in _moves(moves_from):
		if not bool(g.move(m)["ok"]):
			return null
	return g.c.fight


func test_every_talent_row_carries_both_faces_and_one_family() -> void:
	assert_eq(_talents.size(), 48)
	var ftags: Dictionary = BTalentBoth.family_tags(_talents)
	assert_eq(ftags.size(), 10, "10 families carry a talent (FUSE and STEER have none)")
	for id in _talents:
		var t: BTalentData = _talents[id] as BTalentData
		assert_eq(t.scope, "BOTH", id)
		assert_eq(t.family.size(), 1, id)
		assert_false(t.faces.is_empty(), id)
		assert_false(t.grows.is_empty(), id)
		assert_eq(BTalentBoth.open_tag(t) == "", id == "COMBO", "%s: only CHAIN RUNNER keeps its energy face" % id)
		if id != "COMBO":
			var want: int = 2 if t.grower_tier == "SIGNATURE" else 1
			assert_eq(BTalentBoth.stacks(t, 0), want, id)
			assert_eq(BTalentBoth.open_tag(t), String(ftags[t.family[0]]), "%s opens its family's tag" % id)


func test_stacks_by_tier_and_the_cap() -> void:
	var c: BCampaignState = _state(1)
	var sig: Dictionary = BTalentBoth.open_stacks([_op(1, ["SHRAPNEL"])], _talents, RaidContent.shared(), 0)
	assert_eq(sig, {"SPLASH": 2}, "SIGNATURE SHRAPNEL: 2 stacks")
	assert_eq(BTalentBoth.net_tags(c, _op(1, ["PIERCE"]), _talents, RaidContent.shared()), PackedStringArray(["SPLASH"]), "MAJOR: 1 stack")
	var many: PackedStringArray = BTalentBoth.net_tags(c, _op(1, ["FORT", "AP", "SCOPE", "DMG", "SHOT", "QUICK"]), _talents, RaidContent.shared())
	var fire: int = 0
	for k in many:
		if k == "FIRE":
			fire += 1
	assert_eq(fire, 3, "stacks of one family are capped at c2StackMax")
	assert_eq(BTalentBoth.net_tags(_state(1, 10, 0, 1), _op(1, ["DMG", "SHOT"]), _talents, RaidContent.shared()), PackedStringArray(["FIRE"]), "c2StackMax 1")
	assert_true(BTalentBoth.net_tags(c, _op(1, ["COMBO"]), _talents, RaidContent.shared()).is_empty(), "CHAIN RUNNER opens nothing")
	assert_true(BTalentBoth.net_tags(_state(0), _op(1, ["DMG"]), _talents, RaidContent.shared()).is_empty(), "c2Net 0 or talentBoth 0: no netrun face")


func test_a_wheel_minor_counts_once_per_major_it_touches() -> void:
	var K: RaidContent = RaidContent.shared()
	var o: BOperativeState = _op(1, ["DMG"])
	o.wheel = TalentWheel.empty()
	(o.wheel["seg"] as Array)[0] = "DMG"
	(o.wheel["seg"] as Array)[1] = "W_EDGE"
	var fx: Array = TalentWheel.fx_ids({"wheel": o.wheel}, K)
	var want: int = 0
	for id in fx:
		if _talents.has(id) and BTalentBoth.open_tag(_talents[id] as BTalentData) == "FIRE":
			want += 1
	assert_eq(BTalentBoth.effective_ids(o, K), fx)
	var a: Dictionary = BTalentBoth.open_stacks([o], _talents, K, 0)
	assert_eq(int(a.get("FIRE", 0)), want, "the wheel's own effective list")
	assert_gt(want, 0)


func test_band_moves_the_stacks_and_the_raid_value() -> void:
	var scope: BTalentData = _talents["SCOPE"] as BTalentData
	assert_eq(BTalentBoth.raid_value(scope, 0), 3)
	assert_eq(BTalentBoth.raid_value(scope, 1), 2, "talentBand 1: SCOPE 3 -> 2")
	var head: BTalentData = _talents["HEAD"] as BTalentData
	assert_eq(BTalentBoth.stacks(head, 0), 1)
	assert_eq(BTalentBoth.stacks(head, 1), 2, "talentBand 1: a FLOW MAJOR opens 2 energy")


func test_bench_points_become_a_stack() -> void:
	var c: BCampaignState = _state(1)
	c.crew = [_op(1, []), _op(2, ["DMG"])]
	c.bench = [2]
	var fights: int = 0
	var stacks: int = 0
	while fights < 40 and stacks < 1:
		fights += 1
		stacks += int(BTalentBoth.bench_take(c, _talents).get("FIRE", 0))
	assert_eq(fights, 10, "10 percent a fight: the first stack at fight 10")
	assert_eq(int(c.c2pts["FIRE"]), 0, "the pot is spent")
	var s: BCampaignState = _state(1)
	s.crew = [_op(1, []), _op(2, ["SHRAPNEL"])]
	s.bench = [2]
	fights = 0
	stacks = 0
	while fights < 40 and stacks < 1:
		fights += 1
		stacks += int(BTalentBoth.bench_take(s, _talents).get("SPLASH", 0))
	assert_eq(fights, 5, "a SIGNATURE earns 2 stacks of points a fight: a stack at fight 5")
	var five: BCampaignState = _state(1, 5)
	five.crew = [_op(1, []), _op(2, ["DMG"])]
	five.bench = [2]
	fights = 0
	stacks = 0
	while fights < 60 and stacks < 1:
		fights += 1
		stacks += int(BTalentBoth.bench_take(five, _talents).get("FIRE", 0))
	assert_eq(fights, 20, "benchTalentPct 5: a stack every 20 fights")
	var active: BCampaignState = _state(1)
	active.crew = [_op(1, ["DMG"])]
	assert_true(BTalentBoth.bench_take(active, _talents).is_empty(), "an active operative's talents earn no bench points")
	assert_true(active.c2pts.is_empty())


func test_with_bench_merges_and_caps() -> void:
	var c: BCampaignState = _state(1, 100)
	c.crew = [_op(1, []), _op(2, ["DMG", "SHOT", "QUICK", "SKEET"])]
	c.bench = [2]
	var out: PackedStringArray = BTalentBoth.with_bench(c, PackedStringArray(["FIRE", "FIRE"]), _talents)
	var fire: int = 0
	for k in out:
		if k == "FIRE":
			fire += 1
	assert_eq(fire, 3, "active 2 + bench stacks, capped at 3")
	var off: BCampaignState = _state(0, 100)
	off.crew = c.crew
	off.bench = c.bench
	assert_eq(BTalentBoth.with_bench(off, PackedStringArray(), _talents), PackedStringArray())
	assert_true(off.c2pts.is_empty(), "talentBoth 0 touches no points")


func test_raid_bench_is_a_percent_of_the_active_value() -> void:
	var c: BCampaignState = _state(1)
	c.crew = [_op(1, []), _op(2, ["DMG"])]
	c.bench = [2]
	var dmg: BTalentData = _talents["DMG"] as BTalentData
	var want: int = int(floor(float(10 * 10 * int(dmg.grows["value"])) / float(dmg.grows["base"]) + 0.5))
	assert_eq(BTalentBoth.bench_tenths(c, _talents, 10, 0), want, "10 percent of the active damage-equivalent, in tenths")
	assert_eq(BTalentBoth.bench_tenths(c, _talents, 5, 0), int(floor(float(5 * 10 * int(dmg.grows["value"])) / float(dmg.grows["base"]) + 0.5)))
	c.bench = []
	assert_eq(BTalentBoth.bench_tenths(c, _talents, 10, 0), 0, "no bench, no raid face")


func test_ws_lv_carries_the_bench_lever_at_both_lever_values() -> void:
	var on: BCampaignSession = _to_map({"talentBoth": 1})
	var off: BCampaignSession = _to_map({"talentBoth": 0})
	var no_raid: BCampaignSession = _to_map({"talentBoth": 1, "c2Raid": 0})
	if on == null or off == null or no_raid == null:
		fail_test("no map")
		return
	for g in [on, off, no_raid]:
		g.c.crew.append(_op(900, ["DMG"]))
		g.c.bench.append(900)
	var want: int = BTalentBoth.bench_tenths(on.c, _talents, on.cc.bench_talent_pct, on.cc.talent_band)
	assert_gt(want, 0)
	assert_eq(int(on.raid.ws_lv()["talBenchTenths"]), want)
	assert_false(off.raid.ws_lv().has("talBenchTenths"), "talentBoth 0 = SY20")
	assert_false(no_raid.raid.ws_lv().has("talBenchTenths"), "c2Raid 0: no raid face")
	var band: BCampaignSession = _to_map({"talentBoth": 1, "talentBand": 1})
	assert_eq(int(band.raid.ws_lv()["longShotDmg"]), 2, "talentBand 1: SCOPE 3 -> 2")
	assert_eq(int(band.raid.ws_lv()["swarmTacMax"]), 2)
	assert_eq(int(band.raid.ws_lv()["trainerXp"]), 2)


func test_the_raid_bench_percent_lands_through_the_damage_carry() -> void:
	var K: RaidContent = RaidContent.shared()
	var cases: Array = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(RAID_FIX)) as Dictionary)["cases"])
	var hp0: int = -1
	var hp1: int = -1
	var seen_talp: bool = false
	for tenths in [0, 600]:
		var s: BRaidState = BRaidState.from_page(cases[0]["start"], K.cfg, K)
		s.lv = s.lv.duplicate() as BRaidConfigData
		s.lv.tal_bench_tenths = tenths
		var A := RaidActs.make(s, K)
		var F: Array = A.fielded()
		var T: Dictionary = A.team_of(F)
		for o in F:
			for act in (A.op_calc(o, F, T)["list"] as Array):
				if tenths == 0:
					assert_false(act.has("talP"), "tenths 0: no talP on the act (SY20 record)")
				elif int(act.get("shots", 0)) > 0 or int(act.get("dmg", 0)) > 0:
					assert_eq(float(act["talP"]), 60.0, "600 tenths = 60 percent")
					seen_talp = true
		RaidRoundResolver.resolve(s, K)
		var hp: int = 0
		for u in s.d["corp"]:
			hp += int(u["hp"])
		if tenths == 0:
			hp0 = hp
		else:
			hp1 = hp
	assert_true(seen_talp)
	assert_lte(hp1, hp0, "the benched talents' percent never raises a unit's hp")


func test_netrun_face_opens_the_fight_as_previewed() -> void:
	var base_map: BCampaignSession = _to_map()
	if base_map == null:
		fail_test("no map")
		return
	var a: TakeoverState = _fight([], {}, base_map)
	assert_not_null(a)
	if a == null:
		return
	var plating: int = int(a.rs.get("PLATING", 0))
	var fort: TakeoverState = _fight(["FORT"], {"talentBoth": 1}, base_map)
	assert_eq(int(fort.rs.get("PLATING", 0)), plating + 1, "FORT (GUARD): PLATING 1")
	assert_eq(fort.cfg.tal_open, PackedStringArray(["BLOCK"]), "the fight config carries the tag (preview == result)")
	var zero: TakeoverState = _fight(["FORT"], {"talentBoth": 0}, base_map)
	assert_eq(int(zero.rs.get("PLATING", 0)), plating, "talentBoth 0: SY20 exactly")
	assert_true(zero.cfg.tal_open.is_empty())
	var off: TakeoverState = _fight(["FORT"], {"talentBoth": 1, "c2Net": 0}, base_map)
	assert_eq(int(off.rs.get("PLATING", 0)), plating, "c2Net 0: no netrun face")


## One talent per family that exists: its opening bonus lands in the fight exactly once (SIGNATURE twice), as the page's IUPB rider does.
func test_each_family_opens_its_bonus_exactly() -> void:
	var base_map: BCampaignSession = _to_map()
	if base_map == null:
		fail_test("no map")
		return
	var a: TakeoverState = _fight([], {}, base_map)
	if a == null:
		fail_test("no fight")
		return
	var corp_virus0: int = 0
	var corp_n: int = 0
	var exposed0: int = 0
	var weak0: int = 0
	var marks0: int = a.marks.size()
	for sg in a.segs:
		if sg.owner == "corp":
			corp_n += 1
			corp_virus0 += sg.virus
			exposed0 += int(sg.st.get("EXPOSED", 0))
			weak0 += int(sg.st.get("WEAKENED", 0))
	var hand0: int = a.deck.hand.size()
	var rows: Array = [["AP", "VIRUS"], ["SIGNAL", "DISABLE"], ["PIERCE", "SPLASH"], ["SCOPE", "MARK"], ["HEAD", "ENERGY"], ["REACH", "DRAW"],
		["DMG", "FIRE"], ["SWARMTAC", "CHAIN"], ["LEARN", "POWER"], ["FORT", "BLOCK"]]
	for row in rows:
		var s: TakeoverState = _fight([row[0]], {"talentBoth": 1}, base_map)
		assert_not_null(s, row[0])
		if s == null:
			continue
		var w: int = BTalentBoth.stacks(_talents[row[0]] as BTalentData, 0)
		assert_eq(s.cfg.tal_open.size(), w, "%s: cfg preview" % row[0])
		var virus: int = 0
		var exposed: int = 0
		var weak: int = 0
		for sg in s.segs:
			if sg.owner == "corp":
				virus += sg.virus
				exposed += int(sg.st.get("EXPOSED", 0))
				weak += int(sg.st.get("WEAKENED", 0))
		match row[1]:
			"VIRUS": assert_eq(virus, corp_virus0 + corp_n * w, row[0])
			"SPLASH": assert_eq(exposed, exposed0 + corp_n * w, row[0])
			"DISABLE": assert_eq(weak, weak0 + corp_n * w, row[0])
			"MARK": assert_eq(s.marks.size(), marks0 + w, row[0])
			"ENERGY": assert_eq(s.en, a.en + w, row[0])
			"DRAW": assert_eq(s.deck.hand.size(), hand0 + w, row[0])
			"FIRE": assert_eq(int(s.rs.get("THORNS", 0)), int(a.rs.get("THORNS", 0)) + w, row[0])
			"CHAIN": assert_eq(int(s.rs.get("FOCUS", 0)), int(a.rs.get("FOCUS", 0)) + w, row[0])
			"POWER": assert_eq(int(s.rs.get("SHROUD", 0)), int(a.rs.get("SHROUD", 0)) + w, row[0])
			"BLOCK": assert_eq(int(s.rs.get("PLATING", 0)), int(a.rs.get("PLATING", 0)) + w, row[0])
