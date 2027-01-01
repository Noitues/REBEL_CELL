extends Control
## Lab of P4 (docs/storyboards/transitions/P4_quit.md): the real pause menu over a picture, QUIT, lights out; the lab ends where the window
## closes. Film: bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/lights_out_lab.tscn -- --behind=<picture>

const REST := 0.6


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	RunManager.scene_switching_enabled = false
	SaveService.save_dir = "user://saves/lights_out_lab"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--behind="):
			var t := TextureRect.new()
			t.texture = ImageTexture.create_from_image(Image.load_from_file(a.trim_prefix("--behind=")))
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			add_child(t)
	await get_tree().process_frame  # the layer hangs beside this lab, which has to be in the tree by then
	WorldPanels.here(self, &"city")
	var panels := WorldPanels.layer()
	process_mode = PROCESS_MODE_ALWAYS
	await _rest()
	panels.open(&"pause")
	await _rest()
	panels.pause_menu.confirm_quit()
	await _rest()
	panels.pause_menu.exit_dialog.yes_button.pressed.emit()
	Fx.lights_out(get_tree().quit)  # as `RunManager.quit_game` does; asked here, so that a lab may stand in another tool
	print("LIGHTS OUT from frame %d" % Engine.get_process_frames())


func _exit_tree() -> void:
	print("CLOSED at frame %d" % Engine.get_process_frames())
	SaveService._remove_tree("user://saves/lights_out_lab")


func _rest() -> void:
	await get_tree().create_timer(REST, true).timeout
