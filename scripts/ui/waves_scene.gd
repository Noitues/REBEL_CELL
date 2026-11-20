class_name WavesScene
extends Control
## v2 port S5: the netrun's Shifting Waves fight page. It hosts the S2 fight views (WavesFight, unrestyled) on the
## netrun's own live WavesSession: the views act on the session (Call Down), every change goes back up through
## NetrunSession.waves_after_change (which settles a finished fight: HP, Bloom, rewards) and RunManager.after_step (the
## save). A bar above the fight names the node, the Adjuster, the Bug cards and run HP; CONTINUE returns to the netrun
## page once the fight is settled and its result has landed (MO1: the fight's motion; headless never waits).

const BAR_H := 32.0
## v1c (critic r9 B8): the subtitle bar's own place in this scene: the fight bar's row to the right of its words (the default
## dock covered the fight's RAM / RUN HP / TURN line), one line, clear of CONTINUE at the right edge.
const SUBTITLE_DOCK := Rect2(520, 0, 620, BAR_H)

var fight: WavesFight
var _title: Label
var _continue: Button
var _menu_button: Button
var _settings_panel: PauseMenu = null
var _netrun: NetrunSession
var _fight_info: Dictionary = {}


func _ready() -> void:
	_netrun = RunManager.netrun
	Dialogue.dock_at(SUBTITLE_DOCK, 1)
	var bar := HBoxContainer.new()
	bar.name = "FightBar"
	bar.position = Vector2(8, 2)
	bar.size = Vector2(WavesFight.SIZE_PX.x - 16, BAR_H - 4)
	add_child(bar)
	_title = Label.new()
	_title.name = "FightTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title)
	_continue = Button.new()
	_continue.name = "Continue"
	_continue.text = tr("CONTINUE")
	_continue.visible = false
	_continue.pressed.connect(continue_run)
	bar.add_child(_continue)
	_menu_button = Button.new()  # V1d B9: the gear of this scene (the fight has no HUD chip): Esc does the same
	_menu_button.name = "Menu"
	_menu_button.text = tr("MENU")
	_menu_button.pressed.connect(open_settings)
	_menu_button.focus_mode = Control.FOCUS_NONE  # V1h B1: a focused MENU opened the pause menu on Enter / Space
	bar.add_child(_menu_button)
	RunManager.run_abandoned.connect(_on_run_abandoned)
	fight = WavesFight.new()
	fight.name = "WavesFight"
	fight.position = Vector2(0, BAR_H)
	add_child(fight)
	if _netrun == null or _netrun.waves == null:
		_continue.visible = true  # nothing to fight (a stale scene change): only the way back
		_title.text = tr("No fight.")
		return
	fight.attach_session(_netrun.waves, _netrun.waves_rules)
	fight.acted.connect(_on_acted)
	_refresh_title()


func _exit_tree() -> void:
	if RunManager.run_abandoned.is_connected(_on_run_abandoned):
		RunManager.run_abandoned.disconnect(_on_run_abandoned)
	Dialogue.dock_default()  # the next screen's strip takes the bar back


## V1d B9: the pause menu (Esc, the MENU button): resume, options, abandon run, quit.
func open_settings() -> void:
	if _settings_panel != null:
		_settings_panel.queue_free()
		_settings_panel = null
		return
	_settings_panel = PauseMenu.new()
	_settings_panel.position = ((get_viewport_rect().size - PauseMenu.MENU_SIZE) / 2.0).floor()
	_settings_panel.resumed.connect(open_settings)
	_settings_panel.quit_to_title.connect(func() -> void: open_settings(); RunManager.go_to_title())
	add_child(_settings_panel)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_settings"):
		# F3 (PB-V2-004 B10): Esc with a card armed puts it back first, whatever reached the scene first.
		if fight != null and is_instance_valid(fight) and _settings_panel == null and fight.armed >= 0 				and event is InputEventKey:
			fight.disarm()
			get_viewport().set_input_as_handled()
			return
		open_settings()
		get_viewport().set_input_as_handled()
	elif _continue.visible and _settings_panel == null and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		continue_run()  # ENTER takes CONTINUE (a keybind; no UI focus, A-219.2)
		get_viewport().set_input_as_handled()


## An abandoned run ends the fight: the pause closes and the netrun page shows the run's end.
func _on_run_abandoned(_events: Array[Dictionary]) -> void:
	if _settings_panel != null:
		open_settings()
	RunManager.leave_waves_fight()


## The bar's words: the node kind, the Adjuster and Bugs, run HP.
func _refresh_title() -> void:
	var parts := PackedStringArray()
	if _netrun.run.v2.has("fight"):  # kept once the fight is settled (the run's fight entry is gone then)
		_fight_info = _netrun.run.v2["fight"].duplicate()
	parts.append(kind_word(String(_fight_info.get("kind", ""))))
	# V1d B11: the words go with the Adjuster itself (they stayed on the bar after it fell).
	var adj_up: bool = _netrun.waves == null or WavesGeometry.adj_alive(_netrun.waves.state)
	if bool(_fight_info.get("adjuster", false)) and adj_up:
		parts.append(tr("the Adjuster runs it"))
	if _netrun.bug_cards() > 0:
		parts.append(tr("%d Bug card(s)") % _netrun.bug_cards())
	if _netrun.waves == null:
		parts.append(tr("Fight over: %d / %d run HP.") % [_netrun.run.operative.hp, _netrun.run.operative.max_hp])
		if _netrun.run.outcome == RunState.Outcome.DIED:  # V1i B3 / C10: a lost fight says the run ends and the campaign does not
			parts.append(tr(FLATLINED_WORDS))
	_title.text = "  ·  ".join(parts)


const FLATLINED_WORDS := "FLATLINED: the run ends here, the campaign goes on (CONTINUE)." # TR


## The fight's node words (NetrunWaves.KIND_*).
static func kind_word(kind: String) -> String:
	match kind:
		"elite":
			return TranslationServer.translate("Elite fight")
		"rack_l4":
			return TranslationServer.translate("Server Rack fight")
		"rack":
			return TranslationServer.translate("Final Server Rack fight")
		"genome_core":
			return TranslationServer.translate("Genome Core fight")
	return TranslationServer.translate("Router fight")


func _on_acted() -> void:
	if _netrun == null:
		return
	_netrun.waves_after_change()
	RunManager.after_step()
	if _netrun.waves == null:
		# MO1 (M6): the result (VICTORY / DEFEAT, the stars) lands before CONTINUE shows; at once when nothing plays.
		if fight.motion != null and fight.motion.playing():
			if not fight.motion.finished.is_connected(_show_continue):
				fight.motion.finished.connect(_show_continue, CONNECT_ONE_SHOT)
		else:
			_show_continue()
		fight.settle_hp(_netrun.run.operative.hp)  # V1h B6: the HUD and the bar read the same settled HP
	_refresh_title()


func _show_continue() -> void:
	_continue.visible = true


## CONTINUE: back to the netrun page (the payout, the map or the run's end).
func continue_run() -> void:
	RunManager.leave_waves_fight()
