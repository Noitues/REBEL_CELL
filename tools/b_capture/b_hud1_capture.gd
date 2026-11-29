extends Node
## HUD1 capture pack (the one HUD bar on every screen; a copy of the S8a pack with the HQ screens and the end added): plays a seeded Campaign B through the screens (the flow driver's moves, fed to the session via
## the game root) and saves one PNG per screen state for the contact sheet. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_capture.tscn -- --out=<dir> [--seed=N]`.

## CO2-b6: where the held card is carried in the held shots (shares of the fight view).
const HELD_CARRY_AT := Vector2(0.5, 0.64)
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 2000
const SETTLE := 30
## Cap (frames) on the wait for the room bits and the jack-in motion to end before a shot.
const MOTION_WAIT_CAP := 2400
const CITY_SETTLE := 90
## Cap (frames) on the wait for a 3D city to be built before its shot (the first map shot was taken before it appeared).
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://b_capture"
var seed_n: int = 7
var game: BGame = null
var shots: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	for i in MOTION_WAIT_CAP:
		if not (game.jacking or game.fx.motion_running() or game.jack.motion_running() or _room_settling()):
			break
		await get_tree().process_frame
	await _frames(settle)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	shots[name] = true
	print("b_capture: ", name)


## CO2-b4: true while a street room's screen (the shop's MAINFRAME sign, a terminal) is still hidden behind the street camera's
## move into the room (BGame._street_flow shows it when the move lands); the 09 shot was taken on the bare street before that.
func _room_settling() -> bool:
	if not BGame.ROOM_SCREENS.has(game.gs.c.screen) or game.gs.c.street == null:
		return false
	if game.street_bg == null or game.view == null or game.view == game.street_bg:
		return true  # the street is still the shown view (the jack-in has not docked it into the room yet)
	var mo: Object = game.street_bg.get("motion")
	if mo != null and bool(mo.call("motion_running")):
		return true
	return not game.view.visible


## Waits (capped) until `ready` returns true: the 3D city of the shown view is built.
func _wait_city(ready: Callable) -> void:
	for i in CITY_WAIT_CAP:
		if ready.call():
			return
		await get_tree().process_frame
	print("b_capture: city wait hit the cap")


func _map_city_built() -> bool:
	if game.view.has_method("city_built"):
		return bool(game.view.call("city_built"))  # RC1b: the map's own CityView3D on the campaign's city
	var city: NeonCity = game.view.get_node_or_null("CityBackdrop") as NeonCity
	return city == null or (city.view3d != null and city.view3d.built())


func _run() -> void:
	await _shot("01_title")
	game.new_campaign(seed_n)
	for i in CITY_WAIT_CAP:  # new_campaign is async: the session exists a few frames later
		if game.gs != null:
			break
		await get_tree().process_frame
	game.apply_intent(Driver.next_move(game.gs))
	await _shot("02_class_pick")
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var sc: String = c.screen
		if sc == BCampaignState.SCREEN_MAP and not shots.has("03_map"):
			await _wait_city(_map_city_built)
			await _shot("03_map", CITY_SETTLE)
			await _hq_shots()
		elif sc == BCampaignState.SCREEN_NETRUN and not shots.has("04_street"):
			await _wait_city(func() -> bool: return game.view != null and game.view.has_method("next_ids") and bool(game.view.call("city_built")))  # art T1: the map view can still be up while the jack-in plays
			var v: Control = game.view
			await _wait_city(func() -> bool: return bool(v.call("city_built")))
			await _shot("04_street", CITY_SETTLE)
			var nx: Array = v.call("next_ids") if v.has_method("next_ids") else []
			v.call("set_hover", nx[0] if not nx.is_empty() else -1)
			await _shot("04b_street_hover")
		elif sc == BCampaignState.SCREEN_NETRUN and c.street.path.size() >= 3 and not shots.has("04c_street_mid"):
			var vm: Control = game.view
			await _wait_city(func() -> bool: return bool(vm.call("city_built")))
			await _shot("04c_street_mid", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_FIGHT and not shots.has("05_fight") and c.fight.outcome == "":
			await _fight_shots()
		elif sc == BCampaignState.SCREEN_REWARD and not shots.has("08_reward") and c.offer.kind != StreetOfferState.K_LOST:
			await _shot("08_reward")
		elif sc == BCampaignState.SCREEN_SAFE and not shots.has("09_mainframe"):
			# CO2-b4: the driver's moves outrun the jack-in, so the shop's state is set while the jack still holds the street;
			# let the jack finish and rebuild the screen (as the player's click after the jack-in would) before the shot
			for i in MOTION_WAIT_CAP:
				if not (game.jacking or game.jack.motion_running() or game.fx.motion_running()):
					break
				await get_tree().process_frame
			game.refresh()
			await _shot("09_mainframe")
		elif sc == BCampaignState.SCREEN_EVENT and not shots.has("10_terminal"):
			await _shot("10_terminal")
		elif sc == BCampaignState.SCREEN_MAP and not game.gs.claimed_ids().is_empty() and not shots.has("11_map_claimed"):
			await _shot("11_map_claimed", SETTLE)
			game.toggle_log()
			await _shot("12_log_panel")
			game.toggle_log()
		elif sc == BCampaignState.SCREEN_BRIEF and not shots.has("13_brief_route"):
			# RC1b: the briefing with the raid's whole route on the real city.
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("13_brief_route", CITY_SETTLE)
		elif sc == BCampaignState.SCREEN_RAID and not shots.has("14_raid_board"):
			await _wait_city(func() -> bool: return game.view.get("_city") == null or (game.view.get("_city") as CityView3D).built())
			await _shot("14_raid_board", CITY_SETTLE)
			break
		var m: String = Driver.next_move(game.gs)
		if m == "":
			break
		var r: Dictionary = game.apply_intent(m)
		if not bool(r["ok"]):
			print("b_capture: refused ", m, " ", r)
			break
		if c.screen == BCampaignState.SCREEN_FIGHT and c.fight.outcome != "" and not shots.has("07_fight_end"):
			await _shot("07_fight_end")
	await _end_shot()
	print("b_capture: done ", shots.keys())
	get_tree().quit(0)


func _hq_shots() -> void:
	game.open_hq()
	await _shot("15_hq_disk_map", CITY_SETTLE)
	for tab in ["recruit", "weapons", "talents"]:
		game.open_workshop(tab)
		await _shot("16_hq_" + tab, SETTLE)
	game._close_overlay()


func _end_shot() -> void:
	var g: BCampaignSession = game.gs
	g.c.screen = BCampaignState.SCREEN_END
	g.c.result = "lost"
	g.c.end_kind = "boss"
	game.refresh()
	await _shot("17_end", CITY_SETTLE)


func _fight_shots() -> void:
	var v: Control = game.view
	var fc: Dictionary = v.get("fc")
	var hit: int = int((fc["trace"] as Array)[0]["target"]) if not (fc["trace"] as Array).is_empty() else 0
	v.call("set_hover", hit)
	await _shot("05_fight")
	var fs: TakeoverSession = game.gs.ss.fs
	for hi in fs.s.deck.hand.size():
		var card: TakeoverCardState = fs.s.deck.hand[hi]
		if not TakeoverSession.TARGETED.has(fs.C.card(card.k).target) or not fs.why_not(card).is_empty():
			continue
		v.call("set_hover", -1)
		v.call("press_card", hi)
		v = game.view
		# CO2-b6: the pointer was off the frame, so the carried card drew below it; it is carried to a spot on the board
		v.call("carry_to", (v as Control).size * HELD_CARRY_AT)
		for i in fs.s.segs.size():
			if fs.can_target(card, i):
				v.call("set_hover", i)
				break
		await _shot("06_fight_held")
		for i in fs.s.segs.size():
			if not fs.can_target(card, i):
				v.call("set_hover", i)
				v.call("click_wedge", i)
				break
		await _shot("06b_fight_cannot_stick")
		v.call("_drop")
		break
