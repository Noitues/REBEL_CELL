extends GutTest
## S8c flow test of the raid screen (CP-001.1: one flow test per screen; raids PROVISIONAL): a site raid (golden
## seed 3, raid 1) and the PURGE road raid (golden seed 2, raid 4, its planning as the golden's bot set it), each
## loaded through the top bar's LOAD from a save at its briefing, then played through the raid view's own controls:
## briefing (work order, evacuate, deploy), planning
## (hold a weapon, refused slot worded, dock on a lit slot, ranges on hover, shop with refusals red before the press,
## undo inside the round), playback (tick frames, kills with who did them, chain callouts), aftermath (facts, no
## grade). The readability checklist (PORT_SPEC 7.3) is named item by item in the asserts.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SAVE := "user://gut_raid_b.save"
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const MAX_ROUNDS := 12

var game: BGame = null
## Readability checklist items seen (name -> count), reported at the end of each raid.
var seen: Dictionary = {}


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	game.set_dev_strip(true)  # DV1: the dev strip is off by default; this test drives its controls
	seen.clear()


func after_each() -> void:
	BView.free_buried()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## A golden campaign replayed to raid `ri`'s briefing, saved, and loaded through the top bar's LOAD button.
func _load_brief(file: String, ri: int) -> void:
	var at: int = int(Golden.raids_of(file)[ri]["brief"]["at"])
	_load_at(file, at + 1, BCampaignState.SCREEN_BRIEF)


## A golden campaign replayed up to move `stop` (not applied), saved, and loaded through the top bar's LOAD button (in a raid: shown as it is).
func _load_at(file: String, stop: int, screen: String) -> void:
	var r: Dictionary = Golden.replay(file, [], stop)
	assert_eq(String(r["diff"]), "", "%s replays to move %d" % [file, stop])
	var gs: BCampaignSession = r["session"]
	assert_eq(gs.c.screen, screen, "the golden stops on the %s screen" % screen)
	if BOldRaidSave.is_inside(gs):  # LOAD leaves an old raid (test_old_raid_save.gd): its screen is shown without it
		game.gs = gs
		game.refresh()
	else:
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
		f.close()
		var load_b: Button = game.find_child("Menu_LOAD", true, false)
		load_b.pressed.emit()
	assert_eq(game.gs.c.screen, screen, "the %s screen is open" % screen)
	assert_true(game.view is BRaidView, "the %s screen is the raid view" % screen)


func _view() -> BRaidView:
	return game.view as BRaidView


## Presses the control `id` of the raid view (a move id or a control id); false when it is missing or disabled.
func _press(id: String) -> bool:
	var b: Variant = _view().buttons.get(id)
	if not (b is Button) or (b as Button).disabled:
		return false
	var before: BRaidView = _view()
	(b as Button).pressed.emit()
	_answer_send_question(before)
	return true


## RAIDUX1: SEND IT with a weapon undocked asks first; these flows mean to send (SEND).
func _answer_send_question(v: BRaidView) -> void:
	if v != null and is_instance_valid(v) and v.send_dialog != null and is_instance_valid(v.send_dialog):
		v.send_dialog.confirmed.emit()
		BView.bury(v.send_dialog)
		v.send_dialog = null


## Every disabled move button carries its reason (tooltip) and a red short word beside it.
func _refusals_worded() -> void:
	for id in _view().buttons:
		var b: Variant = _view().buttons[id]
		if b is Button and (b as Button).disabled and (b as Button).has_meta("move") and id != "undo" and id != "Primary":
			assert_ne(UiTip.noted(b as Button), "", "refused %s has its reason before the press" % id)
			seen["why_before_press"] = int(seen.get("why_before_press", 0)) + 1


func _brief() -> void:
	var v: BRaidView = _view()
	assert_eq(v.step(), BRaidView.STEP_BRIEF)
	# Wave preview: the incoming waves as pictures (one row per round, glyphs per lane and kind) before deploying.
	var st: BRaidState = v.shown_state()
	var units: int = 0
	for w in st.d["waves"]:
		for u in w:
			if not bool(u.get("cut", false)):
				units += 1
	assert_gt(v.order.rows.size(), 0, "wave preview: the work order has rows")
	assert_eq(BRaidWorkOrder.unit_count(v.order.rows), units, "wave preview: every incoming unit is drawn")
	seen["wave_preview"] = v.order.rows.size()
	# Paths and the HQ visible before placing.
	assert_gt(v.board.rs.grid.paths.size(), 0, "routes drawn at the briefing")
	var dg: String = str(game.gs.digest())
	v.refresh(game.gs)
	assert_eq(str(game.gs.digest()), dg, "the briefing preview changes nothing")
	_refusals_worded()
	# v42: every slot kind button carries the rules' refusal before the press (BCampaignRaid.slot_why).
	for sl in game.gs.c.rctx.get("slots", []):
		for kd in game.gs.cr.slot_kinds:
			var m: String = "slot:%s@%s" % [String(sl["id"]), kd]
			var why: Dictionary = game.gs.raid.slot_why(String(sl["id"]), kd)
			assert_eq((v.buttons[m] as Button).disabled, not why.is_empty(), "%s refused before the press as the rules say" % m)
			seen["slot_why"] = int(seen.get("slot_why", 0)) + 1
	assert_eq(v.order.round_now, 0, "the briefing's order has no round now")
	assert_eq(v.raid_corp(), StringName(game.gs.c.corp.to_lower()), "the raid names the campaign's corp")
	assert_eq(v.look_skin().board_look.corp, String(v.raid_corp()), "the look draws the raid's corp")
	_crew_ids_match(v)
	var n0: int = game.gs.inputs.size()
	assert_true(_press("Primary"), "DEPLOY")
	assert_eq(game.gs.inputs.size(), n0 + 1)
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_RAID, "deployed")


func _plan(first: bool) -> void:
	var v: BRaidView = _view()
	assert_eq(v.step(), BRaidView.STEP_PLAN)
	# A talent offer blocks every move but the pick: take the first one through its button.
	for o in game.gs.c.rs.d["ops"]:
		while not (o.get("offers", []) as Array).is_empty():
			if not _press("talent:%d@0" % int(o["id"])):
				fail_test("pick %s's talent" % String(o["cs"]))
				break
			o = game.gs.c.rs.d["ops"].filter(func(x: Dictionary) -> bool: return int(x["id"]) == int(o["id"]))[0]
	v = _view()
	_refusals_worded()
	var gs: BCampaignSession = game.gs
	if first:
		# A refused slot: held weapon, a cell that is not its slot, worded by the rules, no move sent.
		for pc in v.model.pieces():
			if String(pc["kind"]) != BRaidPlaceModel.WEAPON:
				continue
			var pid: String = String(pc["id"])
			assert_true(_press("hold:" + pid), "hold %s" % pid)
			v = _view()
			assert_eq(v.board.held, pid, "the board shows the held piece")
			# The dock ring only where it limits something (set 8 radius_limits): drawn exactly when some route (street) cell
			# is not a slot of the held piece; a post whose slots cover the whole route draws no ring.
			var lit_now: Dictionary = {}
			for sc in v.model.slots(pid):
				lit_now[sc] = true
			var some_out: bool = false
			for rc in gs.c.rs.grid.cells:
				if rc.road and not rc.hq and rc.entry < 0 and not lit_now.has(rc.id):
					some_out = true
			assert_eq(v.model.radius_limits(pid), some_out, "the dock ring is drawn only where it limits something")
			seen["radius_limits"] = 1
			var legal0: Array[int] = v.model.targets(pid)
			var bad: int = -1
			for c in gs.c.rs.grid.cells.size():
				if not legal0.has(c) and c != int(pc["at"]):
					bad = c
					break
			if bad >= 0:
				var n0: int = gs.inputs.size()
				v.board.set_hover(bad)
				v.click_cell(bad)
				assert_eq(game.gs.inputs.size(), n0, "a refused slot sends no move")
				assert_eq(game.refusal_text(), BWords.why(v.model.why(pid, bad)), "the refusal is worded by the rules")
				assert_ne(game.refusal_text(), "")
				seen["refusal_worded"] = 1
			v.hold("")
			break
		# Ranges per piece: every docked weapon shows its reach on hover.
		for pc in v.model.pieces():
			if String(pc["kind"]) == BRaidPlaceModel.WEAPON and int(pc["at"]) >= 0:
				v.board.set_hover(int(pc["at"]))
				if not v.model.act_of(String(pc["id"])).is_empty():
					assert_gt(v.model.reach_cells(v.model.act_of(String(pc["id"]))).size(), 0, "a docked piece's reach")
					seen["ranges_per_piece"] = int(seen.get("ranges_per_piece", 0)) + 1
	for pc in v.model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON or int(pc["at"]) >= 0:
			continue
		var pid: String = String(pc["id"])
		assert_true(_press("hold:" + pid), "hold %s" % pid)
		v = _view()
		assert_eq(v.held, pid)
		var lit: Array[int] = v.model.slots(pid)
		var legal: Array[int] = v.model.targets(pid)
		if legal.is_empty():
			v.hold("")
			continue
		assert_true(lit.size() >= legal.size() or not v.model.dock_on(), "lit slots cover the legal ones")
		var c0: int = legal[0]
		v.board.set_hover(c0)
		var reach: Array[int] = v.model.reach_cells(v.model.act_of(pid, c0))
		var n1: int = game.gs.inputs.size()
		v.click_cell(c0)
		assert_eq(game.gs.inputs.size(), n1 + 1, "docking is one move")
		v = _view()
		assert_eq(v.model.piece_at(c0), pid, "%s on its slot" % pid)
		v.board.set_hover(c0)
		var act: Dictionary = v.model.act_of(pid)
		if not act.is_empty():
			assert_gt(v.model.reach_cells(act).size(), 0, "ranges per piece: the docked piece shows its reach")
			assert_eq(v.model.reach_cells(act), reach, "the hovered slot's reach = the docked reach")
			seen["ranges_per_piece"] = int(seen.get("ranges_per_piece", 0)) + 1
	# Shop: buy the first affordable weapon, then undo it (undo stays inside the round).
	if first:
		for id in v.buttons:
			if String(id).begins_with("buy:") and _press(String(id)):
				var cr: int = int(game.gs.c.rs.d["credits"])
				assert_true(_press("undo"), "UNDO after a buy")
				assert_gt(int(game.gs.c.rs.d["credits"]), cr, "undo gave the credits back")
				seen["undo_in_round"] = 1
				break


func _playback() -> void:
	var v: BRaidView = _view()
	assert_eq(v.step(), BRaidView.STEP_PLAYBACK, "a round opens its playback")
	var ev: Dictionary = game.gs.c.rev
	var frames: Array = ev["frames"]
	assert_gt(frames.size(), 0)
	for t in frames.size():
		v.set_tick(t)
		assert_eq(v.board.frame, frames[t], "tick %d shown" % (t + 1))
		for cl in frames[t]["calls"]:
			assert_ne(String(cl["nm"]), "", "chain callout named")
			seen["chain_callouts"] = int(seen.get("chain_callouts", 0)) + 1
	assert_eq(v.order.round_now, int(ev["round"]), "playback: the order's round_now is the round the strip shows")
	assert_eq(v.look_skin().strip_look.round_now, v.order.round_now, "the strip and the order show one round")
	for kl in ev["kills"]:
		assert_ne(String(kl.get("by", kl.get("how", ""))), "", "every kill says who did it")
		seen["kill_reasons"] = int(seen.get("kill_reasons", 0)) + 1
	assert_true(game.gs.c.rundo.is_empty(), "a round is a checkpoint: nothing to undo across it")
	var r: Dictionary = game.gs.move("undo")
	assert_false(bool(r["ok"]), "undo never crosses a round")
	_press("Primary")
	assert_ne(_view().step(), BRaidView.STEP_PLAYBACK, "DONE closes the playback")


func _after() -> void:
	var v: BRaidView = _view()
	assert_eq(v.step(), BRaidView.STEP_AFTER)
	var facts: GridContainer = v.find_child("Facts", true, false)
	assert_not_null(facts, "facts result panel")
	var words: PackedStringArray = []
	for ch in facts.get_children():
		words.append((ch as Label).text)
	for want in ["HELD", "LEAKED", "SITES LOST", "HQ DAMAGE", "WEAPONS KEPT", "RELICS", "CREW"]:
		assert_true(words.has(want), "facts result has %s" % want)
	for w in words:
		assert_false(w in ["A", "B", "C", "D", "F", "S"], "no letter grade")
	seen["facts_result"] = words.size() / 2
	var data: Dictionary = (v.find_child("FactsPanel", true, false) as Control).get_meta("facts", {})
	assert_eq(int(data.get("killed", -1)), int(game.gs.c.after["killed"]), "FactsPanel: the facts as data")
	assert_eq(int((data.get("result", {}) as Dictionary).get("leaked", -1)), int(game.gs.c.after["leaked"]), "FactsPanel: the result fields")
	_press("relic:skip")
	for o in game.gs.c.crew:
		if not o.offers.is_empty():
			_press("talent:%d@0" % o.id)
	assert_true(_press("Primary"), "CONTINUE")
	assert_false(game.view is BRaidView and game.gs.c.screen in [BCampaignState.SCREEN_AFTER, BCampaignState.SCREEN_BRIEF], "the aftermath closes")


func _play_raid(file: String, ri: int, golden_setup: bool = false) -> void:
	_load_brief(file, ri)
	_brief()
	if golden_setup:
		# The raid as the golden's bot planned it (a winning setup: kills and chains to read), loaded at its first round.
		var mv: Array = (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(file))) as Dictionary)["moves"]
		_load_at(file, mv.find("round", int(Golden.raids_of(file)[ri]["brief"]["at"])), BCampaignState.SCREEN_RAID)
	var rounds: int = 0
	while game.gs.c.screen == BCampaignState.SCREEN_RAID and game.gs.c.rs.d.get("result") == null and rounds < MAX_ROUNDS:
		_plan(rounds == 0)
		assert_true(_press("Primary"), "SEND IT")
		rounds += 1
		_playback()
	assert_lt(rounds, MAX_ROUNDS, "the raid ends")
	assert_eq(_view().buttons["Primary"].get_meta("move"), "continue", "a finished raid pins CONTINUE")
	assert_true(_press("Primary"))
	# v47 routes: a fallen stop moves on; the next stop's briefing (its banner), DEPLOY, its rounds, CONTINUE
	var stops: int = 0
	while game.gs.c.screen == BCampaignState.SCREEN_BRIEF and stops < 3:
		stops += 1
		assert_not_null(_view().find_child("StopBanner", true, false), "a later stop's briefing shows the stop banner")
		assert_true(_press("Primary"), "DEPLOY at the next stop")
		var r2: int = 0
		while game.gs.c.screen == BCampaignState.SCREEN_RAID and game.gs.c.rs.d.get("result") == null and r2 < MAX_ROUNDS:
			assert_true(_press("Primary"), "SEND IT")
			r2 += 1
			_playback()
		assert_true(_press("Primary"), "CONTINUE")
	seen["stops"] = stops
	_after()
	gut.p("%s raid %d: %d rounds, checklist %s" % [file, ri + 1, rounds, str(seen)])
	for item in ["wave_preview", "why_before_press", "refusal_worded", "ranges_per_piece", "facts_result"]:
		assert_true(seen.has(item), "readability checklist: %s" % item)


## Every raid op maps to the crew operative of its callsign (the look's crew id seam).
func _crew_ids_match(v: BRaidView) -> void:
	var ops: Array = v.shown_state().d["ops"]
	for o in ops:
		var cid: int = v.crew_id_of(int(o["id"]))
		assert_gt(cid, -1, "op %s has a crew id" % String(o["cs"]))
		var hit: Array = game.gs.c.crew.filter(func(x: BOperativeState) -> bool: return x.id == cid)
		assert_eq(String(hit[0].cs) if not hit.is_empty() else "", String(o["cs"]), "op %d -> crew %d" % [int(o["id"]), cid])
	seen["crew_ids"] = ops.size()


func test_site_raid_through_the_screen() -> void:
	# v45 goldens: seed 2's first raid fields no weapon (nothing to refuse or range); seed 3's first raid does.
	_play_raid("02_seed3_won.json", 0)


func test_purge_road_raid_through_the_screen() -> void:
	# v47 (routeRule 1): the Heat 100 raid is a routed site raid, no PURGE (the road raid flow stays for routeRule 0)
	_play_raid("01_seed2_won.json", 2, true)
	assert_false(game.gs.c.raids[-1].get("purge", false), "v47: no PURGE, the Heat 100 raid is routed")
	assert_true(seen.has("kill_reasons"), "readability checklist: kills say who did them")
	assert_true(seen.has("chain_callouts"), "readability checklist: chain callouts")


func test_restart_raid_goes_back_to_the_raid_start() -> void:
	_load_brief("01_seed2_won.json", 0)
	_press("Primary")
	var n: int = game.gs.inputs.size()
	_press("reroll")
	assert_true(_press("RestartRaid"), "RESTART RAID")
	assert_lt(game.gs.inputs.size(), n + 1, "the raid starts over")
	assert_true(game.view is BRaidView)


## SC4f: RESTART RAID and the planning forecast chips (HOLDS / FALLS / HQ) draw only while the dev strip is shown; UNDO stays.
func test_restart_and_forecast_chips_are_dev_only() -> void:
	_load_brief("01_seed2_won.json", 0)
	_press("Primary")
	assert_true(game.dev_strip)
	assert_true(_view().buttons.has("RestartRaid"), "strip on: RESTART RAID")
	var fc := func() -> int:
		var n: int = 0
		for id in ["Falls", "Holds", "HqForecast"]:
			if _view().moments.find_child(id, true, false) != null:
				n += 1
		return n
	assert_gt(fc.call(), 0, "strip on: the planning forecast chip")
	game.set_dev_strip(false)
	assert_true(game.view is BRaidView)
	assert_false(_view().buttons.has("RestartRaid"), "strip off: no RESTART RAID")
	assert_true(_view().buttons.has("undo"), "UNDO stays a player control")
	assert_eq(fc.call(), 0, "strip off: no forecast chip")
	game.set_dev_strip(true)
	assert_true(_view().buttons.has("RestartRaid"))


## v42 route slots (golden seed 2, briefing 2 (v47: raid 1 stop 2) as its bot planned it: a street device in hand, one on the map, weapons docked):
## a held street device lights the route slots, the weapon-held ones too, refused as "weapon here"; a held weapon is
## refused by the slot the barricade holds; both refusals carry the rules' sentence and send no move. The roster's
## gear tags hold a weapon (the hold seam).
func test_v42_route_slots_for_devices_and_weapons() -> void:
	var file: String = "01_seed2_won.json"
	var mv: Array = (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(file))) as Dictionary)["moves"]
	_load_at(file, mv.find("round", int(Golden.raids_of(file)[1]["brief"]["at"])), BCampaignState.SCREEN_RAID)
	var v: BRaidView = _view()
	var s: BRaidState = game.gs.c.rs
	var dev: String = ""
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.DEVICE and int(pc["at"]) < 0 and RaidDock.slot_piece(s, game.gs.RK, String(pc["key"])):
			dev = String(pc["id"])
	assert_ne(dev, "", "a street device in hand")
	assert_true(_press("hold:" + dev), "hold the device")
	v = _view()
	var lit: Array[int] = v.model.slots(dev)
	assert_gt(lit.size(), 0, "a held street device lights route slots")
	var wcell: int = -1
	for c in lit:
		if RaidDock.weapon_on(s, c):
			wcell = c
			break
	assert_gt(wcell, -1, "the weapon-held slots light too")
	var why: Dictionary = v.model.why(dev, wcell)
	assert_eq(String(why.get("why", "")), RaidDock.WHY_SLOT_PIECE, "a weapon's slot refuses the device")
	var n0: int = game.gs.inputs.size()
	v.click_cell(wcell)
	assert_eq(game.gs.inputs.size(), n0, "the refused slot sends no move")
	assert_eq(game.refusal_text(), BWords.why(why), "refused in the view's sentence")
	assert_false(game.refusal_text().to_lower().contains("lever"), "no lever name in the refusal")
	v.hold("")
	# A weapon refused by the slot a street device holds.
	var dcell: int = -1
	for d in s.d.get("dev", []):
		if RaidDock.slot_piece(s, game.gs.RK, String(d["k"])) and int(d["hp"]) > 0:
			dcell = int(d["cell"])
	assert_gt(dcell, -1, "a street device on the map")
	var wpid: String = ""
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON and v.model.slots(String(pc["id"])).has(dcell):
			wpid = String(pc["id"])
			break
	assert_ne(wpid, "", "a weapon whose slots include the device's")
	var wwhy: Dictionary = v.model.why(wpid, dcell)
	assert_eq(String(wwhy.get("why", "")), RaidDock.WHY_SLOT_PIECE, "the device's slot refuses the weapon")
	assert_false(BWords.why(wwhy).to_lower().contains("lever"), "no lever name in a player sentence")
	assert_ne(BWords.why(wwhy), "", "worded")
	# The gear tags are a hold seam: pressing one holds that weapon, pressing it again drops it.
	var crew: RaidCrewLook = v.look_skin().crew_look
	var tag_pid: String = ""
	var at: Vector2 = Vector2.ZERO
	for i in crew.roster.size():
		var gear: Array = crew.roster[i]["weapons"]
		if not gear.is_empty() and String(gear[0]["pid"]) != "":
			tag_pid = String(gear[0]["pid"])
			at = crew.tag_centre(i, 0)
			break
	assert_ne(tag_pid, "", "a fielded operative's gear tag carries its piece id")
	assert_eq(crew.tag_at(at), tag_pid, "the tag is found under its centre")
	crew.gear_pressed.emit(tag_pid)
	assert_eq(_view().held, tag_pid, "pressing a gear tag holds that weapon")
	_view().look_skin().crew_look.gear_pressed.emit(tag_pid)
	assert_eq(_view().held, "", "pressing it again drops it")
	_crew_ids_match(_view())


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
