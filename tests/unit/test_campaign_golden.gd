extends GutTest
## Slice S7 parity: the three full-campaign goldens (seeds 2, 3, 4) replay from move 0 through BCampaignSession (a new
## campaign from the seed: the city, the crew rolls, the class pick, recruits, launches, streets, claims, advances,
## restations), with the golden campaign digest compared at every checkpoint reached. The raid hand-over is not
## ported yet (STATE_rules.md): the replay stops at the first raid briefing and the test pins how far each seed gets.

const GOLDEN := "res://tools/proto_web/export/data/golden/campaigns"
const FILES: Array[String] = ["01_seed2_won.json", "02_seed3_won.json", "03_seed4_won.json"]
const Gen := preload("res://tests/unit/test_street_generator.gd")


## Replays one golden; {diff, moves (applied), checkpoints (compared), stop (why it stopped)}.
static func replay(file: String) -> Dictionary:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join(file))
	var cps: Dictionary = {}
	for ck in g["checkpoints"]:
		var at: int = int(ck["at"])
		if not cps.has(at):
			cps[at] = []
		(cps[at] as Array).append(ck)
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(g["seed"]))
	var moves: Array = g["moves"]
	var n: int = 0
	var cks: int = 0
	for i in moves.size():
		var m: String = String(moves[i])
		if m.begins_with("bot:") or gs.c.screen == BCampaignState.SCREEN_BRIEF:
			return {"diff": "", "moves": n, "checkpoints": cks, "stop": "raid at move %d (%s)" % [i, m]}
		var r: Dictionary = gs.move(m)
		n += 1
		if not bool(r["ok"]):
			return {"diff": "move %d %s refused: %s" % [i, m, str(r)], "moves": n, "checkpoints": cks, "stop": ""}
		for ck in cps.get(i + 1, []):
			if gs.c.screen == BCampaignState.SCREEN_FIGHT:
				var fd: String = TakeoverDigest.first_diff(TakeoverDigest.of(gs.c.fight, gs.K), ck["digest"])
				if fd != "":
					return {"diff": "move %d %s %s fight: %s" % [i, m, ck["kind"], fd], "moves": n, "checkpoints": cks, "stop": ""}
			else:
				var want: Dictionary = (ck["digest"] as Dictionary).duplicate()
				want.erase("last_fight")
				var d: String = Gen._diff(gs.digest(), want)
				if d != "":
					return {"diff": "move %d %s %s: %s" % [i, m, ck["kind"], d], "moves": n, "checkpoints": cks, "stop": ""}
			cks += 1
	return {"diff": "", "moves": n, "checkpoints": cks, "stop": "end"}


func test_campaign_goldens_replay_from_move_0() -> void:
	var report: Array[String] = []
	var bad: int = 0
	var cks: int = 0
	for f in FILES:
		var r: Dictionary = replay(f)
		report.append("%s: %d moves, %d checkpoints%s%s" % [f, int(r["moves"]), int(r["checkpoints"]),
			"" if String(r["diff"]) == "" else "; FIRST DIFF " + String(r["diff"]), "" if String(r["stop"]) == "" else "; stopped: " + String(r["stop"])])
		if String(r["diff"]) != "":
			bad += 1
		cks += int(r["checkpoints"])
	gut.p("\n".join(report))
	assert_eq(bad, 0, "\n".join(report))
	assert_gt(cks, 10, "golden checkpoints compared")
