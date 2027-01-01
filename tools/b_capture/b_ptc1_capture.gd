extends Node
## PTC1 capture pack: the map city (`city`), the hover pen on a site (`jack_hover`), the runner's deck page (`deck_page`), the HQ pen
## prices (`hq`), the street's room hover pen (`room_hover`), the wheel's zoom to the city (`city_zoom`), the boss room framed
## (`boss_room`), the shop (`shop`, its implant sample card) and the elite reward page (`elite_open`). A real seeded campaign in
## the game's own city mode, driven through the session (a view only where a shot is taken: a view per move would exhaust the
## renderer's instance limits). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptc1_capture.tscn -- --out=<dir> [--seed=N] [--exposure=X]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MapView := preload("res://scripts/ui/b/b_map_view.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const SETTLE := 25
const MAP_SETTLE := 200
const STREET_SETTLE := 300
const MAX_STEPS := 6000
const QUIT_FRAMES := 5
const LOAD_FRAMES := 3600

var out_dir: String = "user://b_ptc1_capture"
var campaign_seed: int = 7
var exposure: float = -1.0
var game: BGame = null
var done: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--exposure="):
			exposure = float(a.substr(11))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_ptc1_capture: ", name)


## Frames until `pred` holds (the jack-in and the page flights hand the screen over a few hundred frames later).
func _until_view(pred: Callable, limit: int = 1200) -> bool:
	for i in limit:
		if pred.call():
			return true
		await get_tree().process_frame
	return false


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


func _map_shots(gs: BCampaignSession) -> void:
	var v := game.view as MapView
	if exposure >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("exposure", exposure)
	await _frames(MAP_SETTLE)
	await _shot("city")
	var pick: Dictionary = _first_launchable(gs)
	if not pick.is_empty():
		v._hover_to(String(pick["site"]))
		await _shot("jack_hover")
		v._hover_to("")
	v.open_stack()
	await _shot("deck_page", 30)
	v.close_stack()
	game.open_hq()
	await _shot("hq", 60)
	game._close_overlay()
	await _frames(10)


func _street_shots(gs: BCampaignSession) -> void:
	await _until_view(func() -> bool: return game.view is StreetView and not (game.view as StreetView).motion.playing())
	var v := game.view as StreetView
	if v == null:
		return
	await _frames(STREET_SETTLE)
	var nx: Array[StreetNodeState] = gs.c.street.next_nodes()
	if not nx.is_empty():
		v.set_pen_room(nx[0].id)
		await _shot("room_hover", 40)
		v.set_pen_room(-1)
	print("b_ptc1_capture: motion mode ", v.motion.mode, " playing ", v.motion.playing(), " kind ", v.motion.kind, " hud a ", v.hud.modulate.a)
	v.wheel_zoom(false)
	await _frames(10)
	print("b_ptc1_capture: after wheel mode ", v.motion.mode, " playing ", v.motion.playing(), " kind ", v.motion.kind)
	await _shot("city_zoom", 90)
	print("b_ptc1_capture: city view ", v.in_city_view())
	v.wheel_zoom(true)
	await _frames(90)
	var fin: StreetNodeState = BStreetInfo.final_node(gs.c.street)
	if fin != null:
		v.set_pen_room(fin.id)
		await _shot("boss_room", 40)
		v.set_pen_room(-1)
		v.set_close(true)  # the close-up on the rooms ahead
		await _shot("close_up", 60)
		v.set_close(false)


func _street_move(gs: BCampaignSession) -> String:
	var want: bool = not done.has("elite")
	for n in gs.c.street.next_nodes():
		if want and n.type == StreetNodeState.T_ELITE:
			return "go:%d" % n.id
	return Driver.next_move(gs)


func _run() -> void:
	game.new_campaign(campaign_seed)  # the real mode: the city map, the netrun streets on real buildings
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		match c.screen:
			BCampaignState.SCREEN_MAP:
				if not done.has("map"):
					done["map"] = true
					game.refresh()
					await _map_shots(gs)
			BCampaignState.SCREEN_NETRUN:
				if not done.has("street"):
					done["street"] = true
					game.refresh()
					await _street_shots(gs)
			BCampaignState.SCREEN_SAFE:
				if not done.has("shop"):
					done["shop"] = true
					game.refresh()
					await _until_view(func() -> bool: return game.view is BOfferView)
					await _frames(90)
					await _shot("shop", 30)
			BCampaignState.SCREEN_REWARD:
				if not done.has("elite") and c.offer != null and c.offer.kind == StreetOfferState.K_REWARD and c.offer.rich:
					done["elite"] = true
					game.refresh()
					await _until_view(func() -> bool: return game.view is BRewardScreen)
					await _frames(90)
					await _shot("elite_open", 20)
		if done.has("street") and done.has("shop") and done.has("elite"):
			break
		var m: String = _street_move(gs) if c.screen == BCampaignState.SCREEN_NETRUN else Driver.next_move(gs)
		if m == "":
			print("b_ptc1_capture: no move on ", c.screen)
			break
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			print("b_ptc1_capture: refused ", m, " ", r)
			break
	print("b_ptc1_capture: shot ", done.keys())
	print("b_ptc1_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit()
