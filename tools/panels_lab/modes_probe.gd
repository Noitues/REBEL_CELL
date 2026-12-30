extends "res://tools/visual_qa/review_pack.gd"
## Lab for the panels always within reach: walks the game's screens (the review pack's own way of reaching them) without drawing them and
## writes which controls stand in the top strip of each, so the fixed place of our three tabs can be checked in every mode.
##   godot --headless --path . --resolution 1280x720 res://tools/panels_lab/modes_probe.tscn -- --out=<dir> --screens=combat_start,route

## So much of the top of the screen is written down (px).
const STRIP := 64.0
const LONGEST_MS := 30000


func _cities_ready() -> bool:
	return true


func _reset() -> void:
	_clear_scenes()
	for i in 4:
		await get_tree().process_frame
	get_tree().paused = false
	Dialogue.clear()
	RunManager.save_slot = SLOT
	RunManager.delete_save()
	RunManager.reset()
	RunManager.scene_switching_enabled = false


func _capture(screen: String, method: String, what: String) -> void:
	await _reset()
	_warnings.clear()
	_done = false
	_gen += 1
	var since := Time.get_ticks_msec()
	Callable(self, &"_run_screen").call(method)
	while not _done and Time.get_ticks_msec() - since < LONGEST_MS:
		await get_tree().process_frame
	var found: Array = []
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.size.x < 2.0 or c.size.y < 2.0 or _seen_through(c) < 0.05:
			continue
		var r := c.get_global_rect()
		if r.position.y < STRIP and r.end.y > 0.0 and r.size.x < CAPTURE_SIZE.x * 0.9 and r.end.x > 0.0 and r.position.x < CAPTURE_SIZE.x:
			found.append({"name": String(c.name), "class": c.get_class(), "script": String(c.get_script().resource_path.get_file()) if c.get_script() != null else "",
				"rect": [r.position.x, r.position.y, r.size.x, r.size.y], "text": String(c.get("text")) if c.get("text") != null else "", "press": c.mouse_filter == Control.MOUSE_FILTER_STOP})
	_write_json(out_dir.path_join(screen + ".strip.json"), {"screen": screen, "what": what, "reached": _done, "controls": found})
	print("modes_probe: %s %s" % [screen, _done])


func _seen_through(c: Control) -> float:
	var a := 1.0
	var n: Node = c
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a
