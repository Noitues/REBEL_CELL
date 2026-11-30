extends GutTest
## PTT2a (designer 2026-11-29, "Yes, build it"): the talent sticker wheel. Tiers and tags validate; the geometry is the art's brickwork
## (each outer segment overlaps 2 inner ones); a level-up offers 3 class signatures for the core, then 3 sheets (1 MAJOR + 2 MINOR)
## per ring; a placement puts each sticker on the segment the player names; a MINOR boosts the touching talents that share its tag and
## two overlapping talents whose roles form a chain fire it; the raid applies exactly what TalentWheel.synergies shows (preview =
## result, seeded replays match); stickers move at HQ; the save digest round-trips; the prototype goldens never see a wheel.

const FIX := "res://tests/fixtures/b_campaign/raid_plan.json"

var K: RaidContent = null
var fix: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	fix = BRaidState.normalize(JSON.parse_string(FileAccess.get_file_as_string(FIX)))


func _cfg() -> BTalentWheelConfigData:
	return BTalentWheelConfigData.shipped()


## A plan-phase raid state of the fixture with at least one placed operative (null when the fixture holds none).
func _plan_state() -> BRaidState:
	for st in fix["states"]:
		var s := BRaidState.from_page(st["state"], K.cfg, K)
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		for o in s.d["ops"]:
			if o.get("spot") != null and (o.get("offers", []) as Array).is_empty():
				return s
	return null


func _rec(cls: String) -> Dictionary:
	return {"id": 1, "cs": "T-1", "cls": cls, "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}


func _rng_state(seed: int) -> BRaidState:
	var s := BRaidState.new()
	s.lv = K.cfg
	s.d = {"rng": seed, "ops": [], "result": null}
	return s


func test_config_and_content_validate_with_enough_content() -> void:
	assert_true(_cfg().validate().is_empty(), str(_cfg().validate()))
	var sig: Dictionary = {}
	var minors: int = 0
	for id in K.talents:
		var t: BTalentData = K.talents[id]
		assert_true(t.validate().is_empty(), "%s: %s" % [id, t.validate()])
		var tier: String = TalentWheel.tier_of(String(id), K)
		if tier == BTalentData.TIER_SIGNATURE:
			assert_ne(t.class_id, "", "a signature is class-fitting: %s" % id)
			sig[t.class_id] = int(sig.get(t.class_id, 0)) + 1
		elif tier == BTalentData.TIER_MINOR:
			minors += 1
		if tier != "":
			assert_true(_cfg().tags.has(TalentWheel.tag_of(String(id), K)), "%s carries a known tag" % id)
	for p in _cfg().pool:
		assert_true(K.talents.has(p), "pool talent %s exists" % p)
	assert_true(K.talents.has(_cfg().chain_talent), "the chain seam's talent exists")
	for c in ["FIXER", "GUNNER", "HACKER", "SAPPER"]:
		assert_true(int(sig.get(c, 0)) >= 3, "at least 3 signatures for %s (%d)" % [c, int(sig.get(c, 0))])
	assert_true(minors >= _cfg().offer_n * _cfg().sheet_minors, "enough MINORs for %d distinct sheets" % _cfg().offer_n)
	for b in BCellConfigData.shipped().bench_talents:
		assert_eq(TalentWheel.tier_of(String(b), K), BTalentData.TIER_MAJOR, "BENCH talent %s is a MAJOR" % b)


func test_geometry_is_the_brickwork() -> void:
	assert_eq(TalentWheel.overlaps(TalentWheel.CORE), [0, 1, 2] as Array[int], "the core overlaps ring 0")
	for r in range(1, _cfg().ring_counts.size()):
		for i in _cfg().ring_counts[r]:
			assert_eq(TalentWheel.inner_of(r, i).size(), 2, "ring %d segment %d overlaps 2 inner segments" % [r, i])
	assert_eq(TalentWheel.overlaps(TalentWheel.cell(1, 0)), [0, 1, 6, 7] as Array[int], "ring 1 segment 0: two inner, two outer")
	assert_eq(TalentWheel.borders(TalentWheel.cell(1, 0)), [4, 5] as Array[int], "it borders its ring-mates")


func test_offer_shapes_and_a_seeded_offer_repeats() -> void:
	var o: Dictionary = _rec("GUNNER")
	var off: Array = TalentWheel.roll(_rng_state(7), K, o)
	assert_eq(off.size(), 3, "3 signatures for an empty core")
	for e in off:
		assert_true(bool(e.get("core", false)), "a core offer")
		assert_eq(TalentWheel.tier_of(String(e["k"]), K), BTalentData.TIER_SIGNATURE)
		assert_eq((K.talents[e["k"]] as BTalentData).class_id, "GUNNER", "class-fitting")
	assert_eq(str(TalentWheel.roll(_rng_state(7), K, _rec("GUNNER"))), str(off), "same stream, same offer")
	TalentWheel.pick(o, off[0], "")
	o["lv"] = 3
	var sh: Array = TalentWheel.roll(_rng_state(9), K, o)
	assert_eq(sh.size(), 3, "3 sticker sheets for ring 0")
	var seen: Dictionary = {}
	for e in sh:
		assert_eq(int(e["ring"]), 0, "the inner ring first")
		assert_eq(TalentWheel.tier_of(String(e["k"]), K), BTalentData.TIER_MAJOR, "a sheet's big sticker is a MAJOR")
		assert_false(seen.has(e["k"]), "distinct MAJORs")
		seen[e["k"]] = true
		assert_eq((e["m"] as Array).size(), 2, "2 MINORs on a sheet")
		for m in e["m"]:
			assert_eq(TalentWheel.tier_of(String(m), K), BTalentData.TIER_MINOR)
			assert_false(seen.has(m), "distinct MINORs within the offer")
			seen[m] = true
	# a pending sheet holds its ring: the next level-up goes outward
	o["offers"] = [sh]
	assert_eq(TalentWheel.target(o), 1, "a waiting sheet reserves ring 0")


func test_placement_puts_each_sticker_where_named_and_refuses_bad_ones() -> void:
	var o: Dictionary = _rec("HACKER")
	var e: Dictionary = {"k": "DMG", "m": ["W_EDGE", "W_TRIGGER"], "ring": 1}
	assert_false(TalentWheel.why_pick(o, e, "001").is_empty(), "not a permutation")
	assert_false(TalentWheel.why_pick(o, e, "01").is_empty(), "too short")
	assert_true(TalentWheel.why_pick(o, e, "201").is_empty())
	TalentWheel.pick(o, e, "201")
	var w: Dictionary = o["wheel"]
	assert_eq(TalentWheel.at(w, TalentWheel.cell(1, 2)), "DMG", "the MAJOR on segment 2")
	assert_eq(TalentWheel.at(w, TalentWheel.cell(1, 0)), "W_EDGE")
	assert_eq(TalentWheel.at(w, TalentWheel.cell(1, 1)), "W_TRIGGER")
	assert_eq(o["tal"], ["DMG", "W_EDGE", "W_TRIGGER"], "the stickers are owned")
	assert_false(TalentWheel.why_pick(o, e, "012").is_empty(), "taken segments refuse")
	# HQ moves: free inside the earned rings, refused while an offer waits
	assert_true(TalentWheel.why_move(o, 5, 0).is_empty(), "into an inner empty segment")
	assert_false(TalentWheel.why_move(o, 5, 7).is_empty(), "ring 2 not earned")
	TalentWheel.move(o, 5, 0)
	assert_eq(TalentWheel.at(w, 0), "DMG")
	o["offers"] = [[{"k": "W_GHOST", "core": true}]]
	assert_false(TalentWheel.why_move(o, 0, 5).is_empty(), "an offer waits")


## core W_DEADSHOT (SNIPE); ring 0: SCOPE (SNIPE), W_TRACER (SNIPE enhancer), SIGNAL (SLOW).
func _syn_wheel() -> Dictionary:
	var w: Dictionary = TalentWheel.empty()
	w["core"] = "W_DEADSHOT"
	w["seg"][0] = "SCOPE"
	w["seg"][1] = "W_TRACER"
	w["seg"][2] = "SIGNAL"
	return w


func test_synergies_boost_by_tag_and_fire_chains() -> void:
	var syn: Array = TalentWheel.synergies(_syn_wheel(), K)
	var boosts: Array = syn.filter(func(x: Dictionary) -> bool: return x["kind"] == TalentWheel.KIND_BOOST)
	var chains: Array = syn.filter(func(x: Dictionary) -> bool: return x["kind"] == TalentWheel.KIND_CHAIN)
	assert_eq(boosts.size(), 2, "TRACER boosts the core and SCOPE (both SNIPE), not SIGNAL: %s" % str(syn))
	assert_eq(int(boosts[0]["b"]), TalentWheel.CORE)
	assert_eq(int(boosts[1]["b"]), 0)
	assert_true(chains.any(func(x: Dictionary) -> bool: return int(x["a"]) == TalentWheel.CORE and int(x["b"]) == 2 and String(x["chain"]) == "PIN + SNIPE"),
		"SLOW overlapping SNIPE fires PIN + SNIPE: %s" % str(chains))
	var o: Dictionary = {"tal": ["W_DEADSHOT", "SCOPE", "W_TRACER", "SIGNAL"], "wheel": _syn_wheel()}
	var fx: Array = TalentWheel.fx_ids(o, K)
	assert_eq(fx.count("W_TRACER"), 2, "an enhancer counts once per boosted talent")
	assert_eq(fx.count(_cfg().chain_talent), chains.size(), "one chain talent per chain seam")
	assert_eq(fx.count("SIGNAL"), 1)
	# no wheel: the record's list, untouched (the prototype goldens)
	assert_eq(TalentWheel.fx_ids({"tal": ["DMG", "DMG"]}, K), ["DMG", "DMG"])
	# an enhancer that touches nothing of its tag does nothing
	var lone: Dictionary = TalentWheel.empty()
	lone["seg"][0] = "W_EDGE"
	lone["seg"][1] = "SIGNAL"
	assert_false(TalentWheel.fx_ids({"tal": ["W_EDGE", "SIGNAL"], "wheel": lone}, K).has("W_EDGE"))


func test_the_raid_applies_the_wheel_and_preview_equals_result() -> void:
	var s: BRaidState = _plan_state()
	assert_not_null(s, "a plan-phase fixture state")
	if s == null:
		return
	var o: Dictionary = {}
	for x in s.d["ops"]:
		if x.get("spot") != null:
			o = x
			break
	var A := RaidActs.make(s, K)
	var F: Array = A.fielded()
	var T: Dictionary = A.team_of(F)
	var before: int = 0
	for a in A.op_calc(o, F, T)["list"]:
		before += int(a.get("dmg", 0))
	var w: Dictionary = TalentWheel.empty()
	w["seg"][0] = "DMG"
	w["seg"][1] = "W_EDGE"
	o["wheel"] = w
	o["tal"] = (o["tal"] as Array) + ["DMG", "W_EDGE"]
	var after: int = 0
	for a in A.op_calc(o, F, T)["list"]:
		after += int(a.get("dmg", 0))
	var acts: int = (A.op_calc(o, F, T)["list"] as Array).size()
	assert_eq(after - before, 2 * acts, "DMG +1 and its SHARP EDGE +1 on every act")
	var fc: Variant = RaidRoundResolver.forecast(s, K)
	var s2: BRaidState = s.clone()
	var ev: Variant = RaidRoundResolver.resolve(s2, K)
	assert_eq(RaidDigest.canon(fc), RaidDigest.canon(ev), "the forecast equals the round")
	var s3: BRaidState = s.clone()
	assert_eq(RaidDigest.canon(RaidRoundResolver.resolve(s3, K)), RaidDigest.canon(ev), "a seeded replay matches")


func test_a_level_up_in_the_raid_picks_and_places_through_the_move() -> void:
	var s: BRaidState = _plan_state()
	if s == null:
		pending("no plan-phase fixture state")
		return
	var o: Dictionary = s.d["ops"][0]
	o["wheel"] = TalentWheel.empty()
	o["tal"] = []
	o["offers"] = []
	o["cls"] = "SAPPER"
	RaidRolls.level_up(s, K, o)
	assert_eq((o["offers"] as Array).size(), 1)
	assert_false(bool(RaidPlan.move(s, K, "buy", "0").get("ok", false)), "a waiting offer blocks other moves")
	assert_true(bool(RaidPlan.move(s, K, "talent", "%d@1" % int(o["id"]))["ok"]))
	assert_ne(TalentWheel.at(o["wheel"], TalentWheel.CORE), "", "the signature is on the core")
	RaidRolls.level_up(s, K, o)
	assert_false(bool(RaidPlan.move(s, K, "talent", "%d@0@00" % int(o["id"]))["ok"]), "a bad placement is refused")
	assert_true(bool(RaidPlan.move(s, K, "talent", "%d@0@120" % int(o["id"]))["ok"]))
	var e0: Array = (o["wheel"]["seg"] as Array).slice(0, 3)
	assert_eq(String(e0[1]), String(o["tal"][1]), "sticker 0 (the MAJOR) on segment 1")
	# a full wheel offers nothing and blocks nothing
	var full: Dictionary = TalentWheel.empty()
	full["core"] = "W_WRECK"
	for i in (full["seg"] as Array).size():
		full["seg"][i] = "DMG"
	o["wheel"] = full
	RaidRolls.level_up(s, K, o)
	assert_true((o["offers"] as Array).is_empty(), "no offer for a full wheel")


func test_the_operative_digest_round_trips_the_wheel_and_old_talents_adopt() -> void:
	var op := BOperativeState.new()
	op.id = 3
	op.cs = "X-3"
	op.cls = "FIXER"
	op.tal = PackedStringArray(["FORT", "BANK"])
	var w: Dictionary = TalentWheel.adopt(Array(op.tal))
	assert_eq(TalentWheel.at(w, TalentWheel.CORE), "", "the core stays empty (old-save default)")
	assert_eq(TalentWheel.at(w, 0), "FORT")
	assert_eq(TalentWheel.at(w, 1), "BANK")
	assert_eq(TalentWheel.target({"wheel": w, "offers": []}), TalentWheel.CORE, "the next level-up offers the signatures")
	op.wheel = w
	var back: BOperativeState = BOperativeState.from_digest(op.digest())
	assert_eq(str(back.wheel), str(op.wheel), "the digest round-trips the wheel")
	assert_eq(str(op.copy().wheel), str(op.wheel), "a copy keeps it")
	assert_false(BOperativeState.new().digest().has("wheel"), "no wheel, no field (the golden digests)")


func test_the_goldens_never_see_a_wheel() -> void:
	TakeoverFightConfig.proto_replay = true
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	assert_false(g.wheel_on(), "the prototype goldens keep the page's talent list")
	if not g.c.crew.is_empty():
		assert_false(g.raid.op_record(g.c.crew[0]).has("wheel"))
	TakeoverFightConfig.proto_replay = false

## V54 (SY9): the campaign digest's crew entry carries the wheel "core|seg0,...,seg8" while the wheel is on, as the page's digest does;
## an operative without a wheel reads as its adopted wheel and the digest never mutates the state; the prototype goldens see no field.
func test_the_campaign_digest_writes_the_wheel_string_when_the_wheel_is_on() -> void:
	TakeoverFightConfig.proto_replay = true
	var legacy: BCampaignSession = BCampaignSession.new_campaign(2)
	for e in legacy.digest()["crew"]:
		assert_false((e as Dictionary).has("wheel"), "no wheel field in the prototype golden digests")
	TakeoverFightConfig.proto_replay = false
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	BCampaignSession.roster_rule_override = 1
	g.c.crew.clear()
	var op := BOperativeState.new()
	op.id = 1
	op.cs = "X-1"
	op.cls = "FIXER"
	op.tal = PackedStringArray(["FORT", "BANK"])
	g.c.crew.append(op)
	assert_true(g.wheel_on(), "the paired rules play the wheel")
	var e0: Dictionary = (g.digest()["crew"] as Array)[0]
	assert_eq(e0["wheel"], "|FORT,BANK,,,,,,,", "no wheel yet: the adopted one, core empty")
	assert_true(op.wheel.is_empty(), "the digest does not give the operative a wheel")
	op.wheel = {"core": "W_DEADSHOT", "seg": ["DMG", "W_EDGE", "", "", "", "", "", "", ""]}
	assert_eq(((g.digest()["crew"] as Array)[0] as Dictionary)["wheel"], "W_DEADSHOT|DMG,W_EDGE,,,,,,,", "core|seg0,...,seg8")
	BCampaignSession.roster_rule_override = -1
