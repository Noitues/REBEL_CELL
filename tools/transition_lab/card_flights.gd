class_name CardFlights
extends "res://tools/fight_lab/stage_lab.gd"
## Plays the flights once, by themselves, and keeps the longest frames of each (`FrameWatch`) for `world_cost.tscn --card`: a run of the real game (street,
## room, fight, street), then the loop of the labs for what the game does not have in the `World` yet (title, city, raid). Nothing is saved.

const COST := "res://tools/transition_lab/world_cost.tscn"
const LOOP := preload("res://tools/transition_lab/whole_loop.tscn")

## The lines for the file; empty: not flown yet.
static var told := PackedStringArray()


func _ready() -> void:
	await get_tree().process_frame
	FrameWatch.start(get_tree(), true)
	get_tree().current_scene.queue_free()
	super()


func _done() -> void:
	told = PackedStringArray(["The flights: every picture's milliseconds from one to the next (whole), and what the game itself did in them (main).",
		"A flight stutters where the longest is far above the usual.", "", "In the game, a run:"])
	told.append_array(FrameWatch.take("whole"))
	_game.queue_free()
	await get_tree().process_frame
	var loop := LOOP.instantiate()
	loop.auto = true
	add_child(loop)
	while await loop.reached != "DONE":
		pass
	await _wait(1.5)
	told.append_array(PackedStringArray(["", "Once round, with title, city and a raid:"]))
	told.append_array(FrameWatch.take("whole"))
	get_tree().change_scene_to_file(COST)
	queue_free()
