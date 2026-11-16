extends GutTest
## Slice SY3 (prototype v40, raids PROVISIONAL): dock at the site. The operative is a fixed beacon, each weapon it runs
## is docked on a socket (a street intersection near the beacon) and fires from there. Proved against the page:
## the junctions, every beacon's sockets and the dockWhy short code of every weapon on every cell (fixtures written by
## tools/proto_web/export/raid_fixture.js), the refusals in words, preview == result with the dock levers flipped, and
## dockRule 0 = v39 exactly (the three v39 site raids the port exported before v40 replay unchanged).

const FIX := "res://tests/fixtures/b_raid/raids.json"
const ROUNDS := "res://tests/fixtures/b_raid/campaign_rounds.json"
const V39 := "res://tests/fixtures/b_raid/v39_dock0/"

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


## Every docking raid state of the fixtures with its page probe: [{label, s, dock}].
func _docked() -> Array:
	var out: Array = []
	for r in _json(FIX)["raids"]:
		if r.get("dock") != null:
			out.append({"label": String(r["file"]), "s": BRaidState.from_page(r["start"], K.cfg, K), "dock": r["dock"]})
	for r in _json(ROUNDS)["rounds"]:
		if r.get("dock") != null:
			out.append({"label": "%s move %d" % [r["file"], int(r["at"])], "s": BRaidState.from_page(r["pre"], K.cfg, K), "dock": r["dock"]})
	return out


func test_sockets_and_refusals_equal_the_page() -> void:
	var cases: Array = _docked()
	assert_gt(cases.size(), 4, "docking raids in the fixtures (golden site raids, the PURGE, campaign site raids)")
	var bad: Array[String] = []
	var probes: int = 0
	var codes: Dictionary = {}
	for c in cases:
		var s: BRaidState = c["s"]
		var d: Dictionary = c["dock"]
		assert_true(RaidDock.on(s), "%s docks" % c["label"])
		var jun: Array = RaidDock.junctions(s.grid).keys()
		jun.sort()
		if RaidDigest.first_diff(jun, d["junctions"], "junctions") != "":
			bad.append("%s: junctions %s, page %s" % [c["label"], jun, d["junctions"]])
		for pair in d["sockets"]:
			var o: Variant = RaidDock._o(s, int(pair[0]))
			var got: Array = RaidDock.sockets_of(s, o)
			if RaidDigest.first_diff(got, pair[1], "sockets") != "":
				bad.append("%s op %d: sockets %s, page %s" % [c["label"], int(pair[0]), got, pair[1]])
		for q in d["why"]:
			var r: Dictionary = RaidDock.why_dock(s, K, int(q[0]), int(q[1]))
			var short: String = String(r.get("short", ""))
			probes += 1
			codes[String(q[2])] = true
			if short != String(q[2]):
				bad.append("%s weapon %d cell %d: %s, page %s" % [c["label"], int(q[0]), int(q[1]), short, q[2]])
			elif not r.is_empty() and String(r.get("text", "")) == "":
				bad.append("%s weapon %d cell %d: a refusal without words" % [c["label"], int(q[0]), int(q[1])])
	gut.p("dock probes: %d (codes %s)" % [probes, codes.keys()])
	for b in bad.slice(0, 12):
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "junctions, sockets and every dockWhy equal the page")
	for code in ["", "equip first", "not a street", "too far"]:
		assert_true(codes.has(code), "the probes cover '%s'" % code)


func test_a_beacon_stays_on_its_site() -> void:
	var c: Dictionary = _docked()[0]
	var s: BRaidState = c["s"]
	var o: Dictionary = s.d["ops"][0]
	var spot: int = int(o["spot"])
	var other: int = int(s.grid.spot_cells[0]) if int(s.grid.spot_cells[0]) != spot else int(s.grid.spot_cells[1])
	var r: Dictionary = RaidPlan.move(s, K, "place", "%d@%d" % [int(o["id"]), other])
	assert_false(bool(r["ok"]), "a beacon is not placed")
	assert_string_contains(String(r.get("text", "")), "beacon", "the refusal says why")
	var b: Dictionary = RaidPlan.move(s, K, "bench", str(int(o["id"])))
	assert_false(bool(b["ok"]), "a beacon is not benched")
	assert_eq(int(o["spot"]), spot, "the beacon did not move")


func test_dock_undock_and_the_socket_rules() -> void:
	var c: Dictionary = _docked()[0]
	var s: BRaidState = c["s"]
	var A := RaidActs.make(s, K)
	var o: Dictionary = {}
	var w: Dictionary = {}
	for x in s.d["ops"]:
		if not A.in_hand(x).is_empty():
			o = x
			w = A.in_hand(x)[0]
			break
	assert_false(o.is_empty(), "an operative holds a weapon")
	var socks: Array = RaidDock.sockets_of(s, o)
	assert_gt(socks.size(), 0, "the beacon has sockets")
	for wx in s.d["wpns"]:
		wx["sock"] = null
	var r1: Dictionary = RaidPlan.move(s, K, "dock", "%d@%d" % [int(w["id"]), int(socks[0])])
	assert_true(bool(r1["ok"]), "dock on a socket of its beacon")
	assert_eq(int(w["sock"]), int(socks[0]), "the weapon is docked")
	var r2: Dictionary = RaidDock.dock(s, K, int(w["id"]), int(socks[0]))
	assert_eq(String(r2.get("why", "")), RaidDock.WHY_HERE, "docking on the same socket again is refused in words")
	var oc: Dictionary = A.op_calc(o, A.fielded(), A.team_of(A.fielded()))
	var fired: Array = (oc["list"] as Array).filter(func(a: Dictionary) -> bool: return a.get("wid") != null and int(a["wid"]) == int(w["id"]))
	assert_eq(fired.size(), 1, "the docked weapon fires")
	assert_eq(int(fired[0]["cell"]), int(socks[0]), "and the shot leaves from its socket")
	var u: Dictionary = RaidPlan.move(s, K, "undock", str(int(w["id"])))
	assert_true(bool(u["ok"]), "undock")
	assert_eq(w.get("sock"), null, "the weapon is off its socket")
	var oc2: Dictionary = A.op_calc(o, A.fielded(), A.team_of(A.fielded()))
	assert_eq((oc2["list"] as Array).filter(func(a: Dictionary) -> bool: return a.get("wid") != null and int(a["wid"]) == int(w["id"])).size(), 0, "an undocked weapon does not fire")
	assert_false(bool(RaidPlan.move(s, K, "undock", str(int(w["id"])))["ok"]), "undocking an undocked weapon is refused")
	RaidPlan.move(s, K, "dock", "%d@%d" % [int(w["id"]), int(socks[0])])
	RaidPlan.move(s, K, "unequip", str(int(w["id"])))
	assert_eq(w.get("sock"), null, "a weapon back in the inventory is undocked")


## Preview == result on every docking campaign round, with the dock levers as data and flipped (dockOverrun 1: the
## corp closes the ground it takes; dockHit 1: ranged corp units suppress the beacon as in v39).
func test_preview_equals_result_with_the_dock_levers() -> void:
	var n: int = 0
	for flip in [{}, {"dockOverrun": 1}, {"dockHit": 1}, {"dockPerSocket": 2, "dockRadius": 5}]:
		for c in _docked():
			var s: BRaidState = c["s"]
			if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
				continue
			BRaidState.apply_levers(s.lv, flip)
			RaidPlacement.normalize(s, K)
			var fc: Variant = RaidRoundResolver.forecast(s, K)
			var ev: Variant = RaidRoundResolver.resolve(s, K)
			assert_not_null(ev, "%s %s resolves" % [c["label"], flip])
			if fc != null and ev != null:
				assert_eq(RaidDigest.first_diff(fc["frames"], ev["frames"], "frames"), "", "%s %s: preview == result" % [c["label"], flip])
				n += 1
	assert_gt(n, 10, "rounds resolved under the flipped levers")


## dockRule 0 = v39 exactly: the three site raids the port exported at v39 (before the dock) replay digest for
## digest through the v40 code (their raid levers carry no dockRule: the lever's default 0).
func test_dock_rule_0_replays_the_v39_site_raids() -> void:
	var fx: Array = _json(V39 + "raids.json")["raids"]
	assert_eq(fx.size(), 3, "three v39 site raids")
	var checked: int = 0
	for r in fx:
		var gold: Dictionary = _json(V39 + String(r["file"]))
		var steps: Array = gold["steps"]
		var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
		assert_false(RaidDock.on(s), "%s: the dock is off" % r["file"])
		var di: int = int(r["deploy_step"])
		var ev: Variant = null
		for i in (r["moves"] as Array).size():
			var mv: String = r["moves"][i]
			var dg: Dictionary = steps[di + 1 + i]["digest"]
			if mv == "round":
				ev = RaidRoundResolver.resolve(s, K)
			elif mv.begins_with("place:") or mv.begins_with("dplace:"):
				var q: PackedStringArray = mv.split(":")
				assert_true(bool(RaidPlan.move(s, K, q[0], q[1])["ok"]), "%s: %s" % [r["file"], mv])
			else:
				continue
			if String(dg.get("screen", "")) != "raid":
				continue
			var diff: String = RaidDigest.first_diff(RaidDigest.of(s, K, ev, r.get("site_raid")), dg, "")
			assert_eq(diff, "", "%s step %d (%s)" % [r["file"], di + 1 + i, mv])
			checked += 1
	assert_gt(checked, 10, "v39 digests compared")
