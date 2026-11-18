extends Node
## SC6b captures of the HQ Disk Map (BHqScreen): full integrity, low integrity, a locked buy (credits short), and one
## annotated frame (numbered callouts + legend) at low integrity. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc6b_capture.tscn -- --out=<dir>`.

const SETTLE := 60
const QUIT_FRAMES := 5
const LOW_HP := 8
const RICH := 60
const BROKE := 3
const MARK_R := 13.0
const MARK_PX := 16
const LEGEND_AT := Vector2(8, 664)
## [callout name in the screen, legend line]
const CALLOUTS: Array = [
	["HudTape", "standard run HUD: HQ, credits, Heat"],
	["PlatterSlot", "/root platter: one wedge per integrity point, lime = next REPAIR"],
	["IntegrityReadout", "HQ integrity readout"],
	["Partition_INVENTORY", "partitions: independent buys, now / max, own price"],
	["Device_*", "WORKSHOP device tiles: price, lock reason"],
	["Crew_*", "CREW files: the open file shows its actions"],
	["Door_STASH", "doors: RECRUIT / STASH / TALENTS"]]

var out_dir: String = "user://b_sc6b_capture"
## `--screen=res://x.gd`: capture that script (a copy of an older screen) instead of the scene (the before frames).
var screen_script: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		if a.begins_with("--screen="):
			screen_script = a.substr(9)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_sc6b_capture: ", name)


func _clear() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _open(hp: int, credits: int) -> Control:
	_clear()
	var g := BCampaignSession.new_campaign(5)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	g.c.hq_hp = mini(hp, g.c.hq_max)
	g.c.credits = credits
	var hq: Control = null
	if screen_script != "":
		hq = Control.new()
		hq.set_script(load(screen_script))
		hq.layout_mode = 3
		hq.anchors_preset = Control.PRESET_FULL_RECT
		hq.anchor_right = 1.0
		hq.anchor_bottom = 1.0
		hq.grow_horizontal = Control.GROW_DIRECTION_BOTH
		hq.grow_vertical = Control.GROW_DIRECTION_BOTH
	else:
		hq = (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate()
	add_child(hq)
	hq.call("setup", g)
	return hq


func _annotate(hq: Control) -> void:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	var legend := PackedStringArray()
	var n: int = 0
	for row in CALLOUTS:
		var node: Node = hq.find_child(String(row[0]), true, false)
		if node == null or not node is Control:
			continue
		n += 1
		var r: Rect2 = (node as Control).get_global_rect()
		var at: Vector2 = r.position + Vector2(MARK_R, MARK_R)
		var dot := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.CELL_ACID
		sb.set_corner_radius_all(int(MARK_R))
		dot.add_theme_stylebox_override("panel", sb)
		dot.position = at - Vector2(MARK_R, MARK_R)
		dot.size = Vector2(MARK_R, MARK_R) * 2.0
		layer.add_child(dot)
		var l := Label.new()
		l.text = str(n)
		l.add_theme_color_override("font_color", Palette.INK)
		l.add_theme_font_size_override("font_size", MARK_PX)
		l.position = at - Vector2(MARK_R * 0.35, MARK_R * 0.8)
		layer.add_child(l)
		legend.append("%d  %s" % [n, row[1]])
	var plate := ColorRect.new()
	plate.color = Color(Palette.INK, 0.85)
	plate.position = LEGEND_AT - Vector2(4, 2)
	plate.size = Vector2(1270, 56)
	layer.add_child(plate)
	var lt := Label.new()
	lt.text = "   ".join(legend)
	lt.autowrap_mode = TextServer.AUTOWRAP_WORD
	lt.size = Vector2(1262, 50)
	lt.position = LEGEND_AT
	lt.add_theme_font_size_override("font_size", 11)
	layer.add_child(lt)


func _run() -> void:
	var hq: Control = _open(1000, RICH)
	await _shot("after_full")
	hq = _open(LOW_HP, RICH)
	await _shot("after_low")
	hq = _open(LOW_HP, BROKE)
	await _shot("after_locked")
	await _frames(SETTLE)
	_annotate(hq)
	await _shot("after_annotated")
	print("b_sc6b_capture: done")
	_clear()
	hq = null
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
