extends Control
## The five units of the raid side by side: the symbol on the map, the model that wears it as its light, and that model
## turned (never so on the board: there it faces the camera).
##   python tools/run_windowed.py --log <f> -- --resolution 1600x900 res://tools/raid_board_lab/raid_units_sheet.tscn -- --out=<png>

const KINDS := ["SCOUT", "TROOPER", "BIKE", "TRUCK", "COMMANDER"]
const SETTLE := 6
const SYMBOL_PX := 30.0
const WIDE := 100.0
const TURN := -0.75
const TURNED_AT := 236.0

var _look: RaidBoardLookData = RaidBoardView.LOOK


func _ready() -> void:
	var stage := SubViewportContainer.new()
	stage.stretch = true
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	stage.add_child(view)
	var eye := Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _look.building[0]
	eye.environment = env
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.size = WIDE
	eye.far = 1000.0
	view.add_child(eye)
	eye.rotation.x = -deg_to_rad(_look.pitch_deg)
	eye.position = eye.basis.z * 400.0 + eye.basis.y * -2.0
	var figures := RaidBoardFigures.new(_look)
	view.add_child(figures)
	figures.facing = eye.basis
	var units := {}
	for i in KINDS.size():
		units[i] = {"unit": {"id": i, "kind": KINDS[i], "hold": 0, "by": "", "dark": false}, "at": Vector2((i - 2) * 150.0, 40), "tint": _look.enemy, "look": Vector2.ZERO}
	figures.place(units, 1.0, 0.0)
	var turned := RaidBoardFigures.new(_look)
	view.add_child(turned)
	turned.facing = eye.basis
	for i: int in units:
		units[i] = (units[i] as Dictionary).merged({"at": Vector2((i - 2) * 150.0, TURNED_AT)}, true)
	turned.place(units, 1.0, 0.0)
	for body: Node3D in turned.get_children():
		body.rotate_y(TURN)
	var icons := Control.new()
	add_child(icons)
	icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icons.draw.connect(func() -> void:
		for i in KINDS.size():
			RaidBoardGlyphs.unit(icons, KINDS[i], Vector2(size.x * 0.5 + (i - 2) * 15.0 * size.x / WIDE, size.y * 0.13), SYMBOL_PX, _look.enemy))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			for i in SETTLE:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--out="))
			print("MOCK DONE")
			get_tree().quit()
