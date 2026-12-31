extends Control
## PAUSE alone, one state of it at a time.
##   bash tools/cloud/render.sh out.avi 15 res://tools/panels_lab/pause_lab.tscn -- [--state=menu|warn|quit|unsaved|options|codex] [--entry=N]

const STAY_S := 1.6


func _ready() -> void:
	var state := "menu"
	var entry := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			state = a.trim_prefix("--state=")
		elif a.begins_with("--entry="):
			entry = int(a.trim_prefix("--entry="))
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await get_tree().process_frame
	var menu := PauseMenu.new()
	menu.position = ((get_viewport_rect().size - PauseMenu.book_size()) * 0.5).floor()
	add_child(menu)
	menu.offer_restarts("FIGHT", true)
	match state:
		"warn":
			(menu.find_child("RestartCampaign", true, false) as BaseButton).pressed.emit()
		"quit":
			menu.confirm_quit()
		"unsaved":
			menu.save_first = func() -> bool: return false
			menu.quit_to_main()
		"options":
			menu.show_options()
		"codex":
			menu.show_codex()
			menu.codex_note.show_entry(entry)
	await get_tree().create_timer(STAY_S).timeout
	get_tree().quit()
