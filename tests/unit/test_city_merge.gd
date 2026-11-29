extends GutTest
## Slice SY6 (prototype v46, designer 2026-11-16, campaign lever mergeAnytime; 0 = v45): weapon merges on the city map
## by the raid-setup rule (mergeN copies of one weapon at one star, a starter counts and survives, else the lowest-id
## equipped copy, else the lowest id; the star-4 fee), on a stand-in state in raid-start order (equipped locker entries,
## starters, spare locker entries, the shared carry, the bought weapon last); a carry copy never survives; mods: the
## survivor's, else the first consumed one. The buy-and-merge `arm:w:ST:I@OP:m` never stores the bought weapon. The page
## probes (tests/fixtures/b_campaign/merge.json, tools/proto_web/export/merge_fixture.js) are compared over the three
## campaign goldens. Numbers come from the levers, the content and the page, never from the test.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FIX := "res://tests/fixtures/b_campaign/merge.json"
const CAMP_LEVERS: Array[String] = ["mergeAnytime", "armoryRule", "lockerMax"]

var _saved: Dictionary = {}
var _fx: Dictionary = {}


func before_each() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	_saved = {}
	for k in CAMP_LEVERS:
		_saved[k] = K.levers[k]


func after_each() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	for k in _saved:
		K.levers[k] = _saved[k]


func _started() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


func _n(g: BCampaignSession) -> int:
	return RaidPlan.merge_n(g.merge.stand_in(g.c.crew[0], ""), g.RK)


func test_the_v46_lever_is_data() -> void:
	assert_eq(TakeoverContent.shared().lv("mergeAnytime"), 1, "mergeAnytime 1 (v46 default)")


func test_a_starter_survives_and_spares_are_used() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	var k: String = o.starters[0]
	for j in _n(g) - 1:
		o.keep.append({"k": k, "st": 1, "mod": null, "lk": 1, "eq": 0})
	var cr: int = g.c.credits
	assert_true(g.merge.moves().has("lmerge:%d:%s:1" % [o.id, k]), "the merge is listed")
	var r: Dictionary = g.move("lmerge:%d:%s:1" % [o.id, k])
	assert_true(bool(r["ok"]), str(r))
	assert_eq(int((o.sst as Array)[0]), 2, "the starter is the survivor, one star up")
	assert_true(o.keep.is_empty(), "the spares are consumed (their slots are free again)")
	assert_eq(g.c.credits, cr, "no fee below star 4")


func test_mergeAnytime_0_is_v45() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	var k: String = o.starters[0]
	for j in _n(g) - 1:
		o.keep.append({"k": k, "st": 1, "mod": null, "lk": 1, "eq": 0})
	g.K.levers["mergeAnytime"] = 0
	assert_true(g.merge.moves().is_empty(), "no merge listed")
	var r: Dictionary = g.move("lmerge:%d:%s:1" % [o.id, k])
	assert_false(bool(r["ok"]), "refused")
	assert_eq(String(r.get("rule", "")), "off")
	assert_ne(BWords.why(r), "", "the refusal has words")
	assert_eq(o.keep.size(), _n(g) - 1, "nothing changed")
	var st: Dictionary = g.armory.stations()[0]
	var w: Dictionary = g.armory.why(BCampaignArmory.KIND_W, String(st["id"]), 0, o.id, true)
	assert_eq(String(w.get("rule", "")), "off", "no buy-and-merge either")


func test_the_merge_is_refused_off_the_map() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	g.c.screen = BCampaignState.SCREEN_RAID
	var r: Dictionary = g.merge.why(o.id, o.starters[0], 1)
	assert_eq(String(r.get("rule", "")), "closed")


func test_buy_and_merge_ignores_a_full_locker() -> void:
	var g := _started()
	var st: Dictionary = g.armory.stations()[0]
	var o: BOperativeState = st["ops"][0]
	var of: Dictionary = g.armory.offers(String(st["id"]))
	var k: String = String(of["w"][0])
	for j in maxi(_n(g) - 1, g.K.lv("lockerMax")):
		o.keep.append({"k": k, "st": 1, "mod": null, "lk": 1, "eq": 0})
	g.c.credits += 100
	assert_true(BCampaignArmory.spares(o) >= g.K.lv("lockerMax"), "the locker holds lockerMax spares")
	var n0: int = o.keep.size()
	var r: Dictionary = g.move("arm:w:%s:0@%d:m" % [st["id"], o.id])
	assert_true(bool(r["ok"]), str(r))
	# the bought copy and N-1 spares merge; the lowest-id spare survives one star up, the bought one is never stored
	assert_eq(o.keep.size(), n0 - (_n(g) - 2), "N-2 spares consumed, the survivor stays")
	assert_eq(int(o.keep[0]["st"]), 2, "the survivor is one star up")


# ---------------------------------------------------------------- page probes

func _cmp(port: Variant, page: Variant, path: String) -> String:
	return RaidDigest.first_diff(BRaidState.normalize(port), BRaidState.normalize(page), path)


func _snap(gs: BCampaignSession) -> Dictionary:
	var keep: Dictionary = {}
	var sst: Dictionary = {}
	var smod: Dictionary = {}
	for o in gs.c.crew:
		keep[str(o.id)] = o.keep.duplicate(true)
		sst[str(o.id)] = (o.sst as Array).duplicate() if o.sst is Array else null
		smod[str(o.id)] = (o.smod as Array).duplicate() if o.smod is Array else null
	return {"credits": gs.c.credits, "keep": keep, "sst": sst, "smod": smod, "carry": gs.c.carry.duplicate(true), "armSold": gs.c.arm_sold.duplicate(true)}


func _restore(gs: BCampaignSession, sn: Dictionary) -> void:
	gs.c.credits = int(sn["credits"])
	for o in gs.c.crew:
		o.keep = (sn["keep"][str(o.id)] as Array).duplicate(true)
		o.sst = (sn["sst"][str(o.id)] as Array).duplicate() if sn["sst"][str(o.id)] is Array else null
		o.smod = (sn["smod"][str(o.id)] as Array).duplicate() if sn["smod"][str(o.id)] is Array else null
	gs.c.carry = (sn["carry"] as Array).duplicate(true)
	gs.c.arm_sold = (sn["armSold"] as Dictionary).duplicate(true)
	gs.K.levers["mergeAnytime"] = _saved["mergeAnytime"]


func _craft(gs: BCampaignSession, cf: Dictionary) -> void:
	gs.c.credits += int(cf.get("credits", 0))
	if bool(cf.get("off", false)):
		gs.K.levers["mergeAnytime"] = 0
	for e in cf.get("lk", []):
		var o: BOperativeState = gs.c.op(int(e["op"]))
		for j in int(e["n"]):
			o.keep.append({"k": e["k"], "st": int(e.get("st", 1)) if e.get("st") != null else 1, "mod": e.get("mod"), "lk": 1, "eq": 1 if bool(e.get("eq", 0)) else 0})
	for e in cf.get("carry", []):
		for j in int(e["n"]):
			gs.c.carry.append({"k": e["k"], "st": int(e.get("st", 1)) if e.get("st") != null else 1})
	if cf.get("sst") is Dictionary:
		var q: Dictionary = cf["sst"]
		var o: BOperativeState = gs.c.op(int(q["op"]))
		var sst: Array = (o.sst as Array).duplicate() if o.sst is Array else []
		if sst.size() <= int(q["i"]):
			sst.resize(int(q["i"]) + 1)
		sst[int(q["i"])] = int(q["st"])
		o.sst = sst
		if q.get("mod") != null:
			var smod: Array = (o.smod as Array).duplicate() if o.smod is Array else []
			if smod.size() <= int(q["i"]):
				smod.resize(int(q["i"]) + 1)
			smod[int(q["i"])] = q["mod"]
			o.smod = smod


func _probe(gs: BCampaignSession, p: Dictionary) -> String:
	var d: String = _cmp(gs.merge.moves(), p["legal"], "legal merges")
	if d != "":
		return d
	var sn: Dictionary = _snap(gs)
	for ci in (p["cases"] as Array).size():
		var k: Dictionary = p["cases"][ci]
		if k.get("craft") is Dictionary:
			_craft(gs, k["craft"])
		for j in (k["moves"] as Array).size():
			var m: String = k["moves"][j]
			# the rules' own entries (as test_raid_armory): the session's move log stays the golden's
			var r: Dictionary = gs.merge.move(m.substr(7)) if m.begins_with("lmerge:") else gs.armory.move(m.substr(4))
			var want: Dictionary = k["res"][j]
			if bool(r["ok"]) != bool(want["ok"]):
				_restore(gs, sn)
				return "case %d %s: ok %s, page %s (%s / %s)" % [ci, m, r["ok"], want["ok"], r.get("text", ""), want["why"]]
			if not bool(r["ok"]) and String(r.get("text", "")) != String(want["why"]):
				_restore(gs, sn)
				return "case %d %s: refusal \"%s\", page \"%s\"" % [ci, m, r.get("text", ""), want["why"]]
			if bool(r["ok"]):
				_fx["ok"] = int(_fx.get("ok", 0)) + 1
		var snap: Dictionary = _snap(gs)
		_restore(gs, sn)
		d = _cmp(snap, k["after"], "case %d %s" % [ci, str(k["moves"])])
		if d != "":
			return d
		_fx["cases"] = int(_fx.get("cases", 0)) + 1
	return ""


func test_the_page_probes_match_over_the_campaign_goldens() -> void:
	var fx: Dictionary = Golden.Gen.read_json(FIX)
	var report: Array[String] = []
	var bad: int = 0
	_fx = {}
	for f in fx["files"]:
		var maps: Dictionary = {}
		for p in f["maps"]:
			maps[int(p["at"])] = p
		var hook := func(i: int, gs: BCampaignSession) -> String:
			if maps.has(i):
				_fx["maps"] = int(_fx.get("maps", 0)) + 1
				return _probe(gs, maps[i])
			return ""
		var r: Dictionary = Golden.replay(String(f["file"]), [], -1, hook)
		report.append("%s: %d moves%s" % [f["file"], int(r["moves"]), "" if String(r["diff"]) == "" else "; FIRST DIFF " + String(r["diff"])])
		if String(r["diff"]) != "":
			bad += 1
	report.append("probes: %s" % str(_fx))
	gut.p("\n".join(report))
	assert_eq(bad, 0, "\n".join(report))
	assert_gt(int(_fx.get("cases", 0)), 50, "merge cases compared")
	assert_gt(int(_fx.get("ok", 0)), 20, "legal merges applied")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
