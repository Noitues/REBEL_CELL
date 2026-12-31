extends GutTest
## Slice S7 part 2 (raids PROVISIONAL): the raid planning moves as player API (RaidPlan) equal the page's on page
## probes (tests/fixtures/b_campaign/raid_plan.json, tools/proto_web/export/raid_plan_fixture.js): on every raid state of
## the campaign goldens before and after the bot's setup (and crafted merge states), each move is legal exactly when the
## page's is, and a legal move leaves the same raid state (every key); a refused move says why in words and changes
## nothing; the raid's undo goes back one planning move and never past a round.

const FIX := "res://tests/fixtures/b_campaign/raid_plan.json"

var K: RaidContent = null
var fix: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	fix = BRaidState.normalize(JSON.parse_string(FileAccess.get_file_as_string(FIX)))


func after_each() -> void:
	TakeoverFightConfig.proto_replay = false


static func _plain(s: BRaidState) -> Dictionary:
	var d: Dictionary = BRaidState.normalize(s.to_page())
	d.erase("lv")
	return d


func _state(i: int) -> BRaidState:
	return BRaidState.from_page(fix["states"][i]["state"], K.cfg, K)


static func _split(m: String) -> Array:
	var j: int = m.find(":")
	return [m if j < 0 else m.left(j), "" if j < 0 else m.substr(j + 1)]


func test_fixture_covers_every_planning_move() -> void:
	var kinds: Dictionary = {}
	var refused: Dictionary = {}
	for c in fix["cases"]:
		var a: String = _split(String(c["move"]))[0]
		if bool(c["ok"]):
			kinds[a] = true
		else:
			refused[a] = true
	for a in ["buy", "reroll", "sell", "equip", "unequip", "merge", "talent", "rare", "mbuy", "train", "fort", "dbuy", "dplace", "dpick", "clay", "mstrip", "dock", "undock"]:
		assert_true(kinds.has(a), "a legal %s case is probed" % a)
	# v40 (SY3): every raid of the three campaigns docks (site raids and the PURGE), so an operative is a beacon there and
	# place / bench are refused cases here; legal ones replay in test_raid_golden's road raids
	for a in ["place", "bench"]:
		assert_true(refused.has(a), "a refused %s case (a beacon) is probed" % a)


func test_planning_moves_equal_the_page() -> void:
	var bad: Array[String] = []
	var n: int = 0
	var cache: Dictionary = {}
	for c in fix["cases"]:
		var si: int = int(c["state"])
		if not cache.has(si):
			cache[si] = _plain(_state(si))
		var s: BRaidState = _state(si)
		var base: Dictionary = cache[si]
		var am: Array = _split(String(c["move"]))
		var r: Dictionary = RaidPlan.move(s, K, am[0], am[1])
		n += 1
		var label: String = "%s / %s" % [fix["states"][si]["label"], c["move"]]
		if bool(r["ok"]) != bool(c["ok"]):
			bad.append("%s: port %s (%s), page %s" % [label, r["ok"], r.get("text", ""), c["ok"]])
			continue
		var got: Dictionary = _plain(s)
		if not bool(r["ok"]):
			if String(r.get("text", "")) == "":
				bad.append("%s: refused without words" % label)
			elif RaidDigest.first_diff(got, base, "") != "":
				bad.append("%s: a refused move changed the state" % label)
			continue
		var after: Dictionary = c["after"]
		for key in got.keys():
			var want: Variant = after[key] if after.has(key) else base.get(key)
			var d: String = RaidDigest.first_diff(got[key], want, String(key))
			if d != "":
				bad.append("%s: %s" % [label, d.left(300)])
				break
		for key in after.keys():
			if not got.has(key) and after[key] != null:
				bad.append("%s: %s missing in the port" % [label, key])
	gut.p("raid planning moves: %d / %d equal the page" % [n - bad.size(), n])
	for b in bad.slice(0, 25):
		gut.p("  " + b)
	assert_gt(n, 1000, "page probes")
	assert_eq(bad.size(), 0, "every planning move equals the page")


## Undo restores the state before the last planning move; a round clears the undo stack (a checkpoint).
func test_undo_never_crosses_a_round() -> void:
	TakeoverFightConfig.proto_replay = true  # PTT2a: the golden moves were recorded under the prototype rules (as test_campaign_golden)
	var r: Dictionary = preload("res://tests/unit/test_campaign_golden.gd").replay("01_seed2_won.json", [], 967)  # v45 seed-2: raid 1 round 2 (v44: 1016)
	var gs: BCampaignSession = r["session"]
	assert_eq(gs.c.screen, BCampaignState.SCREEN_RAID, "inside the first raid")
	var before: String = RaidDigest.canon(_plain(gs.c.rs))
	var moved: bool = false
	var tries: Array = ["reroll", "buy:0", "dbuy:0"]
	for w in gs.c.rs.d["wpns"]:
		tries.append("unequip:%d" % int(w["id"]))
	for m in tries:
		if bool(gs.move(m)["ok"]):
			moved = true
			break
	assert_true(moved, "a planning move is legal here")
	assert_ne(RaidDigest.canon(_plain(gs.c.rs)), before, "the move changed the raid")
	assert_true(bool(gs.move("undo")["ok"]), "undo")
	assert_eq(RaidDigest.canon(_plain(gs.c.rs)), before, "undo restores the raid")
	assert_false(bool(gs.move("undo")["ok"]), "nothing more to undo")
	assert_true(bool(gs.move("round")["ok"]), "the round resolves")
	var w: Dictionary = gs.move("undo")
	assert_false(bool(w["ok"]), "undo never goes back past the round")
	assert_eq(String(w["why"]), BCampaignRaid.WHY_UNDO)
	TakeoverFightConfig.proto_replay = false
