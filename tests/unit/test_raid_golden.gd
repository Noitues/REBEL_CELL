extends GutTest
## Slice S6 parity: every golden raid (tools/proto_web/export/data/golden/raids, 35 incl. 3 site raids) replays
## exactly. The raid starts from the state the page had right after `deploy` (tests/fixtures/b_raid/raids.json,
## written by tools/proto_web/export/raid_fixture.js: the campaign side that builds it is slice S7), then the
## recorded moves run through the port (place / dplace / round), and the digest after every move must equal the
## golden's. A mismatch names the file, the move and the first differing field. The round's forecast (preview)
## must equal the round it then plays.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const GOLD := "res://tools/proto_web/export/data/golden/raids/"

var K: RaidContent = null
var fix: Array = []
var compared: int = 0
var frames_compared: int = 0


func before_all() -> void:
	K = RaidContent.shared()
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIX))
	fix = (j as Dictionary)["raids"]


## Replays one fixture; returns "" when every digest matches, else the first difference.
func replay(r: Dictionary) -> String:
	var gold: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLD + String(r["file"])))
	var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
	var steps: Array = gold["steps"]
	var di: int = int(r["deploy_step"])
	var first: String = RaidDigest.first_diff(RaidDigest.of(s, K, null, r.get("site_raid")), steps[di]["digest"], "")
	if first != "":
		return "%s step %d (deploy): %s" % [r["file"], di, first]
	var ev: Variant = null
	for i in (r["moves"] as Array).size():
		var mv: String = r["moves"][i]
		var st: Dictionary = steps[di + 1 + i]
		var dg: Dictionary = st["digest"]
		var ok: bool = true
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
		else:
			# continue / relic: the aftermath is the campaign's (slice S7); the raid's own facts are compared here
			if String(dg.get("screen", "")) == "after" and s.d.get("result") != null:
				var a: Dictionary = dg["aftermath"]
				var res: Dictionary = s.d["result"]
				var facts := {"killed": res["killed"], "leaked": res["leaked"], "front": res["front"], "core": res["core"], "core_max": res["coreMax"], "rounds": res["rounds"]}
				for f in facts:
					if int(facts[f]) != int(a[f]):
						return "%s step %d (%s): result %s %s, golden %s" % [r["file"], di + 1 + i, mv, f, facts[f], a[f]]
			continue
		if not ok:
			return "%s step %d (%s): refused" % [r["file"], di + 1 + i, mv]
		if String(dg.get("screen", "")) != "raid":
			continue
		compared += 1
		if dg.has("last_round"):
			frames_compared += (dg["last_round"]["frames"] as Array).size()
		var diff: String = RaidDigest.first_diff(RaidDigest.of(s, K, ev, r.get("site_raid")), dg, "")
		if diff != "":
			return "%s step %d (%s): %s" % [r["file"], di + 1 + i, mv, diff]
	return ""


func test_fixtures_cover_every_golden_raid() -> void:
	var files: Array = Array(DirAccess.get_files_at(GOLD)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	assert_eq(fix.size(), files.size(), "one fixture per golden raid")
	assert_eq(files.size(), 35, "35 golden raids")


func test_golden_raids_replay_exactly() -> void:
	var bad: Array[String] = []
	var good: int = 0
	for r in fix:
		var why: String = replay(r)
		if why == "":
			good += 1
		else:
			bad.append(why)
	gut.p("golden raids: %d / %d exact (%d digests, %d tick frames compared)" % [good, fix.size(), compared, frames_compared])
	assert_gt(frames_compared, 500, "the tick frames were compared")
	for b in bad:
		gut.p("  " + b)
	assert_eq(bad.size(), 0, "every golden raid replays exactly (%d / %d)" % [good, fix.size()])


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
