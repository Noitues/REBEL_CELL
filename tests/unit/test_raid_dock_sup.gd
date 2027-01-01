extends GutTest
## Slice SY4a (prototype v41, raids PROVISIONAL): the supporter levers of a docked site raid. dockSupKeep (a
## supporter's own guns stay with it: canEquip refuses handing them to another operative; the PURGE is exempt),
## dockSupPct (a supporter's docked guns deal this percent of each final hit, at least 1), dockSupSide / dockSupReach
## (its guns dock only on street cells near its own beacon), dockSupMax (most guns it docks into the fight). Proved
## against the page (the `sup` probes tools/proto_web/export/raid_fixture.js writes with the levers flipped on), both
## settings of every lever, and preview == result under each flip.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const ROUNDS := "res://tests/fixtures/b_raid/campaign_rounds.json"
const FLIP_ON := {"dockSupSide": 1, "dockSupMax": 1, "dockSupKeep": 1}

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


## Every docking site-raid state with a supporter and its page probe: [{label, s, sup}].
func _cases() -> Array:
	var out: Array = []
	for r in _json(FIX)["raids"]:
		if r.get("sup") != null:
			out.append({"label": String(r["file"]), "s": BRaidState.from_page(r["start"], K.cfg, K), "sup": r["sup"]})
	for r in _json(ROUNDS)["rounds"]:
		if r.get("sup") != null:
			out.append({"label": "%s move %d" % [r["file"], int(r["at"])], "s": BRaidState.from_page(r["pre"], K.cfg, K), "sup": r["sup"]})
	return out


func _supporter(s: BRaidState) -> Dictionary:
	for o in s.d["ops"]:
		if RaidDock._is_supporter(o):
			return o
	return {}


func test_the_v41_defaults_are_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.dock_sup_keep, 1, "dockSupKeep 1 (v41)")
	assert_eq(cc.dock_sup_pct, 25, "dockSupPct 25 (v45; v41 15, PROVISIONAL)")
	assert_eq(cc.dock_sup_side, 0, "dockSupSide off")
	assert_eq(cc.dock_sup_max, 0, "dockSupMax off")
	assert_eq(cc.dock_hit, 1, "dockHit 1 (v41, PROVISIONAL)")
	assert_eq(K.cfg.dock_sup_pct, 100, "a raid outside the campaign: dockSupPct 100 = off")
	assert_eq(K.cfg.dock_sup_keep, 0, "a raid outside the campaign: dockSupKeep 0 = v40")
	for f in BCampaignRaid.DOCK_LEVERS:
		assert_true(BRaidConfigData.PROTO_IDS.values().has(f), "the raid copies %s" % f)


func test_supporter_levers_equal_the_page() -> void:
	var cases: Array = _cases()
	assert_gt(cases.size(), 2, "docking site raids with a supporter in the fixtures")
	var bad: Array[String] = []
	var codes: Dictionary = {}
	var equips: Dictionary = {}
	for c in cases:
		var s: BRaidState = c["s"]
		var p: Dictionary = c["sup"]
		BRaidState.apply_levers(s.lv, FLIP_ON)
		for pair in p["sockets"]:
			var got: Array = RaidDock.sockets_of(s, RaidDock._o(s, int(pair[0])))
			if RaidDigest.first_diff(got, pair[1], "sockets") != "":
				bad.append("%s op %d: sockets %s, page %s" % [c["label"], int(pair[0]), got, pair[1]])
		for q in p["why"]:
			var r: Dictionary = RaidDock.why_dock(s, K, int(q[0]), int(q[1]))
			codes[String(q[2])] = true
			if String(r.get("short", "")) != String(q[2]):
				bad.append("%s weapon %d cell %d: %s, page %s" % [c["label"], int(q[0]), int(q[1]), r.get("short", ""), q[2]])
		for t in p["tag"]:
			var o: Variant = RaidDock._o(s, int(t[0]))
			if RaidDock.sup_tag(s, o, false) != String(t[1]) or RaidDock.sup_tag(s, o, true) != String(t[2]):
				bad.append("%s op %d: tag '%s' / '%s', page '%s' / '%s'" % [c["label"], int(t[0]), RaidDock.sup_tag(s, o, false), RaidDock.sup_tag(s, o, true), t[1], t[2]])
		for i in 2:
			BRaidState.apply_levers(s.lv, {"dockSupKeep": 1 - i})
			for e in p["equip"][i]:
				var ok: bool = RaidPlan.why_equip(s, int(e[0]), int(e[1])).is_empty()
				equips["%d:%d" % [1 - i, int(e[2])]] = true
				if ok != (int(e[2]) == 1):
					bad.append("%s keep %d: equip %d on %d = %s, page %d" % [c["label"], 1 - i, int(e[0]), int(e[1]), ok, int(e[2])])
	for b in bad.slice(0, 12):
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "sockets, dockWhy, supTag and canEquip equal the page with the supporter levers on")
	assert_true(codes.has(""), "the probes reach a legal dock")
	assert_true(codes.has("too far") or codes.has("not a socket"), "the probes reach a cell outside the near side")


## dockSupMax: the page's refusal needs a supporter with two weapons in hand, which no fixture has (one slot each); the
## rule is proved here on a fixture supporter given a second slot (the same check order as the page: slot, then cap).
func test_the_cover_limit() -> void:
	for c in _cases():
		var s: BRaidState = c["s"]
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		var sup: Dictionary = _supporter(s)
		var A := RaidActs.make(s, K)
		var hand: Array = A.in_hand(sup)
		var socks: Array = RaidDock.sockets_of(s, sup)
		if hand.size() < 1 or socks.size() < 2:
			continue
		var w1: Dictionary = hand[0]
		for x in s.d["wpns"]:
			x["sock"] = null
		assert_true(RaidDock.dock(s, K, int(w1["id"]), int(socks[0])).get("ok", false), "%s: the first gun docks" % c["label"])
		BRaidState.apply_levers(s.lv, {"dockSupMax": 1})
		var r: Dictionary = RaidDock.why_dock(s, K, int(w1["id"]), int(socks[1]))
		assert_ne(String(r.get("why", "")), RaidDock.WHY_COVER_LIMIT, "a docked gun may move to another socket under the cap")
		var w2: Variant = null
		for x in s.d["wpns"]:
			if x != w1 and (x.get("hold") == null or int(x["hold"]) != int(sup["id"])):
				w2 = x
				break
		if w2 == null:
			continue
		var old_hold: Variant = w2.get("hold")
		w2["hold"] = sup["id"]
		if not A.in_hand(sup).has(w2):
			w2["hold"] = old_hold
			continue
		var r2: Dictionary = RaidDock.why_dock(s, K, int(w2["id"]), int(socks[1]))
		assert_eq(String(r2.get("why", "")), RaidDock.WHY_COVER_LIMIT, "%s: a second gun is refused at dockSupMax 1" % c["label"])
		assert_string_contains(String(r2.get("text", "")), "at most 1 weapon", "in words")
		BRaidState.apply_levers(s.lv, {"dockSupMax": 0})
		assert_ne(String(RaidDock.why_dock(s, K, int(w2["id"]), int(socks[1])).get("why", "")), RaidDock.WHY_COVER_LIMIT, "dockSupMax 0: no cap")
		return
	pending("no fixture supporter has a second slot for the cover-limit case")


func test_a_supporter_keeps_its_own_guns() -> void:
	var done: int = 0
	for c in _cases():
		var s: BRaidState = c["s"]
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		var sup: Dictionary = _supporter(s)
		var own: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return w.get("own") != null and int(w["own"]) == int(sup["id"]))
		var other: Dictionary = {}
		for o in s.d["ops"]:
			if int(o["id"]) != int(sup["id"]):
				other = o
				break
		if own.is_empty() or other.is_empty():
			continue
		var w: Dictionary = own[0]
		BRaidState.apply_levers(s.lv, {"dockSupKeep": 1})
		var r: Dictionary = RaidPlan.move(s, K, "equip", "%d:%d" %[int(w["id"]), int(other["id"])])
		assert_false(bool(r["ok"]), "%s: a supporter's own gun is not handed over" % c["label"])
		assert_eq(String(r.get("why", "")), RaidDock.WHY_SUP_KEPT, "the refusal has its code")
		assert_string_contains(String(r.get("text", "")), String(sup["cs"]), "and says whose guns they are")
		BRaidState.apply_levers(s.lv, {"dockSupKeep": 0})
		assert_true(RaidPlan.why_equip(s, int(w["id"]), int(other["id"])).is_empty(), "dockSupKeep 0 = v40: the gun may be handed over")
		BRaidState.apply_levers(s.lv, {"dockSupKeep": 1, "dockHq": 1})
		assert_false(RaidDock.sup_kept(s, w, int(other["id"])), "the PURGE is exempt")
		BRaidState.apply_levers(s.lv, {"dockHq": 0})
		done += 1
	assert_gt(done, 0, "a supporter with its own gun beside another operative")


func test_a_supporters_docked_shot_carries_its_share() -> void:
	var seen: int = 0
	for c in _cases():
		var s: BRaidState = c["s"]
		var A := RaidActs.make(s, K)
		for pct in [15, 100, 0]:
			BRaidState.apply_levers(s.lv, {"dockSupPct": pct})
			for o in A.fielded():
				var oc: Dictionary = A.op_calc(o, A.fielded(), A.team_of(A.fielded()))
				for a in oc["list"]:
					if a.get("wid") == null or int(a.get("shots", 0)) <= 0:
						continue
					var w: Variant = RaidDock._w(s, int(a["wid"]))
					var want: bool = pct < 100 and RaidDock._is_supporter(o) and w != null and w.get("sock") != null
					assert_eq(a.get("supPct") != null, want, "%s pct %d op %s: the share is marked only on a supporter's docked shot" % [c["label"], pct, o["cs"]])
					if want:
						assert_eq(int(a["supPct"]), pct, "the share is the lever")
						seen += 1
	assert_gt(seen, 0, "a supporter's docked shot was probed")


## Preview == result on every supporter case with each lever at its other setting.
func test_preview_equals_result_with_the_supporter_levers() -> void:
	var n: int = 0
	for flip in [{"dockSupPct": 100}, {"dockSupPct": 0}, {"dockSupSide": 1}, {"dockSupMax": 1}, {"dockSupKeep": 0}, {"dockSupPct": 50, "dockSupSide": 1, "dockSupReach": 4}]:
		for c in _cases():
			var s: BRaidState = c["s"]
			if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
				continue
			BRaidState.apply_levers(s.lv, flip)
			RaidDock.settle(s, K)
			RaidPlacement.normalize(s, K)
			var fc: Variant = RaidRoundResolver.forecast(s, K)
			var ev: Variant = RaidRoundResolver.resolve(s, K)
			assert_not_null(ev, "%s %s resolves" % [c["label"], flip])
			if fc != null and ev != null:
				assert_eq(RaidDigest.first_diff(fc["frames"], ev["frames"], "frames"), "", "%s %s: preview == result" % [c["label"], flip])
				n += 1
	assert_gt(n, 4, "rounds resolved under the flipped levers")
