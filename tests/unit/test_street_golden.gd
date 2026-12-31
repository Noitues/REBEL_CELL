extends GutTest
## Slice S5 parity: every street of the three full-campaign goldens (seeds 2, 3, 4) replays in StreetSession from
## its start snapshot (tests/fixtures/b_street/streets_seed<S>.json, recorded from the page by
## tools/proto_web/export/street_fixture.js), with the street digest compared after every street move and the fight
## digest at the first and last state of every fight. The street-ending move compares the street-owned fields only
## (the claim, the clear Heat and the city are slice S7's; a raid interlude is S6's, the snapshot resumes after it).

const FILES: Array[String] = ["res://tests/fixtures/b_street/streets_seed2.json", "res://tests/fixtures/b_street/streets_seed3.json",
	"res://tests/fixtures/b_street/streets_seed4.json"]
## Fields the street owns at the move that ends it.
const END_FIELDS: Array[String] = ["credits", "safety_net", "imps", "imp_up", "uid", "crew", "lost_ops", "fights_n", "uq", "power_picked"]

const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"

var K: TakeoverContent = null


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: golden moves use the prototype draw rule
	K = TakeoverContent.shared()


func test_every_campaign_street_replays() -> void:
	var report: Array[String] = []
	var total: int = 0
	var good: int = 0
	var moves: int = 0
	var cks: int = 0
	for p in FILES:
		var fx: Dictionary = Gen.read_json(p)
		var cps: Dictionary = node_checkpoints(String(fx["file"]))
		var ok_n: int = 0
		var first: String = ""
		for sx in fx["streets"]:
			total += 1
			var r: Dictionary = replay_street(sx, cps)
			moves += int(r["moves"])
			cks += int(r.get("checkpoints", 0))
			if String(r["diff"]) == "":
				ok_n += 1
				good += 1
			else:
				first += ("" if first == "" else " | ") + "street at move %d: %s" % [int(sx["at"]), r["diff"]]
		report.append("%s: %d / %d streets%s" % [p.get_file(), ok_n, (fx["streets"] as Array).size(), "" if first == "" else "; differs: " + first])
	gut.p("\n".join(report))
	assert_eq(good, total, "\n".join(report))
	# a floor (v45 fixtures: 8203 moves in 43 streets; the v44 ones held more than 9000)
	assert_gt(moves, 8000, "street moves replayed")
	gut.p("golden node_end checkpoints compared: %d" % cks)
	assert_gt(cks, 40, "the golden node_end checkpoints inside the streets")


## Replays one fixture street; {diff: "" or the first difference, moves}.
func replay_street(sx: Dictionary, cps: Dictionary = {}) -> Dictionary:
	var snap: Dictionary = sx["start"]
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss: StreetSession = StreetSession.make(c, K)
	var dd: Dictionary = snap["district"]
	var d := StreetState.new()
	d.d_st = int(dd["st"])
	d.d_seed = int(dd["seed"])
	d.street_no = int(dd["street_no"])
	d.boss = bool(dd["boss"])
	d.reclaim = bool(dd["reclaim"])
	d.patrol = bool(dd["patrol"])
	d.site_id = String(dd["site"]) if dd["site"] != null else ""
	d.name = String(dd["name"])
	for h in dd["fights"]:
		var held: Dictionary = {}
		for k in (h as Dictionary).keys():
			held[String(k)] = int(h[k])
		d.d_fights.append(held)
	if String(sx["move"]) == "continue":
		var s: StreetState = StreetState.from_street_digest(snap["street"])
		StreetSession._copy_district(d, s)
		s.load_run(snap["run"])
		c.street = s
	else:
		ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
		var d0: String = Gen._diff(c.street.run_digest(), snap["run"], "run@start")
		if d0 != "":
			return {"diff": d0, "moves": 0}
	var n: int = 0
	var checked: int = 0
	var end_i: int = int(sx["end"]["i"]) if sx.get("end") != null else -1
	for row in sx["steps"]:
		var m: String = String(row["m"])
		var r: Dictionary = ss.move(m)
		n += 1
		if not bool(r["ok"]):
			return {"diff": "move %d %s refused: %s" % [int(row["i"]), m, str(r)], "moves": n}
		for fk in ["f0", "f1"]:
			if row.has(fk):
				var fd: Dictionary = TakeoverDigest.of(c.fight, K) if c.fight != null else {}
				var fdiff: String = TakeoverDigest.first_diff(fd, row[fk])
				if fdiff != "":
					return {"diff": "move %d %s fight %s: %s" % [int(row["i"]), m, fk, fdiff], "moves": n}
		if cps.has(int(row["i"]) + 1):
			var cd: String = checkpoint_diff(c, cps[int(row["i"]) + 1])
			if cd != "":
				return {"diff": "move %d %s golden node_end: %s" % [int(row["i"]), m, cd], "moves": n}
			checked += 1
		if row.has("d"):
			var want: Dictionary = row["d"]
			var got: Dictionary = ss.digest()
			if int(row["i"]) == end_i:
				var w2: Dictionary = {}
				var g2: Dictionary = {}
				for k in END_FIELDS:
					w2[k] = want[k]
					g2[k] = got[k]
				want = w2
				got = g2
			var dd2: String = Gen._diff(got, want)
			if dd2 != "":
				return {"diff": "move %d %s: %s" % [int(row["i"]), m, dd2], "moves": n}
	return {"diff": "", "moves": n, "checkpoints": checked}


## The golden file's node_end checkpoints by `at` (the digest after move at - 1).
func node_checkpoints(file: String) -> Dictionary:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join(file))
	var out: Dictionary = {}
	for ck in g["checkpoints"]:
		if String(ck["kind"]) == "node_end":
			out[int(ck["at"])] = ck["digest"]
	return out


## The street-owned fields of a golden campaign digest: credits, safety net, implants, fights, lost operatives, every
## crew member's deck size and hash.
func checkpoint_diff(c: BCampaignState, d: Dictionary) -> String:
	var imps: Array = Array(c.imps)
	imps.sort()
	var crew: Array = []
	for o in c.crew:
		crew.append({"cs": o.cs, "deck": o.deck_hash()})
	var want_crew: Array = []
	for o in d["crew"]:
		want_crew.append({"cs": o["cs"], "deck": o["deck"]})
	return Gen._diff({"credits": c.credits, "safety_net": c.safety_net, "imps": imps, "fights_n": c.fights.size(), "lost_ops": Array(c.lost_ops),
		"crew": crew}, {"credits": d["credits"], "safety_net": d["safety_net"], "imps": d["imps"], "fights_n": d["fights_n"],
		"lost_ops": d["lost_ops"], "crew": want_crew})


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
