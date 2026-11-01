extends Control
## The Waves fight lab (v2 port S2): the first playable Shifting Waves fight. Pick the node kind (Router / Elite / Rack),
## the tier (config.tiers: T1-T4 and the breach, S5), the seed and the run HP, then play it with the mouse and keyboard
## (see WavesFight for the input map). BEST LINE (S5) shows the greedy bot's plan for this turn, on demand (greedy only,
## about a second; lookahead is too slow for the UI thread). Dev tool, not exported.
##
##   godot --path . res://tools/design_lab/waves_lab.tscn
## Screenshots (windowed, only through the quiet runner):
##   python tools/run_windowed.py --log <file> -- res://tools/design_lab/waves_lab.tscn -- --shots=<abs dir>

const NODES: Array[StringName] = [&"router", &"elite", &"rack"]
const BAR_H := 32.0
const SHOT_FRAMES := 8
const SHOT_RUN_HP := 40
const FRAME_CAP := 2000
const TURN_CAP := 30
## MO1 capture (--mo1): frames before the first play, an armed card shows, and a rest after each motion.
const MO1_SETTLE := 20
const MO1_ARMED := 12
const MO1_REST := 12

var fight: WavesFight
var _node_pick: OptionButton
var _tier_pick: OptionButton
var _seed_box: SpinBox
var _hp_box: SpinBox
var _adj_box: CheckBox
var _rules: WavesRules
var _best_label: Label


func _ready() -> void:
	_rules = WavesRules.load_default()
	var bar := HBoxContainer.new()
	bar.position = Vector2(8, 2)
	bar.size = Vector2(1264, BAR_H - 4)
	add_child(bar)
	_node_pick = OptionButton.new()
	for n in NODES:
		_node_pick.add_item(tr(String(n).capitalize()))
	_node_pick.focus_mode = Control.FOCUS_NONE
	bar.add_child(_label(tr("Node")))
	bar.add_child(_node_pick)
	_tier_pick = OptionButton.new()
	for t in _tier_ids():
		_tier_pick.add_item(String(t).to_upper())
	_tier_pick.focus_mode = Control.FOCUS_NONE
	bar.add_child(_label(tr("Tier")))
	bar.add_child(_tier_pick)
	_seed_box = SpinBox.new()
	_seed_box.min_value = 1
	_seed_box.max_value = 999999
	_seed_box.value = 1
	bar.add_child(_label(tr("Seed")))
	bar.add_child(_seed_box)
	_hp_box = SpinBox.new()
	_hp_box.min_value = 1
	_hp_box.max_value = 99
	_hp_box.value = _rules.class_data.run_hp
	bar.add_child(_label(tr("Run HP")))
	bar.add_child(_hp_box)
	_adj_box = CheckBox.new()
	_adj_box.text = tr("Adjuster (Router)")
	_adj_box.button_pressed = true
	_adj_box.focus_mode = Control.FOCUS_NONE
	bar.add_child(_adj_box)
	var restart := Button.new()
	restart.text = tr("Restart")
	restart.focus_mode = Control.FOCUS_NONE
	restart.pressed.connect(restart_fight)
	bar.add_child(restart)
	var best := Button.new()
	best.name = "BestLine"
	best.text = tr("BEST LINE")
	best.focus_mode = Control.FOCUS_NONE
	best.pressed.connect(show_best_line)
	bar.add_child(best)
	_best_label = Label.new()
	_best_label.name = "BestLineText"
	_best_label.clip_text = true
	_best_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_best_label)
	fight = WavesFight.new()
	fight.position = Vector2(0, BAR_H)
	add_child(fight)
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	if shots != "":
		_run_shots(shots)
	else:
		restart_fight()


func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


## Tier ids, as the config lists them (config.tiers: t1-t4 and the breach); t1 when it lists none.
func _tier_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in _rules.config.tiers:
		if t != null:
			out.append(t.id)
	if out.is_empty():
		out.append(WavesRules.DEFAULT_TIER)
	return out


## Starts (or restarts) the fight from the bar's picks.
func restart_fight() -> void:
	get_viewport().gui_release_focus()
	var node := NODES[_node_pick.selected]
	var adj := _adj_box.button_pressed or node != &"router"
	var tier: StringName = _tier_ids()[clampi(_tier_pick.selected, 0, _tier_ids().size() - 1)]
	if tier != _rules.tier_id:
		_rules = WavesRules.load_default(WavesRules.DEFAULT_CLASS_PATH, tier)
	if _best_label != null:
		_best_label.text = ""
	fight.start_fight(node, adj, int(_hp_box.value), int(_seed_box.value), _rules)


## BEST LINE: the greedy bot's plan for the rest of this turn (WavesBot.best_line), as words; computed on demand.
func show_best_line() -> void:
	if fight.session == null or fight.session.is_over():
		_best_label.text = ""
		return
	var bot := WavesBot.make(_rules, WavesBot.Policy.GREEDY, RandomNumberGenerator.new())
	var line := bot.best_line(fight.session)
	var words := PackedStringArray()
	for a in line.get("plan", []):
		words.append(tr("END TURN") if a.is_end() else fight.describe(a))
	_best_label.text = tr("BEST: %s (takes %d, deals %d)") % [" > ".join(words), int(line.get("taken", 0)), int(line.get("dealt", 0))]


# ---- screenshots ----------------------------------------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(dir: String, shot: String) -> void:
	await _frames(SHOT_FRAMES)
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, shot])
	print("WAVES SHOT ", shot)


## Plays the first playable card each turn (a fixed policy) until `until` holds or the fight ends.
func _play_until(until: Callable) -> void:
	var guard := 0
	while not fight.session.is_over() and not until.call() and guard < FRAME_CAP:
		guard += 1
		var plays := fight.session.legal_plays()
		var did := false
		for a in plays:
			if a.card != &"nudge" and a.card != &"spin2" and a.card != &"spin3":
				fight.play(a)
				did = true
				break
		if not did:
			fight.end_turn()
		if fight.session.state.turn > TURN_CAP:
			return


## V1b captures: an armed card with the END TURN ghost, a soak option with its next-turn price, keyboard target chips.
func _run_v1b_shots(dir: String) -> void:
	_hp_box.value = SHOT_RUN_HP
	_node_pick.select(1)
	_seed_box.value = 5
	_adj_box.button_pressed = false
	restart_fight()
	var f := fight
	var guard := 0
	var armed_done := false
	var soak_done := false
	var chips_done := false
	while not f.session.is_over() and guard < 40 and not (armed_done and soak_done and chips_done):
		guard += 1
		var slots := f.slot_kinds()
		if not chips_done:
			for i in slots.size():
				if slots[i] != &"" and f._plays_of(slots[i]).size() > 1:
					f.press_slot(i)
					f.cycle_focus(1)
					await _save(dir, "keyboard_chips")
					f.disarm()
					chips_done = true
					break
		if not armed_done:
			for i in slots.size():
				if slots[i] == &"":
					continue
				for a in f._plays_of(slots[i]):
					if not f.end_after(a)["broken"].is_empty():
						f.press_slot(i)
						for k in f.armed_actions.size():
							if f.armed_actions[k].equals(a):
								f.focus = k
						f.refresh()
						await _save(dir, "armed_end_turn_ghost")
						f.disarm()
						armed_done = true
						break
				if armed_done:
					break
		if not soak_done:
			for o in f.session.end_options():
				if not o.soak.is_empty():
					f.end_soak = o.soak.duplicate()
					f.end_set = o.set_step
					f._set_hover_action(o)
					await _save(dir, "soak_next_turn_price")
					f._set_hover_action(null)
					f.end_soak = PackedInt32Array()
					f.end_set = -1
					soak_done = true
					break
		f.end_turn()
	get_tree().quit()


## V1k: the SET readout for two SET values on one board (a turn where two values land differently).
func _run_v1k_shots(dir: String) -> void:
	_hp_box.value = SHOT_RUN_HP
	_node_pick.select(0)
	_adj_box.button_pressed = false
	for seed_value in [3, 1, 2, 4, 5]:
		_seed_box.value = seed_value
		restart_fight()
		var guard := 0
		while not fight.session.is_over() and guard < 12:
			guard += 1
			var picks: Array[int] = []
			var lines := {}
			for v in WavesResolver.set_choices(fight.session.state, _rules):
				fight.end_set = v
				fight.refresh()
				if not lines.has(fight.landing_text):
					lines[fight.landing_text] = true
					picks.append(v)
			if picks.size() >= 2 and not fight.session.state.rings[1].units.is_empty():
				fight.end_set = picks[0]
				fight.refresh()
				await _save(dir, "set_%+d" % picks[0])
				fight.end_set = picks[1]
				fight.refresh()
				await _save(dir, "set_%+d" % picks[1])
				get_tree().quit()
				return
			fight.end_set = -1
			fight.end_turn()
	get_tree().quit()


## MO1: the motion pass's evidence run (under Movie Maker: --write-movie <dir>/f.png --fixed-fps 30): one card of each kind
## (Strike, Nudge / Spin, Pull, Shove, Twist, Scorch, Brace, Trigger) played as soon as a hand holds it, each motion left to
## play out, and the END TURN replays between them; quits when every kind has played (or at the turn cap).
func _run_motion_capture() -> void:
	_hp_box.value = SHOT_RUN_HP
	_node_pick.select(1)
	_seed_box.value = 5
	restart_fight()
	var f := fight
	var shown := {}
	await _frames(MO1_SETTLE)
	while not f.session.is_over() and f.session.state.turn <= TURN_CAP and shown.size() < WavesCardData.Effect.BUG:
		var played := false
		for a in f.session.legal_plays():
			var eff := f.rules.card(a.card).effect
			if shown.has(eff):
				continue
			shown[eff] = true
			f.click_slot(f.slot_kinds().find(a.card))
			await _frames(MO1_ARMED)
			print("MO1 PLAY ", a.card, " at frame ", Engine.get_frames_drawn())
			f.play(a)
			await _until_still(f)
			played = true
			break
		if played:
			continue
		print("MO1 END TURN ", f.session.state.turn, " at frame ", Engine.get_frames_drawn())
		f.end_turn()
		await _until_still(f)
	get_tree().quit()


func _until_still(f: WavesFight) -> void:
	var n := 0
	while f.motion.playing() and n < FRAME_CAP:
		n += 1
		await get_tree().process_frame
	await _frames(MO1_REST)


func _run_shots(dir: String) -> void:
	if OS.get_cmdline_user_args().has("--mo1"):
		await _run_motion_capture()
		return
	if OS.get_cmdline_user_args().has("--v1b"):
		await _run_v1b_shots(dir)
		return
	if OS.get_cmdline_user_args().has("--v1k"):
		await _run_v1k_shots(dir)
		return
	_hp_box.value = SHOT_RUN_HP
	_node_pick.select(0)
	_seed_box.value = 3
	_adj_box.button_pressed = false
	restart_fight()
	await _save(dir, "router_turn1")
	_node_pick.select(1)
	_seed_box.value = 5
	restart_fight()
	_play_until(func() -> bool:
		var s := fight.session.state
		return s.turn >= 3 and WavesGeometry.adj_in_range(s, _rules) and not s.hand.is_empty())
	await _save(dir, "elite_adjuster")
	_node_pick.select(2)
	_seed_box.value = 7
	restart_fight()
	_play_until(func() -> bool:
		var s := fight.session.state
		return s.next_wave >= s.lineup.size() and not s.hand.is_empty())
	await _save(dir, "rack_climax")
	get_tree().quit()
