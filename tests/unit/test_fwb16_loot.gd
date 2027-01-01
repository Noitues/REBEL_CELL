extends GutTest
## FWB16 (designer 2026-12-08, G1 / G1b / G1c / G6 C, OVERNIGHT defaults): (1) elite and rack nodes take their enemy from the wheel table and
## are harder through the fight's integrity input only; (2) a won four-wedge street fight pays its card offer from its enemy's loot table
## (rarity first from the percent breakdown, then a weighted card; fallback; seeded; elites also offer implants); (3) a talent the operative
## holds is never offered again; (4) U_DEAD and U_KEY rank with their class mates.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"

var seam: FwSeamConfigData = null
var content: FwContent = null
var loot: FwLootConfigData = null


func before_all() -> void:
	seam = FwSeamConfigData.shipped()
	content = FwContent.shared()
	loot = FwLootConfigData.shipped()


func _node(type: String, arch: String = "purge") -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 3
	n.type = type
	n.arch = arch
	return n


func _op() -> BOperativeState:
	var o := BOperativeState.new()
	o.id = 1
	o.cs = "T-1"
	o.cls = "SAPPER"
	return o


func _rarities(offer: PackedStringArray) -> Array:
	var out: Array = []
	for k in offer:
		out.append((content.cards[k] as FwCardData).rarity)
	return out


# --- G1 A: elites ---------------------------------------------------------------------------------------------------------------------

## FWB22 (engine v23, designer 2026-12-09): the elite set is the export's `elites` list (six enemies, from the importer); elite and rack nodes
## pick from it on a seeded stream, the wheel table holds none.
func test_elite_and_rack_nodes_draw_their_enemy_from_the_elite_table() -> void:
	var elites: PackedStringArray = content.cfg.elites
	assert_eq(elites.size(), 6, "the export's six elites")
	for e in ["warden", "contra", "scar", "crash", "sedate", "lifesup"]:
		assert_true(elites.has(e), e)
	for arch in seam.enemy_by_arch.keys():
		for seed_v in [1, 2, 3, 77]:
			assert_true(elites.has(FwStreetAdapter.enemy_for(_node(StreetNodeState.T_ELITE, arch), seam, seed_v, elites)), "%s: elite from the table" % arch)
			assert_true(elites.has(FwStreetAdapter.enemy_for(_node(StreetNodeState.T_RACK, arch), seam, seed_v, elites)), "%s: rack too" % arch)
			assert_false(elites.has(FwStreetAdapter.enemy_for(_node(StreetNodeState.T_FIGHT, arch), seam, seed_v, elites)), "%s: a normal node never draws an elite" % arch)
	assert_false(elites.has(seam.enemy_default))
	assert_true(seam.check(content).is_empty(), ",".join(seam.check(content)))


func test_the_elite_pick_covers_all_six_over_the_seeds_and_repeats() -> void:
	var elites: PackedStringArray = content.cfg.elites
	var seen: Dictionary = {}
	for seed_v in range(1, 121):
		var pick: String = FwStreetAdapter.enemy_for(_node(StreetNodeState.T_ELITE, "swarm"), seam, seed_v, elites)
		assert_eq(FwStreetAdapter.enemy_for(_node(StreetNodeState.T_ELITE, "swarm"), seam, seed_v, elites), pick, "the same seed, the same enemy")
		seen[pick] = true
	assert_eq(seen.size(), 6, "all six elites come up: %s" % [seen.keys()])


func test_a_wheel_table_that_names_an_elite_fails_the_check() -> void:
	var bad: FwSeamConfigData = seam.duplicate(true)
	bad.enemy_default = "contra"
	assert_true(",".join(bad.check(content)).contains("elite"))


func test_the_elite_levers_default_off_and_reach_the_fight_inputs() -> void:
	assert_eq(seam.elite_integrity_malus, 0)
	assert_eq(seam.elite_corp_hp_bonus, 0)
	assert_eq(seam.elite_enrage_shift, 0)
	var hard: FwSeamConfigData = seam.duplicate(true)
	hard.elite_corp_hp_bonus = 2
	hard.elite_enrage_shift = 3
	var plain: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_FIGHT), _op(), 30, 30, 9, PackedStringArray(), hard, content)
	var elite: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_ELITE), _op(), 30, 30, 9, PackedStringArray(), hard, content)
	assert_eq(plain.state.corp_hp_bonus, 0)
	assert_eq(plain.state.enrage_shift, 0)
	assert_eq(elite.state.corp_hp_bonus, 2)
	assert_eq(elite.state.enrage_shift, 3)
	for w in elite.state.wedges:
		if w.o == FwFight.OWNER_CORP:
			assert_eq(w.hp, w.max_hp, "full health")
	var base: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_ELITE), _op(), 30, 30, 9, PackedStringArray(), seam, content)
	assert_eq(base.enemy_id, elite.enemy_id)
	var more: bool = false
	for k in range(base.state.wedges.size()):
		if base.state.wedges[k].o == FwFight.OWNER_CORP:
			assert_eq(elite.state.wedges[k].hp, base.state.wedges[k].hp + 2, "corp wedge health + bonus")
			more = true
	assert_true(more)


func test_the_elite_lever_reaches_the_fight_input_and_costs_no_run_health() -> void:
	var plain: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_FIGHT), _op(), 30, 30, 9, PackedStringArray(), seam, content)
	var elite: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_ELITE), _op(), 30, 30, 9, PackedStringArray(), seam, content)
	var rack: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_RACK), _op(), 30, 30, 9, PackedStringArray(), seam, content)
	assert_eq(plain.state.integrity, seam.integrity_scale)
	assert_eq(elite.state.integrity, seam.integrity_scale - seam.elite_integrity_malus, "the elite starts on less integrity (malus 0 now)")
	assert_eq(rack.state.integrity, elite.state.integrity, "a rack is an elite")
	assert_eq(elite.enemy_id, "warden", "the elite table")
	assert_eq(int(elite.result()["rhp"]), 30, "an untouched elite fight keeps the run health")
	elite.state.integrity -= 2  # two integrity lost in the fight cost what they cost in a plain fight
	plain.state.integrity -= 2
	assert_eq(int(elite.result()["rhp"]), int(plain.result()["rhp"]), "the same loss costs the same health")
	seam = seam.duplicate(true)
	seam.elite_integrity_malus = 3  # the lever still works when it is set
	assert_eq(FwStreetAdapter.start(_node(StreetNodeState.T_ELITE), _op(), 30, 30, 9, PackedStringArray(), seam, content).state.integrity, seam.integrity_scale - 3)
	var low: FwStreetAdapter = FwStreetAdapter.start(_node(StreetNodeState.T_ELITE), _op(), 1, 30, 9, PackedStringArray(), seam, content)
	assert_eq(low.state.integrity, 1, "never below 1 while alive")
	assert_eq(int(low.result()["rhp"]), 1)
	var bad: FwSeamConfigData = seam.duplicate(true)
	bad.elite_integrity_malus = bad.integrity_scale
	assert_true(",".join(bad.check(content)).contains("elite_integrity_malus"), "a malus that would kill is refused")


# --- G1b / G1c: loot --------------------------------------------------------------------------------------------------------------------

func test_the_rarity_draw_follows_the_breakdown() -> void:
	var bd: Dictionary = {"C": 60, "U": 30, "R": 10}
	assert_eq(FwLoot.rarity_of(bd, 0.0), "C")
	assert_eq(FwLoot.rarity_of(bd, 0.5999), "C")
	assert_eq(FwLoot.rarity_of(bd, 0.60), "U")
	assert_eq(FwLoot.rarity_of(bd, 0.8999), "U")
	assert_eq(FwLoot.rarity_of(bd, 0.90), "R")
	assert_eq(FwLoot.rarity_of(bd, 0.9999), "R")


func test_loot_odds_hold_within_the_stream_for_normal_and_elite_fights() -> void:
	for elite in [false, true]:
		var rng: ProtoRng = ProtoRng.from_state(4242 + (1 if elite else 0))
		var cnt: Dictionary = {"C": 0, "U": 0, "R": 0}
		var n: int = 1500
		for i in n:
			for r in _rarities(FwLoot.roll_offer(rng, loot, content, "purge", elite)):
				cnt[r] += 1
		var bd: Dictionary = loot.breakdown(elite)
		for r in ["C", "U", "R"]:
			var share: float = 100.0 * float(cnt[r]) / float(n * loot.offer_n)
			assert_almost_eq(share, float(bd[r]), 3.0, "%s %s share %.1f vs %d" % ["elite" if elite else "normal", r, share, int(bd[r])])
	assert_eq(loot.breakdown(false), {"C": 60, "U": 30, "R": 10})
	assert_eq(loot.breakdown(true), {"C": 30, "U": 45, "R": 25})


func test_a_loot_offer_is_distinct_offerable_and_replays_by_seed() -> void:
	var pool: Array = loot.pool(content)
	for i in 60:
		var a: PackedStringArray = FwLoot.roll_offer(ProtoRng.from_state(100 + i), loot, content, "intake", i % 2 == 0)
		assert_eq(a, FwLoot.roll_offer(ProtoRng.from_state(100 + i), loot, content, "intake", i % 2 == 0), "same stream state, same offer")
		assert_eq(a.size(), loot.offer_n)
		var seen: Dictionary = {}
		for k in a:
			assert_false(seen.has(k), "no card twice in one offer")
			seen[k] = true
			assert_true(pool.has(k), "%s is offerable" % k)
			var d: FwCardData = content.cards[k]
			assert_true(["C", "U", "R"].has(d.rarity), "%s: never GLITCH (J) or a unique (Q)" % k)
			assert_false(d.is_status, "%s: a status is no reward" % k)
	assert_false(pool.has("GLITCH"))
	assert_false(pool.has("KWALL"))


func test_the_enemy_row_sets_the_weights_and_a_missing_rarity_falls_back() -> void:
	var cfg: FwLootConfigData = loot.duplicate(true)
	# the table of "strike" pays two commons only: elite odds ask for U / R first, every slot falls down to C, and the offer ends with the table
	var only: Dictionary = {}
	for k in cfg.pool(content):
		only[k] = 0
	only["AMP"] = 5
	only["SPIKE"] = 1
	cfg.tables["strike"] = only
	var hits: Dictionary = {"AMP": 0, "SPIKE": 0}
	for i in 400:
		var a: PackedStringArray = FwLoot.roll_offer(ProtoRng.from_state(7 + i), cfg, content, "strike", true)
		assert_eq(a.size(), 2, "two cards left on the table: the offer is as long as the table")
		for k in a:
			assert_true(k == "AMP" or k == "SPIKE", k)
		hits[a[0]] = int(hits[a[0]]) + 1
	assert_gt(int(hits["AMP"]), int(hits["SPIKE"]) * 2, "the weight 5 card leads the weight 1 card: %s" % str(hits))
	assert_eq(FwLoot.roll_offer(ProtoRng.from_state(3), cfg, content, "purge", false).size(), cfg.offer_n, "another enemy keeps the default pool")
	# a table with no rare falls to the next lower rarity (the same draw): a rare-only breakdown still pays a full offer
	var rares: FwLootConfigData = loot.duplicate(true)
	rares.rarity_elite = {"C": 0, "U": 0, "R": 100}
	var row: Dictionary = {}
	for k in rares.pool(content):
		if (content.cards[k] as FwCardData).rarity == "R":
			row[k] = 0
	rares.tables["warden"] = row
	var b: PackedStringArray = FwLoot.roll_offer(ProtoRng.from_state(11), rares, content, "warden", true)
	assert_eq(b.size(), rares.offer_n)
	for r in _rarities(b):
		assert_eq(r, "U", "no rare on the table: the next lower rarity")


func _street(seed_n: int = 3) -> Array:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	c.seed = seed_n
	var ss := StreetSession.make(c, K)
	ss.netrun_fight = FwSeamConfigData.FIGHT_FOUR_WEDGE
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	return [c, ss]


## The first plain fight node of the street's first layer.
func _first_fight(c: BCampaignState) -> StreetNodeState:
	for x in c.street.layers[0]:
		if (x as StreetNodeState).type == StreetNodeState.T_FIGHT:
			return x
	return null


## Wins the first fight node of the street as a `type` node and returns the reward offer.
func _won_offer(c: BCampaignState, ss: StreetSession, type: String) -> StreetOfferState:
	var n: StreetNodeState = _first_fight(c)
	assert_not_null(n, "a fight node on the first layer")
	n.type = type
	assert_true(bool(ss.enter_node(n)["ok"]))
	assert_not_null(ss.fw, "the fight is a four-wedge fight")
	ss.fw.state.outcome = "win"
	assert_true(bool(ss.finish_fight()["ok"]))
	assert_eq(c.screen, BCampaignState.SCREEN_REWARD)
	return c.offer


func test_a_won_street_fight_pays_its_card_offer_from_the_enemys_loot_table() -> void:
	for type in [StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE]:
		var pr: Array = _street()
		var c: BCampaignState = pr[0]
		var ss: StreetSession = pr[1]
		var o: StreetOfferState = _won_offer(c, ss, type)
		assert_eq(o.cards.size(), loot.offer_n)
		assert_eq(String(o.loot["enemy"]), String(c.fights[0]["fw"]["enemy"]), "the enemy of the fight just won")
		assert_eq(bool(o.loot["elite"]), type == StreetNodeState.T_ELITE)
		for k in o.cards:
			assert_true(content.cards.has(k), "%s is a four-wedge card, not a Takeover one" % k)
			assert_true(loot.pool(content).has(k))
		assert_true(o.digest().has("loot"), "the offer digest says it is a loot offer")
		if type == StreetNodeState.T_ELITE:
			assert_eq(o.imps.size(), loot.elite_implants, "an elite also offers one implant (the existing offer / grant path)")
			var imp: String = o.imps[0]
			assert_true(bool(ss.move("imp:" + imp)["ok"]), "and the existing move grants it")
			assert_true(c.imps.has(imp), "the cell carries it")
		else:
			assert_eq(o.imps.size(), 0, "a plain fight offers none")
		var pr2: Array = _street()  # same seed, same offer (the campaign stream replays it)
		assert_eq((_won_offer(pr2[0], pr2[1], type) as StreetOfferState).cards, o.cards)


func test_a_taken_loot_card_joins_the_four_wedge_deck_and_a_reroll_rolls_the_same_table() -> void:
	var pr: Array = _street()
	var c: BCampaignState = pr[0]
	var ss: StreetSession = pr[1]
	var o: StreetOfferState = _won_offer(c, ss, StreetNodeState.T_FIGHT)
	var op: BOperativeState = ss.runner()
	var tk_deck: int = op.deck.size()
	var first: PackedStringArray = o.cards
	c.credits += 999
	var r: Dictionary = ss.move("reroll")
	assert_true(bool(r["ok"]), str(r))
	assert_eq(o.cards.size(), loot.offer_n, "a reroll rolls the same table")
	assert_ne(o.cards, first, "and rolls again")
	for k in o.cards:
		assert_true(content.cards.has(k))
	var pick: String = o.cards[0]
	var r2: Dictionary = ss.move("card:" + pick)
	assert_true(bool(r2["ok"]), str(r2))
	assert_eq(Array(op.fw_cards), [pick], "the card is the operative's four-wedge card")
	assert_eq(op.deck.size(), tk_deck, "and no Takeover card was added")
	var lo: Dictionary = FwStreetAdapter.loadout(op, PackedStringArray(), 0, seam, content, FwCampaignMapData.shipped(), c.seed)
	assert_true(Array(lo["deck"]).has(pick), "the next four-wedge fight's deck holds it")
	assert_eq(BOperativeState.from_digest(JSON.parse_string(JSON.stringify(op.digest()))).fw_cards, op.fw_cards, "it is saved with the operative")
	assert_eq(op.copy().fw_cards, op.fw_cards)
	assert_false(_op().digest().has("fw_cards"), "an operative with none writes no key")


func test_takeover_fights_keep_todays_rewards() -> void:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)  # the switch is off
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	ss.enter_node(_first_fight(c))
	assert_null(ss.fw)
	c.fight.outcome = "won"
	ss.finish_fight()
	assert_true(c.offer.loot.is_empty(), "no loot table behind a Takeover reward")
	for k in c.offer.cards:
		assert_not_null(K.card(k), "%s is a Takeover payload" % k)
	assert_false(c.offer.digest().has("loot"))


# --- FWB23: flat win credits ------------------------------------------------------------------------------------------------------------------

## Enters the first fight node as a `type` node, ends the four-wedge fight as `outcome` (with `cred` HEADHUNTER / TILL credits), finishes
## it and returns [credits the street gained, the fight record].
func _fight_credits(type: String, outcome: String, cred: int = 0) -> Array:
	var pr: Array = _street()
	var c: BCampaignState = pr[0]
	var ss: StreetSession = pr[1]
	var n: StreetNodeState = _first_fight(c)
	n.type = type if type != StreetNodeState.T_BOSS else StreetNodeState.T_FIGHT
	assert_true(bool(ss.enter_node(n)["ok"]))
	assert_not_null(ss.fw)
	n.type = type
	ss.fw.state.outcome = outcome
	ss.fw.state.cred = cred
	var before: int = c.street.unb_credits
	ss.finish_fight()
	return [c.street.unb_credits - before, c.fights[0]]


func test_a_won_four_wedge_fight_pays_the_flat_credits() -> void:
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	assert_eq(seam.win_credits, 6)
	assert_eq(seam.elite_win_credits, 10)
	var r: Array = _fight_credits(StreetNodeState.T_FIGHT, "win")
	assert_eq(r[0], seam.win_credits)
	assert_eq(int(r[1]["credWin"]), seam.win_credits)
	r = _fight_credits(StreetNodeState.T_ELITE, "win")
	assert_eq(r[0], seam.elite_win_credits)
	r = _fight_credits(StreetNodeState.T_RACK, "win")
	assert_eq(r[0], seam.elite_win_credits, "a rack node pays the elite amount")


func test_a_lost_or_boss_four_wedge_fight_pays_no_flat_credits() -> void:
	var r: Array = _fight_credits(StreetNodeState.T_FIGHT, "loss")
	assert_eq(int(r[1]["credWin"]), 0)
	assert_eq(r[0], 0)
	r = _fight_credits(StreetNodeState.T_BOSS, "win")
	assert_eq(int(r[1]["credWin"]), 0)


func test_the_flat_credits_stack_with_the_fights_own_credits() -> void:
	var r: Array = _fight_credits(StreetNodeState.T_FIGHT, "win", 3)
	assert_eq(r[0], FwSeamConfigData.shipped().win_credits + 3)


func test_a_takeover_fight_pays_no_flat_credits() -> void:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	ss.enter_node(_first_fight(c))
	c.fight.outcome = "won"
	ss.finish_fight()
	assert_eq(int(c.fights[0]["credWin"]), 0)


# --- G6 C: no repeat talent offers ------------------------------------------------------------------------------------------------------

func _w2_op(cls: String, core: String, seg: Dictionary) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	var tal: Array = [core]
	for cell in seg:
		(w["seg"] as Array)[int(cell)] = String(seg[cell])
		tal.append(String(seg[cell]))
	return {"id": 1, "cs": "T-1", "cls": cls, "lv": 4, "xp": 0, "traits": [], "tal": tal, "offers": [], "wheel": w}


func _raid_state(seed_n: int) -> BRaidState:
	var s := BRaidState.new()
	s.lv = RaidContent.shared().cfg
	s.d = {"rng": seed_n, "ops": [], "result": null}
	return s


func test_a_held_talent_is_never_offered_again_minors_included() -> void:
	var minors: Array = TalentWheel2.pool("GUNNER", "MINOR")
	var held: Dictionary = {3: minors[0], 4: minors[1], 5: minors[2], 6: minors[3]}  # four of the 18 minors on the wheel
	var o: Dictionary = _w2_op("GUNNER", "VETHANDS", held)
	var majors: Array = TalentWheel2.pool("GUNNER", "MAJOR")
	(o["wheel"]["seg"] as Array)[0] = majors[0]
	(o["tal"] as Array).append(majors[0])
	var offered: Dictionary = {}
	for sd in range(1, 80):
		for e in TalentWheel2.roll(_raid_state(sd), o):
			for id in TalentWheel2.stickers(e):
				assert_false((o["tal"] as Array).has(id), "seed %d: %s is held and was offered again" % [sd, id])
				offered[id] = true
	assert_gt(offered.size(), 10, "the offers still range over the pool")


func test_a_minor_waiting_in_another_offer_is_not_offered_either() -> void:
	var o: Dictionary = _w2_op("HACKER", "STATIC", {})
	var first: Array = TalentWheel2.roll(_raid_state(5), o)
	assert_eq(first.size(), 3)
	o["offers"] = [first]
	var waiting: Dictionary = {}
	for e in first:
		for id in TalentWheel2.stickers(e):
			waiting[id] = true
	for sd in range(1, 40):
		for e in TalentWheel2.roll(_raid_state(sd), o):
			for id in TalentWheel2.stickers(e):
				assert_false(waiting.has(id), "seed %d: %s waits in an offer already" % [sd, id])


func test_a_pool_that_empties_offers_nothing_as_before() -> void:
	var minors: Array = TalentWheel2.pool("GUNNER", "MINOR")
	var o: Dictionary = _w2_op("GUNNER", "VETHANDS", {})
	for m in minors.slice(0, minors.size() - 1):  # one minor left in the pool: a sheet needs two
		(o["tal"] as Array).append(m)
	assert_eq(TalentWheel2.roll(_raid_state(3), o), [], "no sheet can be made: nothing offered, nothing stacked")


# --- U_DEAD / U_KEY ------------------------------------------------------------------------------------------------------------------------

func test_u_dead_and_u_key_rank_with_their_class_mates_and_reach_the_offer() -> void:
	var K := TakeoverContent.shared()
	var snap: Dictionary = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]
	var seen: Dictionary = {}
	for sd in range(1, 80):
		for pair in [["U_DEAD", "SAPPER"], ["U_KEY", "HACKER"]]:
			var c: BCampaignState = BCampaignState.from_snapshot(snap)
			c.seed = sd
			c.uq_force = true
			var runner: BOperativeState = BOperativeState.from_digest({"id": 90, "cs": "T", "cls": pair[1], "lv": 1, "deck": []})
			var r: Dictionary = RewardRules.unique_roll(c, runner, "site", K)  # the shipped cut of three
			assert_false(r.is_empty())
			if (r["opts"] as Array).has(pair[0]):
				seen[pair[0]] = true
	assert_true(seen.has("U_DEAD"), "U_DEAD is offered to its class")
	assert_true(seen.has("U_KEY"), "U_KEY is offered to its class")
	assert_eq(K.card("U_DEAD").unique_def["build"], RewardRules.UQ_BUILD_CLASS)
