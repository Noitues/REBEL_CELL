extends GutTest
## PCW1 (designer 2026-11-28): /root damage lands on seeded wedges and REPAIR mends the wedge the player picks; milestones open doctrine
## slots with a pick of 3; touching same-tag stickers make a combo; a cracked wedge switches its doctrine off; BENCH talents work while
## benched; the doctrine changes a fight exactly as previewed; saves replay it; the prototype goldens never see it.

const SEED: int = 2
const GHOST := "b_cell_doctrine_ghost"
const OPEN := "b_cell_doctrine_open_source"
const HARD := "b_cell_doctrine_hardline"
const DISC := "b_cell_doctrine_discipline"
const SCORCH := "b_cell_doctrine_scorched"

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


## A city campaign driven by the jump pilot to the map (null when it never gets there).
func _to_map(seed: int = SEED, wheel2_off: bool = false) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = TakeoverCampaign.new_campaign(seed, null, null, _maker)
	# SY29: the PCW1 doctrine rules are the scope2 0 rules (the shipped scope2 1 are the G2 campaign rules, test_sy29_g2)
	var lv: Dictionary = {"scope2": 0, "implPrice2": 0}
	if wheel2_off:
		lv["wheel2"] = 0  # SY28: the bench talents LEARN / BANK / MENDER are the wheel2 0 rules (the shipped wheel2 1 replaces them)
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


## Drives `g` with the jump pilot until a fight is on screen; the moves made (null when none opens).
func _to_fight(g: BCampaignSession) -> Variant:
	var d := BJumpDriver.new()
	d.gs = g
	var ms: Array = []
	for i in 400:
		if g.c.screen == BCampaignState.SCREEN_FIGHT:
			return ms
		var m: String = d.next_move(BJumpDriver.NETRUN_BOSS)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
		ms.append(m)
	return null


func _place(g: BCampaignSession, w: int, id: String) -> void:
	g.c.doc[w] = id
	g.cell_step()


func test_the_shipped_content_and_config_validate() -> void:
	assert_true(BCellConfigData.shipped().validate().is_empty(), str(BCellConfigData.shipped().validate()))
	assert_true(BCellDoctrine.check_all().is_empty(), str(BCellDoctrine.check_all()))
	assert_eq(BCellDoctrine.ids().size(), 12, "twelve stickers (SY29 G2: LEAK is a plain sticker, five new campaign stickers)")
	var leak: BCellDoctrineData = BCellDoctrine.doc_of("b_cell_doctrine_leak")
	assert_false(leak.is_combo(), "G2: no sticker is a combo in the data (the v68-3 LEAK combo is the scope2 0 rule)")


func test_hq_damage_cracks_seeded_wedges_and_a_replay_matches() -> void:
	var a := _to_map()
	var b := _to_map()
	assert_not_null(a)
	if a == null or b == null:
		return
	assert_eq(a.c.root_dmg.size(), 0)
	for g in [a, b]:
		g.c.hq_hp -= 3
		g.cell_step()
	assert_eq(a.c.root_dmg.size(), 3, "one wedge per integrity point")
	assert_eq(a.c.root_dmg, b.c.root_dmg, "same seed, same wedges")
	var sorted: Array[int] = a.c.root_dmg.duplicate()
	sorted.sort()
	assert_eq(a.c.root_dmg, sorted, "kept in index order")


func test_repair_mends_the_picked_wedge_and_preview_equals_result() -> void:
	var g := _to_map()
	assert_not_null(g)
	if g == null:
		return
	g.apply_levers({"gap1129": 0})  # SY12: the aimed repair is the v56 rule (gap1129 1 offers none)
	g.c.hq_hp -= 3
	g.cell_step()
	var pick: int = g.c.root_dmg[2]
	var whole: int = -1
	for i in g.c.hq_max:
		if not g.c.root_dmg.has(i):
			whole = i
			break
	g.c.credits = 999
	assert_false(bool(g.move("ws:repair:%d" % whole)["ok"]), "a whole wedge cannot be repaired")
	var preview: Array[int] = g.cell.repair_preview(str(pick), g.K.lv("repairAmt"))
	var before: Array[int] = g.c.root_dmg.duplicate()
	var r: Dictionary = g.move("ws:repair:%d" % pick)
	assert_true(bool(r["ok"]), str(r))
	for w in before:
		assert_eq(g.c.root_dmg.has(w), not preview.has(w), "wedge %d: preview == result" % w)
	assert_false(g.c.root_dmg.has(pick))
	assert_eq(g.c.root_dmg.size(), g.c.hq_max - g.c.hq_hp)


func test_a_milestone_opens_a_slot_with_a_seeded_pick_of_three() -> void:
	var a := _to_map()
	var b := _to_map()
	if a == null or b == null:
		fail_test("no map")
		return
	for g in [a, b]:
		g.c.doc_runs = 5
		g.cell_step()
	assert_true(a.c.doc_ms.has("netruns:5"))
	assert_eq(a.cell.slots(), mini(BCellConfigData.shipped().slots_max, a.c.hq_max), "PHB2: every slot is open from the start")
	assert_eq(a.c.doc_offer.size(), 3)
	assert_eq(a.c.doc_offer, b.c.doc_offer, "seeded pick")
	var id: String = a.c.doc_offer[1]
	assert_true(bool(a.move("doc:pick:1@7")["ok"]))
	assert_eq(String(a.c.doc[7]), id)
	assert_eq(a.c.doc_offer.size(), 0, "the pick is settled")
	a.c.doc_runs = 10
	a.cell_step()
	assert_eq(a.c.doc_offer.size(), 3)
	assert_false(a.c.doc_offer.has(id), "a placed sticker is not offered again")
	assert_false(bool(a.move("doc:pick:0@7")["ok"]), "the wedge is taken")
	assert_true(bool(a.move("doc:pick:0@8")["ok"]))
	assert_true(bool(a.move("doc:move:8@12")["ok"]), "a sticker moves to a free wedge at HQ")
	assert_true(a.c.doc.has(12) and not a.c.doc.has(8))


func test_touching_same_tag_stickers_combine_and_a_cracked_wedge_switches_off() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, 3, GHOST)
	_place(g, 5, OPEN)
	assert_eq(g.c.doc_combos.size(), 0, "not touching: no combo")
	g.c.doc.erase(5)
	_place(g, 4, OPEN)
	assert_eq(g.c.doc_combos.size(), 1)
	assert_eq(g.cell.fx(BCellDoctrineData.FX_ROUTE_PREVIEW), 1, "LEAK on")
	assert_eq(g.cell.fx(BCellDoctrineData.FX_REWARD_CARDS), 1, "OPEN SOURCE on")
	g.c.root_dmg = [4]
	g.c.hq_hp = g.c.hq_max - 1
	g.cell_step()
	assert_eq(g.c.root_dmg, [4] as Array[int])
	assert_eq(g.cell.fx(BCellDoctrineData.FX_REWARD_CARDS), 0, "its wedge is cracked: off")
	assert_eq(g.c.doc_combos.size(), 0, "the combo needs both parts on")
	assert_eq(g.cell.fx(BCellDoctrineData.FX_FIRST_FIGHT_WEDGE), 1, "the other part stays on")
	assert_true(g.cell.leak_route().is_empty(), "LEAK off with its combo")
	g.c.root_dmg = []
	g.c.hq_hp = g.c.hq_max
	g.cell_step()
	var lk: Dictionary = g.cell.leak_route()
	assert_false(lk.is_empty(), "LEAK on")
	assert_eq(g.cell.leak_route(), lk, "reading the route moves nothing")


func test_hardline_raises_the_raid_barricade_lever() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	var base: int = int(g.raid.ws_lv().get("devBarHp", g.raid.rl("devBarHp")))
	_place(g, 0, HARD)
	assert_eq(int(g.raid.ws_lv()["devBarHp"]), base + 1)


func test_ghost_protocol_starts_the_first_fight_with_a_wedge_ours_as_previewed() -> void:
	var a := _to_map()
	var b := _to_map()
	if a == null or b == null:
		fail_test("no map")
		return
	_place(b, 0, GHOST)
	var ms: Variant = _to_fight(a)
	assert_not_null(ms)
	if ms == null:
		return
	for m in ms:
		assert_true(bool(b.move(m)["ok"]), m)
	assert_eq(b.c.screen, BCampaignState.SCREEN_FIGHT)
	var ours_a: int = 0
	var ours_b: int = 0
	for sg in a.c.fight.segs:
		ours_a += 1 if sg.owner == TakeoverSegmentState.OWNER_US else 0
	for sg in b.c.fight.segs:
		ours_b += 1 if sg.owner == TakeoverSegmentState.OWNER_US else 0
	assert_eq(b.c.fight.cfg.ghost, b.cell.fx(BCellDoctrineData.FX_FIRST_FIGHT_WEDGE), "the fight got what the doctrine says")
	assert_eq(ours_b, ours_a + 1, "one corp wedge already ours")


func test_bench_talents_work_while_benched() -> void:
	var g := _to_map(SEED, true)
	if g == null:
		fail_test("no map")
		return
	while g.c.crew.size() < 3:
		var k: String = String(g.cr.op_classes[g.c.crew.size() % g.cr.op_classes.size()])
		g.add_op(k, g.roll_set(PackedStringArray([k]))[0])
	var o: BOperativeState = g.c.crew[2]
	o.tal = PackedStringArray(["LEARN", "BANK", "MENDER"])
	g.c.hq_hp -= 2
	g.cell_step()
	var xp0: Array[int] = []
	for a in g.c.crew:
		xp0.append(a.xp)
	var cr0: int = g.c.credits
	var hp0: int = g.c.hq_hp
	g.cell.after_netrun()
	assert_eq(g.c.credits, cr0, "not benched: nothing")
	g.c.bench.append(o.id)
	var out: Array = g.cell.after_netrun()
	g.cell_step()
	assert_eq(out.size(), 3)
	assert_eq(g.c.credits, cr0 + 4, "BANKER on the bench")
	assert_eq(g.c.hq_hp, hp0 + 1, "MENDER on the bench")
	assert_eq(g.c.root_dmg.size(), g.c.hq_max - g.c.hq_hp)
	for i in g.c.crew.size():
		var a: BOperativeState = g.c.crew[i]
		assert_eq(a.xp, xp0[i] + (0 if a.id == o.id else 1), "FAST LEARNER on the bench: each active operative +1 XP")
	assert_eq(g.c.doc_runs, 2)


func test_cell_discipline_and_scorched_earth_after_a_raid() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	while g.c.crew.size() < 3:
		var k: String = String(g.cr.op_classes[g.c.crew.size() % g.cr.op_classes.size()])
		g.add_op(k, g.roll_set(PackedStringArray([k]))[0])
	_place(g, 0, DISC)
	_place(g, 2, SCORCH)
	var bo: BOperativeState = g.c.crew[2]
	g.c.bench.append(bo.id)
	var xp0: Dictionary = {}
	for o in g.c.crew:
		xp0[o.id] = o.xp
	g.c.crew[0].xp += 7
	var bxp: int = bo.xp
	var r: Dictionary = g.cell.after_raid(true, false, true, xp0)
	assert_eq(bo.xp, bxp + 3, "half of the best active gain (7), rounded down")
	assert_eq(int(r["scorch"]), 1)
	assert_eq(g.c.scorch, 1)
	g.cell.after_raid(true, true, false, xp0)
	assert_eq(g.c.doc_held, 1, "a held site raid counts")


func test_a_save_replays_the_doctrine() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	# the first claimed tier 1 netrun meets "tier:1": its pick is open on the netrun-complete page
	var d0 := BJumpDriver.new()
	d0.gs = g
	for i in 300:
		if g.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d0.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD)
	assert_true(g.c.doc_ms.has("tier:1"), str(g.c.doc_ms))
	assert_eq(g.c.doc_offer.size(), 3)
	var id: String = g.c.doc_offer[2]
	assert_true(bool(g.move("doc:pick:2@11")["ok"]))
	assert_eq(String(g.c.doc.get(11, "")), id)
	assert_eq(g.c.doc_runs, 1)
	var d: Dictionary = BCampaignSave.save(g)
	var h: Variant = BCampaignSave.load_save(d, null, null, _maker)
	assert_true(h is BCampaignSession, str(h))
	if not h is BCampaignSession:
		return
	var c2: BCampaignState = (h as BCampaignSession).c
	assert_eq(c2.root_dmg, g.c.root_dmg)
	assert_eq(c2.doc, g.c.doc)
	assert_eq(c2.doc_ms, g.c.doc_ms)
	assert_eq(c2.doc_fx, g.c.doc_fx)


## HQ flow: the /root view shows the cracked wedges where the state has them; a click on one aims REPAIR there; a chosen pick and a
## free wedge send `doc:pick:N@W`.
func test_hq_root_view_aims_repair_and_places_a_pick() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	g.apply_levers({"gap1129": 0})  # SY12: the aimed repair is the v56 rule
	g.c.hq_hp -= 3
	g.c.doc_runs = 5
	g.cell_step()
	g.c.credits = 999
	var sent: Array[String] = []
	var screen := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(g)
	screen.intent.connect(func(m: String) -> void: sent.append(m))
	await get_tree().process_frame
	var pl := screen.platter_slot.get_child(0) as HqPlatter
	for i in g.c.hq_max:
		assert_eq(pl.wedge_state(i) != HqPlatter.Wedge.INTACT, g.c.root_dmg.has(i), "wedge %d drawn as the state has it" % i)
	var w: int = g.c.root_dmg[2]
	screen._on_wedge(w)
	await get_tree().process_frame
	pl = screen.platter_slot.get_child(0) as HqPlatter
	assert_eq(pl.next_index(), w, "REPAIR aims at the clicked wedge")
	(screen.buttons["ws:repair"] as Button).pressed.emit()
	assert_eq(sent[-1], "ws:repair:%d" % w)
	assert_not_null(screen.buttons.get("doc:pick:1"), "the milestone pick is shown")
	screen.doc_sel = 1
	var free: int = 0
	while g.c.doc.has(free):
		free += 1
	screen._on_wedge(free)
	assert_eq(sent[-1], "doc:pick:1@%d" % free)
	BView.free_buried()
	holder.remove_child(screen)
	screen.free()
	for i in 3:
		await get_tree().process_frame


func test_the_goldens_never_see_the_doctrine() -> void:
	BCampaignSession.roster_rule_override = 0  # PV2: a campaign without a city plays the paired rules under the live rosterRule 1
	var g: BCampaignSession = TakeoverCampaign.new_campaign(SEED)
	assert_false(g.cell.on())
	g.c.doc_runs = 99
	g.cell_step()
	assert_eq(g.c.doc_ms.size(), 0)
	assert_eq(g.c.doc_fx.size(), 0)
