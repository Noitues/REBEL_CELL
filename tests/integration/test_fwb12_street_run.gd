extends GutTest
## FWB12 (B5b) flow: a street run with the switch ON whose runner holds a signature (SWARMTAC), majors (HEADHUNTER, SECOND HOLSTER,
## CROSS-TRAINED CQB), minors (TILL, EXTRA MAG twice) and implants (TRACKER, DEEP WELL and three without a fight rule; the cell's
## starting implant comes on top). Each
## four-wedge fight's digest holds the perks, its record lists them and the unhooked ones by reason, and its credits (s.cred) reach
## the run's credits once through finish_fight (wheel2 on, so a Takeover-side TILL count would show as a double payment). OFF: the
## same build on Takeover makes no four-wedge fight. A save made mid-fight replays to the same fight with the same perks.
## The build is set on the campaign state when the street starts (no move grants it this early: talents arrive at level 2); the
## save test replays the saved inputs onto a campaign given the same build at the same point.

const StreetRun := preload("res://tests/integration/test_fwb9_street_run.gd")
const Adapter := preload("res://tests/unit/test_fwb12_adapter.gd")
const SEED := 2
const MAX_MOVES := 2000
const IMPS: Array = ["TRACKER", "DEEPWELL", "PLATED", "DEADMAN", "REGULATOR"]
const PERKS: Array = ["HEAD", "HOLSTER", "I_TRACKER", "SHOT", "W_TILL"]


## True when the held list `held` has every perk of the build (the cell's own starting implants come on top).
static func holds_all(held: Array) -> bool:
	for k in PERKS:
		if not held.has(k):
			return false
	return true


## Gives the street's runner the test build (once, before its first fight).
static func give_build(gs: BCampaignSession) -> void:
	var op: BOperativeState = gs.c.op(gs.c.street.op)
	var b: BOperativeState = Adapter.build_op()
	op.wheel = b.wheel
	op.tal = b.tal
	gs.c.w2 = 1
	for k in IMPS:
		gs.c.imps.append(k)
		gs.c.imp_own[k] = op.id


## Applies `m`, giving the build the first time a street is up. {ok, built}.
static func step(gs: BCampaignSession, m: String, built: bool) -> Dictionary:
	var r: Dictionary = gs.move(m)
	if not built and gs.c.street != null:
		give_build(gs)
		built = true
	return {"ok": bool(r["ok"]), "built": built, "r": r}


## A golden-mode campaign on `fight` with the build, driven until its first street is over (`stop_in_fw` > 0: stops after that many
## moves inside the first four-wedge fight). {gs, inputs, fw_fights, failure, paid: [[cred, credit delta]], digests}.
func _run(fight: String, stop_in_fw: int = 0) -> Dictionary:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	d.gs.netrun_fight = fight
	var gs: BCampaignSession = d.gs
	var built: bool = false
	var saw_street: bool = false
	var fw_n: int = 0
	var in_fw: int = 0
	var last: Object = null
	var paid: Array = []
	var digests: Array = []
	var n: int = 0
	while n < MAX_MOVES:
		if gs.c.street != null:
			saw_street = true
		elif saw_street or gs.c.screen == BCampaignState.SCREEN_END:
			break
		var fw: FwStreetAdapter = gs.ss.fw if gs.ss != null else null
		if fw != null and fw != last:
			last = fw
			fw_n += 1
			digests.append(FwFight.digest(fw.state))
		if fw != null and stop_in_fw > 0:
			in_fw += 1
			if in_fw > stop_in_fw:
				break
		var m: String = StreetRun.next_move(d)
		if m == "":
			return {"gs": gs, "failure": d.failure}
		var cred0: int = gs.c.street.unb_credits if gs.c.street != null else 0
		var fight_cred: int = fw.state.cred if fw != null and fw.is_over() and m == FwStreetAdapter.MOVE_CONTINUE else -1
		var flat: int = 0  # FWB23: the flat win credits ride on the same finish_fight
		if fight_cred >= 0 and fw.state.outcome == "win" and gs.c.street != null:
			var seam: FwSeamConfigData = FwSeamConfigData.shipped()
			flat = seam.elite_win_credits if gs.c.street.node(gs.c.street.cur).is_elite() else seam.win_credits
		var st: Dictionary = step(gs, m, built)
		built = st["built"]
		if not bool(st["ok"]):
			return {"gs": gs, "failure": "move %s refused on %s: %s" % [m, gs.c.screen, st["r"]]}
		if fight_cred >= 0 and gs.c.street != null:
			paid.append([fight_cred + flat, gs.c.street.unb_credits - cred0])
		n += 1
	return {"gs": gs, "fw_fights": fw_n, "paid": paid, "digests": digests, "failure": "" if n < MAX_MOVES else "move limit"}


func test_switch_on_the_runner_build_reaches_each_four_wedge_fight() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var gs: BCampaignSession = r["gs"]
	assert_gt(int(r["fw_fights"]), 0, "the street's fights ran on four-wedge")
	for dg in r["digests"]:
		assert_true(holds_all((dg as Array)[19]), "the fight digest shows the perks held: %s" % str((dg as Array)[19]))
	var recs: int = 0
	for rec in gs.c.fights:
		if not rec.has("fw"):
			continue
		recs += 1
		var f: Dictionary = rec["fw"]
		assert_eq(f["signature"], "SWARMTAC")
		assert_eq(f["family"], "mark", "the signature's family, not the class default")
		assert_false(f.has("fallback"))
		var pk: Array = (f["perks"] as Array).duplicate()
		pk.sort()
		assert_true(holds_all(pk), "the record lists the perks: %s" % str(pk))
		assert_eq(f["holster"], "MARK")
		assert_eq(f["adds"], ["BLAST"])
		assert_eq((f["unhooked"] as Dictionary).get(FwStreetAdapter.WHY_STACK), ["talent:SHOT"])
		assert_false((f["unhooked"] as Dictionary).has("WAIT"), "FWB28: PLATED CHASSIS is a fight rule now")
	assert_eq(recs, int(r["fw_fights"]))
	var won_paid: int = 0
	for p in r["paid"]:
		assert_eq(int(p[1]), int(p[0]), "finish_fight pays the fight's cred once plus the FWB23 flat win credits (no Takeover TILL on top)")
		won_paid += int(p[0])
	assert_gt(won_paid, 0, "HEADHUNTER / TILL paid into the run's credits")
	gut.p("FWB12 ON: %d four-wedge fights, credits paid %s" % [r["fw_fights"], str(r["paid"])])


func test_switch_off_the_same_build_stays_on_takeover() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_TAKEOVER)
	assert_eq(r["failure"], "", str(r.get("failure")))
	assert_eq(int(r["fw_fights"]), 0, "no four-wedge fight with the switch off")
	for rec in (r["gs"] as BCampaignSession).c.fights:
		assert_false(rec.has("fw"), "a Takeover record carries no four-wedge fields")


func test_save_mid_fight_with_perks_replays_to_the_same_fight() -> void:
	var r: Dictionary = _run(FwSeamConfigData.FIGHT_FOUR_WEDGE, 3)
	assert_eq(r["failure"], "", str(r.get("failure")))
	var gs: BCampaignSession = r["gs"]
	assert_not_null(gs.ss.fw, "stopped inside a four-wedge fight")
	if gs.ss.fw == null:
		return
	assert_true(holds_all(FwFight.digest(gs.ss.fw.state)[19]))
	var d: Variant = BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(gs)))
	assert_true(d is Dictionary)
	var g2 := BCampaignSession.new_campaign(int(d["seed"]))
	g2.netrun_fight = String(d["netrunFight"])
	var built: bool = false
	for inp in d["inputs"]:
		assert_true(inp is String, "a plain move")
		built = bool(step(g2, String(inp), built)["built"])
	assert_not_null(g2.ss.fw, "the replay is in the same four-wedge fight")
	if g2.ss.fw == null:
		return
	assert_eq(FwFight.digest(g2.ss.fw.state), FwFight.digest(gs.ss.fw.state), "same fight state, perks and counters included")
	var m: String = StreetRun.greedy_move(gs.ss.fw)
	gs.move(m)
	g2.move(m)
	assert_eq(FwFight.digest(g2.ss.fw.state) if g2.ss.fw != null else [], FwFight.digest(gs.ss.fw.state) if gs.ss.fw != null else [],
		"and it plays on alike")
