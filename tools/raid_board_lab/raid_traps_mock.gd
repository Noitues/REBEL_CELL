extends Control
## Mock of the traps that raid_turn_mock.gd does not show, each in a short real turn of the browser build: a truck rams a
## ROADBLOCK open, BLACKOUT with a JAM (PINNED), a JAM with FALSE ORDERS (STAMPEDE). The board does the rest, its camera
## included; only the timing is staged, and for the ROADBLOCK the player's own closer look.
##   godot --path . res://tools/raid_board_lab/raid_traps_mock.tscn -- --turn=wall|dark|orders [--stills=<dir>]

const DIR := "res://tools/raid_board_lab/fixtures/"
const STEP := 0.62
## Turn -> the frame it starts on, the last one, and seconds to stay on a frame that is not a plain step.
const TURNS := {
	"wall": [2, 7, {2: 0.9, 3: 1.5, 4: 1.0, 5: 1.0, 6: 1.5, 7: 0.9}],
	"dark": [0, 7, {0: 0.7, 1: 2.9, 2: 0.8, 3: 0.8, 4: 2.9, 5: 0.9}],
	"orders": [4, 11, {6: 2.4, 8: 3.0, 9: 1.0, 10: 1.0, 11: 1.6}],
}
## What the player looks at more closely, and from which frame: the street of the wall.
const LOOK_AT := {"wall": [3, 58]}

var _view := RaidBoardView.new()


func _ready() -> void:
	var turn := "wall"
	var stills := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--turn="):
			turn = a.trim_prefix("--turn=")
		elif a.begins_with("--stills="):
			stills = a.trim_prefix("--stills=")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var q: Array = TURNS[turn]
	_view.open(RaidBoardModel.read(DIR + "raid_%s.json" % turn, RaidBoardCity.read(DIR + "city.json")), q[0])
	for i in range(int(q[0]), int(q[1]) + 1):
		if i > int(q[0]):
			_view.show_frame(i)
		if LOOK_AT.has(turn) and LOOK_AT[turn][0] == i:
			_view.look_closer(_view.stage.pixel(_view.model.middle(LOOK_AT[turn][1])[0]), true)
		var stay: float = (q[2] as Dictionary).get(i, STEP)
		for part: float in [0.42, 0.58]:
			await get_tree().create_timer(stay * part).timeout
			if stills != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(stills.path_join("%s_%02d%s.png" % [turn, i, "a" if part < 0.5 else "b"]))
	_view.look_closer(Vector2.ZERO, false)
	await get_tree().create_timer(1.1).timeout
	print("MOCK DONE")
	get_tree().quit()
