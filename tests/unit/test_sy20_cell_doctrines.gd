extends GutTest
## SY20 (prototype C1 + C3, page v62-1, master lever gapC1): every cell doctrine acts in both modes on one family. Netrun face = a fight
## opening bonus (the build implant rider: PLATING 1, SHROUD 1, a TIME BOMB on the strongest corp wedge) or the old effect; raid face =
## a raid lever. gapC1 0 = v61 behavior; c1Net / c1Raid drop one face. SCORCHED EARTH (the K3 proposal) keeps its v61 effect at both
## values: its new faces are not ported until the designer rules.

const SEED: int = 2
const GHOST := "b_cell_doctrine_ghost"
const OPEN := "b_cell_doctrine_open_source"
const HARD := "b_cell_doctrine_hardline"
const DISC := "b_cell_doctrine_discipline"
const ENTR := "b_cell_doctrine_entrench"
const SCORCH := "b_cell_doctrine_scorched"

var _maker: Callable = Callable()
var _moves_cache: Array = []


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _to_map(levers: Dictionary = {}) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	var lv: Dictionary = levers.duplicate()
	lv["scope2"] = 0  # SY29: the C1 + C3 faces are the scope2 0 rules (the shipped scope2 1 makes the doctrines campaign rules, test_sy29_g2)
	lv["implPrice2"] = 0
	g.apply_levers(lv)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 50:
		if g.c.screen == BCampaignState.SCREEN_MAP:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


## The moves that take a map campaign to its first fight (computed once, the same for every doctrine).
func _moves(g: BCampaignSession) -> Array:
	if _moves_cache.is_empty():
		var d := BJumpDriver.new()
		d.gs = g
		for i in 400:
			if g.c.screen == BCampaignState.SCREEN_FIGHT:
				break
			var m: String = d.next_move(BJumpDriver.NETRUN_BOSS)
			if m == "" or not bool(g.move(m)["ok"]):
				_moves_cache = []
				return _moves_cache
			_moves_cache.append(m)
	return _moves_cache


func _place(g: BCampaignSession, w: int, id: String) -> void:
	g.c.doc[w] = id
	g.cell_step()


## The first fight of a campaign at `levers` with sticker `id` on wedge 0 ("" = none): the fight state (null when it never opens).
func _fight(id: String, levers: Dictionary, moves_from: BCampaignSession) -> TakeoverState:
	var g: BCampaignSession = _to_map(levers)
	if g == null:
		return null
	if id != "":
		_place(g, 0, id)
	for m in _moves(moves_from):
		if not bool(g.move(m)["ok"]):
			return null
	return g.c.fight


## SY29 (G2): the rows carry the G2 values (one CAMPAIGN face); the seven stickers the C1 + C3 pass had keep their two faces in `effects_old`.
func test_every_doctrine_row_states_one_campaign_face_and_the_old_faces() -> void:
	assert_eq(BCellDoctrine.ids().size(), 12)
	var old_n: int = 0
	for id in BCellDoctrine.ids():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(id)
		assert_eq(d.scope, "CAMPAIGN", id)
		assert_eq(d.family.size(), 0, id)
		assert_eq(d.effects.size(), 1, id)
		assert_eq(String(d.effects[0]["face"]), "CAMPAIGN", id)
		assert_eq(String(d.effects[0]["effect"]), d.effect, id)
		assert_ne(d.page_rule, "", id)
		if not BCellDoctrine.s2_only(d):
			old_n += 1
			assert_ne(d.text_old, "", id)
			var faces: Dictionary = {}
			for e in d.effects_old:
				faces[String(e["face"])] = true
			assert_eq(faces.size(), 2, "%s: a netrun face and a raid face before G2" % id)
	assert_eq(old_n, 7, "seven stickers existed before G2")
	assert_true(BCellDoctrine.check_all().is_empty(), str(BCellDoctrine.check_all()))


func test_effects_per_doctrine_at_both_gap_values() -> void:
	var want1: Dictionary = {
		HARD: {"open:BLOCK": 1, "lever:devBarHp": 1}, ENTR: {"open:DELAY": 1, "lever:dugDmg": 10},
		GHOST: {"first_fight_wedge": 1, "lever:flankFrom": 1}, OPEN: {"reward_cards": 1, "lever:resupplyOffers": 1},
		DISC: {"open:POWER": 1, "bench_xp_pct": 50}, SCORCH: {"scorch": 1}}
	var want0: Dictionary = {
		HARD: {"lever:devBarHp": 1}, ENTR: {"lever:dugDmg": 10}, GHOST: {"first_fight_wedge": 1}, OPEN: {"reward_cards": 1},
		DISC: {"bench_xp_pct": 50}, SCORCH: {"scorch": 1}}
	var g1: BCampaignSession = _to_map({"gapC1": 1})
	var g0: BCampaignSession = _to_map({"gapC1": 0})
	if g1 == null or g0 == null:
		fail_test("no map")
		return
	for id in want1.keys():
		_place(g1, 0, id)
		assert_eq(g1.c.doc_fx, want1[id], "gapC1 1: %s" % id)
		g1.c.doc.erase(0)
		_place(g0, 0, id)
		assert_eq(g0.c.doc_fx, want0[id], "gapC1 0: %s" % id)
		g0.c.doc.erase(0)


func test_the_switches_drop_one_face_each_and_keep_the_old_effect() -> void:
	var net_off: BCampaignSession = _to_map({"gapC1": 1, "c1Net": 0})
	var raid_off: BCampaignSession = _to_map({"gapC1": 1, "c1Raid": 0})
	if net_off == null or raid_off == null:
		fail_test("no map")
		return
	_place(net_off, 0, HARD)
	assert_eq(net_off.c.doc_fx, {"lever:devBarHp": 1}, "c1Net 0: the old effect only")
	_place(raid_off, 0, GHOST)
	assert_eq(raid_off.c.doc_fx, {"first_fight_wedge": 1}, "c1Raid 0: the kept netrun effect, no flank lever")
	_place(raid_off, 3, HARD)
	assert_eq(raid_off.c.doc_fx.get("open:BLOCK", 0), 1, "c1Raid 0 keeps the netrun face")
	assert_eq(raid_off.c.doc_fx.get("lever:devBarHp", 0), 1, "the kept raid face stays")


func test_the_raid_faces_raise_their_levers() -> void:
	var g: BCampaignSession = _to_map({"gapC1": 1})
	var g0: BCampaignSession = _to_map({"gapC1": 0})
	if g == null or g0 == null:
		fail_test("no map")
		return
	for x in [g, g0]:
		_place(x, 0, GHOST)
		_place(x, 1, OPEN)
	assert_eq(g.c.doc_combos.size(), 1, "GHOST and OPEN SOURCE touch: LEAK is on")
	var base_flank: int = g.raid.rl("flankFrom")
	var base_offers: int = g.raid.rl("resupplyOffers")
	var base_reroll: int = g.raid.rl("resupplyReroll")
	var lv: Dictionary = g.raid.ws_lv()
	assert_eq(int(lv["flankFrom"]), base_flank + 1, "flankers arrive 1 round later")
	assert_eq(int(lv["resupplyOffers"]), base_offers + 1, "one more Resupply offer")
	assert_eq(int(lv["resupplyReroll"]), base_reroll + 1, "LEAK: the Resupply can be rerolled")
	var lv0: Dictionary = g0.raid.ws_lv()
	assert_false(lv0.has("flankFrom") or lv0.has("resupplyOffers") or lv0.has("resupplyReroll"), "gapC1 0: no new raid lever")
	_place(g, 2, ENTR)
	assert_eq(int(g.raid.ws_lv()["dugDmg"]), g.raid.rl("dugDmg") + 10)


func test_netrun_faces_open_the_fight_as_previewed() -> void:
	var base_map: BCampaignSession = _to_map()
	if base_map == null:
		fail_test("no map")
		return
	var a: TakeoverState = _fight("", {}, base_map)
	assert_not_null(a)
	if a == null:
		return
	var plating: int = int(a.rs.get("PLATING", 0))
	var shroud: int = int(a.rs.get("SHROUD", 0))
	var bombs: int = a.charges.size()
	var h1: TakeoverState = _fight(HARD, {"gapC1": 1}, base_map)
	assert_eq(int(h1.rs.get("PLATING", 0)), plating + 1, "HARDLINE: PLATING 1")
	assert_eq(h1.cfg.cell_open, PackedStringArray(["BLOCK"]), "the fight config carries the tag (preview == result)")
	var d1: TakeoverState = _fight(DISC, {"gapC1": 1}, base_map)
	assert_eq(int(d1.rs.get("SHROUD", 0)), shroud + 1, "CELL DISCIPLINE: SHROUD 1")
	var e1: TakeoverState = _fight(ENTR, {"gapC1": 1}, base_map)
	assert_eq(e1.charges.size(), bombs + 1, "ENTRENCH: a TIME BOMB")
	for id in [HARD, DISC, ENTR]:
		var z: TakeoverState = _fight(id, {"gapC1": 0}, base_map)
		assert_eq(int(z.rs.get("PLATING", 0)), plating, "gapC1 0: %s opens nothing" % id)
		assert_eq(int(z.rs.get("SHROUD", 0)), shroud, id)
		assert_eq(z.charges.size(), bombs, id)
		assert_true(z.cfg.cell_open.is_empty(), id)
	var off: TakeoverState = _fight(HARD, {"gapC1": 1, "c1Net": 0}, base_map)
	assert_eq(int(off.rs.get("PLATING", 0)), plating, "c1Net 0: no opening bonus")


func test_scorched_earth_keeps_its_v61_effect_at_both_values() -> void:
	var base_map: BCampaignSession = _to_map()
	if base_map == null:
		fail_test("no map")
		return
	var a: TakeoverState = _fight("", {}, base_map)
	for v in [0, 1]:
		var s: TakeoverState = _fight(SCORCH, {"gapC1": v}, base_map)
		assert_eq(int(s.rs.get("PLATING", 0)), int(a.rs.get("PLATING", 0)), "no opening face ported (gapC1 %d)" % v)
		assert_true(s.cfg.cell_open.is_empty())
		for sg in s.segs:
			assert_eq(sg.virus, 0, "no virus on a wedge")
	var g: BCampaignSession = _to_map({"gapC1": 1})
	_place(g, 0, SCORCH)
	assert_eq(g.c.doc_fx, {"scorch": 1})
	assert_false(g.raid.ws_lv().has("chExposePct"), "the exposed-damage lever is not raised")
	var r: Dictionary = g.cell.after_raid(true, false, true, {})
	assert_eq(int(r["scorch"]), 1, "a lost site still costs the corp HQ 1 integrity")


func test_the_text_line_follows_the_lever() -> void:
	var g1: BCampaignSession = _to_map({"gapC1": 1})
	var g0: BCampaignSession = _to_map({"gapC1": 0})
	if g1 == null or g0 == null:
		fail_test("no map")
		return
	var h: BCellDoctrineData = BCellDoctrine.doc_of(HARD)
	# SY29: the C1 + C3 one-line text is not in the G2 export; scope2 0 shows the v53 line at both gapC1 values, scope2 1 the G2 line
	assert_eq(g1.cell.text_of(h), "Barricades +1 hp.")
	assert_eq(g0.cell.text_of(h), "Barricades +1 hp.")
	assert_eq(g1.cell.text_field(h), "text_old")
	assert_eq(g0.cell.text_field(h), "text_old")
	var g2: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	assert_eq(g2.cell.text_of(h), "/root repairs cost half (rounded up).")
	assert_eq(g2.cell.text_field(h), "text")
	var s: BCellDoctrineData = BCellDoctrine.doc_of(SCORCH)
	assert_eq(g1.cell.text_of(s), "A site lost in a raid costs the corp HQ 1 integrity.", "the held proposal shows what it does")


## C1 is tags only: the 8 objects that had no build carry the family the export gives them, no rule reads it (SY18 / SY19 census).
func test_the_c1_tag_rows_carry_their_family() -> void:
	var want: Dictionary = {
		"res://content/b/card/b_card_defrag.tres": "INTEL", "res://content/b/card/b_card_sweep.tres": "INTEL",
		"res://content/b/card/b_card_u_dead.tres": "BLAST", "res://content/b/unique/b_unique_u_dead.tres": "BLAST",
		"res://content/b/implant/b_implant_pilotlight.tres": "SURGE", "res://content/talent_wheel/b_talent_w_edge.tres": "SURGE",
		"res://content/talent_wheel/b_talent_w_trigger.tres": "SURGE", "res://content/talent_wheel/b_talent_w_wreck.tres": "SURGE",
		"res://content/talent_wheel/b_talent_w_chain.tres": "RIG"}
	for path in want.keys():
		var res: Resource = load(String(path))
		assert_not_null(res, path)
		if res != null:
			assert_eq(Array(res.get("family")), [want[path]], path)
	var fire: BBuildData = load("res://content/b/build/b_build_fire.tres") as BBuildData
	assert_true(fire.imps.has("PILOTLIGHT"), "the FIRE build lists PILOTLIGHT (builds.json imps)")
