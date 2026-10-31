extends Node
## A1 click-coverage driver (dev tool, windowed only through tools/run_windowed.py, started by tools/playtest/check_all_clicks.py):
## mounts one main screen of the v2 game by --screen=<name> and keeps the PlaytestBridge (REBEL_PLAYTEST_ACTIONS) for the checker. The checker
## lists the screen's controls through the bridge, REAL-clicks each one through blackbox.py and asks the bridge for a `reset` between
## clicks; this driver rebuilds the screen on that command. Writes <bridge dir>/ready.txt with the screen name once it stands.
## Screens: title setup hq hq_crew hq_market hq_defense route fight fight_armed fight_set loot shop raid_plan raid_forecast
## raid_response end pause. Not game code.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const TITLE := "res://scenes/menu/title_scene.tscn"
const SLOT := "click_coverage"
const SEED := 7
const SETTLE_FRAMES := 30
const MODEL_WAIT_FRAMES := 2400
const RAID_HEAT := 80
const CLAIM_RING := 4
const PLAYOUT_WAIT_FRAMES := 1500

var _screen: String = "hq"
var _holder: Control
var _hq: Control
var _page: Control
var _dir: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			_screen = a.substr(9)
	_dir = OS.get_environment(PlaytestBridge.ENV)
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	AudioDirector.muted = true
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(3)
	var bridge: PlaytestBridge = null
	for i in 120:
		bridge = Settings.get_node_or_null("PlaytestBridge") as PlaytestBridge
		if bridge != null:
			break
		await get_tree().process_frame
	if bridge != null:
		bridge.reset_hook = _rebuild
	await _build()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _clear() -> void:
	if _holder != null and is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null
	_page = null
	await _frames(2)


func _rebuild() -> void:
	var soft := _hq != null and is_instance_valid(_hq) and _screen.begins_with("hq")
	if not soft:
		if _hq != null and is_instance_valid(_hq):
			_hq.queue_free()
			_hq = null
		await _clear()
	await _build()


func _ready_mark() -> void:
	await _frames(SETTLE_FRAMES)
	if _dir != "":
		var f := FileAccess.open(_dir.path_join("ready.txt"), FileAccess.WRITE)
		if f != null:
			f.store_string(_screen)
			f.close()


func _fresh_state() -> void:
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"


func _mount_holder(path: String) -> Control:
	_holder = Control.new()
	_holder.size = Vector2(1280, 720)
	add_child(_holder)
	var scene: Control = load(path).instantiate()
	_holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return scene


func _mount_hq() -> Control:
	if _hq == null or not is_instance_valid(_hq):
		_hq = load(HQ).instantiate()
		add_child(_hq)
		_hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return _hq


func _build() -> void:
	if _dir != "":
		DirAccess.remove_absolute(_dir.path_join("ready.txt"))
	_fresh_state()
	match _screen:
		"title":
			_page = _mount_holder(TITLE)
		"setup":
			var hq := _mount_hq()
			await _frames(3)
			hq.show_start()
		"hq", "hq_crew", "hq_market", "hq_defense":
			var hq2 := _mount_hq()
			await _frames(3)
			hq2.new_campaign(SEED)
			await _frames(5)
			match _screen:
				"hq_crew":
					hq2.open_hand(0)
				"hq_market":
					hq2.open_hand(1)
				"hq_defense":
					hq2.open_hand(2)
		"route":
			RunManager.new_campaign(SEED, &"solace")
			_page = _mount_holder(NETRUN)
			_page.start_run(1)
		"fight", "fight_armed", "fight_set":
			await _build_fight()
		"loot", "shop":
			RunManager.new_campaign(SEED, &"solace")
			_page = _mount_holder(NETRUN)
			_page.start_run(1)
			await _frames(3)
			var s := RunManager.netrun
			if _screen == "loot":
				var rng := RandomNumberGenerator.new()
				rng.seed = SEED
				for i in 2:
					s._offer(&"card", s._card_pool(), 3, rng)
				s.run.phase = RunState.Phase.REWARD
			else:
				s.run.cycles = 200
				s.run.phase = RunState.Phase.SHOP
			_page._show_current()
		"raid_plan", "raid_forecast", "raid_response":
			await _build_raid()
		"end":
			var hq3 := _mount_hq()
			await _frames(3)
			hq3.new_campaign(SEED)
			await _frames(3)
			RunManager.campaign.outcome = CampaignState.Outcome.WON
			RunManager.campaign.story_beats_revealed = 99
			hq3.show_dossier([] as Array[Dictionary])
		"pause":
			var hq4 := _mount_hq()
			await _frames(3)
			hq4.new_campaign(SEED)
			await _frames(5)
			hq4.open_settings()
		_:
			push_error("click_coverage: unknown screen %s" % _screen)
	await _ready_mark()


func _build_fight() -> void:
	RunManager.new_campaign(SEED, &"solace")
	var netrun_page := _mount_holder(NETRUN)
	netrun_page.start_run(1)
	await _frames(3)
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	_holder.queue_free()
	await _frames(2)
	_page = _mount_holder(WAVES)
	await _frames(4)
	var f: WavesFight = (_page as WavesScene).fight
	if _screen == "fight_armed":
		for i in f.hand.get_child_count():
			var b := f.hand.get_child(i) as Button
			if b != null and not b.disabled:
				f.click_slot(i)
				break
	elif _screen == "fight_set":
		var printed: int = f.session.state.steps[f.session.state.turn] if f.session.state.turn < f.session.state.steps.size() else 0
		for v in f.rules.config.set_steps:
			if v != printed:
				f._on_set_picked(v)
				break


func _build_raid() -> void:
	var hq := _mount_hq()
	await _frames(3)
	hq.new_campaign(SEED)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	c.schematics = 300
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, CLAIM_RING):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.heat = RAID_HEAT
	c.raids_won = 0
	c.raids_lost = 0
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	hq.show_raid()
	var city: NeonCity = hq.wireframe.city
	for i in MODEL_WAIT_FRAMES:
		var view: CityView3D = city.view3d
		if view != null and view.model != null and view._pending.is_empty() and view.chunks_built() > 0:
			break
		await get_tree().process_frame
	await _frames(SETTLE_FRAMES * 2)
	var screen: TideRaidScreen = hq.tide_screen
	if screen == null:
		return
	var flow := screen.flow
	screen.cont()
	await _frames(SETTLE_FRAMES)
	if flow.phase == TideRaidFlow.Phase.DRAW:
		screen.cont()
		await _frames(SETTLE_FRAMES)
	if _screen == "raid_plan":
		return
	if flow.phase == TideRaidFlow.Phase.PLAN:
		var placed := 0
		for h in flow.hand_cards():
			if placed >= flow.cfg.solace_tide_max_placed:
				break
			var sites := flow.placeable_sites()
			if sites.is_empty() or not SolaceTideRules.PLACEABLE.has(h["verb"]):
				continue
			screen.card_pressed(h["id"])
			screen.site_clicked(sites[0])
			placed += 1
		screen.to_forecast()
		await _frames(SETTLE_FRAMES)
	if _screen == "raid_forecast":
		return
	screen.launch()
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		screen.launch()
	for i in PLAYOUT_WAIT_FRAMES:
		if flow.phase == TideRaidFlow.Phase.RESPONSE:
			break
		await get_tree().process_frame
	await _frames(SETTLE_FRAMES)
