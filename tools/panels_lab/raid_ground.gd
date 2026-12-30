extends Control
## Lab for the panels always within reach: the raid board with its own panels where they stand, and a list of what covers the screen in
## every recorded frame. The place for our three tabs has to be free of all of it.
##   godot --headless --path . res://tools/panels_lab/raid_ground.tscn -- --rects=<file.json> [--raids=first,dark]
##   (windowed) ... -- --out=<dir> --shots=middle:20,hand:7

const DIR := "res://tools/raid_board_lab/fixtures/"
const RAIDS := ["first", "middle", "last", "hand", "works", "stay", "spoils", "extras", "cut", "dark", "found", "turn", "wall", "burned", "drop", "orders"]
const SETTLE := 24
## Every frame of a raid moves the same panels; one in so many is enough.
const EVERY := 3

var _view: RaidBoardView


func _ready() -> void:
	var out := ""
	var rects := ""
	var shots := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--rects="):
			rects = a.trim_prefix("--rects=")
		elif a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--raids="):
			only = a.trim_prefix("--raids=")
	var city := RaidBoardCity.read(DIR + "city.json")
	var book := RaidBoardBook.read(DIR + "book.json")
	await get_tree().process_frame
	if rects != "":
		var all := {}
		for raid: String in (only.split(",") if only != "" else PackedStringArray(RAIDS)):
			var model := RaidBoardModel.read(DIR + "raid_%s.json" % raid, city, book)
			_open(model, 0)
			for i in range(0, model.frames.size(), EVERY):
				_view.show_frame(i, true)
				for n in 2:
					await get_tree().process_frame
				all["%s:%d" % [raid, i]] = _covers()
		var f := FileAccess.open(rects, FileAccess.WRITE)
		f.store_string(JSON.stringify(all))
		f.close()
	for s in shots.split(",", false):
		var q := s.split(":")
		_open(RaidBoardModel.read(DIR + "raid_%s.json" % q[0], city, book), int(q[1]))
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("raid_%s_%s.png" % [q[0], q[1]]))
	print("CAPTURE DONE")
	get_tree().quit()


func _open(model: RaidBoardModel, at: int) -> void:
	if _view != null:
		_view.queue_free()
	_view = RaidBoardView.new()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.marks.hold_words = true
	_view.open(model, at)


## What stands on the screen now: name -> [x, y, w, h].
func _covers() -> Dictionary:
	var out := {}
	var hud := _view.get_node("Hud") as Control
	for c: Control in hud.get_children() + [_view.burn, _view.choice, _view.pick]:
		_add(out, c, String(c.name))
	return out


func _add(out: Dictionary, c: Control, called: String) -> void:
	if not c.is_visible_in_tree() or c.is_queued_for_deletion():
		return
	var r := c.get_global_rect()
	if r.size.x >= size.x - 2.0 or r.size == Vector2.ZERO:
		for k in c.get_children():
			if k is Control:
				_add(out, k, "%s/%s" % [called, k.name])
		return
	out[called] = [r.position.x, r.position.y, r.size.x, r.size.y]
