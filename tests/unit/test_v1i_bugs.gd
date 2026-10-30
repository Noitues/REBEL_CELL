extends GutTest
## V1i (PB-V2-002 bugs not covered by V1h).

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_v1i_bugs"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene



# ---- helpers: real input -------------------------------------------------------------------------------------------

func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_send(m)
	await _frames(2)


func _click(at: Vector2) -> void:
	await _move(at)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		_send(b)
		await _frames(2)
	await _frames(2)


# ---- the HQ's tide raid ---------------------------------------------------------------------------------------------

const HQ := "res://scenes/hq/hq_scene.tscn"


func _own_three(c: CampaignState) -> void:
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, 3):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()


## An HQ with a queued Solace tide raid open on its tide screen (DECAY).
func _raid_hq() -> Control:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	_own_three(c)
	c.schematics = 300
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var hq: Control = load(HQ).instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames()
	hq.show_raid()
	await _frames(3)
	return hq


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _plan_to_hq_step(screen: TideRaidScreen) -> void:
	var flow: TideRaidFlow = screen.flow
	screen.cont()
	screen.cont()
	screen.to_forecast()
	screen.launch()
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		screen.launch()
	if flow.phase == TideRaidFlow.Phase.REVEAL:
		flow.reveal_done()
		screen._rebuild()
	if flow.phase == TideRaidFlow.Phase.RESPONSE:
		screen.select_group(0)
		screen.commit()
		if flow.phase == TideRaidFlow.Phase.RESPONSE:
			screen.commit()
	await _frames()
	if flow.phase == TideRaidFlow.Phase.PLAYOUT:
		flow.playout_done()
		screen._rebuild()
	screen.cont()


## A Router fight on the Waves page of a Solace v2 campaign (seed `seed`).
func _fight_page(seed_n: int) -> WavesScene:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(seed_n, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


func test_b3_the_fight_banner_the_hud_and_the_run_show_one_hp_after_a_win_or_a_loss() -> void:
	var bad: Array[String] = []
	var seen_loss := false
	var seen_win := false
	for seed_n in [3, 4, 5, 6, 7, 8]:
		var page := await _fight_page(seed_n)
		var f := page.fight
		var s := RunManager.netrun
		if seed_n % 2 == 0:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_n
			WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, rng).play_fight(s.waves)
		else:
			var guard := 0
			while s.waves != null and not s.waves.is_over() and guard < 60:
				f.end_turn()
				guard += 1
		f.acted.emit()
		await _frames(2)
		var hp := s.run.operative.hp
		var died := s.run.outcome == RunState.Outcome.DIED
		seen_loss = seen_loss or died
		seen_win = seen_win or not died
		if hp < 0:
			bad.append("seed %d: run HP %d is negative" % [seed_n, hp])
		if f.hud._bar.text.find("RUN HP %d " % hp) < 0:
			bad.append("seed %d: HUD '%s' vs run %d" % [seed_n, f.hud._bar.text, hp])
		if page._title.text.find("%d / %d run HP" % [hp, s.run.operative.max_hp]) < 0:
			bad.append("seed %d: banner '%s' vs run %d" % [seed_n, page._title.text, hp])
		if died and page._title.text.find("FLATLINED") < 0:
			bad.append("seed %d: a lost fight's banner does not say the run ended" % seed_n)
		page.get_parent().queue_free()
		RunManager.reset()
		await _frames(2)
	print("B3 ", bad, " loss ", seen_loss, " win ", seen_win)
	assert_eq(bad, [] as Array[String], "one HP everywhere")
	assert_true(seen_loss, "a loss was checked")


func _hq_page() -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var hq: Control = load(HQ).instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(6)
	return hq


func test_b8_a_press_on_a_greyed_jack_in_says_why_and_the_hire_recovers_the_crew() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	for op in c.roster:
		op.alive = false
	c.schematics = 0
	var hq := await _hq_page()
	var jack := hq._panel.find_child("Launch", true, false) as VerbSticker
	assert_not_null(jack, "JACK IN is on the Site card")
	assert_true(jack.disabled, "greyed with nobody alive")
	assert_eq(hq.hud.stats.items.back()[1], "0", "the CREW tag counts nobody")
	await _click(_centre(jack))
	var toast := hq.get_node_or_null(ToastNote.NODE_NAME) as ToastNote
	assert_not_null(toast, "the press said something")
	if toast != null:
		assert_string_contains(toast.label.text, "hire", "and what to do")
	var recover := hq._panel.find_child("Recover_*", true, false) as BaseButton
	assert_not_null(recover, "the recruit card stands where the crew cards are")
	await _click(_centre(recover))
	assert_false(CampaignRules.needs_crew(c), "the hire put a living operative on the roster")
	assert_eq(hq.hud.stats.items.back()[1], "1", "the CREW tag follows the hire (never '0 living' beside a READY card)")
	var ready_card := hq._panel.find_child("Crew_*", true, false) as CrewHandCard
	assert_not_null(ready_card)
	assert_eq(ready_card.status, tr(CrewHandCard.READY), "the new Breaker is READY")
	var jack2 := hq._panel.find_child("Launch", true, false) as VerbSticker
	assert_not_null(jack2)
	assert_false(jack2.disabled, "JACK IN works once someone can run")


func test_b5_the_heat_gauge_is_the_campaigns_heat_on_every_screen_and_the_flatline_row_is_a_forecast() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	c.heat = 33
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var hq: Control = load(HQ).instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(6)
	assert_eq(hq.hud.heat_gauge.heat, 33, "the HQ's gauge is the campaign's Heat")
	# The Site card's flatline row: a forecast of +11 (death Heat + tier) from the Heat now, never the HQ's own Heat.
	var card: Node = hq._panel.find_child("FlatlineRow", true, false)
	if card != null:
		var texts := PackedStringArray()
		for l in (card.get_parent() as Node).find_children("*", "Label", true, false):
			texts.append((l as Label).text)
		var joined := " ".join(texts)
		assert_string_contains(joined, "IF FLATLINED", "the row says it is a flatline forecast")
	var page: Control = await _mount(NETRUN)
	page.start_run(1)
	await _frames(4)
	assert_eq(page.hud.heat_gauge.heat, c.heat, "the run's gauge is the campaign's Heat (jack-in adds none)")
	assert_eq(c.heat, 33)
	RunManager.netrun.abandon()  # a flatline: death Heat lands at once
	page._show_current()
	await _frames(4)
	assert_gt(c.heat, 33, "the flatline added Heat")
	assert_eq(page.hud.heat_gauge.heat, c.heat, "the run's gauge follows it the same frame")
	var hq2: Control = await _mount(HQ)
	await _frames(4)
	assert_eq(hq2.hud.heat_gauge.heat, c.heat, "and the HQ shows the same number")


func test_b12_the_campaign_end_shows_its_way_out_on_screen() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	for i in 8:  # a long campaign: nine flatlined operatives on the personnel sheet
		c.recruit(RunManager.lookup().get_content(RunManager.DEFAULT_CLASS) as ClassData)
	for op in c.roster:
		op.alive = false
	c.grid.home_integrity = 0
	c.outcome = CampaignState.Outcome.LOST
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var hq: Control = load(HQ).instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(5)
	hq.show_end()
	await _frames(6)
	var d := hq._panel as AuditDossier
	assert_not_null(d, "the dossier is the end page")
	for b: Control in [d.main_menu_button, d.new_campaign_button]:
		var r := b.get_global_rect()
		print("B12 ", b.name, " ", r, " visible ", b.is_visible_in_tree())
		assert_true(r.end.y <= SCREEN.y + 1.0 and r.position.y >= 0.0, "%s sits on the 1280x720 screen: %s" % [b.name, r])


func test_b13_every_plan_tray_card_takes_a_real_click() -> void:
	var hq := await _raid_hq()
	var screen: TideRaidScreen = hq.tide_screen
	var flow: TideRaidFlow = screen.flow
	screen.cont()
	screen.cont()
	await _frames(3)
	assert_eq(flow.phase, TideRaidFlow.Phase.PLAN)
	var ids: Array[String] = []
	for h in flow.hand_cards():
		ids.append(String(h["id"]))
	var report := PackedStringArray()
	var picked := 0
	for id in ids:
		var card := screen.hand_row.find_child("Card_%s" % id, true, false) as Control
		if card == null:
			report.append("%s: no card node" % id)
			continue
		flow.sel_card = ""
		screen._rebuild()
		await _frames(2)
		card = screen.hand_row.find_child("Card_%s" % id, true, false) as Control
		await _click(_centre(card))
		var over := hq.get_viewport().gui_get_hovered_control()
		report.append("%s: sel '%s' hovered %s" % [id, flow.sel_card, over.name if over != null else "-"])
		if flow.sel_card == id:
			picked += 1
	print("B13 ", report)
	# A locked PLAN names what lifts the lock and says the plan may go on; a real click on FORECAST goes on.
	flow.sel_card = ""
	screen._rebuild()
	await _frames(2)
	var lever := screen.body.find_child("UnlockLever", true, false) as Label
	var locked := bool(flow.plan_summary()["locked"])
	assert_eq(lever != null, locked, "a locked plan carries its unlock line")
	if lever != null:
		assert_string_contains(lever.text, "go on", "and says the plan may go on")
	var fc := screen.find_child("ForecastButton", true, false) as Button
	assert_not_null(fc)
	await _click(_centre(fc))
	assert_eq(flow.phase, TideRaidFlow.Phase.FORECAST, "a real click on FORECAST goes on")
	assert_gt(picked, 0, "a click on a hand card picks it")
	assert_eq(picked, ids.size() - flow.hand_cards().filter(func(h: Dictionary) -> bool: return String(h["verb"]) == "WOUND").size(), "every playable card takes the click")


func test_b10_the_hq_step_done_takes_a_real_click() -> void:
	var hq := await _raid_hq()
	var screen: TideRaidScreen = hq.tide_screen
	await _plan_to_hq_step(screen)
	await _frames(3)
	assert_eq(screen.flow.phase, TideRaidFlow.Phase.HQ_STEP, "the HQ step shows")
	var done: Button = null
	for b in screen.body.find_children("*", "Button", true, false):
		if (b as Button).text == "DONE":
			done = b
	assert_not_null(done, "a DONE button")
	assert_false(done.disabled)
	var at := _centre(done)
	await _move(at)
	var over := hq.get_viewport().gui_get_hovered_control()
	print("B10 DONE at ", at, " rect ", done.get_global_rect(), " hovered ", over, " ", over.get_path() if over != null else "")
	# The OS click: no motion before it, the press and the release in one frame.
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		_send(b)
	await _frames(3)
	assert_eq(screen.flow.phase if is_instance_valid(screen) else TideRaidFlow.Phase.DONE, TideRaidFlow.Phase.DONE, "the click finished the step")
