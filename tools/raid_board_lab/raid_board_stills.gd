extends Control
## Stills of the raid board at given moments, to hold a change of its code against the picture before it: frame `i` of a recorded raid as it
## follows on the one before, so many film frames after it was shown. Same shots, same pictures (with --fixed-fps).
##   python tools/run_windowed.py --log <f> -- --resolution 1280x720 --fixed-fps 30 res://tools/raid_board_lab/raid_board_stills.tscn -- --out=<dir> --shots=turn:12@40,wall:6@0
## `@0`: the frame as it is when nothing moves any more. `--point=X,Y`: with the pointer there (px of the window).

const DIR := "res://tools/raid_board_lab/fixtures/"
const SETTLE := 20
const DRAWN := 3


func _ready() -> void:
	var out := "user://"
	var shots := ""
	var point := Vector2.INF
	var post: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--post="):  # with that one in hand over that site: --post=TALLOW,4
			post = a.trim_prefix("--post=").split(",")
		elif a.begins_with("--point="):
			var q := a.trim_prefix("--point=").split_floats(",")
			point = Vector2(q[0], q[1])
	DirAccess.make_dir_recursive_absolute(out)
	var city := RaidBoardCity.read(DIR + "city.json")
	var book := RaidBoardBook.read(DIR + "book.json")
	await get_tree().process_frame
	for s in shots.split(",", false):
		var raid := s.get_slice(":", 0)
		var i := int(s.get_slice(":", 1).get_slice("@", 0))
		var later := int(s.get_slice("@", 1)) if s.contains("@") else 0
		var view := RaidBoardView.new()
		add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, city, book), i if later == 0 else i - 1)
		if later > 0:
			view.show_frame(i)
		var city_view := view.stage.get_node("City") as SubViewport
		city_view.render_target_update_mode = SubViewport.UPDATE_DISABLED  # only what is kept is drawn
		for n in (later if later > 0 else SETTLE):
			if n == (later if later > 0 else SETTLE) - DRAWN:
				city_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			if n == 2 and post.size() == 2:
				view._hold(RaidBoardHands.POST, -1, post[0])
				view.carry(view.marks.site_pixel(int(post[1])))
			if n == 2 and point.is_finite():
				var move := InputEventMouseMotion.new()
				move.position = point
				move.global_position = point
				Input.parse_input_event(move)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%02d_%03d.png" % [raid, i, later]))
		view.queue_free()
		await get_tree().process_frame
	print("STILLS DONE")
	get_tree().quit()
