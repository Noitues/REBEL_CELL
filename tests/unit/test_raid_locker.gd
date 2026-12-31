extends GutTest
## Slice SY4c (prototype v43, raids PROVISIONAL): raid weapons kept per operative, the weapon locker. lockerRule 1: an
## operative keeps every drafted weapon it holds when a raid ends (any star, with its mod) and starts its next raid with
## them equipped first (then the starter); a locker weapon left in the inventory stays its spare; a lost operative's
## locker goes to the shared inventory (C.carry), which arrives tagged cy and stays shared unless equipped; a
## restationed operative keeps its locker; dockSupKeep covers locker weapons; PACK RAT (lockerPackSpare) keeps one
## unequipped spare; the Quartermaster keeps the unequipped weapons shared. lockerRule 0 = v42 (keptOf). The briefing's
## preview equals the deployed raid. Numbers come from the levers and content, never from the test.

const FIX := "res://tests/fixtures/b_raid/raids.json"

var _saved: Dictionary = {}


func before_each() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	_saved = {"lockerRule": K.levers["lockerRule"], "lockerPackSpare": K.levers["lockerPackSpare"], "armoryRule": K.levers["armoryRule"]}
	# v44 (SY4d): these are the v43 locker cases; the armory's raid-end spares (test_raid_armory) are off here
	K.levers["armoryRule"] = 0
	BCampaignSession.roster_rule_override = 0  # RF1 (PV2 55a8f59e5): these are the page's rosterRule 0 starts (two classes picked), not the paired start


func after_each() -> void:
	BCampaignSession.roster_rule_override = -1
	var K: TakeoverContent = TakeoverContent.shared()
	for k in _saved:
		K.levers[k] = _saved[k]


func _started() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


## Two plain (not rare) weapon ids from the content order.
func _plain(g: BCampaignSession) -> Array:
	var out: Array = []
	for wk in g.RK.raid_rules().weapon_order:
		if not (g.RK.weapons[wk] as BWeaponData).rare:
			out.append(wk)
	return out


func _pack_talent(g: BCampaignSession) -> String:
	for t in g.RK.raid_rules().talent_order:
		if RaidActs._rule_in(RaidActs._ops(g.RK.talents.get(t)), BCampaignRaid.RULE_KEEP_EXTRA):
			return t
	return ""


## The PURGE briefing opened, then a raid state at a held result whose one raid operative (id 7) is crew[0], holding
## `wpns`; `continue` runs the aftermath.
func _end_raid(g: BCampaignSession, wpns: Array, tal: Array = []) -> BOperativeState:
	g.raid.begin_raid(g.K.lv("heatPurge"))
	var o: BOperativeState = g.c.crew[0]
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	var x: Dictionary = {"id": 7, "cs": o.cs, "cls": o.cls, "lv": o.lv, "xp": o.xp, "tal": tal, "traits": Array(o.traits), "offers": [], "spot": null, "last": null}
	s.d = {"result": {"outcome": "held", "core": 8, "coreMax": 8, "killed": 5, "leaked": 0, "front": 3, "rounds": 3},
		"fight": g.cr.raid_tiers[g.cr.raid_tiers.size() - 1], "doctrine": RaidSetup.DEFAULT_DOCTRINE, "ops": [x], "wpns": wpns,
		"contested": {}, "credits": 0}
	g.c.rs = s
	g.c.rcfg = {}
	g.c.rstat = {"kills": {}, "syn": {}, "procs": {}}
	g.c.screen = BCampaignState.SCREEN_RAID
	assert_true(bool(g.move("continue")["ok"]), "the aftermath runs")
	return o


func test_the_v43_levers_are_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.locker_rule, 1, "lockerRule 1 (v43)")
	assert_eq(cc.locker_pack_spare, 1, "lockerPackSpare 1 (v43)")


func test_the_locker_keeps_every_held_drafted_weapon_and_its_spares() -> void:
	var g := _started()
	var k: Array = _plain(g)
	var mod: String = String(g.RK.raid_rules().mod_order[0]) if not g.RK.raid_rules().mod_order.is_empty() else ""
	var o := _end_raid(g, [{"id": 1, "k": k[0], "st": 1, "hold": 7, "mod": mod}, {"id": 2, "k": k[1], "st": 3, "hold": 7},
		{"id": 3, "k": k[0], "st": 1, "hold": 7, "own": 7}, {"id": 4, "k": k[1], "st": 2, "hold": null, "lk": 7},
		{"id": 5, "k": k[0], "st": 3, "hold": null}])
	assert_eq(o.keep.size(), 3, "both held drafted weapons (any star) and its inventory spare; not the starter, not the free one")
	assert_eq(o.keep[0], {"k": k[0], "st": 1, "mod": mod if mod != "" else null, "lk": 1, "eq": 1}, "a star 1 weapon is kept, with its mod")
	assert_eq(int(o.keep[1]["eq"]), 1)
	assert_eq(o.keep[2], {"k": k[1], "st": 2, "mod": null, "lk": 1, "eq": 0}, "the locker weapon left in the inventory stays a spare")
	assert_true(g.c.carry.is_empty(), "no Quartermaster: a weapon from the shop left unequipped is dropped")


func test_lockerrule_0_is_v42_keptof() -> void:
	var g := _started()
	g.K.levers["lockerRule"] = 0
	var k: Array = _plain(g)
	var w: Array = [{"id": 1, "k": k[0], "st": 1, "hold": 7}, {"id": 2, "k": k[1], "st": 2, "hold": 7}, {"id": 4, "k": k[1], "st": 2, "hold": null, "lk": 7}]
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.d = {"wpns": w.duplicate(true), "ops": []}
	var want: Array = g.raid.kept_of(s, {"id": 7, "tal": []})
	var o := _end_raid(g, w)
	assert_eq(o.keep, want, "lockerRule 0: only the best merged drafted weapon (keepSlots) is kept, as in v42")
	assert_false(o.keep.any(func(e: Dictionary) -> bool: return e.has("lk")), "no locker entries")


func test_pack_rat_keeps_one_unequipped_spare() -> void:
	var g := _started()
	var k: Array = _plain(g)
	var pack: String = _pack_talent(g)
	assert_ne(pack, "", "a talent carries the keep-extra rule")
	var w: Array = [{"id": 1, "k": k[0], "st": 2, "hold": 7}, {"id": 2, "k": k[0], "st": 1, "hold": null}, {"id": 3, "k": k[1], "st": 3, "hold": null},
		{"id": 4, "k": k[0], "st": 3, "hold": null, "own": 7}]
	var o := _end_raid(g, w.duplicate(true), [pack])
	assert_eq(o.keep.size(), 2, "the held weapon plus one spare")
	assert_eq(o.keep[1], {"k": k[1], "st": 3, "mod": null, "lk": 1, "eq": 0}, "the best unequipped drafted weapon (not the starter)")
	var g2 := _started()
	g2.K.levers["lockerPackSpare"] = 0
	var o2 := _end_raid(g2, w.duplicate(true), [pack])
	assert_eq(o2.keep.size(), 1, "lockerPackSpare 0: PACK RAT does nothing extra")


func test_the_quartermaster_keeps_the_unequipped_weapons_shared() -> void:
	var g := _started()
	var k: Array = _plain(g)
	g.c.kit[g.cr.carry_relic] = true
	var o := _end_raid(g, [{"id": 1, "k": k[0], "st": 2, "hold": 7}, {"id": 2, "k": k[1], "st": 1, "hold": null}, {"id": 3, "k": k[0], "st": 3, "hold": null, "lk": 7}])
	assert_eq(o.keep.size(), 2, "the equipped one and its spare are the locker")
	assert_eq(g.c.carry, [{"k": k[1], "st": 1}], "the unequipped one no locker claimed carries in the shared inventory")


func test_a_locker_starts_the_next_raid_equipped_first_and_preview_equals_result() -> void:
	var g := _started()
	var k: Array = _plain(g)
	var o: BOperativeState = g.c.crew[0]
	o.keep = [{"k": k[1], "st": 2, "mod": null, "lk": 1, "eq": 1}, {"k": k[0], "st": 1, "mod": null, "lk": 1, "eq": 0}]
	g.raid.begin_raid(g.K.lv("heatPurge"))
	var pv: BRaidState = g.raid.brief_preview()
	assert_true(bool(g.move("deploy:0")["ok"]), "deploy")
	var s: BRaidState = g.c.rs
	var x: Dictionary = {}
	for q in s.d["ops"]:
		if String(q["cs"]) == o.cs:
			x = q
	var mine: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return (w.get("lk") != null and int(w["lk"]) == int(x["id"])) or (w.get("own") != null and int(w["own"]) == int(x["id"])))
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	assert_eq(String(mine[0]["k"]), k[1], "the locker weapon comes first")
	assert_eq(mine[0].get("hold"), x["id"], "and is equipped")
	assert_true(mine[1].get("own") != null, "then the starter")
	var spare: Array = mine.filter(func(w: Dictionary) -> bool: return w.get("lk") != null and w.get("hold") == null and String(w["k"]) == k[0])
	assert_eq(spare.size(), 1, "the spare waits in the inventory, still in the locker")
	assert_true((s.d["startLog"] as Array).any(func(l: Variant) -> bool: return String(l).contains(" locker: ")), "the start log names the locker")
	var a: Array = (pv.d["wpns"] as Array).duplicate(true)
	var b: Array = (s.d["wpns"] as Array).slice(0, a.size())
	assert_eq(RaidDigest.canon(BRaidState.normalize({"w": a})), RaidDigest.canon(BRaidState.normalize({"w": b})), "the briefing's preview counts the lockers as the deployed raid does")


func test_a_lost_operatives_locker_goes_to_the_shared_inventory() -> void:
	var g := _started()
	var k: Array = _plain(g)
	var o: BOperativeState = g.c.crew[0]
	o.keep = [{"k": k[0], "st": 1, "mod": null, "lk": 1, "eq": 1}, {"k": k[1], "st": 3, "mod": null, "lk": 1, "eq": 0}]
	g.c.carry = [{"k": k[0], "st": 2}]
	var ss := StreetSession.make(g.c, g.K)
	ss.lose_locker(o)
	assert_eq(g.c.carry, [{"k": k[1], "st": 3}, {"k": k[0], "st": 2}, {"k": k[0], "st": 1}], "added to the shared inventory, best star first")
	g.c.crew.erase(o)
	g.raid.begin_raid(g.K.lv("heatPurge"))
	assert_true(bool(g.move("deploy:0")["ok"]), "deploy")
	var cy: Array = (g.c.rs.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return w.get("cy") != null)
	assert_eq(cy.size(), 3, "the shared inventory arrives in the next raid, tagged cy")
	assert_true(cy.all(func(w: Dictionary) -> bool: return w.get("hold") == null and w.get("lk") == null), "in the inventory, no one's locker yet")
	# The next aftermath: an equipped cy weapon becomes that operative's locker, the unclaimed ones stay shared.
	var s: BRaidState = g.c.rs
	var x: Dictionary = s.d["ops"][0]
	for w in s.d["wpns"]:
		if w.get("own") != null and int(w["own"]) == int(x["id"]):
			w["hold"] = null
	cy[0]["hold"] = x["id"]
	s.d["result"] = {"outcome": "held", "core": 8, "coreMax": 8, "killed": 5, "leaked": 0, "front": 3, "rounds": 3}
	g.c.rstat = {"kills": {}, "syn": {}, "procs": {}}
	assert_true(bool(g.move("continue")["ok"]), "the aftermath runs")
	var c0: BOperativeState = null
	for q in g.c.crew:
		if q.cs == String(x["cs"]):
			c0 = q
	assert_true(c0.keep.any(func(e: Dictionary) -> bool: return String(e["k"]) == String(cy[0]["k"]) and int(e["st"]) == int(cy[0]["st"]) and int(e["eq"]) == 1), "equipping a shared weapon makes it that operative's locker")
	assert_eq(g.c.carry.size(), 2, "the unclaimed shared weapons stay shared")


func test_lockerrule_0_a_lost_operative_takes_its_weapons() -> void:
	var g := _started()
	g.K.levers["lockerRule"] = 0
	var o: BOperativeState = g.c.crew[0]
	o.keep = [{"k": _plain(g)[0], "st": 2}]
	StreetSession.make(g.c, g.K).lose_locker(o)
	assert_true(g.c.carry.is_empty(), "v42: nothing goes to the shared inventory")


func test_a_restationed_operative_keeps_its_locker() -> void:
	var g := _started()
	var s: Dictionary = {}
	for x in g.c.sites:
		if int(x["tier"]) == 1:
			s = x
			break
	s["state"] = "claimed"
	g.c.claim_seq += 1
	s["claimedAt"] = g.c.claim_seq
	s["assets"] = {}
	var o: BOperativeState = g.c.crew[0]
	var lk: Array = [{"k": _plain(g)[0], "st": 2, "mod": null, "lk": 1, "eq": 1}]
	o.keep = lk.duplicate(true)
	var moved: bool = false
	for pay in ["free", "heat", "cr"]:
		if bool(g.move("station:%d@%s:%s" % [o.id, String(s["id"]), pay]).get("ok", false)):
			moved = true
			break
	assert_true(moved, "the operative restations to the claimed site")
	assert_eq(g.c.station_of(o.id), String(s["id"]))
	assert_eq(o.keep, lk, "its locker goes with it")


func test_a_supporter_keeps_its_locker_guns() -> void:
	var RK: RaidContent = RaidContent.shared()
	var done: int = 0
	for r in JSON.parse_string(FileAccess.get_file_as_string(FIX))["raids"]:
		if r.get("sup") == null:
			continue
		var s: BRaidState = BRaidState.from_page(r["start"], RK.cfg, RK)
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		var sup: Dictionary = {}
		var other: Dictionary = {}
		for o in s.d["ops"]:
			if RaidDock._is_supporter(o) and sup.is_empty():
				sup = o
			elif other.is_empty():
				other = o
		if sup.is_empty() or other.is_empty():
			continue
		var w: Dictionary = {"id": 900, "k": _plain_rk(RK), "st": 1, "hold": sup["id"], "lk": sup["id"]}
		(s.d["wpns"] as Array).append(w)
		BRaidState.apply_levers(s.lv, {"dockSupKeep": 1})
		assert_true(RaidDock.sup_kept(s, w, int(other["id"])), "%s: a supporter's locker gun stays with it" % String(r["file"]))
		assert_false(bool(RaidPlan.move(s, RK, "equip", "900:%d" % int(other["id"]))["ok"]), "and is not handed over")
		BRaidState.apply_levers(s.lv, {"dockSupKeep": 0})
		assert_false(RaidDock.sup_kept(s, w, int(other["id"])), "dockSupKeep 0 = v40")
		done += 1
	assert_gt(done, 0, "a docking site raid with a supporter in the fixtures")


func _plain_rk(RK: RaidContent) -> String:
	for wk in RK.raid_rules().weapon_order:
		if not (RK.weapons[wk] as BWeaponData).rare:
			return wk
	return ""
