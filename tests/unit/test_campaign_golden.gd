extends GutTest
## Slice S7 parity (G2): the three full-campaign goldens (seeds 2, 3, 4) replay from move 0 to the END through
## BCampaignSession (the city, the crew rolls, the class pick, recruits, launches, streets, claims, advances,
## restations, raids, site raids, the PURGE, the aftermath, the campaign end), with the golden digest compared at
## every checkpoint. The page's bots are not ported: at the two pseudo-moves the port injects only the bot's
## choices, after proving its own state equals the page's right before the bot (tests/fixtures/b_campaign/
## campaign_raids.json, tools/proto_web/export/campaign_fixture.js):
## - `bot:brief_slots` (page botSlots): the slot kinds (`rctx.slots[].kind`); the raid context before it is compared.
## - `bot:raid_setup` (AMR_BOT talents / auction / draft / devDraft / setup / late): the raid state after the bot
##   replaces the port's; the port's raid state before it equals the page's (every field but the operatives' decks,
##   which the raid never reads and the port keeps in the campaign).

static var GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"  # PV1: test_pv1_golden_parity points these at the V51 set
static var FIX := "res://tests/fixtures/b_campaign/campaign_raids.json"
static var FILES: Array[String] = ["01_seed2_won.json", "02_seed3_won.json", "03_seed4_won.json"]  # SY8: test_pv1_golden_parity points this at the V53 set (7 files)
const Gen := preload("res://tests/unit/test_street_generator.gd")


static func raids_of(file: String) -> Array:
	var all: Array = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"])
	return all.filter(func(r: Dictionary) -> bool: return String(r["file"]) == file)


## The page record of the port's raid state, as the fixture writes it (keys of the page; the decks dropped).
static func plain_rs(s: BRaidState) -> Dictionary:
	var d: Dictionary = BRaidState.normalize(s.to_page())
	d.erase("lv")
	for o in d.get("ops", []):
		(o as Dictionary).erase("deck")
		(o as Dictionary).erase("use")
		var w: Variant = (o as Dictionary).get("wheel")  # SY11: see page_rs
		if _lazy_wheel(w, Array((o as Dictionary).get("tal", []))):
			(o as Dictionary).erase("wheel")
	return d


## SMALL1: the page gives a wheel lazily, so a record before the first level-up has none. The port's equal state: the adopted default
## of the talents (SY11), or a wheel2 wheel with only its core and no sticker on a cell (a w2 operative, FWB14).
static func _lazy_wheel(w: Variant, tal: Array) -> bool:
	if not w is Dictionary:
		return false
	if (w as Dictionary) == TalentWheel.adopt(tal):
		return true
	return TalentWheel2.is_w2(w) and (w as Dictionary).get("seg", []).all(func(x: Variant) -> bool: return String(x) == "")


## Every top-level key that differs (first difference of each), for a readable report.
static func diffs(a: Dictionary, b: Dictionary, path: String) -> String:
	var ks: Array = a.keys()
	for k in b.keys():
		if not ks.has(k):
			ks.append(k)
	var out: Array[String] = []
	for k in ks:
		var d: String = RaidDigest.first_diff(a.get(k), b.get(k), "%s.%s" % [path, k])
		if d != "":
			out.append(d.left(300))
	return " | ".join(out)


static func no_decks(opt: Dictionary) -> Dictionary:
	var d: Dictionary = opt.duplicate(true)
	for o in d.get("roster", []):
		(o as Dictionary).erase("deck")
		(o as Dictionary).erase("use")
		# SY11 (b, same behavior): the page gives an operative a wheel lazily (wRoll / wPick), so a roster record before its first
		# level-up has none; the port adopts at op_record (TalentWheel.on needs the key). A wheel equal to the adopted default of
		# the operative's talents is that same state, so both sides drop it; a wheel that differs from it still compares.
		var w: Variant = (o as Dictionary).get("wheel")
		if _lazy_wheel(w, Array((o as Dictionary).get("tal", []))):
			(o as Dictionary).erase("wheel")
		# a bot record: the page's `last: null` is the port's absent key (nothing reads either)
		if (o as Dictionary).get("last") == null:
			(o as Dictionary).erase("last")
	return d


static func page_rs(rec: Dictionary) -> Dictionary:
	var d: Dictionary = rec.duplicate(true)
	d.erase("lv")
	# the fixture carries a generated layout for tests that build the grid without the generator; the page state has none
	if d.get("gspec") is Dictionary:
		(d["gspec"] as Dictionary).erase("generated")
	for o in d.get("ops", []):
		(o as Dictionary).erase("deck")
		(o as Dictionary).erase("use")
		var w: Variant = (o as Dictionary).get("wheel")  # SY11: as no_decks, the adopted default wheel is the page's lazy "no wheel yet"
		if _lazy_wheel(w, Array((o as Dictionary).get("tal", []))):
			(o as Dictionary).erase("wheel")
	return d


## The port's digest of the current screen, as the golden writes it.
static func digest_of(gs: BCampaignSession) -> Dictionary:
	var C: BCampaignState = gs.c
	if C.screen == BCampaignState.SCREEN_RAID and C.rs != null:
		var sr: Variant = C.rctx.get("sr")
		var srd: Variant = null
		if sr != null:
			var lanes: Array = []
			for l in sr["lanes"]:
				lanes.append([l["side"], l["from"], bool(l["far"])])
			srd = {"kind": sr["kind"], "target": sr["target"], "why": sr["why"], "n": sr["n"], "core": sr["core"], "lanes": lanes}
		return RaidDigest.of(C.rs, gs.RK, C.rev, srd)
	if C.screen == BCampaignState.SCREEN_AFTER:
		return gs.raid.after_digest()
	return gs.digest()


## Replays one golden; {diff, moves (applied), checkpoints (compared), proofs (pre-bot states compared), stop}.
## `save_at` (move indices) saves and reloads the session there; the replay continues on the loaded one. `stop_at`
## (a move index, -1 = none) stops before that move (the session is in the result).
## `on_move` (optional, SY4d page probes): called as on_move(i, gs) before input i; a non-empty String it returns is
## the first difference and stops the replay.
static func replay(file: String, save_at: Array = [], stop_at: int = -1, on_move: Callable = Callable()) -> Dictionary:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join(file))
	var raids: Array = raids_of(file)
	var cps: Dictionary = {}
	for ck in g["checkpoints"]:
		var at: int = int(ck["at"])
		if not cps.has(at):
			cps[at] = []
		(cps[at] as Array).append(ck)
	# SY16: the master levers of the header gate the candidate rolls made inside new_campaign, so the session starts on a content copy that has them.
	var master: Dictionary = {}
	for mk in ["gap1129", "gap1130"]:
		if g.has("levers") and (g["levers"] as Dictionary).has(mk):
			master[mk] = (g["levers"] as Dictionary)[mk]
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(g["seed"]), TakeoverContent.shared().with_levers(master) if not master.is_empty() else null, null, Callable(), true, FwSeamConfigData.FIGHT_TAKEOVER)
	if TakeoverFightConfig.proto_replay:  # SY12: the legacy goldens' campaign levers (v56 site raid numbers, gap1129 0)
		gs.apply_levers(TakeoverContent.LEGACY_V56)
	if g.has("levers"):  # SY8: a golden header may carry lever overrides (activeMax, botCellFirst)
		var unknown: PackedStringArray = gs.apply_levers(g["levers"] as Dictionary)
		if not unknown.is_empty():
			return {"diff": "header levers the port does not read: %s" % ", ".join(unknown), "moves": 0, "checkpoints": 0, "proofs": 0, "digest": {}, "session": gs}
	var moves: Array = g["moves"]
	var st: Dictionary = {"moves": 0, "checkpoints": 0, "proofs": 0, "gs": gs}
	var ri: int = -1
	var bi: int = 0
	var out := func(diff: String) -> Dictionary:
		return {"diff": diff, "moves": st["moves"], "checkpoints": st["checkpoints"], "proofs": st["proofs"], "digest": BRaidState.normalize((st["gs"] as BCampaignSession).digest()), "session": st["gs"]}
	for i in moves.size():
		var m: String = String(moves[i])
		if i == stop_at:
			return out.call("")
		if on_move.is_valid():
			var pd: String = String(on_move.call(i, gs))
			if pd != "":
				return out.call("move %d %s probe: %s" % [i, m, pd])
		if save_at.has(i):
			var sv: Variant = BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(gs)))
			var ld: Variant = BCampaignSave.load_save(sv)
			if not ld is BCampaignSession:
				return out.call("move %d: the save did not load: %s" % [i, str(ld)])
			gs = ld
			st["gs"] = gs
		if m == "bot:brief_slots":
			var rec: Dictionary = raids[ri]
			var d0: String = RaidDigest.first_diff(BRaidState.normalize(gs.c.rctx.duplicate(true)), rec["brief"]["rctx"], "rctx")
			if d0 != "":
				return out.call("move %d %s (raid %d briefing): %s" % [i, m, ri + 1, d0])
			st["proofs"] += 1
			gs.bot_slots(rec["slots_bot"])
			var d1: String = RaidDigest.first_diff(BRaidState.normalize(gs.c.rctx.duplicate(true)), rec["rctx_deploy"], "rctx")
			if d1 != "":
				return out.call("move %d %s (raid %d after the slot kinds): %s" % [i, m, ri + 1, d1])
			continue
		if m == "bot:raid_setup":
			var bot: Dictionary = raids[ri]["bots"][bi]
			bi += 1
			var d2: String = diffs(plain_rs(gs.c.rs), page_rs(bot["before"]), "rs")
			if d2 != "":
				return out.call("move %d %s (raid %d, before bot %d): %s" % [i, m, ri + 1, bi, d2])
			st["proofs"] += 1
			gs.inject_raid(bot["after"])
		else:
			var sc0: String = gs.c.screen
			var r: Dictionary = gs.move(m)
			st["moves"] += 1
			if not bool(r["ok"]):
				return out.call("move %d %s refused: %s" % [i, m, str(r)])
			if sc0 != BCampaignState.SCREEN_BRIEF and gs.c.screen == BCampaignState.SCREEN_BRIEF:
				ri += 1
				bi = 0
				if ri >= raids.size() or int(raids[ri]["brief"]["at"]) != i:
					return out.call("move %d %s: a raid briefing the page does not open here" % [i, m])
			if sc0 == BCampaignState.SCREEN_BRIEF and m.begins_with("deploy"):
				var dep: Dictionary = raids[ri]["deploy"]
				var d3: String = RaidDigest.first_diff(no_decks(BRaidState.normalize(gs.c.rcfg.duplicate(true))), no_decks(dep["opt"]), "opt")
				if d3 == "":
					d3 = RaidDigest.first_diff(plain_rs(gs.c.rs), page_rs(dep["start"]), "start")
				if d3 == "" and gs.c.credits != int(dep["credits"]):
					d3 = "credits %d, page %d" % [gs.c.credits, int(dep["credits"])]
				if d3 != "":
					return out.call("move %d %s (raid %d deploy): %s" % [i, m, ri + 1, d3])
				st["proofs"] += 1
		for ck in cps.get(i + 1, []):
			if gs.c.screen == BCampaignState.SCREEN_FIGHT:
				var fd: String = TakeoverDigest.first_diff(TakeoverDigest.of(gs.c.fight, gs.K), ck["digest"])
				if fd != "":
					return out.call("move %d %s %s fight: %s" % [i, m, ck["kind"], fd])
			else:
				var want: Dictionary = (ck["digest"] as Dictionary).duplicate()
				want.erase("last_fight")
				var d: String = Gen._diff(digest_of(gs), want)
				if d != "":
					return out.call("move %d %s %s: %s" % [i, m, ck["kind"], d])
			st["checkpoints"] += 1
	if int(st["checkpoints"]) != (g["checkpoints"] as Array).size():
		return out.call("%d of %d checkpoints reached" % [st["checkpoints"], (g["checkpoints"] as Array).size()])
	return out.call("")


func test_campaign_goldens_replay_from_move_0_to_the_end() -> void:
	var report: Array[String] = []
	var bad: int = 0
	var cks: int = 0
	var want: int = 0
	for f in FILES:
		want += (Gen.read_json(GOLDEN.path_join(f))["checkpoints"] as Array).size()
		var r: Dictionary = replay(f)
		report.append("%s: %d moves, %d checkpoints, %d pre-bot proofs%s" % [f, int(r["moves"]), int(r["checkpoints"]), int(r["proofs"]),
			"" if String(r["diff"]) == "" else "; FIRST DIFF " + String(r["diff"])])
		if String(r["diff"]) != "":
			bad += 1
		cks += int(r["checkpoints"])
	gut.p("\n".join(report))
	assert_eq(bad, 0, "\n".join(report))
	# every checkpoint the goldens hold (v45 re-record: 400; was a floor of > 400 for the v44 goldens)
	assert_gt(want, 300, "the goldens hold their checkpoints")
	assert_eq(cks, want, "golden checkpoints compared")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
