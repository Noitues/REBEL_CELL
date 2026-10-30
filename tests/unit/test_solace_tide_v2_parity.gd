extends GutTest
## GDD v2 (S6) parity: the Godot Infected Tide rules replay the Python reference model (docs/design/v2/campaign_m9/raid.py with the
## adopted M9 levers), exported by docs/design/v2/raid_port/export_raid_goldens.py to tests/fixtures/tide_v2_golden/.
## Draws, hands and plans are FED from the fixtures (Python's random streams differ from RngService), so only the rules are compared:
## the start of the raid (fall rule, SPREAD), the resolve (blocks, shields, hits, the home gate, Firewall and Proxy Relays, SHIFT bend,
## JAM, the ghost), the close (clean defense, Heat, Schematics, INFECTED, CITY LOST / BREACHED, tier) and the Heat cadence.

const DIR := "res://tests/fixtures/tide_v2_golden/"

var _cfg: CampaignConfigData
var _board: SolaceTideBoard
var _raids: Dictionary
var _cadence: Dictionary
var _errs: Array[String] = []


func before_all() -> void:
	_cfg = (load("res://content/config/campaign_config.tres") as CampaignConfigData).duplicate() as CampaignConfigData
	_raids = _read("raid_cases.json")
	# the golden model has its own home table (M9); the shipped table is re-tuned by the sim rounds (R2, R3), so the replay uses the model's
	if _raids.has("lever") and (_raids["lever"] as Dictionary).has("home_table"):
		_cfg.solace_tide_home_hit_damage_by_band = PackedInt32Array(_raids["lever"]["home_table"])
	_cadence = _read("cadence_cases.json")
	_board = SolaceTideBoard.from_dict(_read("graph.json"), _cfg.solace_tide_route_max_links)


func before_each() -> void:
	_errs.clear()


func _read(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.open(DIR + name, FileAccess.READ).get_as_text())


func _bad(msg: String) -> void:
	_errs.append(msg)


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		_bad("%s: got %s want %s" % [label, str(got).left(200), str(want).left(200)])


func _done() -> void:
	assert_eq(_errs.size(), 0, "\n".join(_errs.slice(0, 8)))


func _line(d: Dictionary) -> Dictionary:
	return SolaceTideRules.line_from_json(d)


## The fixture's pre-state as a SolaceTideState (the model's city at the raid's start).
func _state(case: Dictionary) -> SolaceTideState:
	var pre: Dictionary = case["pre"]
	var st := SolaceTideState.new()
	st.home_max = 50
	st.home = int(pre["home"])
	st.heat = int(pre["heat"])
	st.ghost = int(pre["kit"])
	st.purge_queued = bool(pre["purge_queued"])
	st.raid_n = int(case["raid_idx"]) - 1
	for c in pre["deck"]:
		st.deck.append([String(c[0]), String(c[1]), String(c[2])])
	st.sort_deck()
	st.inf_n = int(pre["infected"])
	st.dose_n = int(pre["doses"])
	for s in pre["owned"].keys():
		st.owned[StringName(s)] = SolaceTideState.cond_of(String(pre["owned"][s]))
	for s in pre["fr"].keys():
		st.relays[StringName(s)] = String(pre["fr"][s])
	for s in pre["proxy"]:
		st.proxies.append(StringName(s))
	return st


## The model's hand cards ([type, verb]) as ids of the deck as it stands after the raid's start.
func _hand_ids(st: SolaceTideState, hand: Array) -> Array:
	var used := {}
	var ids: Array = []
	for want in hand:
		var before := ids.size()
		for c in st.deck:
			if used.has(c[0]):
				continue
			var verb: String = want[1]
			if c[2] == verb and (verb == "WOUND" or verb == "DOSE" or c[1] == want[0]):
				used[c[0]] = true
				ids.append(c[0])
				break
		if ids.size() == before:
			_bad("hand card %s is not in the deck %s" % [str(want), str(st.deck)])
	return ids


func _place(st: SolaceTideState, case: Dictionary, hand_ids: Array) -> Dictionary:
	var sent := {}
	var taken := {}
	for site in case["plan"]["sentries"].keys():
		for id in hand_ids:
			var c: Array = []
			for d in st.deck:
				if d[0] == id:
					c = d
			if not taken.has(id) and c[2] == "GUARD" and c[1] == case["plan"]["sentries"][site]:
				taken[id] = true
				sent[StringName(site)] = id
				break
	var g: Variant = case["plan"]["ghost"]
	return {"sentries": sent, "ghost": &"" if g == null else StringName(String(g))}


func _owned_words(st: SolaceTideState) -> Dictionary:
	var out := {}
	for s in st.owned.keys():
		out[String(s)] = SolaceTideState.cond_word(int(st.owned[s]))
	return out


func _check_case(case: Dictionary) -> int:
	var label := "case %d" % int(case["id"])
	var st := _state(case)
	var pre_owned := st.owned.duplicate()
	var ev: Dictionary = case["events"]
	# the start of the raid: the fall rule, then SPREAD (DOSEs only)
	SolaceTideRules.decay(st, _cfg)
	var fell: Array = []
	for s in st.owned.keys():
		if int(pre_owned[s]) == SolaceTideState.Cond.DOWN and int(st.owned[s]) == SolaceTideState.Cond.TAKEN:
			fell.append(String(s))
	fell.sort()
	_eq(label + " fell", fell, ev["fell"])
	_eq(label + " doses spent", st.dose_spent, int(ev["doses_spent"]))
	_eq(label + " spread adds nothing", int(ev["spread"]), 0)
	# the raid
	var d: Dictionary = case["draw"]
	var draw := {"known": [], "cands": [], "hunters": [], "real_a": int(d["real_a"]), "hunter_type": "", "hunter_real": int(d["hunter_real"]), "n_paths": 0}
	for k in ["known", "cands", "hunters"]:
		for ln in d[k]:
			draw[k].append(_line(ln))
	var hand := _hand_ids(st, case["hand"])
	_eq(label + " hand size", hand.size(), (case["hand"] as Array).size())
	var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, draw, hand, int(case["raid_idx"]))
	_eq(label + " known beams by band", ctx.n_known, (d["known"] as Array).size())
	var place := _place(st, case, hand)
	_eq(label + " sentries placed", (place["sentries"] as Dictionary).size(), (case["plan"]["sentries"] as Dictionary).size())
	var resp := SolaceTideRules.response_from_json(case["plan"]["response"])
	var res := SolaceTideRules.play(ctx, st, place, resp, int(d["real_a"]), 0)
	var ns: SolaceTideState = res["state"]
	var post: Dictionary = case["post"]
	_eq(label + " tier", String(res["tier"]), String(ev["tier"]))
	_eq(label + " clean", bool(res["clean"]), bool(ev["clean"]))
	_eq(label + " owned", _owned_words(ns), post["owned"])
	_eq(label + " home", ns.home, maxi(0, int(post["home"])))  # the model lets HOME go below 0
	_eq(label + " home damage", st.home - ns.home, mini(int(ev["home_dmg"]), st.home))
	_eq(label + " heat", ns.heat, int(post["heat"]))
	_eq(label + " schematics", ns.schematics, int(ev["clean_schematics"]) if bool(ev["clean"]) else 0)
	_eq(label + " ghost kit", ns.ghost, int(post["kit"]))
	_eq(label + " INFECTED", ns.wound_count(), int(post["infected"]))
	_eq(label + " DOSE", ns.dose_cards().size(), int(post["doses"]))
	_eq(label + " breached", ns.lost == SolaceTideState.LOST_BREACHED, bool(ev["breached"]))
	_eq(label + " city lost", ns.lost == SolaceTideState.LOST_CITY, bool(ev["city_lost"]))
	var sw: SolaceTideRules.Sweep = res["sweep"]
	var gates := sw.gates.duplicate()
	gates.sort()
	_eq(label + " gates", gates, ev["gates"])
	var newly_down: Array = []
	var newly_taken: Array = []
	for s in ns.owned.keys():
		if int(ns.owned[s]) == SolaceTideState.Cond.DOWN and int(st.owned[s]) == SolaceTideState.Cond.OK:
			newly_down.append(String(s))
		elif int(ns.owned[s]) == SolaceTideState.Cond.TAKEN and int(st.owned[s]) != SolaceTideState.Cond.TAKEN:
			newly_taken.append(String(s))
	newly_down.sort()
	newly_taken.sort()
	_eq(label + " newly DOWN", newly_down, ev["down"])
	_eq(label + " newly TAKEN", newly_taken, ev["taken"])
	# preview == result for the same setup
	var seen := false
	for row in SolaceTideRules.forecast(ctx, st, place, resp):
		if int(row["a"]) == int(d["real_a"]) and int(row["hunter"]) == 0 and int(row["b_slot"]) == 0:
			seen = true
			_eq(label + " forecast tier", row["tier"], res["tier"])
			_eq(label + " forecast state", (row["result"]["state"] as SolaceTideState).to_dict(), ns.to_dict())
	_eq(label + " forecast row exists", seen, true)
	return 1


func test_the_raid_rules_replay_the_reference_model_100_percent() -> void:
	var n := 0
	for case in _raids["cases"]:
		n += _check_case(case)
	gut.p("raids replayed against the model: %d, mismatches: %d" % [n, _errs.size()])
	assert_eq(n, 150)
	_done()


func test_the_fixtures_exercise_every_rule() -> void:
	var tiers := {}
	var gates := 0
	var fell := 0
	var shifts := 0
	var ghosts := 0
	var relays := 0
	var proxies := 0
	var city_lost := 0
	var doses := 0
	for case in _raids["cases"]:
		tiers[case["events"]["tier"]] = true
		gates += 1 if not (case["events"]["gates"] as Array).is_empty() else 0
		fell += 1 if not (case["events"]["fell"] as Array).is_empty() else 0
		shifts += 1 if case["plan"]["response"][0] == "SHIFT" else 0
		ghosts += 1 if case["plan"]["ghost"] != null else 0
		relays += 1 if not (case["pre"]["fr"] as Dictionary).is_empty() else 0
		proxies += 1 if not (case["pre"]["proxy"] as Array).is_empty() else 0
		city_lost += 1 if case["events"]["city_lost"] else 0
		doses += 1 if int(case["events"]["doses_spent"]) > 0 else 0
	assert_eq(tiers.size(), 4, "all four tiers: HOLDS, SITES LOST, DAMAGED, BREACHED")
	assert_gt(gates, 20)
	assert_gt(fell, 20)
	assert_gt(shifts, 3)
	assert_gt(ghosts, 3)
	assert_gt(relays, 10)
	assert_gt(proxies, 5)
	assert_gt(doses, 5)
	gut.p("city lost cases: %d" % city_lost)


## The Heat cadence against m2_heat.HeatState (R 13, backstop 5, re-arm 10): per netrun the trigger it reports, the Heat after; a raid's
## own Heat change never flags a level.
func test_the_heat_cadence_replays_the_reference_model() -> void:
	assert_eq(_cfg.tide_raid_heat_step, int(_cadence["R"]))
	assert_eq(_cfg.tide_raid_backstop_netruns, int(_cadence["backstop"]))
	assert_eq(_cfg.major_rearm_drop, int(_cadence["rearm"]))
	var steps_n := 0
	var triggers := {}
	for case in _cadence["cases"]:
		var st := SolaceTideState.new()
		var label := "cadence %d" % int(case["id"])
		for step in case["steps"]:
			steps_n += 1
			if step["kind"] == "cool":
				SolaceTideRules.add_heat(st, -int(step["amount"]), _cfg)
				_eq(label + " cool heat", st.heat, int(step["heat"]))
				continue
			var crossed := false
			for g in step["gains"]:
				crossed = SolaceTideRules.add_heat(st, int(g), _cfg) or crossed
			var reason := SolaceTideRules.raid_reason(st, _cfg, crossed) if SolaceTideRules.note_netrun(st, _cfg, crossed) else ""
			var want := String(step["trigger"]).to_upper() if step["trigger"] != null else ""
			_eq(label + " trigger (gains %s, heat %d, gained %d, since %d)" % [str(step["gains"]), int(step["heat"]), st.heat_gained, st.netruns_since_raid], reason, want)
			_eq(label + " heat", st.heat, int(step["heat"]))
			triggers[want] = int(triggers.get(want, 0)) + 1
			if step.has("raid_delta"):
				var old := st.heat
				st.heat = clampi(st.heat + int(step["raid_delta"]), 0, _cfg.heat_max)
				SolaceTideRules.move_levels(st, old, st.heat, _cfg.heat_band_levels(), _cfg, false)
				SolaceTideRules.finish_raid(st)
				_eq(label + " heat after the raid", st.heat, int(step["heat_after_raid"]))
	gut.p("cadence steps replayed: %d, triggers %s" % [steps_n, str(triggers)])
	assert_gt(steps_n, 1000)
	assert_true(triggers.has("MAJOR") and triggers.has("HEAT") and triggers.has("BACKSTOP"), "all three triggers occur")
	_done()
