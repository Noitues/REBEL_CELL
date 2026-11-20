extends Node
## Showcase of the kit's kraft price tag (KraftTag; CO2-b6 item 2): tags hung under a card-sized pin on the pegboard
## dark, in each state (OK, SHORT, SOLD), each face (stamp, hand) and at text scale 1.0 and 2.0. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/kraft_tag_capture.tscn -- --out=<dir>`.

const SETTLE := 30
const QUIT_FRAMES := 5
## The grid: a column's width and a row's height (px), the board's margin, the pin's size.
const COL_W := 300.0
const ROW_H := 150.0
const MARGIN := Vector2(60, 50)
const PIN := Vector2(90, 40)

var out_dir: String = "user://kraft_tag_capture"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	for scale: float in [1.0, 2.0]:
		Settings.set_text_scale(scale)
		var view: Vector2 = get_viewport().get_visible_rect().size
		var bg := ColorRect.new()
		bg.color = Palette.DESK_DARK
		bg.size = view
		add_child(bg)
		var row := 0
		for face: int in [KraftTagLook.Face.STAMP, KraftTagLook.Face.HAND]:
			var col := 0
			for st: int in [KraftTag.State.OK, KraftTag.State.SHORT, KraftTag.State.SOLD]:
				var foot := MARGIN + Vector2(col * COL_W + PIN.x * 0.5, row * ROW_H * scale + PIN.y)
				var pin := ColorRect.new()
				pin.color = Palette.PAPER
				pin.position = foot - Vector2(PIN.x * 0.5, PIN.y)
				pin.size = PIN
				bg.add_child(pin)
				var look := KraftTagLook.shared().duplicate() as KraftTagLook
				look.face = face as KraftTagLook.Face
				var tag := KraftTag.new()
				tag.look = look
				tag.tag_seed = row * 3 + col + 1
				tag.text = ["30 CR", "120 CR", "8 CR"][col]
				tag.state = st as KraftTag.State
				bg.add_child(tag)
				tag.position = foot - tag.tie_point()
				col += 1
			row += 1
		await _frames(SETTLE)
		var path := out_dir.path_join("kraft_tags_%dx.png" % roundi(scale * 10.0))
		get_viewport().get_texture().get_image().save_png(path)
		print("kraft_tag_capture: ", path)
		remove_child(bg)
		bg.queue_free()
	Settings.set_text_scale(1.0)
	await _frames(QUIT_FRAMES)
	get_tree().quit()
