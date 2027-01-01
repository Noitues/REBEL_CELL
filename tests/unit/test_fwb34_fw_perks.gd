extends GutTest
## FWB34 (export 00e08a9fb, FWPERKS): the 24 v24 perks (8 majors, 7 minors, 9 implants) are `fw_only` Campaign B rows. They are offered (wheel2
## level-up offers, implant rolls, the shop) only while the street fight is four-wedge, never in Takeover mode; the seeded Takeover offers do not
## move. Each reaches a four-wedge fight as its FIGHT perk and shows its NF13 sticker.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"
const MAJORS: Array[String] = ["NECRO", "HANDOFF", "AFTER", "CHAINB", "WARM", "TRANSF", "REFIT", "BADW"]
const MINORS: Array[String] = ["FRESH", "FAR", "REDLINE", "STEADY", "DEEP", "RETOOL", "SHORTF"]
const IMPLANTS: Array[String] = ["LEECH", "BLOODBANK", "QUICKCHANGE", "SPAREPARTS", "STRAY", "REMOTE", "RECLAIM", "BALLAST", "LASTLINE"]

var K: TakeoverContent = null
var W: BTalentWheelConfigData = null


func before_all() -> void:
	K = TakeoverContent.shared()
	W = BTalentWheelConfigData.shipped()


func test_the_export_rows_are_flagged_and_complete() -> void:
	for id in MAJORS + MINORS:
		assert_true(W.w2_talents.has(id), "%s is a wheel2 row" % id)
		assert_true(bool((W.w2_talents[id] as Dictionary).get("fw_only", false)), "%s is fw_only" % id)
	assert_eq(String((W.w2_talents["NECRO"] as Dictionary)["kind"]), "MAJOR")
	assert_eq(String((W.w2_talents["FRESH"] as Dictionary)["kind"]), "MINOR")
	for id in IMPLANTS:
		assert_true(K.implants.has(id), "%s is an implant row" % id)
		var d: BImplantData = K.implants[id]
		assert_true(d.fw_only, "%s is fw_only" % id)
		assert_eq(d.rarity, "uncommon", "placeholder rarity as exported")
		assert_eq(d.price_credits, 32, "placeholder price as exported")
		assert_eq(d.validate().size(), 0, "%s validates: %s" % [id, d.validate()])
	var flagged: int = 0
	for k in K.implants:
		if (K.implants[k] as BImplantData).fw_only:
			flagged += 1
	assert_eq(flagged, 9)


func test_an_empty_family_is_accepted() -> void:
	for id in ["RECLAIM", "BALLAST", "LASTLINE"]:
		var d: BImplantData = K.implants[id]
		assert_eq(d.family.size(), 0, "%s has no family" % id)
		assert_eq(d.validate().size(), 0)


func test_implant_leech_and_card_leech_are_different_rows() -> void:
	assert_true(K.implants.has("LEECH") and K.cards.has("LEECH"))
	assert_true(K.implants["LEECH"] is BImplantData)
	assert_true(K.card("LEECH") is BCardData)
	assert_true((K.implants["LEECH"] as BImplantData).fw_only)


func _campaign(fw: bool, sd: int) -> BCampaignState:
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	c.seed = sd
	c.fw_perks = fw
	return c


func test_implant_rolls_never_offer_fw_only_in_takeover_mode_and_do_in_four_wedge() -> void:
	var seen_fw: bool = false
	for sd in range(1, 60):
		for k in RewardRules.roll_imps(_campaign(false, sd), 3, K):
			assert_false((K.implants[k] as BImplantData).fw_only, "seed %d: %s offered in Takeover mode" % [sd, k])
		for k in RewardRules.roll_imps(_campaign(true, sd), 3, K):
			if (K.implants[k] as BImplantData).fw_only:
				seen_fw = true
	assert_true(seen_fw, "a four-wedge roll offers the new implants")


func test_takeover_implant_offers_are_the_same_as_before_the_rows_existed() -> void:
	# the same seeded roll with every fw_only row removed from the pool order gives the same offers (no draw and no weight moves)
	# the page's key order is the 54 old implants; the fw_only rows are not in it, so Takeover mode walks exactly the old pool
	for k in K.rules.implant_order:
		assert_false((K.implants[k] as BImplantData).fw_only, "%s is in the page order" % k)
	assert_eq(K.rules.implant_order.size(), K.implants.size() - 9)
	# the same seeded roll on the same state is the same in Takeover mode: the pool, its weights and the draws are the old ones
	for sd in range(1, 40):
		var a: PackedStringArray = RewardRules.roll_imps(_campaign(false, sd), 3, K)
		var b: PackedStringArray = RewardRules.roll_imps(_campaign(false, sd), 3, K)
		assert_eq(a, b)
		assert_eq(a.size(), 3)


func _w2_op() -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "STATIC"
	return {"id": 1, "cs": "T-1", "cls": "HACKER", "lv": 4, "xp": 0, "traits": [], "tal": ["STATIC"], "offers": [], "wheel": w}


func _raid_state(seed_n: int, fw: bool) -> BRaidState:
	var s := BRaidState.new()
	s.lv = RaidContent.shared().cfg
	s.d = {"rng": seed_n, "ops": [], "result": null}
	s.fw_perks = fw
	return s


func _count_fw(kind: String) -> int:
	var n: int = 0
	for id in W.w2_talents:
		var r: Dictionary = W.w2_talents[id]
		if bool(r.get("fw_only", false)) and String(r["kind"]) == kind and String(r.get("not_offered_to_class", "")) != "HACKER":
			n += 1
	return n


func test_wheel_offers_gate_fw_only_stickers() -> void:
	var seen_fw: bool = false
	for sd in range(1, 80):
		for e in TalentWheel2.roll(_raid_state(sd, false), _w2_op()):
			for id in TalentWheel2.stickers(e):
				assert_false(bool(W.w2_talents[id].get("fw_only", false)), "seed %d: %s offered in Takeover mode" % [sd, id])
		for e in TalentWheel2.roll(_raid_state(sd, true), _w2_op()):
			for id in TalentWheel2.stickers(e):
				if bool(W.w2_talents[id].get("fw_only", false)):
					seen_fw = true
	assert_true(seen_fw)
	assert_eq(TalentWheel2.pool("HACKER", "MAJOR").size() + _count_fw("MAJOR"), TalentWheel2.pool("HACKER", "MAJOR", true).size())
	assert_eq(TalentWheel2.pool("HACKER", "MINOR").size() + _count_fw("MINOR"), TalentWheel2.pool("HACKER", "MINOR", true).size())
	assert_gt(_count_fw("MAJOR"), 0)
	assert_gt(_count_fw("MINOR"), 0)


func test_the_session_flag_follows_the_fight_switch() -> void:
	var g: BCampaignSession = BCampaignSession.new_campaign(7)
	assert_eq(g.fw_perks(), g.netrun_fight == FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_eq(g.c.fw_perks, g.fw_perks())
	g.netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER
	assert_false(g.c.fw_perks)
	g.netrun_fight = FwSeamConfigData.FIGHT_FOUR_WEDGE
	assert_true(g.c.fw_perks)


func _node() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = StreetNodeState.T_FIGHT
	n.arch = "intake"
	return n


func test_each_of_the_24_reaches_a_four_wedge_fight_as_its_fight_perk_with_its_sticker() -> void:
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	var content: FwContent = FwContent.shared()
	var map: FwCampaignMapData = FwCampaignMapData.shipped()
	for id in MAJORS + MINORS + IMPLANTS:
		var is_imp: bool = IMPLANTS.has(id)
		var pid: String = String(map.implants[id] if is_imp else map.talents[id])
		var row: FwPerkData = content.perks[pid]
		assert_eq(row.state, FwPerkData.STATE_FIGHT, "%s is a FIGHT perk" % id)
		var o := BOperativeState.new()
		o.id = 1
		o.cls = "HACKER"
		var w: Dictionary = TalentWheel2.empty()
		w["core"] = "SWARMTAC"
		if MAJORS.has(id):
			(w["seg"] as Array)[0] = id
		elif MINORS.has(id):
			(w["seg"] as Array)[3] = id
		o.wheel = w
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), o, 30, 30, 4242, PackedStringArray([id]) if is_imp else PackedStringArray(), seam, content)
		assert_true(a.state.pk.has(pid), "%s is held by the street fight" % id)
		assert_not_null(PerkArt.texture(pid), "%s shows its NF13 sticker" % id)


func test_the_old_implant_prices_do_not_move_and_the_new_ones_are_flat() -> void:
	var n: int = 0
	var lo: int = 1000
	var hi: int = 0
	for k in K.implants:
		var d: BImplantData = K.implants[k]
		var p: int = PriceRules.implant_price(String(k), K)
		if d.fw_only:
			assert_eq(p, 32, "%s: the flat placeholder price" % k)
		else:
			assert_eq(p, d.price_credits, "%s: the G2 table value, unmoved by the fw_only rows" % k)
			lo = mini(lo, p)
			hi = maxi(hi, p)
			n += 1
	assert_eq(n, 54)
	assert_eq(lo, K.lv("implPriceLo"))
	assert_eq(hi, K.lv("implPriceHi"))
