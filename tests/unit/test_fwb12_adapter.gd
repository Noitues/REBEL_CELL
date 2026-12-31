extends GutTest
## FWB12 (B5b): the operative's build reaches the four-wedge street fight through FwStreetAdapter.loadout. The generated table
## (FwCampaignMapData) covers every Campaign B wheel2 sticker and implant; FIGHT rows -> perks (each once, a second copy = STACK),
## CROSS-TRAINED -> a deck card, DEEP WELL -> en_bonus (the banked energy), SECOND HOLSTER -> the signature card; the rest is in
## `unhooked` by its state. The signature names the family (fallback: the class default before level 2). Credits: the fight's own
## `cred` goes out in result(). Preview == result (SEND IT through the adapter = the core on a copy) and a seeded replay matches.

const StreetRun := preload("res://tests/integration/test_fwb9_street_run.gd")
const BANKED := 2

var seam: FwSeamConfigData = null
var content: FwContent = null
var bmap: FwCampaignMapData = null


func before_all() -> void:
	seam = FwSeamConfigData.shipped()
	content = FwContent.shared()
	bmap = FwCampaignMapData.shipped()


func _node(arch: String = "intake") -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = StreetNodeState.T_FIGHT
	n.arch = arch
	return n


## An operative of class `cls` on a wheel2 wheel with signature `core` and the stickers `seg` (cells 0-2 majors, 3-8 minors).
static func op_with(cls: String, core: String, seg: Array) -> BOperativeState:
	var o := BOperativeState.new()
	o.id = 1
	o.cls = cls
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in range(seg.size()):
		(w["seg"] as Array)[i] = seg[i]
	o.wheel = w
	o.tal = PackedStringArray(seg.filter(func(x: Variant) -> bool: return String(x) != ""))
	return o


## The build the flow test also uses: a signature, three majors (one FIGHT, SECOND HOLSTER, one CROSS-TRAINED), minors (one twice).
static func build_op() -> BOperativeState:
	return op_with("HACKER", "SWARMTAC", ["HEAD", "HOLSTER", "CT_CQB", "W_TILL", "SHOT", "SHOT", "", "", ""])


const IMPS: Array = ["TRACKER", "DEEPWELL", "PLATED", "DEADMAN", "REGULATOR", "NO_SUCH_IMPLANT"]


func test_the_generated_table_covers_every_campaign_talent_and_implant() -> void:
	assert_not_null(bmap)
	assert_eq(bmap.check(content), PackedStringArray(), "every table entry is a perk row")
	var w2: Dictionary = BTalentWheelConfigData.shipped().w2_talents
	for t in w2.keys():
		assert_true(bmap.talents.has(t), "wheel2 sticker %s is in the table" % t)
	assert_eq(bmap.talents.size(), w2.size())
	assert_eq(bmap.implants.size(), 63, "the 54 Campaign B implants and the 9 fw_only ones (FWB34)")
	assert_eq(bmap.implants["OVERSEER"], "I_OVERSEER", "the implant OVERSEER is not the signature OVERSEER")
	assert_eq(bmap.talents["OVERSEER"], "OVERSEER")


func test_loadout_splits_fight_input_and_unhooked() -> void:
	var lo: Dictionary = FwStreetAdapter.loadout(build_op(), PackedStringArray(IMPS), BANKED, seam, content, bmap)
	assert_eq(lo["signature"], "SWARMTAC")
	assert_eq(lo["family"], "mark")
	assert_false(lo.has("fallback"), "FWB14 (G2): there is no class fallback")
	assert_eq(Array(lo["perks"]), ["HEAD", "HOLSTER", "SHOT", "W_TILL", "I_TRACKER", "I_PLATED", "I_DEADMAN"], "FIGHT rows, talents then implants, each once")
	assert_eq(Array(lo["adds"]), ["BLAST"], "CROSS-TRAINED (CQB) adds the BLAST card")
	assert_eq(int(lo["en_bonus"]), BANKED, "DEEP WELL hands the banked energy to the fight")
	assert_eq(lo["holster"], "MARK", "SECOND HOLSTER holds the family signature card")
	var u: Dictionary = lo["unhooked"]
	assert_eq(u.get(FwStreetAdapter.WHY_STACK), ["talent:SHOT"], "a second EXTRA MAG is listed, not dropped")
	assert_false(u.has("NOT_BUILT") or u.has("WAIT"), "FWB28: DEAD MAN'S SWITCH and PLATED CHASSIS are fight rules")
	assert_eq(u.get("DROP"), ["implant:REGULATOR"])
	assert_eq(u.get(FwStreetAdapter.WHY_NO_ROW), ["implant:NO_SUCH_IMPLANT"])
	# Every owned talent and implant is accounted for exactly once: a perk, an input, or an unhooked reason.
	var n: int = (lo["perks"] as Array).size() + (lo["adds"] as Array).size() + 1  # + DEEP WELL
	for k in u.keys():
		n += (u[k] as Array).size()
	assert_eq(n, 6 + IMPS.size(), "6 stickers + %d implants, none double-counted or dropped" % IMPS.size())


func test_seam_talents_stay_unhooked_and_quick_draw_is_a_fight_rule_since_v21() -> void:
	var lo: Dictionary = FwStreetAdapter.loadout(op_with("FIXER", "W_FOREMAN", ["PACK", "QUICK", "EXEC", "", "", "", "", "", ""]),
		PackedStringArray(), 0, seam, content, bmap)
	assert_eq(Array(lo["perks"]), ["EXEC", "QUICK"], "v21: QUICK DRAW is a FIGHT row now")
	assert_eq(lo["unhooked"].get("SEAM"), ["talent:PACK"])
	assert_false(lo["unhooked"].has("NEEDS_LINE"), "no talent is left without a line")
	assert_eq(lo["holster"], "", "no SECOND HOLSTER, no holster card")
	assert_eq(int(lo["en_bonus"]), 0, "no DEEP WELL, no bonus")


func test_every_signature_names_its_family_and_card() -> void:
	var n: int = 0
	for id in content.perks.keys():
		var row: FwPerkData = content.perks[id]
		if row.kind != "SIGNATURE":
			continue
		n += 1
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), op_with("GUNNER", row.proto_id, []), 30, 30, 77, PackedStringArray(),
			seam, content)
		assert_eq(a.family, row.family, "signature %s -> family %s" % [row.proto_id, row.family])
		assert_eq(seam.family(row.family).signature, row.card, "the family's signature card is the signature's card")
		var deck: Array = Array(a.state.hand) + Array(a.state.draw_pile)
		assert_true(deck.has(row.card), "%s's deck holds %s" % [row.proto_id, row.card])
		assert_false(a.build.has("fallback"))
	assert_eq(n, 12, "the 12 signatures")


func test_an_operative_with_no_signature_gets_the_drafted_one_not_a_class_default() -> void:
	for o in [op_with("SAPPER", "", ["", "", "", "W_EDGE", "", "", "", "", ""]), BOperativeState.new()]:
		(o as BOperativeState).cls = "SAPPER"
		(o as BOperativeState).cs = "Ash"
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), o, 30, 30, 77, PackedStringArray(), seam, content, 0, null, 41)
		var want: String = FwSignatureDraft.pick(41, "Ash", "SAPPER")
		assert_eq(a.build["signature"], want, "the same seeded rule as the draft")
		assert_eq(a.family, (content.perks[want] as FwPerkData).family)
		assert_false(a.result()["fw"].has("fallback"), "the record has no fallback field")


func test_start_holds_the_perks_inputs_and_deck() -> void:
	var a: FwStreetAdapter = FwStreetAdapter.start(_node(), build_op(), 30, 30, 4242, PackedStringArray(IMPS), seam, content, BANKED)
	var held: Array = FwFight.digest(a.state)[19]
	assert_eq(held, ["HEAD", "HOLSTER", "I_DEADMAN", "I_PLATED", "I_TRACKER", "SHOT", "W_TILL"], "the fight digest shows the perks held")
	assert_true(Array(a.state.hand).has("MARK"), "SECOND HOLSTER put the signature card in the opening hand")
	var deck: Array = Array(a.state.hand) + Array(a.state.draw_pile)
	assert_true(deck.has("BLAST"), "the CROSS-TRAINED card is in the deck")
	assert_eq(deck.size(), seam.starter_deck.size() + 2, "starter + signature + one cross-trained card")
	var b: FwStreetAdapter = FwStreetAdapter.start(_node(), build_op(), 30, 30, 4242, PackedStringArray(IMPS), seam, content, 0)
	assert_eq(a.state.energy - b.state.energy, BANKED, "the banked energy is the only difference DEEP WELL makes")
	var r: Dictionary = a.result()["fw"]
	assert_eq(r["perks"], ["HEAD", "HOLSTER", "SHOT", "W_TILL", "I_TRACKER", "I_PLATED", "I_DEADMAN"], "the record lists the perks")
	assert_eq(r["unhooked"], a.unhooked)


func test_send_it_through_the_adapter_is_the_core_and_replays() -> void:
	var a: FwStreetAdapter = FwStreetAdapter.start(_node("purge"), build_op(), 30, 30, 9, PackedStringArray(IMPS), seam, content, BANKED)
	var b: FwStreetAdapter = FwStreetAdapter.start(_node("purge"), build_op(), 30, 30, 9, PackedStringArray(IMPS), seam, content, BANKED)
	var guard: int = 0
	while not a.is_over() and guard < 60:
		guard += 1
		var m: String = StreetRun.greedy_move(a)
		var preview: FwState = a.state.copy()
		if m == FwStreetAdapter.MOVE_SEND:
			FwResolver.end_turn(preview, content)
		assert_true(a.move(m), m)
		assert_true(b.move(m), m)
		if m == FwStreetAdapter.MOVE_SEND:
			assert_eq(FwFight.digest(a.state), FwFight.digest(preview), "SEND IT == its preview on a copy (with perks)")
	assert_true(a.is_over(), "the fight ends")
	assert_eq(FwFight.digest(a.state), FwFight.digest(b.state), "the same inputs replay to the same fight")


func test_the_fight_credits_go_out_once_in_result() -> void:
	var paid: int = 0
	for sd in [1, 2, 3, 4, 5, 6]:
		var a: FwStreetAdapter = FwStreetAdapter.start(_node(), build_op(), 30, 30, sd, PackedStringArray(IMPS), seam, content)
		var guard: int = 0
		while not a.is_over() and guard < 60:
			guard += 1
			a.move(StreetRun.greedy_move(a))
		var r: Dictionary = a.result()
		assert_eq(int(r["cred"]), a.state.cred, "result cred = the fight's s.cred")
		assert_eq(int(r["fw"]["cred"]), a.state.cred)
		assert_eq(int(r["g1cr"]), 0, "no Takeover-side fight credits")
		if r["outcome"] == FwStreetAdapter.WON:
			assert_gte(a.state.cred, 1, "TILL pays on a win")
			paid += a.state.cred
	assert_gt(paid, 0, "a won fight paid HEADHUNTER / TILL")
	var plain: FwStreetAdapter = FwStreetAdapter.start(_node(), op_with("HACKER", "SWARMTAC", []), 30, 30, 1, PackedStringArray(), seam,
		content)
	assert_eq(int(plain.result()["cred"]), 0, "no perks, no credits")
