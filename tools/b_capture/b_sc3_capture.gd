extends Node
## SC3 capture pack: the netrun room reward pages (ROUTER, ELITE, TERMINAL hurt / at full health, SERVER RACK mid / final)
## and the lost room's printout (safety net / runner lost), in a real seeded campaign on its own city played through
## BGame (tests/helpers/b_flow_driver.gd picks the moves; the street steers into the room kinds not shot yet), so each page
## shows over the netrun street docked by art's T2 as in play. A pick is selected on each page as a press does (the plates
## draw one selected). After the other pages a fight is lost on purpose (END TURN only) for the printout. States play does
## not reach here are set on the shown session (a capture tool, never game code): full health for the TERMINAL's
## two-option state, the other printout variant. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc3_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 20
const CITY_WAIT_CAP := 1800
const MOTION_WAIT_CAP := 900
const MAX_STEPS := 6000
## SC5e: frames into the confirm to shoot the lift beat, then the carry beat (shot at once, no settle).
const FLIGHT_LIFT_FRAMES := 6
const FLIGHT_CARRY_FRAMES := 18
const WANT: Array[StringName] = [&"router", &"elite", &"terminal", &"rack_mid", &"rack_final"]

var out_dir: String = "user://b_sc3_capture"
var campaign_seed: int = 7
var game: BGame = null
var shot_kinds: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_sc3_capture: ", name)


## A shot of the frame now (no settle: for a moment in a motion).
func _save(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_sc3_capture: ", name)


## Waits (capped) until the shown street's city is drawn and its zoom from the city has landed, and any street move
## (T2 / T4) has finished.
func _settle_street() -> void:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v == null or not v.has_method("city_built"):
			break
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	var v2: Control = game.view
	var z: Variant = v2.get("zoom") if v2 != null and v2.has_method("can_dock") else null
	if z is CityZoomToRun and is_instance_valid(z) and (z as CityZoomToRun).playing:
		(z as CityZoomToRun).complete_motion()
	await _wait_motion()


func _wait_motion() -> void:
	for i in MOTION_WAIT_CAP:
		var host: Control = game.street_bg if game.street_bg != null else game.view
		var mo: Variant = host.get("motion") if host != null and host.has_method("can_dock") else null
		var page_in: bool = game.view == null or not (game.view is BRewardScreen) or (game.view.visible and game.view.modulate.a >= 1.0
			and game.view.scale.is_equal_approx(Vector2.ONE))
		# SC3b: art's T4 bloom / loss typewriter (BGame.fx) lands too, so a printout is shot fully typed (A-155's "clipped"
		# safety-net slip was this shot taken mid-typing)
		var fx_on: bool = game.fx != null and game.fx.playing()
		if (not (mo is BStreetMotion) or not (mo as BStreetMotion).playing()) and page_in and not fx_on:
			break
		await get_tree().process_frame
	await _frames(10)


## The street option to take: one whose room kind has no shot yet, else the driver's.
func _street_move(gs: BCampaignSession) -> String:
	var want_type: Dictionary = {StreetNodeState.T_ELITE: &"elite", StreetNodeState.T_EVENT: &"terminal"}
	for n in gs.c.street.next_nodes():
		if want_type.has(n.type) and not shot_kinds.has(want_type[n.type]):
			return "go:%d" % n.id
	for n in gs.c.street.next_nodes():
		if n.type != StreetNodeState.T_SHOP:
			return "go:%d" % n.id
	return Driver.next_move(gs)


func _done() -> bool:
	for k in WANT:
		if not shot_kinds.has(k):
			return false
	return true


func _run() -> void:
	game.new_campaign(campaign_seed)
	var lose: bool = false
	var lost_shot: bool = false
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen in [BCampaignState.SCREEN_REWARD, BCampaignState.SCREEN_EVENT]:
			await _wait_motion()
			var v := game.view as BRewardScreen
			if v != null:
				var k: StringName = v.kind()
				if k == BRewardScreen.K_LOST and not lost_shot:
					lost_shot = true
					await _shot("07_lost_safety_net" if c.offer.saved else "07_lost_runner")
					c.offer.saved = not c.offer.saved
					v.refresh(gs)
					await _shot("08_lost_runner" if not c.offer.saved else "08_lost_safety_net")
					c.offer.saved = not c.offer.saved
					v.refresh(gs)
					break
				var fresh: bool = c.offer.kind != StreetOfferState.K_REWARD or not c.offer.card_taken
				if fresh and not shot_kinds.has(k) and k != BRewardScreen.K_LOST:
					shot_kinds[k] = true
					var o: StreetOfferState = c.offer
					if k == BRewardScreen.K_TERMINAL:
						v.select_move("upgrade:%d" % (gs.ss.upgrade_targets(gs.ss.runner())[0] as TakeoverCardState).id)  # PTU1: the stash UPGRADE sticker on the first un-upgraded sticker
						await _shot("03_terminal")
						var hp: int = c.street.hp
						c.street.hp = c.street.max_hp
						v.refresh(gs)
						await _shot("04_terminal_full_health")
						c.street.hp = hp
						v.refresh(gs)
					else:
						if o.cards.size() > 1:
							v.select_move("card:" + o.cards[1])
						var names: Dictionary = {&"router": "01_router", &"elite": "02_elite", &"rack_mid": "05_rack_mid",
							&"rack_final": "06_rack_final"}
						if o.imps.size() > 1:
							# SC5b: the programs page first (with the fore-edge FLIP tab), then the implant page
							await _shot(String(names[k]) + "_programs")
							v.select_move("imp:" + o.imps[1])
						await _shot(names[k])
						if k == BRewardScreen.K_ROUTER and o.cards.size() > 1:
							# SC5e: CONFIRM plays the picked sticker's flight into the deck pocket: peel (lift), then mid-carry
							var landed: Array = [false]
							v.pick_flown.connect(func() -> void: landed[0] = true)
							v.confirm()
							await _frames(FLIGHT_LIFT_FRAMES)
							_save("09_flight_lift")
							await _frames(FLIGHT_CARRY_FRAMES)
							_save("10_flight_carry")
							for i in MOTION_WAIT_CAP:
								if landed[0]:
									break
								await get_tree().process_frame
			if _done():
				lose = true
		var m: String = ""
		match c.screen:
			BCampaignState.SCREEN_NETRUN:
				await _settle_street()
				m = _street_move(gs)
			BCampaignState.SCREEN_FIGHT:
				if lose and c.fight.outcome == "":
					m = TakeoverSession.MOVE_END
				else:
					m = Driver.next_move(gs)
			_:
				m = Driver.next_move(gs)
		if m == "":
			print("b_sc3_capture: no move on ", c.screen)
			break
		if c.screen == BCampaignState.SCREEN_FIGHT and m != "continue":
			var r0: Dictionary = gs.move(m)
			if not bool(r0["ok"]):
				print("b_sc3_capture: refused ", m, " ", r0)
				break
			if gs.c.screen != BCampaignState.SCREEN_FIGHT:
				game.refresh()
			continue
		if c.screen == BCampaignState.SCREEN_FIGHT:
			game.refresh()
		var r: Dictionary = game.apply_intent(m)
		if not bool(r["ok"]):
			print("b_sc3_capture: refused ", m, " ", r)
			break
		await _wait_motion()
	print("b_sc3_capture: shot ", shot_kinds.keys(), " lost ", lost_shot)
	print("b_sc3_capture: done")
	get_tree().quit()
