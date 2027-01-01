extends Control
## Still of the few words and lights of a live raid on a recorded one: a piece worth a look with those in its reach, a marker line, why not, a post-it.
##   godot --path . res://tools/raid_b/raid_words_still.tscn -- --out=<file.png> [--raid=late] [--frame=46] [--page=1: the page of combos] [--bare=1: only the board] [--from=1: and one frame on]

const DIR := "res://tools/raid_board_lab/fixtures/"
const SETTLE := 24
const NEAR := 700.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var told := {"--out": "user://words.png", "--raid": "late", "--frame": "46"}
	for a in OS.get_cmdline_user_args():
		told[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await get_tree().process_frame
	var view := RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % told["--raid"], RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), int(told["--frame"]))
	if told.has("--from"):  # the frame before it is known too
		view.show_frame(int(told["--frame"]) + 1, true)
	for i in SETTLE:
		await get_tree().process_frame
	var f: Dictionary = view.marks.frame()
	var trap: Vector2 = view.model.corners[int(f["traps"][0]["corner"])] if not (f["traps"] as Array).is_empty() else Vector2.ZERO
	var us: Array = f["units"].filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0 and view.model.corners[int(u["corner"])].distance_to(trap) < NEAR).map(func(u: Dictionary) -> int: return int(u["id"]))
	if not (f["traps"] as Array).is_empty():
		view.marks.hint(RaidBoardHands.target("corner", int(f["traps"][0]["corner"]), true, "", us))
	if told.has("--page"):
		view.open_page()
	for q: Array in [] if told.has("--page") or told.has("--bare") else [[Vector2(0.55, 0.55), "TRUCK BROKE THROUGH", Palette.PENCIL_THREAT], [Vector2(0.4, 0.86), "Nobody of ours is near enough to that street", Palette.PENCIL_PLAN]]:
		var words := RaidBoardWords.new()
		view.add_child(words)
		words.write(size * q[0], q[1], q[2])
	if not told.has("--page") and not told.has("--bare"):
		view.tip.tell(Rect2(size * Vector2(0.86, 0.05), Vector2(80, 60)), "ROADBLOCK", "Nobody walks through it. A truck rams it open.")
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(told["--out"])
	get_tree().quit()
