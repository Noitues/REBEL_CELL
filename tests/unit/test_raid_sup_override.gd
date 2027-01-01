extends GutTest
## Slice SY6d (prototype v50, lever supOverride, raids PROVISIONAL): a weapon the DEFENDER holds may dock on a slot a
## SUPPORTER's weapon holds; the supporter's weapon goes back undocked (it stays with its supporter and may dock again
## on a free slot). A supporter's weapon never displaces anything; at the HQ stop / the PURGE (dockHq) nobody is a
## supporter. supOverride 0 = v49 exactly (the slot is taken). The page's own golden (dock-sup-override-50: dock:2@D3,
## then dock:1@D3) is replayed by test_raid_golden; this proves both lever settings on every fixture site raid with a
## supporter, and preview == result after an override.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const ROUNDS := "res://tests/fixtures/b_raid/campaign_rounds.json"
const GOLDEN := "res://tools/proto_web/export/golden_port/index.json"

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


## Every docking site-raid state in planning with a supporter: [{label, s}].
func _cases() -> Array:
	var out: Array = []
	for r in _json(FIX)["raids"]:
		if r.get("sup") != null:
			out.append({"label": String(r["file"]), "s": BRaidState.from_page(r["start"], K.cfg, K)})
	for r in _json(ROUNDS)["rounds"]:
		if r.get("sup") != null:
			out.append({"label": "%s move %d" % [r["file"], int(r["at"])], "s": BRaidState.from_page(r["pre"], K.cfg, K)})
	return out.filter(func(c: Dictionary) -> bool: return RaidDock.on(c["s"]) and String((c["s"] as BRaidState).d.get("phase", "")) == "plan" and (c["s"] as BRaidState).d.get("result") == null)


## A defender weapon, a supporter weapon and a slot both may take when it is empty: {wd, ws, c, sup} or {}.
func _pair(s: BRaidState) -> Dictionary:
	var A := RaidActs.make(s, K)
	for x in s.d["wpns"]:
		x["sock"] = null
	for od in s.d["ops"]:
		if RaidDock._is_supporter(od) or od.get("spot") == null:
			continue
		for os in s.d["ops"]:
			if not RaidDock._is_supporter(os) or os.get("spot") == null:
				continue
			var hd: Array = A.in_hand(od)
			var hs: Array = A.in_hand(os)
			if hd.is_empty() or hs.is_empty():
				continue
			var socks_s: Array = RaidDock.sockets_of(s, os)
			for c in RaidDock.sockets_of(s, od):
				if not socks_s.has(c):
					continue
				if RaidDock.why_dock(s, K, int(hd[0]["id"]), int(c)).is_empty() and RaidDock.why_dock(s, K, int(hs[0]["id"]), int(c)).is_empty():
					return {"wd": hd[0], "ws": hs[0], "c": int(c), "sup": os}
	return {}


func test_the_v50_default_is_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.sup_override, 1, "supOverride 1 in the campaign (v50)")
	assert_eq(K.cfg.sup_override, 0, "a raid outside the campaign: supOverride 0 = v49")
	assert_true(BCampaignRaid.DOCK_LEVERS.has("supOverride"), "the campaign copies supOverride onto the raid")


func test_both_lever_settings() -> void:
	var done: int = 0
	for cs in _cases():
		var s: BRaidState = cs["s"]
		BRaidState.apply_levers(s.lv, {"supOverride": 0, "dockHq": 0})
		var p: Dictionary = _pair(s)
		if p.is_empty():
			continue
		var wd: Dictionary = p["wd"]
		var ws: Dictionary = p["ws"]
		var c: int = int(p["c"])
		var L: String = cs["label"]
		assert_true(bool(RaidDock.dock(s, K, int(ws["id"]), c).get("ok", false)), "%s: the supporter's weapon docks" % L)
		# supOverride 0 = v49: the slot is taken
		assert_eq(String(RaidDock.why_dock(s, K, int(wd["id"]), c).get("why", "")), RaidDock.WHY_TAKEN, "%s: lever 0, the slot is taken" % L)
		assert_true(RaidDock.sup_over_cands(s, wd, c).is_empty(), "lever 0: nothing is overridable")
		# the HQ stop / the PURGE: nobody is a supporter
		BRaidState.apply_levers(s.lv, {"supOverride": 1, "dockHq": 1})
		assert_false(RaidDock.is_sup_op(s, p["sup"]), "%s: dockHq 1, nobody is a supporter" % L)
		assert_true(RaidDock.sup_over_cands(s, wd, c).is_empty(), "dockHq 1: nothing is overridable")
		BRaidState.apply_levers(s.lv, {"dockHq": 0})
		# supOverride 1: the defender's weapon displaces it
		assert_true(RaidDock.why_dock(s, K, int(wd["id"]), c).is_empty(), "%s: lever 1, the defender may dock on the supporter's slot" % L)
		assert_eq(RaidDock.dock_disp(s, wd, c), [ws], "the supporter's weapon is the one displaced")
		assert_true(bool(RaidDock.dock(s, K, int(wd["id"]), c).get("ok", false)), "%s: the override docks" % L)
		assert_eq(wd.get("sock"), c, "the defender's weapon is on the slot")
		assert_null(ws.get("sock"), "the supporter's weapon went back undocked")
		assert_eq(int(ws["hold"]), int((p["sup"] as Dictionary)["id"]), "and stays with its supporter")
		# a supporter's weapon never displaces a defender's weapon
		assert_eq(String(RaidDock.why_dock(s, K, int(ws["id"]), c).get("why", "")), RaidDock.WHY_TAKEN, "%s: a supporter's weapon never displaces" % L)
		assert_true(RaidDock.sup_over_cands(s, ws, c).is_empty(), "a supporter's weapon has no candidates")
		# the displaced weapon may dock again on any free legal slot of its supporter
		var again: int = -1
		for n in RaidDock.sockets_of(s, p["sup"]):
			if RaidDock.why_dock(s, K, int(ws["id"]), int(n)).is_empty():
				again = int(n)
				break
		if again >= 0:
			assert_true(bool(RaidDock.dock(s, K, int(ws["id"]), again).get("ok", false)), "%s: the displaced weapon docks again" % L)
		# preview == result after the override
		RaidDock.settle(s, K)
		RaidPlacement.normalize(s, K)
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var ev: Variant = RaidRoundResolver.resolve(s, K)
		assert_not_null(ev, "%s resolves" % L)
		if fc != null and ev != null:
			assert_eq(RaidDigest.first_diff(fc["frames"], ev["frames"], "frames"), "", "%s: preview == result after an override" % L)
		done += 1
	assert_gt(done, 0, "a fixture site raid where a defender and a supporter share a slot")


## The page's golden for the rule exists and carries a real override (dock:2@D3 then dock:1@D3).
func test_the_page_golden_is_selected() -> void:
	var idx: Dictionary = _json(GOLDEN)
	var hit: Array = (idx["files"] as Array).filter(func(f: Dictionary) -> bool: return String(f.get("id", "")) == "dock-sup-override-50")
	assert_eq(hit.size(), 1, "golden dock-sup-override-50 in the index")
	if hit.is_empty():
		return
	var g: Dictionary = _json("res://tools/proto_web/export/golden_port/" + String(hit[0]["file"]))
	var mv: Array = g["moves"]
	assert_true(mv.has("dock:2@D3") and mv.has("dock:1@D3") and mv.find("dock:2@D3") < mv.find("dock:1@D3"), "the supporter docks on D3, then the defender overrides it")
