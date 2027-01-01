extends Node
## PERF3: the title backdrop (the title look's baked picture and its moving lights) at 1920 x 1080: saves two frames a second
## apart (the lights move between them) and one with the lights hidden, to --out (a folder). Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/b_capture/title_life_check.tscn -- --out=<dir>

const TITLE_LOOK := preload("res://content/config/b_title_look.tres")
const SIZE := Vector2i(1920, 1080)
## Frames before the first shot (the arrival fade), between the two shots.
const ARRIVE := 150
const GAP := 60

var out_dir := "D:/rc_tmp/title_life"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	get_window().size = SIZE
	var bd := BlurredCityBackdrop.new(TITLE_LOOK.city_look, TITLE_LOOK.city_corp)
	add_child(bd)
	_run.call_deferred(bd)


func _shot(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(p))


func _run(bd: BlurredCityBackdrop) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	for i in ARRIVE:
		await get_tree().process_frame
	await _shot("life_a.png")
	for i in GAP:
		await get_tree().process_frame
	await _shot("life_b.png")
	if bd._life_draw != null:
		bd._life_draw.visible = false
	for i in 3:
		await get_tree().process_frame
	await _shot("still.png")
	print("TITLECHECK life %s" % str(bd.life != null))
	get_tree().quit(0)
