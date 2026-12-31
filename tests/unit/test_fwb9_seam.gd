extends GutTest
## FWB9 (B4): the street / four-wedge seam (FwStreetAdapter, FwSeamConfigData). In: the enemy by the node's wheel (a table, no
## draw), the family and starter deck by class, the seed, run health -> integrity (INTEGRITY BLOCK). Out: won / lost, integrity ->
## run health (stable round trip), held wedges. Moves: refused moves change nothing; SEND IT through the adapter = the core's own
## end_turn on a copy (preview == result); the same inputs replay to the same digest.

var seam: FwSeamConfigData = null
var content: FwContent = null


func before_all() -> void:
	seam = FwSeamConfigData.shipped()
	content = FwContent.shared()


func _node(id: int, type: String, arch: String) -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = id
	n.type = type
	n.arch = arch
	return n


func _op(cls: String) -> BOperativeState:
	var o := BOperativeState.new()
	o.id = 1
	o.cls = cls
	o.tal = PackedStringArray(["TAL_A"])
	return o


func _start(arch: String = "purge", hp: int = 30, p_max: int = 30, street_seed: int = 12345) -> FwStreetAdapter:
	return FwStreetAdapter.start(_node(3, StreetNodeState.T_FIGHT, arch), _op("SAPPER"), hp, p_max, street_seed,
		PackedStringArray(["IMP_X"]), seam, content)


func test_shipped_seam_config_is_valid_and_four_wedge() -> void:
	assert_not_null(seam)
	assert_eq(seam.check(content).size(), 0, str(seam.check(content)))
	assert_eq(seam.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE, "the switch ships four-wedge (FWB32)")
	assert_eq(seam.mode, FwState.MODE_BLOCK, "INTEGRITY BLOCK (designer 2026-12-03 Q6)")
	var bad: FwSeamConfigData = seam.duplicate(true)
	bad.netrun_fight = "waves"
	bad.enemy_default = "nobody"
	var why: String = ",".join(bad.check(content))
	assert_true(why.contains("netrun_fight") and why.contains("nobody"), why)


func test_switch_wants_four_wedge_only_when_on_the_boss_included() -> void:
	assert_false(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_TAKEOVER, StreetNodeState.T_FIGHT))
	assert_true(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_FOUR_WEDGE, StreetNodeState.T_FIGHT))
	assert_true(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_FOUR_WEDGE, StreetNodeState.T_ELITE))
	assert_true(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_FOUR_WEDGE, StreetNodeState.T_BOSS), "FWB37: the HQ boss plays four-wedge (AUTOCLAVE)")
	assert_false(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_TAKEOVER, StreetNodeState.T_BOSS), "Takeover keeps its own boss")


func test_enemy_pick_is_the_table_and_deterministic() -> void:
	assert_eq(FwStreetAdapter.enemy_for(_node(1, StreetNodeState.T_FIGHT, "purge"), seam), "purge")
	assert_eq(FwStreetAdapter.enemy_for(_node(2, StreetNodeState.T_FIGHT, "swarm"), seam), "sepsis")
	assert_eq(FwStreetAdapter.enemy_for(_node(2, StreetNodeState.T_FIGHT, "no_such_wheel"), seam), seam.enemy_default)
	var elites: PackedStringArray = content.cfg.elites
	assert_true(elites.has(FwStreetAdapter.enemy_for(_node(2, StreetNodeState.T_ELITE, "swarm"), seam, 5, elites)), "FWB18: an elite node draws from the elite table, not its wheel")
	assert_true(elites.has(FwStreetAdapter.enemy_for(_node(9, StreetNodeState.T_RACK, "firewall"), seam, 5, elites)), "FWB18: so does a rack node")
	for arch in seam.enemy_by_arch.keys():  # every wheel maps to a shipped enemy, the same one every time
		var e1: String = FwStreetAdapter.enemy_for(_node(4, StreetNodeState.T_FIGHT, arch), seam)
		assert_true(content.enemies.has(e1), "%s -> %s" % [arch, e1])
		assert_eq(FwStreetAdapter.enemy_for(_node(5, StreetNodeState.T_FIGHT, arch), seam), e1)


func test_family_and_deck_by_signature() -> void:
	var d: PackedStringArray = FwStreetAdapter.deck_for("virus", seam)
	assert_eq(d.size(), seam.starter_deck.size() + 1)
	assert_eq(d[d.size() - 1], "VIRUS", "the family signature closes the starter deck")
	for cls in ["FIXER", "GUNNER", "HACKER", "SAPPER"]:
		var sig: String = FwSignatureDraft.pick(1, "X", cls)
		assert_ne(sig, "", "%s drafts a signature" % cls)
		var lo: Dictionary = FwStreetAdapter.loadout(_op(cls), PackedStringArray(), 0, seam, content, FwCampaignMapData.shipped(), 1)
		assert_eq(lo["signature"], FwSignatureDraft.pick(1, "", cls), "an operative with none gets the drafted signature, not a class default")
		for k in lo["deck"]:
			assert_true(content.cards.has(k), "%s deck card %s" % [cls, k])


func test_integrity_mapping_round_trip_is_stable() -> void:
	var scale: int = seam.integrity_scale
	assert_eq(scale, 15, "FWB14 (G3): the integrity scale ships at 15")
	assert_eq(FwStreetAdapter.integrity_in(30, 30, scale), scale, "full health = full integrity")
	assert_eq(FwStreetAdapter.integrity_in(1, 30, scale), 1, "any health left = at least 1")
	assert_eq(FwStreetAdapter.integrity_in(0, 30, scale), 0)
	var fails: Array = []
	for p_max in range(scale, 45):
		for hp in range(1, p_max + 1):
			var k: int = FwStreetAdapter.integrity_in(hp, p_max, scale)
			if FwStreetAdapter.hp_out(hp, p_max, scale, k) != hp:
				fails.append("unchanged integrity changed health %d/%d" % [hp, p_max])
			for lost in range(1, k + 1):
				var h2: int = FwStreetAdapter.hp_out(hp, p_max, scale, k - lost)
				if h2 >= hp:
					fails.append("a lost integrity point cost no health (%d/%d, -%d)" % [hp, p_max, lost])
				if FwStreetAdapter.integrity_in(h2, p_max, scale) != k - lost:
					fails.append("the next fight does not start on the integrity left (%d/%d, -%d)" % [hp, p_max, lost])
	assert_eq(fails, [], "round trip")


func test_start_builds_the_block_fight_from_the_street() -> void:
	var a: FwStreetAdapter = _start("purge", 18, 30)
	assert_eq(a.enemy_id, "purge")
	var sig_row: FwPerkData = content.perks.get(String(a.build["signature"])) as FwPerkData
	assert_not_null(sig_row, "a signature was drafted for the operative")
	assert_eq(a.family, sig_row.family, "the family is the drafted signature's")
	assert_eq(a.state.mode, FwState.MODE_BLOCK)
	assert_eq(a.state.integrity, FwStreetAdapter.integrity_in(18, 30, seam.integrity_scale))
	assert_eq(a.state.integrity_shields, content.cfg.int_block)
	assert_eq(a.state.seed_value, FwStreetAdapter.seed_of(12345))
	assert_true(FwStreetAdapter.seed_of(-7) >= 1, "a negative street seed still seeds the fight")
	assert_eq(a.unhooked, {FwStreetAdapter.WHY_OLD_WHEEL: ["talent:TAL_A"], FwStreetAdapter.WHY_NO_ROW: ["implant:IMP_X"]},
		"talents / implants without a hook are listed by reason, not faked (FWB12)")
	var b: FwStreetAdapter = _start("purge", 18, 30)
	assert_eq(FwFight.digest(a.state), FwFight.digest(b.state), "same street inputs = same fight")


func test_moves_refuse_cleanly_and_send_it_equals_the_preview() -> void:
	var a: FwStreetAdapter = _start()
	var d0: Array = FwFight.digest(a.state)
	assert_false(a.move("fw:play:99@0"), "no such hand card")
	assert_false(a.move("fw:bogus"))
	assert_false(a.move("play:0@0"))
	assert_eq(FwFight.digest(a.state), d0, "a refused move changes nothing")
	var mv: Array = FwPlay.moves(a.state, content)
	assert_gt(mv.size(), 0)
	assert_true(a.move(FwStreetAdapter.play_move(int(mv[0]["h"]), int(mv[0]["i"]))))
	var preview: FwState = a.state.copy()
	FwResolver.end_turn(preview, content)
	assert_true(a.move(FwStreetAdapter.MOVE_SEND))
	assert_eq(FwFight.digest(a.state), FwFight.digest(preview), "preview == result")


func test_seeded_replay_of_adapter_moves_matches() -> void:
	var moves: Array[String] = []
	var a: FwStreetAdapter = _start("swarm")
	for t in 3:
		var mv: Array = FwPlay.moves(a.state, content)
		if not mv.is_empty():
			var m: String = FwStreetAdapter.play_move(int(mv[0]["h"]), int(mv[0]["i"]))
			assert_true(a.move(m))
			moves.append(m)
		if a.is_over():
			break
		a.move(FwStreetAdapter.MOVE_SEND)
		moves.append(FwStreetAdapter.MOVE_SEND)
		if a.is_over():
			break
	var b: FwStreetAdapter = _start("swarm")
	for m in moves:
		assert_true(b.move(m), m)
	assert_eq(FwFight.digest(b.state), FwFight.digest(a.state))


func test_result_maps_outcome_and_health_back() -> void:
	var a: FwStreetAdapter = _start("purge", 30, 30)
	assert_eq(a.outcome(), "")
	a.state.outcome = "win"
	a.state.integrity = a.integ_in - 1
	var r: Dictionary = a.result()
	assert_eq(r["outcome"], "won")
	assert_eq(int(r["rhp"]), FwStreetAdapter.hp_out(30, 30, seam.integrity_scale, a.integ_in - 1))
	assert_lt(int(r["rhp"]), 30)
	assert_eq(int(r["esc"]), 0)
	assert_eq(int(r["turns"]), a.state.turn)
	var held_n: int = 0
	for k in (r["held"] as Dictionary).keys():
		held_n += int(r["held"][k])
	assert_eq(held_n, a.state.owned(FwFight.OWNER_PLAYER))
	assert_eq(String((r["fw"] as Dictionary)["enemy"]), "purge")
	var b: FwStreetAdapter = _start("purge", 30, 30)
	b.state.outcome = "lose"
	b.state.down = true
	var rb: Dictionary = b.result()
	assert_eq(rb["outcome"], "lost")
	assert_eq(int(rb["rhp"]), 0, "integrity 0: the operative is down")
	var c: FwStreetAdapter = _start("purge", 30, 30)
	c.state.outcome = "win"
	assert_eq(int(c.result()["rhp"]), 30, "a fight that cost no integrity costs no health")
