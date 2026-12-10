extends GutTest
## SC2 flow test of the five raid moments (B-107 raid plates, CP-001.1: one flow test per moment family), on golden
## seed 2's Heat 100 raid (v47 route A3 > C1 > HQ: stop 1 falls, stop 2 falls, the HQ stop lets units in, the raid is
## lost) and golden seed 3's second raid (held at stop 1). Each moment is loaded from a save the replay wrote and driven
## through the raid view's own controls: (a) review: stop banner, RAID INCOMING, TO FIELD SUPPLY; (b) FIELD SUPPLY
## tiles carry their moves and their refusals; (c) the round bar (1x / 2x / END); (d) the site fell, the banner moved
## on, the units carried; (e) the HQ stop (HQ crew only, the rules' HQ -n, one -1 per unit in); (f) held / lost.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const LOST_FILE := "01_seed2_won.json"
const HELD_FILE := "02_seed3_won.json"
## The moves of the moments (the state before that move; tools probe, 2026-11-17 at port-campaign-b be3afe7fb).
const AT_REVIEW := 2125
const AT_PLAN := 2128
const AT_SITE_FELL := 2133
const AT_HQ_PLAN := 2144
const AT_LOST := 2147
const AT_HELD := 888

static var _saves: Dictionary = {}
var game: BGame = null


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the recorded campaign was played under the prototype draw rule
	if _saves.is_empty():
		_saves = _record(LOST_FILE, [AT_REVIEW, AT_PLAN, AT_SITE_FELL, AT_HQ_PLAN, AT_LOST])
		_saves.merge(_record(HELD_FILE, [AT_HELD]))


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.set_dev_strip(true)  # DV1: dev-only views (the plan-step HQ forecast) are off by default; this test pins them


func after_each() -> void:
	BView.free_buried()


## Replays `file` up to its last wanted move and keeps a save text of the state before each.
static func _record(file: String, at: Array) -> Dictionary:
	var out: Dictionary = {}
	var keep := func(i: int, gs: BCampaignSession) -> String:
		if at.has(i):
			out["%s@%d" % [file, i]] = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(file, [], int(at.max()) + 1, keep)
	return out


func _open(file: String, at: int) -> BRaidView:
	var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(String(_saves["%s@%d" % [file, at]])))
	assert_true(ld is BCampaignSession, "the save of %s move %d loads" % [file, at])
	game.gs = ld
	game.refresh()
	assert_true(game.view is BRaidView, "the raid view")
	return game.view as BRaidView


func _v() -> BRaidView:
	return game.view as BRaidView


func _node(name: String) -> Node:
	return _v().find_child(name, true, false)


## Every Label text under `n`, joined.
func _words(n: Node) -> String:
	var out: PackedStringArray = []
	if n is Label:
		out.append((n as Label).text)
	if n != null:
		for ch in n.get_children():
			var w: String = _words(ch)
			if w != "":
				out.append(w)
	return " ".join(out)


func _chip(id: String) -> String:
	var c: Node = _node("Stop_%s" % id)
	return String(c.get_meta("state", "")) if c != null else ""


func _press(id: String) -> bool:
	var b: Variant = _v().buttons.get(id)
	if not (b is Button) or (b as Button).disabled:
		return false
	var before: BRaidView = _v()
	(b as Button).pressed.emit()
	# RAIDUX1: SEND IT with a weapon undocked asks first; this flow means to send (SEND).
	if before != null and is_instance_valid(before) and before.send_dialog != null and is_instance_valid(before.send_dialog):
		before.send_dialog.confirmed.emit()
		BView.bury(before.send_dialog)
		before.send_dialog = null
	return true


func test_chip_states_follow_the_route() -> void:
	var b: Dictionary = {"stop": 2, "of": 3, "stops": ["A3", "C1", "HQ"], "fell": ["A3"]}
	assert_eq(BRaidMoments.chip_state(b, "A3", false), "fell")
	assert_eq(BRaidMoments.chip_state(b, "C1", false), "cur")
	assert_eq(BRaidMoments.chip_state(b, "C1", true), "held")
	assert_eq(BRaidMoments.chip_state(b, "HQ", false), "end")
	assert_eq(BRaidMoments.chip_state({"stop": 1, "of": 3, "stops": ["A1", "C1", "HQ"], "fell": []}, "C1", false), "next")


func test_a_review_then_b_field_supply_then_c_round_bar() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_REVIEW)
	assert_eq(v.step(), BRaidView.STEP_BRIEF)
	# (a) the stop banner, the chips, RAID INCOMING, TO FIELD SUPPLY
	assert_eq(_words(_node("StopCount")), tr("STOP %d/%d") % [1, 3], "STOP 1/3")
	assert_eq(_chip("A3"), "cur", "the target is the current stop")
	assert_eq(_chip("C1"), "next")
	assert_eq(_chip("HQ"), "end", "our HQ ends the route")
	assert_eq(UiTip.noted(_node("StopBanner") as Control), BWords.route_banner(game.gs.raid.route_banner()), "the route's words on the banner")
	assert_not_null(_node("RaidIncoming"), "RAID INCOMING")
	assert_null(_node("SiteFell"), "nothing fell yet")
	assert_eq(String(v.buttons["Primary"].text), tr("TO FIELD SUPPLY"), "the brief goes to the Field Supply")
	assert_true(_press("Primary"), "TO FIELD SUPPLY")
	# (b) FIELD SUPPLY: the tiles are the shop's moves, refusals worded before the press
	v = _v()
	assert_eq(v.step(), BRaidView.STEP_PLAN)
	for o in game.gs.c.rs.d["ops"]:
		while not (o.get("offers", []) as Array).is_empty():
			assert_true(_press("talent:%d@0" % int(o["id"])), "talent pick")
			o = game.gs.c.rs.d["ops"].filter(func(x: Dictionary) -> bool: return int(x["id"]) == int(o["id"]))[0]
	v = _v()
	assert_eq(_words(_node("SupplyWord")), tr("FIELD SUPPLY"), "round 1 is the Field Supply")
	var tiles: Node = _node("SupplyTiles")
	assert_gt(tiles.get_child_count(), 0, "the offers are tiles")
	var s: BRaidState = game.gs.c.rs
	var bought: bool = false
	for i in (s.d.get("shop", []) as Array).size():
		var id: String = "buy:%d" % i
		if not v.buttons.has(id):
			continue
		var b: Button = v.buttons[id]
		assert_eq(String(b.get_meta("move")), id, "the tile carries its move")
		var why: Dictionary = RaidPlan.why_buy(s, game.gs.RK, i)
		assert_eq(b.disabled, not why.is_empty(), "%s refused as the rules say" % id)
		if not why.is_empty():
			assert_eq(UiTip.noted(b), BWords.why(why), "the refusal's sentence on the tile")
		elif not bought:
			var n0: int = game.gs.inputs.size()
			b.pressed.emit()
			assert_eq(game.gs.inputs.size(), n0 + 1, "a tile press is one buy")
			bought = true
			assert_true(_press("undo"), "UNDO the buy")
			v = _v()
	# (c) SEND IT, then the round bar
	assert_true(_press("Primary"), "SEND IT")
	v = _v()
	assert_eq(v.step(), BRaidView.STEP_PLAYBACK)
	assert_null(_node("StepPanel"), "playback shows no side panel")
	assert_not_null(_node("RoundBar"), "the round bar")
	assert_true(_words(_node("TickLabel")).begins_with(tr("ROUND %d/%d") % [1, (s.d["waves"] as Array).size()]), "ROUND 1/n")
	assert_true(_press("TickFast"), "2x")
	assert_true(v.playing and v.play_speed == BRaidView.PLAY_FAST, "2x plays fast")
	assert_true(_press("TickFast"), "2x again")
	assert_false(v.playing, "pressing the pace that plays pauses")
	assert_true(_press("TickEnd"), "END")
	assert_eq(v.tick, (game.gs.c.rev["frames"] as Array).size() - 1, "END shows the last tick")
	assert_true(_press("Primary"), "DONE")
	assert_ne(_v().step(), BRaidView.STEP_PLAYBACK)


func test_d_the_site_fell_and_the_raid_moved_on() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_SITE_FELL)
	assert_eq(v.step(), BRaidView.STEP_BRIEF)
	assert_eq(_words(_node("StopCount")), tr("STOP %d/%d") % [2, 3], "STOP 2/3")
	assert_eq(_chip("A3"), "fell", "the target struck FELL")
	assert_eq(_chip("C1"), "cur", "the next stop is fought")
	assert_true(_words(_node("SiteFell")).contains("A3"), "A3 FELL sticker")
	var b: Dictionary = game.gs.raid.route_banner()
	if b.has("carry"):
		assert_true(_words(_node("Carried")).contains(str(int(b["carry"]["units"]))), "the units carried")
	assert_eq(String(v.buttons["Primary"].text), tr("TO THE STOP"), "a later stop has no Field Supply")


func test_e_the_hq_stop() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_HQ_PLAN)
	if v.step() == BRaidView.STEP_PLAYBACK:
		assert_true(_press("Primary"), "DONE closes the last round's playback")
		v = _v()
	assert_eq(v.step(), BRaidView.STEP_PLAN)
	var b: Dictionary = game.gs.raid.route_banner()
	assert_true(bool(b["hq_stop"]), "the HQ stop")
	assert_eq(_chip("HQ"), "cur", "our HQ is fought")
	assert_not_null(_node("HqCrewOnly"), "HQ crew only")
	# RS1b pass 9 (judge raid_ig12): the HQ stop's rules share one plate; the board knows the stop is our HQ
	assert_not_null(_node("StopRules"), "one stop-rules plate")
	assert_true(_node("StopRules").is_ancestor_of(_node("HqCrewOnly")), "HQ crew only is on the plate")
	assert_true(game.gs.raid.at_hq_stop(), "at_hq_stop agrees with the banner")
	var want: String = tr("HQ -%d") % int(b["hq_minus"]) if int(b["reach_hq"]) > 0 else tr("HQ safe")
	assert_eq(_words(_node("HqForecast")), want, "the rules' HQ forecast")
	assert_eq(int(v.moments.data["hq_minus"]), int(b["hq_minus"]) if int(b["reach_hq"]) > 0 else 0, "the tape strikes what the forecast takes")
	# SC5f: the raid outcome forecast is dev-only: with the dev strip off the player's HQ tape strikes nothing in the plan step
	v.dev = false
	assert_eq(int(v.moments_data()["hq_minus"]), 0, "dev strip off: no hq_minus reaches the player's HQ tape")
	v.dev = true
	assert_true(_press("Primary"), "SEND IT")
	v = _v()
	if v.step() == BRaidView.STEP_PLAYBACK:
		assert_true(_press("TickEnd"), "END")
		var leaked: int = 0
		for p in game.gs.c.rev.get("paths", []):
			leaked += int(p.get("leaked", 0))
		# critic r1 (raid 2): up to HQ_IN_TILES "-1" tiles, the rest rolled into one "HQ -n" sticker
		var box: Node = _node("HqIn")
		var tiles: int = mini(leaked, BRaidMoments.HQ_IN_TILES) + (1 if leaked > BRaidMoments.HQ_IN_TILES else 0)
		assert_eq(box.get_child_count() if box != null else 0, tiles, "a -1 per unit in, capped, the rest as HQ -n")
		if leaked > BRaidMoments.HQ_IN_TILES:
			assert_eq(_words(box.get_node("HqInSum")), tr("HQ -%d") % game.gs.raid.hq_hit_for(leaked), "the roll-up names the HQ damage those units cost (RB1: capped, not the unit count)")


func test_f_result_lost_and_held() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_LOST)
	assert_eq(v.step(), BRaidView.STEP_AFTER)
	assert_ne(String(game.gs.c.after["grade"]), BCampaignRaid.GRADE_HELD)
	assert_not_null(_node("TargetAcquired"), "TARGET ACQUIRED")
	assert_null(_node("ResultHeld"))
	var dmg: int = int(game.gs.c.after["hqDmg"])
	if dmg > 0:
		assert_eq(_words(_node("HqMinus")), tr("HQ -%d") % dmg, "HQ -n")
	assert_not_null(_node("FactsPanel"), "the report stays (art's seam)")
	v = _open(HELD_FILE, AT_HELD)
	assert_eq(v.step(), BRaidView.STEP_AFTER)
	assert_eq(String(game.gs.c.after["grade"]), BCampaignRaid.GRADE_HELD)
	assert_null(_node("ResultHeld"), "CO2-b6: HELD is said once, by the report")
	assert_not_null(_node("RouteCalledOff"), "the rest of the route is called off")
	assert_null(_node("TargetAcquired"))
	var b: Dictionary = game.gs.raid.route_banner()
	if not b.is_empty():
		assert_eq(_chip(String((b["stops"] as Array)[int(b["stop"]) - 1])), "held", "the held stop's chip is lime")


## SC2b (A-159 item 1): the review's panels are compact cards; "not placed" is ONE amber chip per roster entry (its count),
## the briefing's slots and operatives are cards / rows (EVACUATE on the operative's row), the step panel takes its
## content's height, and the host's status line is not drawn twice beside the raid's own bar (item 5).
func test_g_review_panels_are_compact() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_REVIEW)
	assert_not_null(_node("CrewPanel"), "the crew seam")
	assert_not_null(_node(BRaidRoster.NODE_NAME), "the roster of polaroids")
	assert_not_null(_node(BRaidCorpCard.NODE_NAME), "the corp card")
	assert_null(_node("ItemTray"), "the briefing has no shelf")
	var slots: Array = game.gs.c.rctx["slots"]
	assert_not_null(_node("SlotCard_%s" % String((slots[0] as Dictionary)["id"])), "a card per slot")
	for o in game.gs.c.crew:
		var row: Node = _node("Who_%d" % o.id)
		assert_not_null(row, "a row per operative")
		assert_not_null(row.find_child("Move_evac_%d" % o.id, true, false), "EVACUATE sits on the operative's row")
	var panel: Control = _node("StepPanel") as Control
	assert_lte(panel.size.y, v._side_rect().size.y + 0.5, "the panel never exceeds its column")
	# HUD1: the host's HUD bar is the raid screen's one bar (HQ, credits, Heat once): the raid view draws no tape or chip of its own
	assert_true(game.hud.visible, "the HUD bar shows over the raid")
	assert_null(_node("HqTape"), "the raid has no HQ tape of its own")
	assert_null(_node("HeatChip"), "the raid has no Heat chip of its own")


## SC2b (A-159 item 3): the after-action report is a page that slides in after the map moment, its time from the motion
## table (`raid_report_in`: about 1 s of delay), and the tilted stamp stays clear of its column.
func test_h_report_follows_the_moment_and_clears_the_stamp() -> void:
	var e: UiMotionEntryData = Motion.entry(&"raid_report_in")
	assert_not_null(e, "the report's slide is a motion entry")
	assert_gte(e.delay, 0.8, "the report waits for the map moment")
	assert_lte(e.delay, 1.5, "about a second")
	var v: BRaidView = _open(LOST_FILE, AT_LOST)
	var stamp: Control = _node("TargetAcquired") as Control
	assert_not_null(stamp)
	assert_not_null(_node("FactsPanel"))
	assert_lte(stamp.position.x + stamp.size.x, v._side_rect().position.x + 0.5, "the stamp ends before the report's column")


## SC2b (A-159 item 4): the resupply's TRAIN / mods / merges are glyph cards like the supply tiles (they keep their moves).
func test_i_plan_cards() -> void:
	_open(LOST_FILE, AT_PLAN)
	var cards: Node = _node("ShopCards")
	assert_not_null(cards, "a card grid")
	var trains: int = 0
	for b in _buttons(cards):
		if String((b as Button).get_meta("move", "")).begins_with("train:"):
			trains += 1
	assert_gt(trains, 0, "TRAIN is a card")


## SC5c (B5 hybrid): credits show once while planning ("N cr left" in the shelf header, no top chip), every offer stays a tile
## (a refused one dimmed, never hidden), the corp card says ROUND r / R and INTERCEPTED, and Z is the undo key.
func test_j_shelf_and_card() -> void:
	var v: BRaidView = _open(LOST_FILE, AT_PLAN)
	var s: BRaidState = game.gs.c.rs
	assert_null(_node("CreditsChip"), "no second credits chip")
	var off: int = 0
	for pc in v.model.pieces():
		if int(pc["at"]) < 0:
			off += 1
	var tray: Node = _node("ItemTray")
	assert_not_null(tray, "the shelf's NOT PLACED tray")
	var tiles: Array = []
	_collect(tray, "Hold_", tiles)
	assert_eq(tiles.size(), off, "one tile per piece off the board")
	# Judge raid_ig11 item 7: ITEMS n shows n tiles, none scrolled out of the tray.
	var tr_rect: Rect2 = (tray as Control).get_global_rect()
	for t in tiles:
		var tc: Control = t as Control
		assert_true(tc.get_global_rect().end.x <= tr_rect.end.x + 1.0, "%s shows inside the tray" % tc.name)
	for n in range(1, 8):
		assert_true(BRaidShelf.TRAY_PAD + n * BRaidShelf.tray_pitch(n) <= BRaidShelf.tray_width(n) + 0.01, "%d pieces fit the tray" % n)
		assert_true(BRaidShelf.tray_pitch(n) >= BRaidShelf.TILE.x, "%d pieces never overlap" % n)
	# Judge raid_ig10 item 6: every tray and offer caption fits its column whole; none is cut with an ellipsis.
	for host in [tray, _node("SupplyTiles")]:
		for l in _labels(host):
			var lb: Label = l as Label
			if lb.text == "":
				continue
			if lb.get_parent() != null and lb.get_parent().name == "NotDocked":
				continue  # RAIDUX1: the undocked sticker is a mark, not a caption (checked in its capture)
			assert_false(lb.text.contains("…") or lb.text.ends_with("..."), "no ellipsis: %s" % lb.text)
			assert_ne(lb.text_overrun_behavior, TextServer.OVERRUN_TRIM_ELLIPSIS, "never trimmed: %s" % lb.text)
			var f: Font = lb.get_theme_font("font")
			var px: int = lb.get_theme_font_size("font_size")
			assert_true(f.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= lb.size.x + 1.0 or lb.size.x == 0.0,
				"%s fits its column (%d px)" % [lb.text, px])
	assert_eq(_words(_node("CreditsLeft")), tr("RAID BUDGET %d") % int(s.d.get("credits", 0)), "the shelf names the raid's own budget, not cr")
	assert_not_null(_node("SupplyTabs"), "the upgrades are a tab of the shelf")
	assert_null(_node("UpgradesStrip"), "no second strip over the shelf")
	for i in (s.d.get("shop", []) as Array).size():
		if s.d["shop"][i] != null:
			assert_true(v.buttons.has("buy:%d" % i), "offer %d is a tile, affordable or not" % i)
	var card: BRaidCorpCard = _node(BRaidCorpCard.NODE_NAME) as BRaidCorpCard
	assert_not_null(card)
	assert_eq(card.rounds, (s.d.get("waves", []) as Array).size(), "ROUND r / R: R is the raid's rounds")
	var ev := InputEventKey.new()
	ev.keycode = KEY_Z
	ev.pressed = true
	var undo: Button = v.buttons.get("undo")
	assert_not_null(undo, "UNDO is a control")
	var n0: int = game.gs.inputs.size()
	if not undo.disabled:
		v._unhandled_key_input(ev)
		assert_eq(game.gs.inputs.size(), n0 + 1, "Z is one undo")


func _collect(n: Node, nm: String, out: Array) -> void:
	if String(n.name).begins_with(nm):
		out.append(n)
	for ch in n.get_children():
		_collect(ch, nm, out)


func _labels(n: Node) -> Array:
	var out: Array = []
	if n == null:
		return out
	if n is Label:
		out.append(n)
	for ch in n.get_children():
		out.append_array(_labels(ch))
	return out


func _buttons(n: Node) -> Array:
	var out: Array = []
	if n is Button:
		out.append(n)
	for ch in n.get_children():
		out.append_array(_buttons(ch))
	return out
