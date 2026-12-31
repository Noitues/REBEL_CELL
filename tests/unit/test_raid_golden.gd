extends GutTest
## Slice S6 parity: every golden raid (tools/proto_web/export/golden_port/raids, 34 incl. 3 site raids and the docked PURGE) replays
## exactly. The raid starts from the state the page had right after `deploy` (tests/fixtures/b_raid/raids.json,
## written by tools/proto_web/export/raid_fixture.js: the campaign side that builds it is slice S7), then the
## recorded moves run through the port (place / dplace / round), and the digest after every move must equal the
## golden's. A mismatch names the file, the move and the first differing field. The round's forecast (preview)
## must equal the round it then plays.

var FIX := "res://tests/fixtures/b_raid/raids.json"  # PV1: test_pv1_golden_parity points these at the V51 set
var GOLD := "res://tools/proto_web/export/golden_port/raids/"
## v47 routes: the raid state right after the deploy of every later stop (route_fixture.js), keyed "file@move".
var ROUTES := "res://tests/fixtures/b_raid/routes.json"

var K: RaidContent = null
var fix: Array = []
var compared: int = 0
var frames_compared: int = 0
var hq_checked: int = 0
var CC: BCampaignConfigData = load("res://content/config/b_campaign_config.tres")
var stop_starts: Dictionary = {}
var stops_compared: int = 0
## SY19 (TS-B): the tagHooks value the replay runs at (a bare raid reads names; 1 = the tag tables). Both replay every golden the same.
var tag_hooks: int = 0
## SY25 (FX1): the tagReads2 value the replay runs at (0 = names; the legacy goldens). The V51 set (test_pv1_golden_parity) replays at 1.
var tag_reads2: int = 0


func before_all() -> void:
	K = RaidContent.shared()
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIX))
	fix = (j as Dictionary)["raids"]
	var rj: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTES))
	for st in (rj as Dictionary)["stops"]:
		stop_starts["%s@%d" % [st["file"], int(st["at"])]] = st


## Replays one fixture; returns "" when every digest matches, else the first difference. `start` = the raid state to
## start from (null = the fixture's injected `start`).
func replay(r: Dictionary, start: BRaidState = null) -> String:
	var gold: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLD + String(r["file"])))
	var s: BRaidState = start if start != null else BRaidState.from_page(r["start"], K.cfg, K)
	s.tag_hooks = tag_hooks
	s.tag_reads2 = tag_reads2
	var steps: Array = gold["steps"]
	var di: int = int(r["deploy_step"])
	var first: String = RaidDigest.first_diff(RaidDigest.of(s, K, null, r.get("site_raid")), steps[di]["digest"], "")
	if first != "":
		return "%s step %d (deploy): %s" % [r["file"], di, first]
	var ev: Variant = null
	var cur_sr: Variant = r.get("site_raid")
	for i in (r["moves"] as Array).size():
		var mv: String = r["moves"][i]
		var st: Dictionary = steps[di + 1 + i]
		var dg: Dictionary = st["digest"]
		var ok: bool = true
		var key: String = "%s@%d" % [r["file"], di + 1 + i]
		if mv.begins_with("deploy") and stop_starts.has(key):
			# v47: a later stop of the route starts from the page's state after its deploy (the port's carry: test_raid_route)
			var rec: Dictionary = stop_starts[key]
			s = BRaidState.from_page(rec["start"], K.cfg, K)
			s.tag_hooks = tag_hooks
			s.tag_reads2 = tag_reads2
			cur_sr = rec.get("site_raid")
			ev = null
			stops_compared += 1
			var d0: String = RaidDigest.first_diff(RaidDigest.of(s, K, null, cur_sr), dg, "")
			if d0 != "":
				return "%s step %d (later stop deploy): %s" % [r["file"], di + 1 + i, d0]
			continue
		if mv == "round":
			var fc: Variant = RaidRoundResolver.forecast(s, K)
			ev = RaidRoundResolver.resolve(s, K)
			ok = ev != null
			if ok and fc != null:
				var fd: String = RaidDigest.first_diff(fc["frames"], ev["frames"], "forecast.frames")
				if fd != "":
					return "%s step %d (round): preview differs from the result: %s" % [r["file"], di + 1 + i, fd]
		elif mv.begins_with("place:") or mv.begins_with("dplace:"):
			var b: String = mv.split(":")[1]
			var parts: PackedStringArray = b.split("@")
			var id: int = int(parts[0])
			var c: int = RaidLayout.cell_ref(parts[1], s.grid.w) if not parts[1].is_valid_int() else int(parts[1])
			ok = RaidPlacement.place(s, K, id, c) if mv.begins_with("place:") else RaidPlacement.place_dev(s, K, id, c)
		elif mv.begins_with("dock:") or mv.begins_with("undock:"):
			# v40: a weapon docked on (or taken off) a socket of its operative's beacon
			var dq: PackedStringArray = mv.split(":")
			ok = bool(RaidPlan.move(s, K, dq[0], dq[1])["ok"])
		else:
			# continue / relic: the aftermath is the campaign's (slice S7); the raid's own facts are compared here
			if String(dg.get("screen", "")) == "after" and s.d.get("result") != null:
				var a: Dictionary = dg["aftermath"]
				var res: Dictionary = s.d["result"]
				var facts := {"killed": res["killed"], "leaked": res["leaked"], "front": res["front"], "core": res["core"], "core_max": res["coreMax"], "rounds": res["rounds"]}
				for f in facts:
					if int(facts[f]) != int(a[f]):
						return "%s step %d (%s): result %s %s, golden %s" % [r["file"], di + 1 + i, mv, f, facts[f], a[f]]
				# PORT_SPEC 7.4: flat HQ damage only when the raid reached the HQ, never in a site raid (S6b)
				var sr: Variant = cur_sr
				var kind: String = String((sr as Dictionary).get("kind", "")) if sr is Dictionary else ""
				var raw_hit: int = RaidSiteBuilder.hq_hit_raw(res, kind, String(s.d["fight"]), CC)
				if raw_hit != int(a["hq_raw"]) or RaidSiteBuilder.reached(res) != bool(a["reached"]):
					return "%s step %d: HQ damage %d (reached %s), golden %s (reached %s)" % [r["file"], di + 1 + i, raw_hit, RaidSiteBuilder.reached(res), a["hq_raw"], a["reached"]]
				if not bool(a["hq_capped"]) and int(a["hq_damage"]) != raw_hit:
					return "%s step %d: HQ damage %d, golden %s" % [r["file"], di + 1 + i, raw_hit, a["hq_damage"]]
				hq_checked += 1
			continue
		if not ok:
			return "%s step %d (%s): refused" % [r["file"], di + 1 + i, mv]
		if String(dg.get("screen", "")) != "raid":
			continue
		compared += 1
		if dg.has("last_round"):
			frames_compared += (dg["last_round"]["frames"] as Array).size()
		var diff: String = RaidDigest.first_diff(RaidDigest.of(s, K, ev, cur_sr), dg, "")
		if diff != "":
			return "%s step %d (%s): %s" % [r["file"], di + 1 + i, mv, diff]
	return ""


func test_fixtures_cover_every_golden_raid() -> void:
	var files: Array = Array(DirAccess.get_files_at(GOLD)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	assert_eq(fix.size(), files.size(), "one fixture per golden raid")
	assert_eq(files.size(), 41, "41 golden raids (v50: + dock-sup-override-50; v40 selection; v43: + raid50-locker; v44: + raid50-armory; v47: + 4 route raids)")


func test_golden_raids_replay_exactly() -> void:
	var bad: Array[String] = []
	var good: int = 0
	for r in fix:
		var why: String = replay(r)
		if why == "":
			good += 1
		else:
			bad.append(why)
	gut.p("golden raids: %d / %d exact (%d digests, %d tick frames, %d HQ damages, %d later stops compared)" % [good, fix.size(), compared, frames_compared, hq_checked, stops_compared])
	assert_gt(stops_compared, 2, "the route goldens' later stops were replayed")
	assert_gt(frames_compared, 500, "the tick frames were compared")
	assert_gt(hq_checked, 20, "the flat HQ damage was compared against the aftermath")
	for b in bad:
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "every golden raid replays exactly (%d / %d)" % [good, fix.size()])


## SY19 (prototype TS-B, lever tagHooks): the SAME-verdict raid reads (weapon type tags, role families, chain groups by family, TANK by
## armor) go through the tag tables; every golden raid replays exactly at tagHooks 1 as it does at 0 (the acceptance of TS-B).
func test_golden_raids_replay_exactly_with_tag_hooks() -> void:
	tag_hooks = 1
	var bad: Array[String] = []
	for r in fix:
		var why: String = replay(r)
		if why != "":
			bad.append(why)
	tag_hooks = 0
	for b in bad:
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "every golden raid replays exactly at tagHooks 1 (%d / %d)" % [fix.size() - bad.size(), fix.size()])


## Slice S6b: the raid starts from the port's own opening state (RaidSetup.new_state on the page's seed and option
## record) instead of the injected one. What the campaign does after newState (makeRaid / deploy: station auto-place,
## site-raid trim, unit health by Heat, the credits brought, campaign device stars and inventory) is copied from the
## injected state, and only those fields may differ; then every recorded move replays exactly.
const CAMPAIGN_SIDE := ["credits", "did", "dinv", "dev", "hpPct", "mid", "minv", "startLog", "waves", "ops"]


func test_golden_raids_replay_from_the_built_setup() -> void:
	var bad: Array[String] = []
	for r in fix:
		var ns: Dictionary = r["new_state"]
		var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
		var raw: Dictionary = BRaidState.normalize((ns["raw"] as Dictionary).duplicate(true))
		var st: Dictionary = BRaidState.normalize((r["start"] as Dictionary).duplicate(true))
		var why: String = ""
		if RaidDock.on(s):
			# v40: makeRaid fixes the beacons and clears every socket (the port's own RaidDock.beacons, not copied)
			RaidDock.beacons(s, K)
			var wd: String = RaidDigest.first_diff(BRaidState.normalize((s.d["wpns"] as Array).duplicate(true)), st["wpns"], "wpns")
			if wd != "":
				why = "%s: the beacons' weapons differ: %s" % [r["file"], wd]
		for key in st:
			if key == "lv" or key == "gspec" or (key == "wpns" and RaidDock.on(s)):
				continue
			if RaidDigest.first_diff(raw.get(key), st[key], key) == "":
				continue
			if not CAMPAIGN_SIDE.has(key):
				why = "%s: field %s changes after newState (not a campaign-side field)" % [r["file"], key]
				break
			s.d[key] = (st[key] as Variant) if not (st[key] is Dictionary or st[key] is Array) else st[key].duplicate(true)
		if why == "":
			why = replay(r, s)
		if why != "":
			bad.append(why)
	for b in bad:
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "every golden raid replays from the built setup (%d / %d)" % [fix.size() - bad.size(), fix.size()])


func test_a_changed_golden_is_caught() -> void:
	var r: Dictionary = (fix[1] as Dictionary).duplicate(true)
	var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
	var ev: Variant = RaidRoundResolver.resolve(s, K)
	var dg: Dictionary = RaidDigest.of(s, K, ev)
	var bad: Dictionary = dg.duplicate(true)
	bad["last_round"]["frames"][3]["units"][0][2] = -1
	assert_ne(RaidDigest.first_diff(dg, bad, ""), "", "a changed unit hp in a tick frame is a difference")
	assert_eq(RaidDigest.first_diff(dg, dg.duplicate(true), ""), "", "equal digests")


## The raid rounds inside the 3 campaign goldens: the state after each AMR_BOT setup is injected (the port does not
## port the bot), the round resolves, and the digest equals the page's after that `round` move.
func test_campaign_raid_rounds_replay_exactly() -> void:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_raid/campaign_rounds.json"))
	var rounds: Array = (j as Dictionary)["rounds"]
	var bad: Array[String] = []
	for r in rounds:
		var s: BRaidState = BRaidState.from_page(r["pre"], K.cfg, K)
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var ev: Variant = RaidRoundResolver.resolve(s, K)
		var why: String = "refused" if ev == null else RaidDigest.first_diff(RaidDigest.of(s, K, ev, r.get("site_raid")), r["digest"], "")
		if why == "" and fc != null:
			why = RaidDigest.first_diff(fc["frames"], ev["frames"], "forecast.frames")
		if why != "":
			bad.append("%s move %d: %s" % [r["file"], int(r["at"]), why])
	gut.p("campaign raid rounds: %d / %d exact" % [rounds.size() - bad.size(), rounds.size()])
	for b in bad:
		gut.p("  " + b)
	assert_gt(rounds.size(), 30, "the campaign goldens hold raid rounds")
	assert_eq(bad.size(), 0, "every campaign raid round replays exactly")
