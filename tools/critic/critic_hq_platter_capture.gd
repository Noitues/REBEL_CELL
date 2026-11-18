extends Node
## Critic loop (art, 2026-11-17): the HQ integrity platter (HqPlatter) alone on the HQ's navy, in three states:
## platter_8of20 (next REPAIR marked), platter_20of20 (whole), platter_0of20 (next REPAIR marked). Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1280x720 res://tools/critic/critic_hq_platter_capture.tscn \
##       -- --out=<dir>

## Frames before a shot (the glitch clock steps a few times; the shader is drawn).
const SETTLE := 30
const SIDE := 640.0
const STATES: Array = [["platter_8of20", 8, 20, true], ["platter_20of20", 20, 20, true], ["platter_0of20", 0, 20, true]]

var out_dir: String = "user://critic_hq_platter"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var view := get_viewport().get_visible_rect().size
	var p := HqPlatter.new()
	p.size = Vector2(SIDE, SIDE)
	p.position = (view - p.size) * 0.5
	add_child(p)
	for s: Array in STATES:
		p.show_integrity(s[1], s[2], s[3])
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join(String(s[0]) + ".png"))
		print("critic_hq_platter_capture: ", s[0])
	get_tree().quit()
