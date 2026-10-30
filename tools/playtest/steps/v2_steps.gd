extends Node
## Game v2 scripted steps (dev tool, windowed only through tools/run_windowed.py; a headless run records facts, no shots).
## `-- --out=<abs dir>` drives the real v2 screens through the loop the black-box route covers, in ONE run, and writes
## <out>/steps.json (id, where, action, PASS sentence, shots, machine facts) in the same shape as pt003_steps.gd, so
## steps_judge.py can judge it. `--only=N2,N3` runs just those steps. Where a key does the gesture the step uses the key
## (an InputEventKey sent to the fight, as a tester would press it); where only a mouse gesture exists the public method
## is called and the step's "action" says so.
##
## Steps: N1 netrun route window, N2 first Waves fight opens, N3 play a card with the keys (1, Tab, Enter), N4 end the
## turn (Space) and rewind (Z), N5 play the fight out with the bot, then CONTINUE. H1 the HQ of a new v2 campaign, R1 the story raid, H2 the HQ step after it (S7 path).
##
## Headless: python is not involved; `godot --headless --path . res://tools/playtest/steps/v2_steps.tscn -- --out=D:/rc_tmp/s8/steps`.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SLOT := "v2_steps"
const SEED := 11
const BOT_SEED := 5
const TURN_GUARD := 60
const HQ := "res://scenes/hq/hq_scene.tscn"

var out: String = ""
var holder: Control
var steps: Array = []
var cur: Dictionary = {}
var only: PackedStringArray = PackedStringArray()
var _headless: bool = false
var _netrun_page: Control
var _waves_page: WavesScene


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	_headless = DisplayServer.get_name() == "headless"
	DirAccess.make_dir_recursive_absolute(out)
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.combat_model = &"waves"
	RunManager.focus_corp_override = &"solace"
	AudioDirector.muted = true
	await _run("H1", _h1)
	await _run("N1", _n1)
	await _run("N2", _n2)
	await _run("N3", _n3)
	await _run("N4", _n4)
	await _run("N5", _n5)
	await _run("R1", _r1)
	await _run("H2", _h2)
	var f := FileAccess.open(out.path_join("steps.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"steps": steps}, "  "))
	f.close()
	RunManager.delete_save()
	RunManager.combat_model = &""
	RunManager.focus_corp_override = &""
	get_tree().quit()


func _run(id: String, fn: Callable) -> void:
	if not only.is_empty() and not only.has(id):
		return
	await fn.call()


# --- bookkeeping ---------------------------------------------------------------------------

func _begin(id: String, where: String, action: String, pass_when: String) -> void:
	cur = {"id": id, "where": where, "action": action, "pass_when": pass_when, "shots": [], "facts": {}, "status": "RAN"}
	DirAccess.make_dir_recursive_absolute(out.path_join("step_" + id))


func _end() -> void:
	steps.append(cur)
	cur = {}


func _skip(id: String, where: String, action: String, pass_when: String, why: String) -> void:
	steps.append({"id": id, "where": where, "action": action, "pass_when": pass_when, "shots": [], "facts": {}, "status": why})


func _fact(k: String, v: Variant) -> void:
	cur["facts"][k] = v


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await _frames(3)
	if _headless:
		return  # no renderer: the facts carry the step
	var rel := "step_%s/%s.png" % [cur["id"], shot_name]
	get_viewport().get_texture().get_image().save_png(out.path_join(rel))
	cur["shots"].append(rel)


func _mount(path: String) -> Control:
	if holder != null:
		holder.queue_free()
		await _frames(2)
	holder = Control.new()
	holder.size = Vector2(1280, 720)
	add_child(holder)
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	return scene


func _key(keycode: Key, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	ev.shift_pressed = shift
	_waves_page.fight._unhandled_input(ev)
	await _frames(2)


func _fight_facts() -> void:
	var st: WavesState = _waves_page.fight.session.state
	_fact("turn", st.turn)
	_fact("ram", st.ram)
	_fact("hand", st.hand.size())
	_fact("run_hp", st.run_hp)
	_fact("over", _waves_page.fight.session.is_over())


# --- steps ---------------------------------------------------------------------------------

func _n1() -> void:
	_begin("N1", "Netrun route window", "New v2 Solace netrun (seed %d), the route window opens" % SEED,
		"The route window shows the layers, the final Rack's danger label and run HP; an Adjuster flag sits on its Router.")
	RunManager.new_campaign(SEED, &"solace")
	_netrun_page = await _mount(NETRUN)
	_netrun_page.start_run(1)
	await _frames(2)
	var s := RunManager.netrun
	_fact("is_waves", s != null and s.is_waves())
	_fact("has_route_box", _netrun_page.find_child("WavesRouteBox", true, false) != null)
	_fact("has_final_rack_label", _netrun_page.find_child("FinalRack", true, false) != null)
	_fact("run_hp", s.run.operative.hp if s != null else -1)
	await _shot("route_window")
	_end()


func _n2() -> void:
	_begin("N2", "Waves fight", "Enter the first Router (keyboard: focus the node and Enter; here the public enter_node)",
		"The Waves fight opens: tower in the middle, three rings, the lineup strip, the printed steps, the hand and RAM.")
	var s := RunManager.netrun
	var fight_id: StringName = &""
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			fight_id = id
			break
	_fact("router_found", fight_id != &"")
	_netrun_page.enter_node(fight_id)
	_fact("in_combat", s.in_combat())
	_waves_page = await _mount(WAVES) as WavesScene
	_fight_facts()
	await _shot("fight_open")
	_end()


func _n3() -> void:
	_begin("N3", "Waves fight", "Arm card 1 (key 1), Tab to the next target, Enter to play",
		"The card is armed (targets listed), Tab moves the highlight, Enter plays it; RAM drops by the card's cost.")
	var before_ram := _waves_page.fight.session.state.ram
	await _key(KEY_1)
	_fact("armed", _waves_page.fight.armed)
	_fact("targets", _waves_page.fight.armed_actions.size())
	await _shot("armed")
	await _key(KEY_TAB)
	await _key(KEY_ENTER)
	_fact("ram_before", before_ram)
	_fact("ram_after", _waves_page.fight.session.state.ram)
	_fact("turn_actions", _waves_page.fight.session.turn_actions().size())
	await _shot("played")
	_end()


func _n4() -> void:
	_begin("N4", "Waves fight", "Rewind the turn (Z undoes one play, Shift+Z rewinds the turn), then end the turn (Space)",
		"Rewind restores the hand and RAM at turn start; Space ends the turn and the next wave moves in.")
	await _key(KEY_Z, true)
	_fact("turn_actions_after_rewind", _waves_page.fight.session.turn_actions().size())
	_fact("ram_after_rewind", _waves_page.fight.session.state.ram)
	var turn_before := _waves_page.fight.session.state.turn
	await _key(KEY_SPACE)
	_fact("turn_before", turn_before)
	_fact("turn_after", _waves_page.fight.session.state.turn)
	await _shot("after_end_turn")
	_end()


func _n5() -> void:
	_begin("N5", "Waves fight", "Play the fight out with the greedy bot, then CONTINUE",
		"The fight settles (a win, or run HP spent); CONTINUE shows and returns to the netrun page.")
	var s := RunManager.netrun
	var guard := 0
	while s.waves != null and guard < TURN_GUARD:
		guard += 1
		var bot := WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, NetrunWaves.fight_stream(BOT_SEED + guard))
		bot.play_turn(_waves_page.fight.session)
		_waves_page.fight.refresh()
		_waves_page.fight.acted.emit()
	_fact("turns_played", guard)
	_fact("settled", s.waves == null)
	var cont: Button = _waves_page.find_child("Continue", true, false)
	_fact("continue_visible", cont != null and cont.visible)
	_fact("run_hp_after", s.run.operative.hp)
	await _shot("fight_over")
	_end()


# --- HQ and raid (S7 path) ------------------------------------------------------------------

func _h1() -> void:
	_begin("H1", "HQ", "Title's New campaign path (a v2 Solace campaign), the HQ opens",
		"The HQ shows two Breakers, 20 Schematics and home at 50.")
	RunManager.next_campaign_model = &"waves"
	var hq: Control = await _mount(HQ)
	hq.new_campaign(SEED)
	hq.show_hq()
	await _frames(3)
	var c := RunManager.campaign
	_fact("is_v2", c.is_v2())
	_fact("operatives", c.living_operatives().size())
	_fact("schematics", c.schematics)
	_fact("home_max", c.grid.home_max_integrity)
	_fact("panel", String(hq.panel_name))
	await _shot("hq")
	_end()


func _r1() -> void:
	_begin("R1", "Raid", "Story raid after netrun 1: DECAY, DRAW, PLAN, FORECAST, RESPONSE, resolve (the screen's own methods)",
		"The raid shows the lines, the sentries and the outcome tier; the aftermath follows.")
	RunManager.reset()
	RunManager.next_campaign_model = &"waves"
	RunManager.new_campaign(SEED, &"solace")
	var c := RunManager.campaign
	c.runs_completed += 1
	SolaceTideCampaign.netrun_closed(c, RunManager.corporation, RunManager.config(), false)
	_fact("raid_queued", c.pending_raids.size())
	var hq: Control = await _mount(HQ)
	hq.show_raid()
	await _frames(3)
	_fact("panel", String(hq.panel_name))
	var screen: TideRaidScreen = hq.tide_screen
	_fact("tide_screen", screen != null)
	if screen == null:
		_end()
		return
	var flow: TideRaidFlow = screen.flow
	screen.cont()
	screen.cont()
	await _shot("plan")
	screen.to_forecast()
	screen.launch()
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		screen.launch()
	if flow.phase == TideRaidFlow.Phase.REVEAL:
		flow.reveal_done()
		screen._rebuild()
	if flow.phase == TideRaidFlow.Phase.RESPONSE and flow.groups.size() > 0:
		screen.select_group(0)
		screen.commit()
		if flow.phase == TideRaidFlow.Phase.RESPONSE:
			screen.commit()
	await _frames(3)
	if flow.phase == TideRaidFlow.Phase.PLAYOUT:
		flow.playout_done()
		screen._rebuild()
	_fact("phase", int(flow.phase))
	_fact("resolved", c.pending_raids.is_empty())
	_fact("tier", String(c.last_raid.get("tier", "")))
	await _shot("aftermath")
	_end()


func _h2() -> void:
	_begin("H2", "HQ", "HQ step after the raid, then the next launch", "The HQ step closes and the next netrun launches.")
	var hq: Control = holder.get_child(0) if holder != null and holder.get_child_count() > 0 else null
	var screen: TideRaidScreen = hq.tide_screen if hq != null else null
	if screen != null:
		var flow: TideRaidFlow = screen.flow
		screen.cont()
		if flow.phase == TideRaidFlow.Phase.HQ_STEP:
			screen.done_hq()
		_fact("flow_done", flow.phase == TideRaidFlow.Phase.DONE)
	await _frames(2)
	var c := RunManager.campaign
	var ready := CampaignRules.ready_operatives(c)
	var sites := RunManager.launchable_sites()
	_fact("ready", ready.size())
	_fact("sites", sites.size())
	var launched := false
	if hq != null and not ready.is_empty() and not sites.is_empty():
		launched = hq.launch(sites[0].id, ready[0].id)
	_fact("launched", launched)
	await _shot("after_launch")
	_end()
