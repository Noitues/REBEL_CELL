extends Control
## The five units of the raid side by side: the symbol on the map, the model that wears it as its light, and that model
## as it moves: it stands, walks, a trap catches it (the truck rams a wall instead), and it breaks into digits.
##   python tools/run_windowed.py --log <f> -- --resolution 1600x900 res://tools/raid_board_lab/raid_units_sheet.tscn -- --out=<png> [--at=<seconds>]
## With --props: what the raid puts into the streets instead (container, roadblock, car, foam, slabs).
## Film: --fixed-fps 24 --write-movie <avi> <scene> -- --film

const KINDS := ["SCOUT", "TROOPER", "BIKE", "TRUCK", "COMMANDER"]
const SYMBOL_PX := 30.0
const WIDE := 100.0
const APART := 150.0
const MOVES_AT := 236.0
## One round of a unit's moves (seconds): it stands, walks to the right, walks towards us, is caught, is out.
const STAND := 1.0
const RIGHT := 2.6
const DOWN := 4.2
const OUT := 5.8
const ROUND := 8.0
const SPEED := 150.0

var _look: RaidBoardLookData = RaidBoardView.LOOK
var _still: RaidBoardFigures
var _moving: RaidBoardFigures
var _t := 0.0
var _went := Vector2.ZERO
var _broken := false
var _bits: RaidBoardBits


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
	_still = RaidBoardFigures.new(_look)
	_moving = RaidBoardFigures.new(_look)
	_bits = RaidBoardBits.new(_look)
	_moving.bits = _bits
	view.add_child(_bits)
	for f: RaidBoardFigures in [_still, _moving]:
		view.add_child(f)
		f.facing = eye.basis
	_moving.position.z = MOVES_AT * _look.metre
	if OS.get_cmdline_user_args().has("--props"):
		_props(view)
		set_process(false)
	var icons := Control.new()
	add_child(icons)
	icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icons.draw.connect(func() -> void:
		for i in KINDS.size():
			RaidBoardGlyphs.unit(icons, KINDS[i], Vector2(size.x * 0.5 + (i - 2) * APART * _look.metre * size.x / WIDE, size.y * 0.13), SYMBOL_PX, _look.enemy))
	for a in OS.get_cmdline_user_args():
		if a == "--film":
			await get_tree().create_timer(ROUND).timeout
			_done()
		elif a.begins_with("--out="):
			var at := 0.4
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--at="):
					at = b.trim_prefix("--at=").to_float()
			await get_tree().create_timer(at).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--out="))
			_done()


func _props(view: SubViewport) -> void:
	var made := [[RaidBoardProps.BOX, _look.box_size.y, 0.85], [RaidBoardProps.WALL, _look.wall_high, 0.5], [RaidBoardProps.SEDAN, _look.car_long * 2.0, 0.5],
		[RaidBoardDebris.LUMPS[0], _look.foam_bubble.y, 0.0], [RaidBoardDebris.SLABS[0], _look.wall_high, 0.5]]
	for row in 2:
		for i in made.size():
			var node := MeshInstance3D.new()
			node.mesh = RaidBoardDebris.mesh_of(made[i][0])
			var high: float = made[i][1] * _look.metre
			node.material_override = RaidBoardParts.skin(high, 3, true)
			(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", made[i][2])
			if i == 0:
				(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", _look.rust)
			node.transform = Transform3D(Basis(Vector3.UP, 0.5 if row == 0 else 2.4).scaled(Vector3.ONE * high), Vector3((i - 2) * APART, 0, row * MOVES_AT - 20.0) * _look.metre)
			view.add_child(node)


func _done() -> void:
	print("MOCK DONE")
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	var now := fmod(_t, ROUND)
	var way := Vector2.ZERO
	if now > STAND and now < RIGHT:
		way = Vector2.RIGHT
	elif now >= RIGHT and now < DOWN:
		way = Vector2(-0.6, 0.8)
	_went += way * SPEED * delta
	_place(_still, Vector2.ZERO, Vector2.ZERO, false, 0.0, delta)
	if now >= OUT:
		if not _broken:
			for i in KINDS.size():
				_moving.break_up(i, KINDS[i], _look.enemy)
		_broken = true
		_moving.place({}, 1.0, delta)
		return
	_broken = false
	_place(_moving, _went, way, now >= DOWN, now - DOWN, delta)
	# the street goes by under them: they stay in the picture
	_moving.position = Vector3(-_went.x, 0, MOVES_AT - _went.y) * _look.metre


func _place(figures: RaidBoardFigures, went: Vector2, way: Vector2, caught: bool, since: float, delta: float) -> void:
	var units := {}
	for i in KINDS.size():
		var rams: bool = caught and KINDS[i] == "TRUCK"
		var beat := fmod(since, _look.ram_seconds) / _look.ram_seconds
		var u := {"id": i, "kind": KINDS[i], "hold": 1 if caught and not rams else 0, "by": "", "dark": false}
		units[i] = {"unit": u, "at": Vector2((i - 2) * APART, 40) + went, "tint": _look.enemy, "look": way, "ram": exp(-beat * RaidBoardMarks.RAM_KICK) if rams else 0.0}
	figures.place(units, 1.0, delta)
