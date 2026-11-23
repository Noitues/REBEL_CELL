extends Node
## PERF2: renders a CityBackdropLook's live city (BlurredCityBackdrop with p_live, the title's look by default) at BAKE_SIZE once
## every chunk is built and saves the city picture (under the blur: the backdrop's own shader still runs over it in the game)
## to --out (res://assets/title/title_city.png). Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/b_capture/bake_backdrop_city.tscn -- [--out=<png>]
## Then `godot --headless --import` and set the look's `baked` to the picture.

const BAKE_SIZE := Vector2i(1920, 1080)
const TITLE_LOOK := preload("res://content/config/b_title_look.tres")
## Frames for the motion layers and the neon to settle after the last chunk, and the cap on the wait for the city.
const SETTLE := 120
const CITY_WAIT_CAP := 3600

var out_path := "res://assets/title/title_city.png"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	get_window().size = BAKE_SIZE
	var bd := BlurredCityBackdrop.new(TITLE_LOOK.city_look, TITLE_LOOK.city_corp, true)
	add_child(bd)
	_run.call_deferred(bd)


func _run(bd: BlurredCityBackdrop) -> void:
	for i in CITY_WAIT_CAP:
		if bd.city != null and bd.city_in() and bd.city.built():
			break
		await get_tree().process_frame
	for i in SETTLE:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = bd.city.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path.get_base_dir()))
	var err := img.save_png(ProjectSettings.globalize_path(out_path) if out_path.begins_with("res://") else out_path)
	print("BAKE %s %s err %d built %s" % [out_path, str(img.get_size()), err, str(bd.city.built())])
	get_tree().quit(0 if err == OK else 1)
