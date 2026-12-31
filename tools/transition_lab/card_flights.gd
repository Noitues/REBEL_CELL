class_name CardFlights
extends "res://tools/transition_lab/campaign_map_game.gd"
## Plays every flight of the game once, by itself, and keeps the longest frames of each (`FrameWatch`) for `world_cost.tscn --card`: the real scenes from the
## title to the city, a street, home, the title, and a campaign's end; then the loop of the labs for rooms and a raid. In a save folder of its own.

const COST := "res://tools/transition_lab/world_cost.tscn"
const LOOP := preload("res://tools/transition_lab/whole_loop.tscn")
const FOLDER := "card_flights"

## The lines for the file; empty: not flown yet.
static var told := PackedStringArray()

var _saves := ""
var _settings := ""


func _ready() -> void:
	_saves = SaveService.save_dir
	_settings = Settings.path
	SaveService.save_dir = _saves.path_join(FOLDER)
	FrameWatch.start(get_tree(), true)
	Settings.path = SETTINGS
	RunManager.save_slot = SLOT
	RunManager.reset()
	await get_tree().process_frame
	var blank := Node.new()
	get_tree().current_scene.queue_free()
	get_tree().root.add_child(blank)
	get_tree().current_scene = blank
	_t0 = Time.get_ticks_msec()
	await _map()
	await _home_from_street()
	await _won()
	told = PackedStringArray(["The flights: every picture's milliseconds from one to the next (whole), and what the game itself did in them (main).",
		"A flight stutters where the longest is far above the usual.", "", "In the game:"])
	told.append_array(FrameWatch.take("whole"))
	await _loop()
	told.append_array(PackedStringArray(["", "Once round, with rooms and a raid:"]))
	told.append_array(FrameWatch.take("whole"))
	RunManager.delete_save()
	RunManager.reset()
	SaveService._remove_tree(SaveService.save_dir)
	SaveService.save_dir = _saves
	Settings.path = _settings
	get_tree().change_scene_to_file(COST)
	queue_free()


## The run of `_map` is won, the city tells it, and home to the title.
func _home_from_street() -> void:
	_say("the run is won")
	var hq := await _end_run(get_tree().current_scene, "completed", 0)
	_say("told")
	await _stay(1.2)
	hq.open_settings()
	await _stay(0.6)
	_say("QUIT TO MAIN MENU")
	hq._settings_panel.quit_to_title.emit()
	await _arrived(RunManager.TITLE_SCENE, 4.0)


func _loop() -> void:
	var blank := Node.new()
	get_tree().current_scene.queue_free()
	get_tree().root.add_child(blank)
	get_tree().current_scene = blank
	var loop := LOOP.instantiate()
	loop.auto = true
	blank.add_child(loop)
	while await loop.reached != "DONE":
		pass
	await _stay(1.5)
