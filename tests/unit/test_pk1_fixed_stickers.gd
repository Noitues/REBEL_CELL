extends GutTest
## PK1 (designer 2026-11-30, T2 + K4 C). T2: talent stickers are fixed ("you live with your placement; you can replace a sticker, but not
## move"): the HQ move `tal:O@A@B` is refused (rule `sticker_fixed`), placing a new sheet may take an occupied segment and the old sticker
## is discarded. K4 C: a cracked /root wedge switches off the doctrine sticker on it until it is repaired; the aimed repair
## (`ws:repair:W`, `shop:hq:W`) is on in the game (lever aimRepair 1 from the port levers), preview == result, a save replays it, and the
## legacy-lever sessions never see it.

const SEED: int = 2
const GHOST := "b_cell_doctrine_ghost"
const OPEN := "b_cell_doctrine_open_source"

var _maker: Callable = Callable()
var K: RaidContent = null


func before_all() -> void:
	_maker = BCitySource.maker()
	K = RaidContent.shared()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _to_map() -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 50:
		if g.c.screen == BCampaignState.SCREEN_MAP:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


func _rec(cls: String) -> Dictionary:
	return {"id": 1, "cs": "T-1", "cls": cls, "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}


# ------------------------------------------------------------------------------------------------ T2

func test_a_new_sheet_replaces_a_sticker_on_an_occupied_segment() -> void:
	var o: Dictionary = _rec("HACKER")
	var first: Dictionary = {"k": "DMG", "m": ["W_EDGE", "W_TRIGGER"], "ring": 0}
	TalentWheel.pick(o, first, "012")
	assert_eq(o["tal"], ["DMG", "W_EDGE", "W_TRIGGER"])
	var next: Dictionary = {"k": "AP", "m": ["W_TRACER", "W_EDGE"], "ring": 0}
	assert_true(TalentWheel.why_pick(o, next, "201").is_empty(), "an occupied segment may be taken")
	TalentWheel.pick(o, next, "201")
	var w: Dictionary = o["wheel"]
	assert_eq(TalentWheel.at(w, TalentWheel.cell(0, 2)), "AP")
	assert_eq(TalentWheel.at(w, TalentWheel.cell(0, 0)), "W_TRACER")
	assert_eq(TalentWheel.at(w, TalentWheel.cell(0, 1)), "W_EDGE")
	assert_false((o["tal"] as Array).has("DMG"), "the replaced MAJOR is discarded")
	assert_false((o["tal"] as Array).has("W_TRIGGER"), "the replaced MINOR is discarded")
	assert_eq((o["tal"] as Array).size(), 3, "the owned list matches the wheel")
	assert_eq((o["tal"] as Array).count("W_EDGE"), 1, "the replaced W_EDGE left, the new one joined")


func test_no_sticker_moves_at_hq() -> void:
	var o: Dictionary = _rec("HACKER")
	TalentWheel.pick(o, {"k": "DMG", "m": ["W_EDGE", "W_TRIGGER"], "ring": 0}, "012")
	for pair in [[0, 1], [0, 5], [2, 0], [1, 2]]:
		assert_eq(String(TalentWheel.why_move(o, pair[0], pair[1])["why"]), TalentWheel.WHY_FIXED, "%s" % [pair])


func test_the_session_refuses_tal_and_leaves_the_wheel_alone() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	assert_true(g.wheel_on())
	var o: BOperativeState = g.active_crew()[0]
	o.wheel = TalentWheel.empty()
	(o.wheel["seg"] as Array)[0] = "DMG"
	(o.wheel["seg"] as Array)[1] = "W_EDGE"
	var before: Dictionary = o.wheel.duplicate(true)
	for m in ["tal:%d@0@1" % o.id, "tal:%d@0@2" % o.id]:
		var r: Dictionary = g.move(m)
		assert_false(bool(r["ok"]), m)
		assert_eq(String(r.get("rule", "")), TalentWheel.WHY_FIXED, "refused by the sticker_fixed rule: %s" % [r])
	assert_eq(o.wheel, before, "nothing moved")


# ------------------------------------------------------------------------------------------------ K4 C

func test_the_game_plays_the_aimed_repair_and_legacy_levers_do_not() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	assert_eq(g.cc.gap1129, 1, "the game plays gap1129 1")
	assert_eq(g.cc.aim_repair, 1, "SY14: aimRepair 1 is the export's default (no port lever file)")
	assert_eq(g.cc.sticker_fixed, 1, "stickerFixed 1 is the export's default")
	assert_true(g.cell.aim_on())
	TakeoverFightConfig.proto_replay = true
	var legacy: BCampaignSession = BCampaignSession.new_campaign(SEED)
	TakeoverFightConfig.proto_replay = false
	assert_eq(legacy.cc.aim_repair, 0, "a legacy-golden session starts on LEGACY_V56: aimRepair 0, stickerFixed 0, junkGlitch 1")
	assert_eq(legacy.cc.sticker_fixed, 0)
	assert_eq(legacy.c.junk_glitch, 1)


func test_a_cracked_wedge_switches_its_sticker_off_until_repaired_and_the_player_picks_which() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	g.c.doc[3] = GHOST
	g.c.doc[5] = OPEN
	g.c.hq_hp = g.c.hq_max - 2
	g.c.root_dmg = [3, 5] as Array[int]
	g.cell.refresh()
	assert_eq(g.cell.fx(BCellDoctrineData.FX_REWARD_CARDS), 0, "OPEN SOURCE's wedge is cracked: off")
	assert_eq(g.cell.fx(BCellDoctrineData.FX_FIRST_FIGHT_WEDGE), 0, "GHOST's wedge is cracked: off")
	g.c.credits = 999
	var amt: int = g.K.lv("repairAmt")
	var preview: Array[int] = g.cell.repair_preview("5", amt)
	assert_eq(preview[0], 5, "preview: the aimed wedge first")
	var r: Dictionary = g.move("ws:repair:5")
	assert_true(bool(r["ok"]), str(r))
	assert_false(g.c.root_dmg.has(5), "the aimed wedge is mended")
	for w in [3, 5]:
		assert_eq(g.c.root_dmg.has(w), not preview.has(w), "wedge %d: preview == result" % w)
	if not g.c.root_dmg.has(3):
		pass
	else:
		assert_eq(g.cell.fx(BCellDoctrineData.FX_FIRST_FIGHT_WEDGE), 0, "GHOST stays off while its wedge is cracked")
	assert_eq(g.cell.fx(BCellDoctrineData.FX_REWARD_CARDS), 1, "OPEN SOURCE is back on: the player chose it")


func test_the_bot_aims_at_the_cracked_wedge_holding_a_sticker_in_a_fixed_order() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	g.c.root_dmg = [1, 4, 8] as Array[int]
	assert_eq(g.cell.repair_target(), -1, "SY14: no sticker on a cracked wedge: a plain repair (the lowest cracked, no aimed move)")
	g.c.doc[8] = OPEN
	g.c.doc[4] = GHOST
	assert_eq(g.cell.repair_target(), 4, "the lowest cracked wedge that holds a sticker")
	g.c.root_dmg = [] as Array[int]
	assert_eq(g.cell.repair_target(), -1)


func test_a_loaded_save_plays_the_same_levers() -> void:
	var g := _to_map()
	if g == null:
		fail_test("no map")
		return
	var h: Variant = BCampaignSave.load_save(BCampaignSave.save(g), null, null, _maker)
	assert_true(h is BCampaignSession, str(h))
	if not h is BCampaignSession:
		return
	var l: BCampaignSession = h as BCampaignSession
	assert_eq(l.cc.aim_repair, g.cc.aim_repair, "the replay builds the campaign through new_campaign: same levers")
	assert_true(l.cell.aim_on())
	l.c.hq_hp = l.c.hq_max - 2
	l.cell_step()
	l.c.credits = 999
	var aim: int = l.c.root_dmg[1]
	assert_true(l.cell.repair_why(str(aim)).is_empty())
	assert_true(bool(l.move("ws:repair:%d" % aim)["ok"]), "an aimed repair on the loaded campaign")
