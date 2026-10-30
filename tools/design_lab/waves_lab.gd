extends Control
## The Waves fight lab (v2 port S2): the first playable Shifting Waves fight. Pick the node kind (Router / Elite / Rack),
## the tier (T1 now; more once S4's content lands), the seed and the run HP, then play it with the mouse and keyboard
## (see WavesFight for the input map). Dev tool, not exported.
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

var fight: WavesFight
var _node_pick: OptionButton
var _tier_pick: OptionButton
var _seed_box: SpinBox
var _hp_box: SpinBox
var _adj_box: CheckBox
var _rules: WavesRules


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
		_tier_pick.add_item(t)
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


## Tier names: T1 always; any more the config carries (S4 adds the T2-T4 rows) are listed, never assumed.
func _tier_ids() -> PackedStringArray:
	var out := PackedStringArray(["T1"])
	if "tiers" in _rules.config:
		var tiers: Variant = _rules.config.get("tiers")
		if tiers is Array or tiers is PackedStringArray:
			out = PackedStringArray()
			for t in tiers:
				out.append(str(t))
	if out.is_empty():
		out.append("T1")
	return out


## Starts (or restarts) the fight from the bar's picks.
func restart_fight() -> void:
	get_viewport().gui_release_focus()
	var node := NODES[_node_pick.selected]
	var adj := _adj_box.button_pressed or node != &"router"
	fight.start_fight(node, adj, int(_hp_box.value), int(_seed_box.value), _rules)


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


func _run_shots(dir: String) -> void:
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
