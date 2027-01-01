extends Control
## The fight's wheel at stands of a turn, as pictures: `-- --out=<dir> [--still=<kit still>]`. `rest` and `none` (a turn of nothing, drawn piece by
## piece) have to be the same picture; the others show that everything on a wedge goes with it and stays upright.

const STANDS := {"rest": 0.0, "none": 0.00001, "a12": 12.0, "a29": 29.99, "a45": 45.0, "a90": 90.0}


func _ready() -> void:
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wheel := FwWheelView.new()
	wheel.size = Vector2(1920, 1080)
	wheel.scale = Vector2.ONE * (get_viewport_rect().size.x / 1920.0)
	wheel.layer_source = "gen"
	add_child(wheel)
	wheel.build(String(args.get("still", "idle")))
	for i in 30:
		await get_tree().process_frame
	for stand: String in STANDS:
		wheel.spin_deg = STANDS[stand]
		wheel.queue_redraw()
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(String(args.get("out", "user://")).path_join(stand + ".png"))
	get_tree().quit()
