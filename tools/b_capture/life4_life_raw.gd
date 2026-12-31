extends SceneTree
## LIFE4 helper (windowed): renders the title's life scene alone (title_life.scn) at 1920x1080, once with the street and deck cars only
## and once with everything, to D:/rc_tmp/port_b/life4/raw_street.png / raw_all.png. Prints the lit pixel counts.
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 -s res://tools/b_capture/life4_life_raw.gd

const OUT := "D:/rc_tmp/port_b/life4/"


func _init() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene := (load("res://assets/title/title_life.scn") as PackedScene).instantiate()
	vp.add_child(scene)
	_run.call_deferred(vp, scene)


func _run(vp: SubViewport, scene: Node) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	_save(vp, "raw_all")
	for g in scene.get_children():
		if g is Node3D and g.name != &"Traffic":
			(g as Node3D).visible = false
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_save(vp, "raw_street")
	quit(0)


func _save(vp: SubViewport, tag: String) -> void:
	var img := vp.get_texture().get_image()
	img.save_png(OUT + tag + ".png")
	var lit := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if maxf(c.r, maxf(c.g, c.b)) > 0.08:
				lit += 1
	print("LIFE4RAW %s lit(sampled) %d" % [tag, lit])
