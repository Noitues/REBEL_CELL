extends GutTest
## S8d flow test (G3 playability; CP-001.1 flow test, raids PROVISIONAL): a whole golden campaign (seed 2, won, 4
## raids with the PURGE) played through BGame's on-screen controls, title to end screen: the class pick, the map
## (site clicks, the STAY / GO stickers, the HQ screens behind the map's CREW / MARKET / DEFENSE doors (SC1)), the
## street (room clicks), the fights
## (program presses at the hovered wedge, COMMIT, CONTINUE), rewards / shops / events, every raid's briefing (the
## credits spin box, DEPLOY), planning (SEND IT), playback (DONE) and aftermath (relic picks, CONTINUE), the end screen.
## Each fight's first move, the first move of every kind and every move that leaves a fight go through the fight view;
## the other fight moves go straight to the session (the fight view's rebuild is the slow part; test_b_screens_flow
## plays whole fights through it). The page bot's two pseudo-moves (slot kinds, raid planning) are injected as the
## golden replay does. A move with no enabled control on screen is a dead end: the test lists them and fails.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const SAVE := "user://gut_campaign_mouse_b.save"

var game: BGame = null
## Moves with no enabled control on the shown screen: "index move (screen)".
var dead: PackedStringArray = []
## Screens a move was pressed on, and transitions (from>to) seen through the controls.
var screens: Dictionary = {}
var hops: Dictionary = {}
var _stale: bool = false
## SC1: moves pressed on the HQ workshop screens (by move kind) and on the map's STAY / GO stickers.
var workshop_hits: Dictionary = {}
var sticker_hits: int = 0


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	dead.clear()
	workshop_hits.clear()
	sticker_hits = 0
	screens.clear()
	hops.clear()


func after_each() -> void:
	BView.free_buried()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


## Every enabled, visible Button under `n` whose move is `m` (button meta, or a screen's `buttons` map).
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


## Presses the control of move `m` on the shown screen like a player; false = no control (a dead end).
func _press(m: String) -> bool:
	if _stale:
		game.refresh()
		_stale = false
	var v: Control = game.view
	var sc: String = game.gs.c.screen
	# A finished round's playback is closed with DONE before the next planning move (view only).
	if v is BRaidView and (v as BRaidView).step() == BRaidView.STEP_PLAYBACK:
		var done: Button = (v as BRaidView).buttons.get("Primary")
		if done == null:
			return false
		done.pressed.emit()
	if sc == BCampaignState.SCREEN_FIGHT and m.begins_with("play:"):
		var rest: String = m.substr(5)
		var hi: int = int(rest.get_slice("@", 0))
		var at: String = rest.get_slice("@", 1) if rest.contains("@") else ""
		if at == "+1" or at == "-1":
			v.call("press_card", hi)
			v = game.view
			# PTH1 CB25: the held NUDGE is dropped on its arrow (a click on it)
			var arrow: NudgeArrow = v.find_child("Nudge_cw" if at == "+1" else "Nudge_ccw", true, false) as NudgeArrow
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
	if sc == BCampaignState.SCREEN_MAP and m.begins_with("station:"):
		# the restation buttons belong to the picked operative: pick the move's operative on the crew list first
		var ob: Button = v.find_child("Op_%d" % int(m.substr(8).get_slice("@", 0)), true, false) as Button
		if ob != null and not ob.button_pressed:
			ob.pressed.emit()
			v = game.view
	if sc == BCampaignState.SCREEN_NETRUN and m.begins_with("go:"):
		v.call("click_room", int(m.substr(3)))
		return true
	if sc == BCampaignState.SCREEN_BRIEF and m.begins_with("deploy:"):
		var bring: SpinBox = (v as BRaidView).buttons.get("Bring")
		if bring == null:
			return false
		bring.value = int(m.substr(7))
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
	if b == null and game.overlay == null:
		b = _through_doors(v, m)
	if b == null:
		return false
	if game.overlay is BWorkshopScreen and game.overlay.is_ancestor_of(b):
		workshop_hits[m.get_slice(":", 0)] = int(workshop_hits.get(m.get_slice(":", 0), 0)) + 1
	if b.get_parent() != null and b.get_parent().name == "AdvanceLayer":
		sticker_hits += 1
	b.pressed.emit()
	return true


## The control of `m` on the open overlay; a workshop screen first gets the click that picks what `m` needs (the
## card, the operative), as the player clicks a card before HIRE / BUY / TAKE.
func _find_in_overlay(m: String) -> Button:
	if game.overlay is BWorkshopScreen:
		(game.overlay as BWorkshopScreen).select_move(m)
	return _find(game.overlay, m)


## SC1: weapons (STASH / armories, +SLOT, merges) live on the HQ screen behind the map's MARKET door (sibling tabs WEAPONS /
## DOSSIER; M11HQ: CREW opens the HQ crew panel, whose moves the OpenHq pass reaches); the HQ upgrades behind DEFENSE (`OpenHq`, also on the
## briefing and the aftermath). Opens each through its on-screen control until one shows `m`.
func _through_doors(v: Control, m: String) -> Button:
	var door: Button = v.find_child("DoorMarket", true, false)
	if door != null:
		door.pressed.emit()
		for t in ["Tab_WEAPONS", "Tab_DOSSIER"]:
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


## Closes the HQ overlay as its BACK does.
func _close_overlay() -> void:
	if game.overlay != null:
		game.overlay.emit_signal("closed")


func test_a_whole_golden_campaign_by_the_on_screen_controls() -> void:
	var g: Dictionary = Gen.read_json(GOLDEN.path_join(FILE))
	var raids: Array = Golden.raids_of(FILE)
	var moves: Array = g["moves"]
	game.view.call("press_new")
	(game.view.get("seed_edit") as LineEdit).text = str(int(g["seed"]))
	game.view.call("confirm_new")
	# SY6c (v48 bot records): in city mode a multi-stop raid takes its stops from the real city route, the golden from the
	# page's grid path; the two pick different claimed sites on a long route (seed 2: B1 vs C1) and the golden's moves no
	# longer apply. The golden is replayed in golden mode: the same session without the city, the same screens.
	game.gs = BCampaignSession.new_campaign(int(g["seed"]))
	game.refresh()
	assert_eq(game.gs.c.seed, int(g["seed"]), "the title starts the golden's seed")
	var ri: int = -1
	var bi: int = 0
	var direct: int = 0
	var pressed: int = 0
	var fight_kinds: Dictionary = {}
	var fight_start: bool = true
	var routes: int = 0
	var later_stops: int = 0
	for i in moves.size():
		var m: String = String(moves[i])
		var gs: BCampaignSession = game.gs
		if m == "bot:brief_slots":
			gs.bot_slots(raids[ri]["slots_bot"])
			_stale = true
			continue
		if m == "bot:raid_setup":
			gs.inject_raid(raids[ri]["bots"][bi]["after"])
			bi += 1
			_stale = true
			continue
		var sc0: String = gs.c.screen
		var n0: int = gs.inputs.size()
		var kind: String = m.get_slice(":", 0) + ("@" if m.contains("@") else "")
		var via_view: bool = true
		if m.begins_with("recruit:"):
			via_view = false  # M11HQ: recruiting is a netrun-complete reward; the page-rule golden's hire has no HQ control
		if sc0 == BCampaignState.SCREEN_FIGHT and m != "continue" and not fight_start and fight_kinds.has(kind):
			via_view = false
		if via_view:
			screens[sc0] = int(screens.get(sc0, 0)) + 1
			if not _press(m):
				dead.append("%d %s (%s)" % [i, m, sc0])
				game.apply_intent(m)
			pressed += 1
		else:
			var r: Dictionary = gs.move(m)
			assert_true(bool(r.get("ok", false)), "move %d %s: %s" % [i, m, r])
			_stale = true
			direct += 1
		if game.gs.inputs.size() != n0 + 1:
			fail_test("move %d %s (%s) sent %d inputs; refusal: %s" % [i, m, sc0, game.gs.inputs.size() - n0, game.refusal_text()])
			break
		if sc0 == BCampaignState.SCREEN_FIGHT:
			fight_kinds[kind] = true
		fight_start = sc0 != BCampaignState.SCREEN_FIGHT
		var sc1: String = game.gs.c.screen
		if sc1 != sc0:
			if via_view:
				hops["%s>%s" % [sc0, sc1]] = true
			if sc1 == BCampaignState.SCREEN_BRIEF:
				ri += 1
				bi = 0
				# v47: a fallen stop's continue opens the next stop's briefing (pressed on screen like every move)
				if int(game.gs.c.rctx.get("stopIdx", 0)) > 0:
					later_stops += 1
				# RC1b: a road raid's briefing draws its whole route on the real city.
				var rv := game.view as BRaidView
				if rv != null and game.gs.c.rctx.get("sr") == null:
					if _stale:
						game.refresh()
						_stale = false
					if rv.route_lots().size() > 1 and rv.route_px.size() > 1:
						routes += 1
	if _stale:
		game.refresh()
	gut.p("%s: %d moves pressed on screen, %d fight moves direct; screens %s; transitions %s" % [FILE, pressed,
		direct, str(screens), str(hops.keys())])
	gut.p("dead ends: %s" % (", ".join(dead) if not dead.is_empty() else "none"))
	gut.p("SC1: pressed on the HQ workshop screens %s, on the STAY / GO stickers %d" % [str(workshop_hits), sticker_hits])
	assert_false(workshop_hits.has("recruit"), "M11HQ: no HQ screen hires")
	# (the golden buys its weapon slots at raid briefings, where the city armory is closed: those go through the DEFENSE
	# door's HQ upgrades; test_sc1_hq_screens buys a slot on the Weapons screen)
	assert_gt(sticker_hits, 0, "the advance is chosen with the STAY / GO stickers")
	BView.free_buried()
	gut.p("orphans after the campaign: %d" % Node.get_orphan_node_ids().size())
	assert_eq(dead, PackedStringArray(), "every move had its control on screen")
	assert_eq(ri + 1, raids.size(), "every raid of the golden briefed")
	gut.p("road raid briefings with the route line on the city: %d (v47: campaign raids are routed site raids)" % routes)
	gut.p("later route stops briefed and fought by mouse: %d" % later_stops)
	assert_gt(later_stops, 0, "a multi-stop raid is played through by mouse (v47 routes)")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_END, "the campaign ends")
	assert_true(game.view is BEndScreen, "the end screen is shown")
	for sc in [BCampaignState.SCREEN_OPS, BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_NETRUN, BCampaignState.SCREEN_FIGHT,
			BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER]:
		assert_true(screens.has(sc), "a move pressed on the %s screen" % sc)


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
