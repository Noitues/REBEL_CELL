extends GutTest
## PV1 (designer ruling "VS1 route B", DECISIONS 2026-11-29): the prototype's CURRENT golden set (tools/proto_web/export/data/golden,
## recorded under the V51 levers allAct 1, pointedActs 2, drawReshuffle 1, overCapPay 0, mfFreeMove 0, stashUp 1) replayed through the
## port's LIVE rules: no proto_replay, no per-test overrides of the fight config. The older golden tests keep the legacy set
## (export/golden_port). A file in KNOWN_DIFF is a recorded difference with its class (b = the prototype mirrored the port wrongly,
## c = a lever whose live config differs from the golden's), never a re-pinned golden.

const INPUTS := "res://tests/fixtures/b_golden_fights_v51/inputs.json"
const GOLDEN := "res://tools/proto_web/export/data/golden/"
const FIGHT_SCREEN := "fight"
## file -> reason (class b). Empty = every new golden fight replays.
const KNOWN_DIFF := {}


func test_every_new_golden_fight_replays_under_live_rules() -> void:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var bad: Array[String] = []
	var unexpected: Array[String] = []
	var moves: int = 0
	var fc: int = 0
	for f in keys:
		var r: Dictionary = _replay(String(f), rows[f])
		moves += int(r["moves"])
		fc += int(r["forecasts"])
		var d: String = String(r["diff"])
		if d != "":
			bad.append("%s: %s" % [f, d])
			if not KNOWN_DIFF.has(f):
				unexpected.append("%s: %s" % [f, d])
		elif KNOWN_DIFF.has(f):
			unexpected.append("%s: listed as known-diff but now matches" % f)
	gut.p("PV1 golden fights: %d / %d match; %d moves, %d forecasts" % [keys.size() - bad.size(), keys.size(), moves, fc])
	for b in bad:
		gut.p("PV1 DIFF " + b)
	assert_eq(keys.size(), 71, "all ported golden fights have inputs (SY26: + 63-65, the AUTOCLAVE boss1 fights; SY35: + 72-77, the CORPACT fights at corpAllAct 1; 66-71 are the BOSS2 / BOSS3 goldens: not ported, DECISIONS 2026-12-02 SY35)")
	assert_eq(unexpected, [], "unexpected differences:\n%s" % "\n".join(unexpected))


## Raids: the same replay as test_raid_golden, on the V51 raid set and its fixtures (tools/proto_web/export/raid_fixture.js and
## route_fixture.js, written to tests/fixtures/b_raid_v51). Known-diff files: file -> reason.
## V54 had four (b) files (the page did not tag a wheel talent proc in `fired`); V55 names them as RaidRoundResolver._dmg_of does, so the list is empty.
## A city-grid raid (gspec.cg, lever gridSource 1) replays on its grid through gspec.generated (export/cg_layout.js: W, H, hq, paths, sites, water, spur).
const KNOWN_DIFF_RAIDS := {}
## PV2: BCampaignSession.paired() = city_mode OR b_campaign_config roster_rule == 1, so the page's rosterRule 1 start / roster / bench /
## raid bots / doctrine / wheel play without a city and every replay passes `start` (SY8, V53: and the digest's `cell` block, which the
## port now writes, BCellDoctrine.digest; a stress golden's header levers are applied, BCampaignSession.apply_levers).
## SY10 (V55): the page's branching street (PNB1) now equals StreetGenerator (street_branch.json, test_street_generator), so all seven campaigns replay
## their streets, fights and rewards up to the FIRST RAID BRIEFING (205 checkpoints reached, was 21). There they diverge, class c, one cause: the page's
## lever gridSource 1 plays a site raid on the port's RGD1 city grid (golden `rctx.gspec.cg = [seed key, row, col, stop]`, prototype-only rules),
## while this replay has no city (paired without city_mode), so the port builds its own `siteraid` layout (`rctx.gspec.layout`, the streets around the site).
## Grid-dependent fields follow (05: `fwNodes[0]` port 15, golden 23). Not a port bug: in a city campaign the port's grid IS the dump
## (test_rgd1_city_grids); the campaign goldens cannot be replayed with a city until they are re-recorded in city mode.
const _WHY_GRID := "c: diverges at the first raid briefing (move %d `bot:brief_slots`): %s the page plays gridSource 1 (the RGD1 city grid, gspec.cg), this replay has no city so the port builds its siteraid layout."
var KNOWN_DIFF_CAMPAIGNS := {
	"01_seed2_won.json": _WHY_GRID % [865, "rctx.gspec.cg missing in the port;"],
	"02_seed3_lost.json": _WHY_GRID % [552, "rctx.gspec.cg missing in the port;"],
	"03_seed3_am2_lost.json": _WHY_GRID % [552, "rctx.gspec.cg missing in the port;"] + " Stress golden, header levers {activeMax: 2}; same seed as 02.",
	"04_seed3_am2scorch_lost.json": _WHY_GRID % [547, "rctx.gspec.cg missing in the port;"] + " Stress golden, header levers {activeMax: 2, botCellFirst: scorched}; same seed as 02.",
	"05_seed4_won.json": _WHY_GRID % [1033, "rctx.fwNodes[0] port 15, golden 23 (grid-dependent);"],
	"06_seed5_lost.json": _WHY_GRID % [935, "rctx.gspec.cg missing in the port;"],
	"07_seed6_won.json": _WHY_GRID % [780, "rctx.gspec.cg missing in the port;"],
}
const KNOWN_DIFF_CAMPAIGNS_LAYOUT := {}
const RG := preload("res://tests/unit/test_raid_golden.gd")
const CG := preload("res://tests/unit/test_campaign_golden.gd")


func test_every_new_golden_raid_replays_under_live_rules() -> void:
	var rg = RG.new()
	rg.FIX = "res://tests/fixtures/b_raid_v51/raids.json"
	rg.GOLD = GOLDEN + "raids/"
	rg.ROUTES = "res://tests/fixtures/b_raid_v51/routes.json"
	rg.tag_hooks = 1  # SY25: the V51 set was recorded at the page defaults tagHooks 1, tagReads2 1 (chains_ready by family, BLOCK and MEND one group)
	rg.tag_reads2 = 1
	rg.before_all()
	var bad: Array[String] = []
	var unexpected: Array[String] = []
	for r in rg.fix:
		var why: String = rg.replay(r)
		if why != "":
			bad.append(why)
			if not KNOWN_DIFF_RAIDS.has(String(r["file"])):
				unexpected.append(why)
		elif KNOWN_DIFF_RAIDS.has(String(r["file"])):
			unexpected.append("%s: listed as known-diff but now matches" % r["file"])
	gut.p("PV1 golden raids: %d / %d match; %d digests, %d frames" % [rg.fix.size() - bad.size(), rg.fix.size(), rg.compared, rg.frames_compared])
	for b in bad:
		gut.p("PV1 DIFF " + b)
	assert_eq(rg.fix.size(), 40, "all new golden raids have fixtures")
	assert_eq(unexpected, [], "unexpected differences:\n%s" % "\n".join(unexpected))
	rg.free()


func test_every_new_golden_campaign_replays_under_live_rules() -> void:
	_replay_campaigns("campaigns", "res://tests/fixtures/b_campaign_v51/campaign_raids.json", KNOWN_DIFF_CAMPAIGNS, "city-grid set (gridSource 1)")


## SY11 (V56): the same seven campaigns recorded at gridSource 0 (data/golden/campaigns_layout, header levers {gridSource: 0} + each entry's):
## the page plays the siteraid layout, which is what this replay (no city) builds, so none is class c any more (the list is empty).
func test_every_layout_golden_campaign_replays_under_live_rules() -> void:
	_replay_campaigns("campaigns_layout", "res://tests/fixtures/b_campaign_layout/campaign_raids.json", KNOWN_DIFF_CAMPAIGNS_LAYOUT, "layout set (gridSource 0)")


func _replay_campaigns(dir: String, fix: String, known: Dictionary, label: String) -> void:
	CG.GOLDEN = GOLDEN + dir
	CG.FIX = fix
	var files_before: Array[String] = CG.FILES
	CG.FILES = _campaign_files(dir)
	var bad: Array[String] = []
	var unexpected: Array[String] = []
	var cks: int = 0
	for f in CG.FILES:
		var r: Dictionary = CG.replay(f)
		cks += int(r["checkpoints"])
		var d: String = String(r["diff"])
		if d != "":
			bad.append("%s: %s" % [f, d])
			if not known.has(f):
				unexpected.append("%s: %s" % [f, d])
		elif known.has(f):
			unexpected.append("%s: listed as known-diff but now matches" % f)
	var n_files: int = CG.FILES.size()
	CG.FILES = files_before
	CG.GOLDEN = "res://tools/proto_web/export/golden_port/campaigns"
	CG.FIX = "res://tests/fixtures/b_campaign/campaign_raids.json"
	gut.p("PV1 golden campaigns, %s: %d / %d match; %d checkpoints" % [label, n_files - bad.size(), n_files, cks])
	assert_eq(n_files, 7, "the 7 campaign goldens (two are seed-3 stress goldens whose header levers the replay applies)")
	for b in bad:
		gut.p("PV1 DIFF " + b)
	assert_eq(unexpected, [], "unexpected differences:\n%s" % "\n".join(unexpected))


## SY8: every campaign golden file of the V53 set, in name order (the header `levers` of a stress golden are applied by the replay).
func _campaign_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(GOLDEN + dir):
		if f.get_extension() == "json" and f != "index.json":
			out.append(f)
	out.sort()
	return out


func _replay(f: String, row: Dictionary) -> Dictionary:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + f))
	# SY35 (CORPACT): a fight golden's header `levers` are its lever values (every older golden pins corpAllAct 0, fights 72-77 record it at 1)
	var C: TakeoverContent = TakeoverContent.shared().with_levers(g.get("levers", {}))
	var q := TakeoverFightRequest.from_fixture(row)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, C)
	var ss := TakeoverSession.make(TakeoverSetup.new_fight(cfg, q.seed, q.deck, C), C)
	var mv: Array = g["moves"]
	var steps: Array = g["steps"]
	var out: Dictionary = {"moves": 0, "forecasts": 0, "diff": ""}
	for i in mv.size():
		var m: String = String(mv[i])
		var want: Dictionary = steps[i]["digest"]
		if ss.s.outcome != "":
			break
		if m == TakeoverSession.MOVE_END:
			var line: Variant = steps[i].get("forecast")
			if line is String and not steps[i].has("known_defect"):
				var fd: String = _forecast_diff(ss.s, C, String(line))
				out["forecasts"] = int(out["forecasts"]) + 1
				if fd != "":
					out["diff"] = "move %d end: forecast %s" % [i, fd]
					return out
		if not ss.apply_move(m):
			var same: String = TakeoverDigest.first_diff(_json_round(TakeoverDigest.of(ss.s, C)), want, "digest")
			if same != "" or String(want.get("screen", FIGHT_SCREEN)) != FIGHT_SCREEN:
				out["diff"] = "move %d %s refused" % [i, m]
				return out
			continue
		out["moves"] = int(out["moves"]) + 1
		var w: Dictionary = want if String(want.get("screen", FIGHT_SCREEN)) == FIGHT_SCREEN else want.get("last_fight", {})
		var got: Dictionary = _json_round(TakeoverDigest.of(ss.s, C))
		if String(want.get("screen", FIGHT_SCREEN)) != FIGHT_SCREEN:
			got.erase("screen")
			w = w.duplicate()
			w.erase("screen")
		var d: String = TakeoverDigest.first_diff(got, w, "digest")
		if d != "":
			out["diff"] = "move %d %s: %s" % [i, m, d]
			return out
	return out


func _forecast_diff(s: TakeoverState, C: TakeoverContent, line: String) -> String:
	var re := RegEx.new()
	re.compile("owned (\\d+)→(\\d+).*?health (\\d+)→(\\d+)")
	var m: RegExMatch = re.search(line)
	if m == null:
		return ""
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var got: Array = [fc["owned_before"], fc["owned_after"], fc["hp_before"], fc["hp_after"]]
	var want: Array = [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)), int(m.get_string(4))]
	if got != want:
		return "owned / health %s, page %s" % [str(got), str(want)]
	return ""


func _json_round(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


## SY8: a golden header's levers change the session's own config copy and never the shipped resources; an unknown lever is reported.
func test_apply_levers_uses_a_private_copy_and_reports_unknown_levers() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	var shipped_active: int = BStartConfigData.shipped().active_max
	var unknown: PackedStringArray = gs.apply_levers({"activeMax": 2, "botCellFirst": "b_cell_doctrine_scorched", "noSuchLever": 1})
	assert_eq(Array(unknown), ["noSuchLever"], "only the lever neither config holds is reported")
	assert_eq(gs.sc.active_max, 2, "activeMax is set on the session")
	assert_eq(gs.cc.bot_cell_first, "b_cell_doctrine_scorched", "botCellFirst is accepted (no effect: the moves carry the picks)")
	assert_eq(BStartConfigData.shipped().active_max, shipped_active, "the shipped start config is untouched")
	assert_eq((load(BCampaignSession.CC_PATH) as BCampaignConfigData).bot_cell_first, "", "the shipped campaign config is untouched")
