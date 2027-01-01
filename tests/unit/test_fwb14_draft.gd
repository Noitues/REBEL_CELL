extends GutTest
## FWB14 (designer 2026-12-08, G2 / G3 / G4 / G8): (1) every recruit is drafted with a signature drawn by a seeded stream of its own (the
## campaign's streams do not move; an older save gets its signatures on load by the same rule; level 2 offers a sheet, not the core);
## (2) the integrity scale is a lever (15): full health = 15, 1 hp = 1, the engine takes it from the input, the round trip holds;
## (3) SECOND HOLSTER keeps the card the player picked (saved, passed to the fight, the signature card until picked); (4) the 14 uniques
## come through the street's existing unique offer, are taken into the deck and reach the four-wedge fight with GLITCH where the row says.

const Adapter := preload("res://tests/unit/test_fwb12_adapter.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const StreetRun := preload("res://tests/integration/test_fwb9_street_run.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"
const SEEDS: Array[int] = [2, 3, 5, 8]

var seam: FwSeamConfigData = null
var content: FwContent = null


func before_all() -> void:
	seam = FwSeamConfigData.shipped()
	content = FwContent.shared()


func _node() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = StreetNodeState.T_FIGHT
	n.arch = "intake"
	return n


func _crew_all(gs: BCampaignSession) -> Array:
	var out: Array = []
	for lst in [gs.c.crew, gs.c.cand, gs.c.rcand]:
		out.append_array(lst)
	return out


# --- G2: signature at draft ---------------------------------------------------------------------------------------------------------------

func test_every_recruit_is_drafted_with_a_signature_of_its_class() -> void:
	var seen: Dictionary = {}
	for sd in SEEDS:
		var gs := BCampaignSession.new_campaign(sd)
		assert_eq(gs.c.w2, 1, "the shipped campaign plays wheel2")
		var ops: Array = _crew_all(gs)
		assert_gt(ops.size(), 0)
		for o in ops:
			var op: BOperativeState = o
			assert_true(TalentWheel2.is_w2(op.wheel), "%s holds a wheel2 wheel at draft" % op.cs)
			var core: String = String(op.wheel["core"])
			assert_true(FwSignatureDraft.pool(op.cls).has(core), "%s (%s) holds %s, a signature of its class" % [op.cs, op.cls, core])
			assert_eq(core, FwSignatureDraft.pick(gs.c.seed, op.cs, op.cls), "the draw is the seeded rule")
			seen[core] = true
	assert_gt(seen.size(), 4, "the draw varies across recruits and seeds")


func test_the_draft_is_deterministic_and_moves_no_stream() -> void:
	var a := BCampaignSession.new_campaign(5)
	var b := BCampaignSession.new_campaign(5)
	var off := BCampaignSession.new_campaign(5, null, null, Callable(), false)
	assert_eq(a.c.cand.size(), off.c.cand.size())
	for i in a.c.cand.size():
		assert_eq(a.c.cand[i].wheel, b.c.cand[i].wheel, "same seed, same signatures")
		assert_eq(a.c.cand[i].cs, off.c.cand[i].cs, "the callsigns do not move with the draft")
		assert_eq(a.c.cand[i].traits, off.c.cand[i].traits)
		assert_eq(a.c.cand[i].starters, off.c.cand[i].starters)
		assert_true(off.c.cand[i].wheel.is_empty(), "a session that does not draft gives no wheel")
	assert_eq(a.c.rng.state, off.c.rng.state, "the campaign stream is where it was")
	assert_eq(a.c.orng.state, off.c.orng.state, "the operatives stream is where it was")


func test_level_two_offers_a_sheet_because_the_core_is_taken() -> void:
	var gs := BCampaignSession.new_campaign(3)
	var op: BOperativeState = gs.c.cand[0]
	var x: Dictionary = {"wheel": op.wheel, "offers": [], "cls": op.cls, "tal": []}
	assert_eq(TalentWheel2.target(x, 0), 0, "the offer target is a sheet (0), not the empty core (-1)")


func test_an_older_save_gets_its_signatures_on_load_by_the_same_rule() -> void:
	var old := BCampaignSession.new_campaign(4, null, null, Callable(), false)
	var d: Dictionary = BCampaignSave.save(old)
	assert_eq(int(d["signatureDraft"]), 0, "a session that did not draft says so in its save")
	d.erase("signatureDraft")  # a save made before FWB14 has no key
	var back: Variant = BCampaignSave.load_save(JSON.parse_string(BCampaignSave.to_text(d)))
	assert_true(back is BCampaignSession, "the older save still replays to its digest: %s" % str(back))
	var gs: BCampaignSession = back
	for o in _crew_all(gs):
		var op: BOperativeState = o
		assert_eq(String(op.wheel["core"]), FwSignatureDraft.pick(gs.c.seed, op.cs, op.cls), "%s was given its drafted signature" % op.cs)
	var fresh := BCampaignSession.new_campaign(4)
	for i in fresh.c.cand.size():
		assert_eq(gs.c.cand[i].wheel["core"], fresh.c.cand[i].wheel["core"], "the migration draws what a new draft draws")
	assert_eq(int(BCampaignSave.save(fresh)["signatureDraft"]), 1)
	var again: Variant = BCampaignSave.load_save(JSON.parse_string(BCampaignSave.to_text(BCampaignSave.save(fresh))))
	assert_true(again is BCampaignSession, "a new save round-trips")


# --- G3: integrity 15 ---------------------------------------------------------------------------------------------------------------------

func test_integrity_scale_is_a_lever_that_reaches_the_engine() -> void:
	assert_eq(seam.integrity_scale, 15)
	var full: FwStreetAdapter = FwStreetAdapter.start(_node(), Adapter.build_op(), 30, 30, 9, PackedStringArray(), seam, content)
	assert_eq(full.integ_in, 15)
	assert_eq(full.state.integrity, 15, "the engine takes the integrity from the input, not a fixed 5")
	assert_eq(FwFight.digest(full.state)[15], 15)
	var low: FwStreetAdapter = FwStreetAdapter.start(_node(), Adapter.build_op(), 1, 30, 9, PackedStringArray(), seam, content)
	assert_eq(low.state.integrity, 1, "1 hp is 1 integrity")
	var lever: FwSeamConfigData = seam.duplicate(true)
	lever.integrity_scale = 8
	var other: FwStreetAdapter = FwStreetAdapter.start(_node(), Adapter.build_op(), 30, 30, 9, PackedStringArray(), lever, content)
	assert_eq(other.state.integrity, 8, "the lever moves it")
	assert_ne(",".join(PackedStringArray(seam.validate())), "x")
	lever.integrity_scale = 0
	assert_true(",".join(lever.validate()).contains("integrity_scale"), "a scale below 1 is refused")


func test_a_played_fight_maps_integrity_back_to_run_health_at_scale_15() -> void:
	for hp in [30, 1, 17]:
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), Adapter.build_op(), hp, 30, 31, PackedStringArray(), seam, content)
		var n: int = 0
		while not a.is_over() and n < 300:
			assert_true(a.move(StreetRun.greedy_move(a)), "a legal move")
			n += 1
		assert_true(a.is_over(), "the fight ends (hp %d)" % hp)
		var r: Dictionary = a.result()
		var out: int = int(r["fw"]["integ_out"])
		assert_between(out, 0, a.integ_in, "integrity only falls")
		assert_eq(int(r["rhp"]), FwStreetAdapter.hp_out(hp, 30, 15, out))
		assert_true(int(r["rhp"]) <= hp)
		if out == a.integ_in:
			assert_eq(int(r["rhp"]), hp, "no integrity lost: the run health is kept (hp %d)" % hp)
		if out > 0:
			assert_eq(FwStreetAdapter.integrity_in(int(r["rhp"]), 30, 15), out, "the next fight starts on the integrity left")


# --- G4: the picked holster card ----------------------------------------------------------------------------------------------------------

func _holster_session() -> Array:
	var gs := BCampaignSession.new_campaign(2)
	var op: BOperativeState = Adapter.build_op()  # HACKER: SWARMTAC, SECOND HOLSTER, CROSS-TRAINED CQB (BLAST)
	op.id = 77
	op.cs = "T-77"
	gs.c.crew.append(op)
	return [gs, op]


func test_the_signature_card_until_a_card_is_picked_then_the_pick() -> void:
	var hs: Array = _holster_session()
	var gs: BCampaignSession = hs[0]
	var op: BOperativeState = hs[1]
	var bmap: FwCampaignMapData = FwCampaignMapData.shipped()
	assert_eq(FwStreetAdapter.loadout(op, PackedStringArray(), 0, seam, content, bmap)["holster"], "MARK", "until picked: the signature card")
	var keys: Array = gs.fw_holster_keys(op)
	assert_true(keys.has("SPIKE") and keys.has("MARK") and keys.has("BLAST"), "the fight deck's cards may be picked: %s" % str(keys))
	assert_false(keys.has("GLITCH"), "the dead card is not a pick")
	op.fw_holster = "SPIKE"
	var lo: Dictionary = FwStreetAdapter.loadout(op, PackedStringArray(), 0, seam, content, bmap)
	assert_eq(lo["holster"], "SPIKE", "the pick is passed as the holster")
	var a: FwStreetAdapter = FwStreetAdapter.start(_node(), op, 30, 30, 12, PackedStringArray(), seam, content)
	assert_true(a.state.hand.has("SPIKE"), "it starts in the opening hand")
	assert_eq(a.result()["fw"]["holster"], "SPIKE", "and the record says so")
	op.fw_holster = "NOT_A_CARD"
	assert_eq(FwStreetAdapter.loadout(op, PackedStringArray(), 0, seam, content, bmap)["holster"], "MARK", "a card not in the deck falls back to the signature")
	var nohol: BOperativeState = Adapter.op_with("HACKER", "SWARMTAC", ["HEAD", "", "", "", "", "", "", "", ""])
	nohol.fw_holster = "SPIKE"
	assert_eq(FwStreetAdapter.loadout(nohol, PackedStringArray(), 0, seam, content, bmap)["holster"], "", "no SECOND HOLSTER, no holster")


func test_the_pick_is_a_move_that_stays_and_is_saved() -> void:
	var hs: Array = _holster_session()
	var gs: BCampaignSession = hs[0]
	var op: BOperativeState = hs[1]
	gs.c.screen = BCampaignState.SCREEN_MAP
	assert_ne(gs.fw_holster_why("77:NOT_A_CARD"), "", "a card outside the deck is refused")
	assert_ne(gs.fw_holster_why("99:SPIKE"), "", "no such operative")
	var r: Dictionary = gs.move("%s:77:SPIKE" % BCampaignSession.FW_HOLSTER_MOVE)
	assert_true(bool(r["ok"]), str(r))
	assert_eq(op.fw_holster, "SPIKE")
	assert_true(gs.inputs.has("fwholster:77:SPIKE"), "it is an input of the campaign")
	assert_eq(String(op.digest()["fw_holster"]), "SPIKE", "the operative's digest carries it")
	assert_eq(BOperativeState.from_digest(JSON.parse_string(JSON.stringify(op.digest()))).fw_holster, "SPIKE", "and reads it back")
	assert_eq(op.copy().fw_holster, "SPIKE")
	var plain: BOperativeState = Adapter.op_with("GUNNER", "CQB", [])
	assert_false(plain.digest().has("fw_holster"), "an operative that never picked writes no key")
	var bare: Array = _holster_session()
	((bare[1] as BOperativeState).wheel["seg"] as Array)[1] = ""  # build_op holds SECOND HOLSTER in cell 1
	assert_ne((bare[0] as BCampaignSession).fw_holster_why("77:SPIKE"), "", "without SECOND HOLSTER on the wheel: refused")
	gs.c.w2 = 0
	assert_ne(gs.fw_holster_why("77:SPIKE"), "", "wheel2 off: refused")


# --- G8: the 14 uniques offered, taken, GLITCH --------------------------------------------------------------------------------------------

func test_the_street_unique_offer_covers_the_fourteen_and_never_offers_glitch() -> void:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var offered: Dictionary = {}
	var wide: TakeoverContent = K.with_levers({"uniqueOffer": 14})  # the roll's own list, uncut: every unique is on it
	for sd in range(1, 120):
		var c: BCampaignState = BCampaignState.from_snapshot(snap)
		c.seed = sd
		c.uq_force = true
		for cls in ["FIXER", "GUNNER", "HACKER", "SAPPER"]:  # the roll ranks the runner's class first: every class
			var runner: BOperativeState = BOperativeState.from_digest({"id": 90, "cs": "T", "cls": cls, "lv": 1, "deck": []})
			c.uq_sites = PackedStringArray()
			c.uq_force = true
			var r: Dictionary = RewardRules.unique_roll(c, runner, "site", wide)
			assert_false(r.is_empty(), "a forced unique roll offers")
			for k in r["opts"]:
				offered[String(k)] = true
			c.uq_sites = PackedStringArray()
			c.uq_force = true
			for k in RewardRules.unique_roll(c, runner, "site", K)["opts"]:  # the shipped cut of three
				assert_true(content.perks.has(String(k)) and (content.perks[String(k)] as FwPerkData).kind == "UNIQUE", "%s is one of the 14" % k)
	var rows: Array = []
	for id in content.perks.keys():
		if (content.perks[id] as FwPerkData).kind == "UNIQUE":
			rows.append(id)
	assert_eq(rows.size(), 14)
	for id in rows:
		assert_true(K.card(id) != null and K.card(id).unique, "unique %s is a campaign card" % id)
		assert_true(offered.has(id), "%s is on the existing unique roll's list" % id)
	for k in offered.keys():
		assert_true(rows.has(k), "%s is one of the 14" % k)
	assert_false(offered.has("GLITCH"), "GLITCH is never offered")
	assert_eq(content.cards["GLITCH"].rarity, FwCardData.RARITY_DEAD)


func test_a_taken_unique_reaches_the_four_wedge_deck_with_its_glitch() -> void:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	for pair in [["U_BLOCK", true], ["U_ECHO", false]]:
		var uid: String = pair[0]
		var c: BCampaignState = BCampaignState.from_snapshot(snap)
		var ss := StreetSession.make(c, K)
		ss.netrun_fight = FwSeamConfigData.FIGHT_FOUR_WEDGE
		var d := StreetState.new()
		d.d_st = int(snap["district"]["st"])
		d.d_seed = int(snap["district"]["seed"])
		d.name = String(snap["district"]["name"])
		ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
		var op: BOperativeState = ss.runner()
		var o := StreetOfferState.new()
		o.kind = StreetOfferState.K_REWARD
		o.for_op = op.id
		o.for_cs = op.cs
		o.for_cls = op.cls
		o.card_taken = true
		o.uq = {"opts": [uid], "chance": 100, "roll": 0, "idx": 1, "done": false}
		c.offer = o
		c.screen = BCampaignState.SCREEN_REWARD
		var before: int = op.deck.size()
		var r: Dictionary = ss.move("uniq:%s" % uid)
		assert_true(bool(r["ok"]), str(r))
		assert_gt(op.deck.size(), before, "the unique joins the deck")
		assert_eq(c.uq_found, uid)
		var lo: Dictionary = FwStreetAdapter.loadout(op, PackedStringArray(), 0, seam, content, FwCampaignMapData.shipped(), c.seed)
		var row: FwPerkData = content.perks[uid]
		assert_eq(Array(lo["uniques"]), [uid])
		assert_true((lo["adds"] as Array).has(row.card), "%s: its card is in the fight deck" % uid)
		assert_eq((lo["adds"] as Array).has("GLITCH"), bool(pair[1]), "%s: GLITCH only where the row adds it" % uid)
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), op, 30, 30, 5, PackedStringArray(), seam, content, 0, null, c.seed)
		var deck: Array = Array(a.state.hand) + Array(a.state.draw_pile)
		assert_true(deck.has(row.card), "the fight deck holds %s" % row.card)
		assert_eq(deck.has("GLITCH"), bool(pair[1]))
