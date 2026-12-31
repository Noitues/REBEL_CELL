extends GutTest
## FWB13 (B5c): the 14 uniques as cards (ENGINE_ORDER H) and the majors QUICK DRAW / RESONANCE / LONG SHOT. The 74 golden fights (the last 14
## hold one unique each) replay in test_fwb1_golden; here: the deck costs at the fight's start, the digest shows `UQ_<card>`, a unique's line
## matters in its own golden fight (the card's power removed after it is played changes the board), GLITCH is inert, the forecast equals the
## real SEND IT with a unique in play, a seeded replay is the same twice, and the street seam: a unique in the operative's deck brings its
## card and GLITCH (adds_card), implants keep their acquisition order (DEAD AIR switches off the earliest).

const GOLDEN := "res://tools/proto_web/export_fourwedge/golden/"
const AdapterTest := preload("res://tests/unit/test_fwb12_adapter.gd")
const LINE_OFF_EXEMPT: Array[String] = ["MASTERKEY"]

var _content: FwContent = null


func before_all() -> void:
	_content = FwContent.shared()


func _starter() -> PackedStringArray:
	return PackedStringArray(["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"])


func _with(extra: Array, mode: String = "", opt: Dictionary = {}) -> FwState:
	var deck: PackedStringArray = _starter()
	deck.append_array(PackedStringArray(extra))
	return FwFight.new_fight(_content, "intake", 3, "virus", deck, mode, -1, opt)


func _unique_fights() -> Array:
	var out: Array = []
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + "index.json"))
	for row in index["fights"]:
		if row.get("unique_proven") != null and String(row["unique_proven"]) != "":
			var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN + String(row["file"])))
			f["card"] = String(row["unique_proven"])
			f["file"] = row["file"]
			out.append(f)
	return out


## Replays a golden fight's moves; `line_off` = the unique's power is removed the moment it is played (its cost stays). Returns the end
## board + turn + outcome and whether every forecast equalled its SEND IT.
func _run(f: Dictionary, line_off: bool) -> Dictionary:
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(_content, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]), -1,
		{"perks": f["perks"], "holster": String(f.get("holster", "")), "en_bonus": int(f.get("en_bonus", 0))})
	var forecast_ok: bool = true
	var trail: Array = []
	for step in f["steps"]:
		if s.outcome != "":
			break
		if step.has("play"):
			var played: String = String(s.hand[int(step["play"][0])]) if int(step["play"][0]) < s.hand.size() else ""
			FwPlay.play(s, _content, int(step["play"][0]), int(step["play"][1]))
			if line_off and played == String(f["card"]):
				s.powers.erase(played)
		else:
			var fc: Dictionary = FwResolver.forecast(s, _content)
			var r: Dictionary = FwResolver.end_turn(s, _content)
			if JSON.stringify(fc["board"]) != JSON.stringify(r["board"]) or JSON.stringify(fc["events"]) != JSON.stringify(r["events"]):
				forecast_ok = false
		trail.append([FwFight.board_of(s), s.energy, s.rng.state, s.integrity, FwPerks.kv(s.tk), FwPerks.kv(s.fk)])
	return {"end": JSON.stringify(trail), "digest": JSON.stringify(FwFight.digest(s)),
		"forecast_ok": forecast_ok}


func test_the_fourteen_uniques_are_cards_with_rows() -> void:
	var rows: int = 0
	for p in _content.perks.values():
		var row: FwPerkData = p as FwPerkData
		if row.kind != "UNIQUE":
			continue
		rows += 1
		var card: FwCardData = _content.cards[row.card]
		assert_eq(card.rarity, "Q", "%s is a unique card" % row.card)
		assert_true(["deck", "play"].has(row.cost_when))
	assert_eq(rows, 14)
	assert_eq((_content.cards["GLITCH"] as FwCardData).rarity, "J", "the dead card")
	assert_eq(_content.cards.size(), 87)


func test_a_unique_in_the_deck_shows_in_the_perk_field_of_the_digest() -> void:
	var s: FwState = _with(["ECHO", "KWALL"])
	var held: Array = FwFight.digest(s)[19]
	assert_eq(held, ["UQ_ECHO", "UQ_KWALL"])
	assert_false(FwFight.digest(_with([]))[19].has("UQ_ECHO"))
	var g: FwState = _with(["GLITCH"])
	assert_true(g.pk.is_empty(), "GLITCH is not a unique")


func test_deck_costs_change_how_the_fight_starts() -> void:
	var base: FwState = _with([])
	var echo: FwState = _with(["ECHO"])
	var strike: FwState = _with(["FIRSTSTRIKE"])
	var both: FwState = _with(["ECHO", "FIRSTSTRIKE"])
	for pair in [[base, 0], [echo, 2], [strike, 1], [both, 3]]:
		for w in (pair[0] as FwState).wedges:
			if w.o == "P":
				assert_eq(w.hp, _content.cfg.p_hp - int(pair[1]), "your wedges start lower")
				assert_eq(w.max_hp, _content.cfg.p_hp, "max health is unchanged")
	assert_true(strike.hand.has("FIRSTSTRIKE"), "FIRST STRIKE starts in your opening hand")
	var fire: FwState = _with(["WILDFIRE"])
	for i in range(base.wedges.size()):
		if base.wedges[i].o == "C":
			assert_eq(fire.wedges[i].hp, base.wedges[i].hp + _content.cfg.corp_hp, "every corp wedge has more health")
			assert_eq(fire.wedges[i].max_hp, fire.wedges[i].hp)
	var brand: FwState = _with(["BRAND"])
	for w in brand.wedges:
		assert_eq(int(w.st["WEAKENED"]), _content.cfg.brand_weak if w.o == "P" else 0, "your wedges are WEAKENED on turn 1")


func test_dead_air_switches_off_the_first_implant_in_the_list() -> void:
	var perks: Array = ["HEAD", "I_TRACKER", "I_OVERCHARGE"]
	var plain: FwState = _with([], "", {"perks": perks})
	assert_eq(plain.pk.keys(), ["HEAD", "I_TRACKER", "I_OVERCHARGE"])
	var off: FwState = _with(["DEADAIR"], "", {"perks": perks})
	assert_false(off.pk.has("I_TRACKER"), "the first implant is off")
	assert_true(off.pk.has("I_OVERCHARGE") and off.pk.has("HEAD") and off.pk.has("UQ_DEADAIR"))
	var swapped: FwState = _with(["DEADAIR"], "", {"perks": ["HEAD", "I_OVERCHARGE", "I_TRACKER"]})
	assert_false(swapped.pk.has("I_OVERCHARGE"), "the order of the list decides which one")
	assert_true(swapped.pk.has("I_TRACKER"))


func test_glitch_pays_its_cost_and_does_nothing_else() -> void:
	var s: FwState = _with(["GLITCH"])
	s.hand.clear()
	s.hand.append("GLITCH")
	s.hand.append("AMP")
	var before: String = JSON.stringify(FwFight.board_of(s))
	var e0: int = s.energy
	assert_true(FwPlay.play(s, _content, 0, -1))
	assert_eq(s.energy, e0 - 1, "costs 1")
	assert_eq(JSON.stringify(FwFight.board_of(s)), before, "the board is untouched")
	assert_eq(s.discard_pile, ["GLITCH"], "goes to the discard pile")
	assert_true(s.powers.is_empty())


func test_first_strike_pays_energy_now_and_less_every_turn_after() -> void:
	var s: FwState = _with(["FIRSTSTRIKE"])
	var e0: int = s.energy
	assert_true(FwPlay.play(s, _content, s.hand.find("FIRSTSTRIKE"), -1))
	assert_eq(s.energy, e0 - 1 + _content.cfg.first_strike)
	FwResolver.end_turn(s, _content)
	assert_eq(s.energy, _content.cfg.energy - _content.cfg.first_strike_cut, "the next turn has less energy")


func test_a_play_cost_weakens_your_weakest_wedge_but_never_below_one() -> void:
	var s: FwState = _with(["DEADHAND"])
	var weakest: int = FwPerks.weakest(s)
	s.wedges[weakest].hp = 2
	s.hand.clear()
	s.hand.append("DEADHAND")
	assert_true(FwPlay.play(s, _content, 0, -1))
	assert_eq(s.wedges[weakest].hp, 1, "2 - 2 stops at 1")
	assert_true(s.powers.has("DEADHAND"))


func test_every_unique_line_matters_in_its_own_golden_fight() -> void:
	var fights: Array = _unique_fights()
	assert_eq(fights.size(), 14)
	var shown: int = 0
	for f in fights:
		if LINE_OFF_EXEMPT.has(String(f["card"])):
			continue
		var on: Dictionary = _run(f, false)
		var off: Dictionary = _run(f, true)
		assert_true(on["end"] != off["end"], "%s: with the line off the fight goes differently" % f["file"])
		shown += 1
	assert_eq(shown, 13)


func test_the_forecast_equals_the_real_send_it_with_a_unique_in_play() -> void:
	for f in _unique_fights():
		assert_true(bool(_run(f, false)["forecast_ok"]), "%s: forecast board and events" % f["file"])


func test_a_seeded_replay_with_a_unique_is_the_same_twice() -> void:
	for f in _unique_fights():
		assert_eq(_run(f, false)["digest"], _run(f, false)["digest"], String(f["file"]))


func test_nexus_borrows_the_neighbours_targets_and_its_cost_sits_on_the_first_corp_attack() -> void:
	var s: FwState = FwFight.new_fight(_content, "intake", 3, "fire", _starter() + PackedStringArray(["NEXUS"]), "")
	var corp_first: int = FwResolver.first_atk(s, _content)
	assert_gte(corp_first, 0)
	var plain: FwState = FwFight.new_fight(_content, "intake", 3, "fire", _starter(), "")
	assert_eq(FwResolver.info(s, _content, corp_first).amp, FwResolver.info(plain, _content, corp_first).amp + _content.cfg.nexus_cost)
	for i in range(s.wedges.size()):
		if i != corp_first and s.wedges[i].o == "C" and s.wedges[i].t == "ATTACK":
			assert_eq(FwResolver.info(s, _content, i).amp, FwResolver.info(plain, _content, i).amp, "only the first one")
	s.powers["NEXUS"] = 1
	for i in range(s.wedges.size()):
		if s.wedges[i].o == "P":
			var inf: FwActInfo = FwResolver.info(s, _content, i)
			var flat: FwActInfo = FwResolver.info(s, _content, i, true)
			assert_true(flat.nx.is_empty(), "flat = no borrowed targets")
			for j in inf.nx:
				assert_eq(s.wedges[j].o, "C", "borrowed targets are corp wedges")
				assert_false(FwResolver.act_targets(s, _content, i, flat).has(j), "and ones the wedge did not reach itself")


# --- the street seam -------------------------------------------------------------------------------------------------------------------------

func _op_with_deck(unique_ids: Array) -> BOperativeState:
	var o: BOperativeState = AdapterTest.build_op()
	var uid: int = 100
	for k in unique_ids:
		o.deck.append(TakeoverCardState.make(uid, String(k), 0))
		uid += 1
	return o


func test_a_unique_in_the_operatives_deck_brings_its_card_and_its_glitch() -> void:
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	var bmap: FwCampaignMapData = FwCampaignMapData.shipped()
	var lo: Dictionary = FwStreetAdapter.loadout(_op_with_deck(["U_BLOCK", "U_PLAGUE", "U_ECHO"]), PackedStringArray(), 0, seam, _content, bmap)
	assert_eq(Array(lo["uniques"]), ["U_BLOCK", "U_ECHO", "U_PLAGUE"], "sorted ids")
	var adds: Array = lo["adds"]
	assert_eq(adds.count("GLITCH"), 2, "KINETIC WALL and PLAGUE HEART each add a GLITCH; ECHO CHAMBER none")
	for card in ["KWALL", "ECHO", "PLAGUEHEART"]:
		assert_true(adds.has(card), "%s joins the fight deck" % card)
	var a: FwStreetAdapter = FwStreetAdapter.start(_node(), _op_with_deck(["U_BLOCK"]), 30, 30, 9, PackedStringArray(), seam, _content)
	var deck: Array = Array(a.state.hand) + Array(a.state.draw_pile)
	assert_true(deck.has("KWALL") and deck.has("GLITCH"), "the fight's deck holds the unique and the junk")
	assert_true(a.state.pk.has("UQ_KWALL"), "its deck cost is on")
	assert_eq(Array(a.result()["fw"]["uniques"]), ["U_BLOCK"])
	var none: Dictionary = FwStreetAdapter.loadout(AdapterTest.build_op(), PackedStringArray(), 0, seam, _content, bmap)
	assert_true((none["uniques"] as Array).is_empty())
	assert_false((none["adds"] as Array).has("GLITCH"))


func _node() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = StreetNodeState.T_FIGHT
	n.arch = "intake"
	return n


func test_implants_keep_the_order_the_cell_took_them_and_dead_air_hits_the_first() -> void:
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	var bmap: FwCampaignMapData = FwCampaignMapData.shipped()
	var op: BOperativeState = _op_with_deck(["U_DISABLE"])
	var order_a: PackedStringArray = PackedStringArray(["TRACKER", "OVERCHARGE"])
	var order_b: PackedStringArray = PackedStringArray(["OVERCHARGE", "TRACKER"])
	var la: Dictionary = FwStreetAdapter.loadout(op, order_a, 0, seam, _content, bmap)
	var lb: Dictionary = FwStreetAdapter.loadout(op, order_b, 0, seam, _content, bmap)
	var implants_a: Array = (la["perks"] as Array).filter(func(p: Variant) -> bool: return String(p).begins_with("I_"))
	var implants_b: Array = (lb["perks"] as Array).filter(func(p: Variant) -> bool: return String(p).begins_with("I_"))
	assert_eq(implants_a, ["I_TRACKER", "I_OVERCHARGE"], "acquisition order, not id order")
	assert_eq(implants_b, ["I_OVERCHARGE", "I_TRACKER"])
	var fa: FwStreetAdapter = FwStreetAdapter.start(_node(), op, 30, 30, 5, order_a, seam, _content)
	var fb: FwStreetAdapter = FwStreetAdapter.start(_node(), op, 30, 30, 5, order_b, seam, _content)
	assert_false(fa.state.pk.has("I_TRACKER"), "DEAD AIR: the first implant taken is off")
	assert_true(fa.state.pk.has("I_OVERCHARGE"))
	assert_false(fb.state.pk.has("I_OVERCHARGE"))
	assert_true(fb.state.pk.has("I_TRACKER"))
	var again: FwStreetAdapter = FwStreetAdapter.start(_node(), op, 30, 30, 5, order_a, seam, _content)
	assert_eq(FwFight.digest(again.state), FwFight.digest(fa.state), "the same order and seed give the same fight")
