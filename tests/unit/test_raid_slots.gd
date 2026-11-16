extends GutTest
## Slice SY4b (prototype v42, raids PROVISIONAL): route slots. slotRule 1 = every street cell within dockRadius (the
## PURGE: dockRadiusHq) of an operative's site is a slot for its weapons (no intersection preference; dockMin still
## grows the radius; dockMax / dockMaxHq 0 = no cap); one slot holds ONE piece. slotShare 0: every street device and
## every BUILD wall excludes a weapon and the other way round; 1: only the blocking ones (the barricade device, BUILD
## walls); 2: v41 sharing. slotRule 0 = v41 exactly (sockets are the street intersections). Proved against the page
## (the `slot` probes tools/proto_web/export/raid_fixture.js writes under the four modes), both settings of each lever,
## the refusals with a code and a sentence, and preview == result with the slot rule on.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const ROUNDS := "res://tests/fixtures/b_raid/campaign_rounds.json"

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


## Every docking raid state with its page slot probe: [{label, s, slot}].
func _cases() -> Array:
	var out: Array = []
	for r in _json(FIX)["raids"]:
		if r.get("slot") != null:
			out.append({"label": String(r["file"]), "s": BRaidState.from_page(r["start"], K.cfg, K), "slot": r["slot"]})
	for r in _json(ROUNDS)["rounds"]:
		if r.get("slot") != null:
			out.append({"label": "%s move %d" % [r["file"], int(r["at"])], "s": BRaidState.from_page(r["pre"], K.cfg, K), "slot": r["slot"]})
	return out


func _wall_cell(s: BRaidState, c: int) -> Variant:
	var R := RaidRoundResolver.new()
	R.s = s
	R.g = s.grid
	R.lv = s.lv
	return R.wall_cell_for(c)


func test_the_v42_defaults_are_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.slot_rule, 1, "slotRule 1 (v42)")
	assert_eq(cc.slot_share, 0, "slotShare 0 (v42)")
	assert_eq(cc.dock_max, 0, "dockMax 0 = no cap (v42)")
	assert_eq(cc.dock_max_hq, 0, "dockMaxHq 0 = no cap (v42)")
	assert_eq(cc.remote_reach, 1, "remoteReach 1 (v45, designer 2026-11-16 option c: no remote runs from HQ)")
	assert_eq(K.cfg.slot_rule, 0, "a raid outside the campaign: slotRule 0 = v41")
	assert_true(BCampaignRaid.DOCK_LEVERS.has("slotRule") and BCampaignRaid.DOCK_LEVERS.has("slotShare"), "the raid copies the slot levers")


func test_slots_equal_the_page_in_every_mode() -> void:
	var cases: Array = _cases()
	assert_gt(cases.size(), 2, "docking raids with a slot probe in the fixtures")
	var bad: Array[String] = []
	var codes: Dictionary = {}
	var dev_refused: Dictionary = {}
	var n: int = 0
	for c in cases:
		var s: BRaidState = c["s"]
		for m in c["slot"]["modes"]:
			BRaidState.apply_levers(s.lv, {"slotRule": int(m["rule"]), "slotShare": int(m["share"])})
			var mode: String = "%s slot %d/%d" % [c["label"], int(m["rule"]), int(m["share"])]
			for pair in m["sockets"]:
				var got: Array = RaidDock.sockets_of(s, RaidDock._o(s, int(pair[0])))
				if RaidDigest.first_diff(got, pair[1], "sockets") != "":
					bad.append("%s op %d: sockets %s, page %s" % [mode, int(pair[0]), got, pair[1]])
			for q in m["why"]:
				var r: Dictionary = RaidDock.why_dock(s, K, int(q[0]), int(q[1]))
				n += 1
				codes["%d:%s" % [int(m["share"]), r.get("why", "")]] = true
				if String(r.get("short", "")) != String(q[2]):
					bad.append("%s weapon %d cell %d: '%s', page '%s'" % [mode, int(q[0]), int(q[1]), r.get("short", ""), q[2]])
			for q in m["dev"]:
				var w: Variant = RaidPlacement.why_dev(s, K, int(q[0]), int(q[1]))
				n += 1
				if (w == null) != (String(q[2]) == ""):
					bad.append("%s device %d cell %d: %s, page '%s'" % [mode, int(q[0]), int(q[1]), w, q[2]])
				if w != null and String(w).contains("street slot"):
					dev_refused["%d/%d" % [int(m["rule"]), int(m["share"])]] = true
			for q in m["wall"]:
				var got_w: Variant = _wall_cell(s, int(q[0]))
				var want_w: Variant = null if q[1] == null else int(q[1])
				if got_w != want_w:
					bad.append("%s wall from %d: %s, page %s" % [mode, int(q[0]), got_w, q[1]])
		BRaidState.apply_levers(s.lv, c["slot"]["levers"])
	for b in bad.slice(0, 12):
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "socketsOf, dockWhy, whyDev and wallCellFor equal the page in all four modes (%d checks)" % n)
	assert_true(codes.has("0:"), "the probes reach a legal slot")


## One piece per slot, both ways, with the refusal code and its sentence; slotShare 1 lets a non-blocking device share,
## slotShare 2 and slotRule 0 let everything share (v41).
func test_one_piece_per_slot() -> void:
	var done: int = 0
	for c in _cases():
		var s: BRaidState = c["s"]
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		BRaidState.apply_levers(s.lv, {"slotRule": 1, "slotShare": 0})
		var pick: Dictionary = _weapon_and_slot(s)
		if pick.is_empty():
			continue
		var w: Dictionary = pick["w"]
		var cell: int = int(pick["cell"])
		for x in s.d["wpns"]:
			x["sock"] = null
		var dk: String = _road_device_kind(false)
		var wall_k: String = _road_device_kind(true)
		if dk == "" or wall_k == "":
			continue
		# a street device on the slot refuses the weapon (slotShare 0), with the code and a sentence
		var dev := {"id": 99001, "k": dk, "cell": cell, "hp": 3, "src": "test"}
		(s.d["dev"] as Array).append(dev)
		var r: Dictionary = RaidDock.why_dock(s, K, int(w["id"]), cell)
		assert_eq(String(r.get("why", "")), RaidDock.WHY_SLOT_PIECE, "%s: a device on the slot refuses the weapon" % c["label"])
		assert_true(String(r.get("text", "")).contains("one piece"), "the refusal says why in a sentence")
		BRaidState.apply_levers(s.lv, {"slotShare": 1})
		assert_ne(String(RaidDock.why_dock(s, K, int(w["id"]), cell).get("why", "")), RaidDock.WHY_SLOT_PIECE, "slotShare 1: a non-blocking device shares")
		dev["k"] = wall_k
		assert_eq(String(RaidDock.why_dock(s, K, int(w["id"]), cell).get("why", "")), RaidDock.WHY_SLOT_PIECE, "slotShare 1: the barricade still excludes")
		BRaidState.apply_levers(s.lv, {"slotShare": 2})
		assert_ne(String(RaidDock.why_dock(s, K, int(w["id"]), cell).get("why", "")), RaidDock.WHY_SLOT_PIECE, "slotShare 2: v41 sharing")
		BRaidState.apply_levers(s.lv, {"slotRule": 0, "slotShare": 0})
		assert_ne(String(RaidDock.why_dock(s, K, int(w["id"]), cell).get("why", "")), RaidDock.WHY_SLOT_PIECE, "slotRule 0: v41 sharing")
		(s.d["dev"] as Array).erase(dev)
		# a docked weapon refuses a street device on its slot, and a BUILD wall skips the slot
		BRaidState.apply_levers(s.lv, {"slotRule": 1, "slotShare": 0})
		assert_true(RaidDock.dock(s, K, int(w["id"]), cell).get("ok", false), "%s: the weapon docks on the free slot" % c["label"])
		assert_false(RaidDock.slot_wpn_at(s, K, cell, dk) == null, "the docked weapon holds the slot against a mine-like device")
		assert_true(RaidDock.wall_piece(s), "slotShare 0: a BUILD wall is a piece")
		var R := RaidRoundResolver.new()
		R.s = s
		R.g = s.grid
		R.lv = s.lv
		assert_ne(R.wall_cell_for(cell), cell, "a BUILD wall skips the weapon's slot")
		BRaidState.apply_levers(s.lv, {"slotShare": 2})
		assert_false(RaidDock.wall_piece(s), "slotShare 2: a BUILD wall shares (v41)")
		BRaidState.apply_levers(s.lv, c["slot"]["levers"])
		done += 1
		if done >= 3:
			break
	assert_gt(done, 0, "a planning docking raid with a free slot was found")


## Preview == result with the route slots on: the round forecast on a copy equals the real round.
func test_preview_equals_result_with_slots() -> void:
	var done: int = 0
	for c in _cases():
		var s: BRaidState = c["s"]
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		BRaidState.apply_levers(s.lv, {"slotRule": 1, "slotShare": 0})
		RaidDock.settle(s, K)
		RaidPlacement.normalize(s, K)
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var ev: Variant = RaidRoundResolver.resolve(s, K)
		assert_not_null(ev, "%s resolves" % c["label"])
		if fc == null or ev == null:
			continue
		assert_eq(RaidDigest.first_diff(fc["frames"], ev["frames"], "frames"), "", "%s: preview == result under slotRule 1" % c["label"])
		done += 1
		if done >= 3:
			break
	assert_gt(done, 0, "a planning docking raid to forecast")


## A weapon and a slot it may dock on (legal under slotRule 1 / slotShare 0 with every weapon undocked).
func _weapon_and_slot(s: BRaidState) -> Dictionary:
	var keep: Dictionary = {}
	for x in s.d["wpns"]:
		keep[x] = x.get("sock")
		x["sock"] = null
	var out: Dictionary = {}
	for o in s.d["ops"]:
		for cell in RaidDock.sockets_of(s, o):
			if RaidDock.slot_dev_at(s, K, int(cell)) != null:
				continue
			for x in s.d["wpns"]:
				if x.get("hold") != null and int(x["hold"]) == int(o["id"]) and RaidDock.why_dock(s, K, int(x["id"]), int(cell)).is_empty():
					out = {"w": x, "cell": int(cell)}
					break
			if not out.is_empty():
				break
		if not out.is_empty():
			break
	for x in keep:
		x["sock"] = keep[x]
	return out


## A street device kind (by its rules, never its id): the blocking one (the wall device) or a non-blocking one.
func _road_device_kind(blocking: bool) -> String:
	var ids: Array = K.devices.keys()
	IdSort.sort_ids(ids)
	for dk in ids:
		if K.device_on_road(String(dk)) and K.device_has(String(dk), "r_dev_wall") == blocking:
			return String(dk)
	return ""
