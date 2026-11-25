extends GutTest
## SY6d flow test (CP-001.1, raids PROVISIONAL): a seeded campaign in CITY MODE (the game's real mode: the city map, the
## netrun streets on real buildings, raid routes from the real city route) played from the title by the on-screen
## controls only. A plain chooser (tests/helpers/b_flow_driver.gd for the map, street, fights, rewards, safehouse and
## events; the raid's own buttons for the briefing, planning, playback and aftermath) picks each move from what the
## screen shows, and the test presses its control. It plays until it has covered a netrun on a real street, a multi-stop
## raid on the city route, a city merge and an armory buy (or the campaign ends, or MAX_STEPS). A move with no enabled
## control on screen, or a screen the chooser has nothing for, is a dead end; the test lists them and fails. 0 orphans.
## test_b_campaign_mouse replays the golden campaign in golden mode (city route stops differ from the page's grid path).

const SCENE := "res://scenes/b/b_game.tscn"
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SEED := 5
const MAX_STEPS := 6000
const MAX_BUYS := 8
const SAVE := "user://gut_city_campaign_mouse_b.save"

var game: BGame = null
var dead: PackedStringArray = []
var screens: Dictionary = {}
## Coverage: "street" (a netrun room on a real building), "later_stop" (a city-route raid's next stop briefed), "merge",
## "buy", plus counts.
var cov: Dictionary = {}
var buys: int = 0
## Orphans that existed before this test built its game: GUT keeps the previous script's test instance (and its
## awaiter node) until after the next script has started, so they are not this test's to count (DE1).
var orphans0: int = 0


func before_each() -> void:
	orphans0 = Node.get_orphan_node_ids().size()
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	dead.clear()
	screens.clear()
	cov.clear()
	buys = 0


func after_each() -> void:
	BView.free_buried()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## The enabled, visible Button under `n` whose move is `m` (button meta, or a screen's `buttons` map).
func _find(n: Node, m: String) -> Button:
	var map: Variant = n.get("buttons") if n is Control else null
	if map is Dictionary and (map as Dictionary).has(m):
		var b0: Variant = (map as Dictionary)[m]
		if b0 is Button and is_instance_valid(b0) and (b0 as Button).is_visible_in_tree() and not (b0 as Button).disabled:
			return b0
	for ch in n.get_children():
		if ch is Button and String(ch.get_meta("move", "")) == m and (ch as Button).is_visible_in_tree() and not (ch as Button).disabled:
			return ch
		if ch is Button and m == TakeoverSession.MOVE_END and ch.name == "Commit" and not (ch as Button).disabled:
			return ch
		var f: Button = _find(ch, m)
		if f != null:
			return f
	return null


## Every enabled, visible move button under `n` whose move starts with `pre`, in tree order.
func _all(n: Node, pre: String, out: Array[Button]) -> Array[Button]:
	for ch in n.get_children():
		if ch is Button and String(ch.get_meta("move", "")).begins_with(pre) and (ch as Button).is_visible_in_tree() and not (ch as Button).disabled:
			out.append(ch)
		_all(ch, pre, out)
	return out


## Presses the control of move `m` on the shown screen; false = no enabled control (a dead end).
func _press(m: String) -> bool:
	var v: Control = game.view
	var sc: String = game.gs.c.screen
	if sc == BCampaignState.SCREEN_FIGHT and m.begins_with("play:"):
		var rest: String = m.substr(5)
		var hi: int = int(rest.get_slice("@", 0))
		var at: String = rest.get_slice("@", 1) if rest.contains("@") else ""
		if at == "+1" or at == "-1":
			v.call("press_card", hi)
			# PTH1 CB25: the held NUDGE is dropped on its arrow (a click on it)
			var arrow: NudgeArrow = game.view.find_child("Nudge_cw" if at == "+1" else "Nudge_ccw", true, false) as NudgeArrow
			if arrow == null:
				return false
			arrow.chosen.emit(arrow.dir)
			return true
		v.call("set_hover", int(at) if at != "" else -1)
		v.call("press_card", hi)
		return true
	if sc == BCampaignState.SCREEN_MAP and m.begins_with("site:"):
		_close_overlay()
		v.set("sel_op", int(m.get_slice("@", 1)))
		v.call("click_site", m.substr(5).get_slice("@", 0))
		return true
	if sc == BCampaignState.SCREEN_NETRUN and m.begins_with("go:"):
		v.call("click_room", int(m.substr(3)))
		return true
	if sc == BCampaignState.SCREEN_MAP and (m.begins_with("arm:w:") or m.begins_with("lmerge:")):
		# the armory and merge buttons belong to the picked operative: pick it on the crew list first
		var oid: int = int(m.get_slice("@", 1).get_slice(":", 0)) if m.begins_with("arm:") else int(m.get_slice(":", 1))
		_close_overlay()
		var ob: Button = game.view.find_child("Op_%d" % oid, true, false) as Button
		if ob != null and not ob.button_pressed:
			ob.pressed.emit()
		v = game.view
	# SC3: a reward / TERMINAL / lost page pick is a press on its card, tile or panel (it selects); CONTINUE sends it
	if v is BOfferView:
		(v as BOfferView).select_move(m)  # SC6a: only the selected deck sticker shows its UPGRADE / REMOVE / TRANSFORM
	if v is BRewardScreen:
		(v as BRewardScreen).select_move(m)
		if (v as BRewardScreen).skip_mode():  # PTR1 RW11: another reward is open, the foot sticker reads SKIP; this pick is sent alone
			(v as BRewardScreen).confirm()
			return true
	var b: Button = null
	if game.overlay != null:
		b = _find_in_overlay(m)
		if b == null:
			_close_overlay()
			v = game.view
	if b == null:
		b = _find(v, m)
	if b == null and v is BRewardScreen:
		b = v.find_child("Confirm", true, false) as Button
	if b == null and game.overlay == null:
		b = _through_doors(v, m)
	if b == null:
		return false
	b.pressed.emit()
	return true


## SC1b: the HQ workshop screens select a pick on press (BWorkshopScreen.select_move), as test_b_campaign_mouse.
func _find_in_overlay(m: String) -> Button:
	if game.overlay is BWorkshopScreen:
		(game.overlay as BWorkshopScreen).select_move(m)
	return _find(game.overlay, m)


## SC1: recruit, weapons (STASH / armories, +SLOT, merges) and talents live on the HQ screens behind the map's CREW
## door (tabs RECRUIT / WEAPONS / TALENTS); the HQ upgrades behind `OpenHq`. Same doors as test_b_campaign_mouse.
func _through_doors(v: Control, m: String) -> Button:
	var door: Button = v.find_child("DoorCrew", true, false)
	if door != null:
		door.pressed.emit()
		for t in ["Tab_RECRUIT", "Tab_WEAPONS", "Tab_TALENTS"]:
			if not (game.overlay is BWorkshopScreen):
				break
			var tb: Button = game.overlay.find_child(t, true, false)
			if tb == null:
				break
			tb.pressed.emit()
			var b: Button = _find_in_overlay(m)
			if b != null:
				return b
		_close_overlay()
		v = game.view
	var open: Button = v.find_child("OpenHq", true, false)
	if open != null:
		open.pressed.emit()
		if game.overlay != null:
			if m.begins_with("station:"):
				# HQ2: the restation buttons moved from the map to the picked crew file of the HQ screen
				var cf: Button = game.overlay.find_child("Crew_%d" % int(m.substr(8).get_slice("@", 0)), true, false) as Button
				if cf != null:
					cf.pressed.emit()
			return _find(game.overlay, m)
	return null


func _close_overlay() -> void:
	if game.overlay != null:
		game.overlay.emit_signal("closed")


## The weapon kinds operative `o` holds (starters and locker), a merge needs three of one kind and star.
func _held_kinds(o: BOperativeState) -> Dictionary:
	var out: Dictionary = {}
	for k in o.starters:
		out[String(k)] = true
	for e in o.keep:
		out[String(e["k"])] = true
	return out


## One step on the map: a city merge when one is legal, a buy-and-merge, a buy of a kind the operative already holds
## (at most MAX_BUYS until a merge), one first buy of anything; else the flow driver's move. The chooser reads what
## the map's armory panel shows for each station's operatives (the rules' own refusals), the press goes through it.
func _map_step() -> String:
	var gs: BCampaignSession = game.gs
	if not gs.c.adv.is_empty():
		# after a won street the runner moves into the site just taken (stations spread along the city)
		return "advance:yes"
	var mm: Array[String] = gs.merge.moves()
	if not mm.is_empty():
		return mm[0]
	var A: BCampaignArmory = gs.armory
	var any: String = ""
	for S in A.stations():
		var st: String = S["id"]
		var of: Dictionary = A.offers(st)
		for op in S["ops"]:
			var hk: Dictionary = _held_kinds(op)
			for i in (of["w"] as Array).size():
				if of["w"][i] == null:
					continue
				var mv: String = "arm:w:%s:%d@%d" % [st, i, (op as BOperativeState).id]
				if A.why(BCampaignArmory.KIND_W, st, i, op.id, true).is_empty():
					return mv + ":m"
				if A.why(BCampaignArmory.KIND_W, st, i, op.id).is_empty():
					if hk.has(String(of["w"][i])):
						if buys < MAX_BUYS and not cov.has("merge"):
							return mv
					elif any == "":
						any = mv
	if any != "" and not cov.has("buy"):
		return any
	return Driver.next_move(gs)


## One step on a raid screen (briefing, planning, playback, aftermath) through the raid view's own controls; "" when
## the view shows nothing to press.
func _raid_step() -> String:
	var v := game.view as BRaidView
	if v == null:
		return ""
	var gs: BCampaignSession = game.gs
	match v.step():
		BRaidView.STEP_PLAYBACK:
			var done: Button = v.buttons.get("Primary")
			if done == null:
				return ""
			done.pressed.emit()
			return "@done"
		BRaidView.STEP_PLAN:
			if gs.c.rs.d.get("result") != null:
				return "continue"
			for o in gs.c.rs.d["ops"]:
				if not (o.get("offers", []) as Array).is_empty():
					return "talent:%d@0" % int(o["id"])
			for pc in v.model.pieces():
				if String(pc["kind"]) != BRaidPlaceModel.WEAPON or int(pc["at"]) >= 0:
					continue
				var pid: String = String(pc["id"])
				var legal: Array[int] = v.model.targets(pid)
				if legal.is_empty():
					continue
				var hb: Button = v.buttons.get("hold:" + pid)
				if hb == null or hb.disabled:
					continue
				hb.pressed.emit()
				v = game.view as BRaidView
				var c0: int = legal[0]
				for c in legal:
					if v.model.replaces_support(pid, c):
						c0 = c
						cov["replace_support"] = int(cov.get("replace_support", 0)) + 1
						break
				return "@dock:%s@%d" % [pid, c0]
			return "round"
		BRaidView.STEP_AFTER:
			var a: Dictionary = gs.c.after
			if not (a.get("relics", []) as Array).is_empty() and not bool(a.get("relicTaken", false)):
				return "relic:%s" % String(a["relics"][0])
			for o in gs.c.crew:
				if not o.offers.is_empty():
					return "talent:%d@0" % o.id
			return "continue"
		BRaidView.STEP_BRIEF:
			return String((v.buttons["Primary"] as Button).get_meta("move", "")) if v.buttons.has("Primary") else ""
	return ""


func _note_coverage(sc: String) -> void:
	var gs: BCampaignSession = game.gs
	if sc == BCampaignState.SCREEN_NETRUN and gs.c.street != null:
		var lot: Dictionary = {}
		for n in gs.c.street.next_nodes():
			lot = gs.room_lot(n.id)
			if not lot.is_empty():
				break
		if gs.street_polyline().size() > 1 and not lot.is_empty():
			cov["street"] = int(cov.get("street", 0)) + 1
	if sc == BCampaignState.SCREEN_BRIEF and int(gs.c.rctx.get("stopIdx", 0)) > 0:
		cov["later_stop"] = int(cov.get("later_stop", 0)) + 1


func _covered() -> bool:
	return cov.has("street") and cov.has("later_stop") and cov.has("merge") and cov.has("buy")


func test_a_city_campaign_by_the_on_screen_controls() -> void:
	game.view.call("press_new")
	(game.view.get("seed_edit") as LineEdit).text = str(SEED)
	game.view.call("confirm_new")
	assert_true(game.gs.c.city_mode, "the title starts a city-mode campaign")
	assert_not_null(game.gs.city, "with its city map")
	var steps: int = 0
	while steps < MAX_STEPS and game.gs.c.screen != BCampaignState.SCREEN_END and not _covered():
		steps += 1
		var gs: BCampaignSession = game.gs
		var sc: String = gs.c.screen
		var m: String = ""
		if sc in [BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER]:
			m = _raid_step()
		elif sc == BCampaignState.SCREEN_MAP:
			m = _map_step()
		else:
			m = Driver.next_move(gs)
		if m == "":
			dead.append("%d nothing to press (%s)" % [steps, sc])
			break
		if m == "@done":
			continue
		screens[sc] = int(screens.get(sc, 0)) + 1
		var n0: int = gs.inputs.size()
		var ok: bool = false
		if m.begins_with("@dock:"):
			var rest: String = m.substr(6)
			var c: int = int(rest.get_slice("@", rest.get_slice_count("@") - 1))
			var v := game.view as BRaidView
			v.board.set_hover(c)
			v.click_cell(c)
			ok = true
			m = "dock"
		else:
			ok = _press(m)
		if not ok:
			dead.append("%d %s (%s)" % [steps, m, sc])
			break
		if game.gs.inputs.size() != n0 + 1:
			fail_test("step %d %s (%s) sent %d inputs; refusal: %s" % [steps, m, sc, game.gs.inputs.size() - n0, game.refusal_text()])
			break
		if m.begins_with("lmerge:") or (m.begins_with("arm:w:") and m.ends_with(":m")):
			cov["merge"] = int(cov.get("merge", 0)) + 1
		if m.begins_with("arm:w:"):
			cov["buy"] = int(cov.get("buy", 0)) + 1
			buys += 1
		_note_coverage(game.gs.c.screen)
	BView.free_buried()
	var orphans: int = Node.get_orphan_node_ids().size() - orphans0
	gut.p("seed %d city mode: %d steps, %d inputs; screen %s; screens %s" % [SEED, steps, game.gs.inputs.size(),
		game.gs.c.screen, str(screens)])
	gut.p("coverage %s; raids %d" % [str(cov), game.gs.c.raids.size()])
	gut.p("dead ends: %s; orphans %d" % [", ".join(dead) if not dead.is_empty() else "none", orphans])
	assert_eq(dead, PackedStringArray(), "every move had its control on screen")
	assert_true(cov.has("street"), "a netrun on a real street")
	assert_true(cov.has("later_stop"), "a multi-stop raid on the city route (a later stop briefed by mouse)")
	assert_true(cov.has("merge"), "a city merge by mouse")
	assert_true(cov.has("buy"), "an armory buy by mouse")
	assert_eq(orphans, 0, "no orphan nodes")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTO1: a UI coverage walk; the merge needs the prototype credit income (over-cap)


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
