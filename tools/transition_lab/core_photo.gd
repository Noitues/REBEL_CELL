extends Control
## Takes the photo of the Genome Core that lies in the campaign's file (`TitleFile`), with the game's own camera, from under the tower:
##   python3 tools/run_windowed.py --log <file> -- --resolution 1920x1080 res://tools/transition_lab/core_photo.tscn -- --out=<dir>
## One picture per stand of `STANDS`, in colour and at full size; `tools/transition_lab/core_photo.py` makes the print of one.

## The eye (metres east, up, south of the Core's foot) and where on the screen (0 to 1) the middle of the tower is.
const STANDS: Array[Array] = [
	[Vector3(420, 60, 60), Vector2(0.5, 0.45)],
]
const LOOKS := 90


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var city := TitleCity.new()
	city.open(self)
	for i in STANDS.size():
		var foot := Vector3(city.look.core.x, 0.0, city.look.core.z)
		city.show_from(city.framed(foot + (STANDS[i][0] as Vector3), STANDS[i][1]))
		for f in LOOKS:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("core_%d.png" % i))
	get_tree().quit()
