extends Control
## The raid's machines as they act (RaidBoardActs), without the city: each runs in, stops, FOAM catches it, then the fire that runs along the foam.
## The camera is that of a close look.
##   tools/run_windowed.py ... -- --resolution 1280x720 --fixed-fps 12 --write-movie <avi> res://tools/raid_board_lab/raid_acts_sheet.tscn -- [--kinds=SCOUT,TROOPER] [--wide=230]
##   or, as pictures: --kinds=TROOPER --does=ABOUT,LOOKS --out=<path>; what a blow from the left leaves on each: --hit=1 --out=<path>

const APART := 44.0
const RUN := 90.0
const RUN_SECONDS := 0.8
const STOPS := 0.3
const FOAMS := 3.4
const FIRE_IN := 1.2
const BURNS := 3.2

var _look: RaidBoardLookData = RaidBoardView.LOOK
var _figures: RaidBoardFigures
var _kinds: PackedStringArray = ["SCOUT", "TROOPER", "BIKE", "TRUCK", "COMMANDER"]
var _t := 0.0
var _foamed := false
var _lit := false
var _does: PackedStringArray = []
var _out := ""
var _hit := false
var _debris: RaidBoardDebris


func _ready() -> void:
	var wide := 230.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			_kinds = a.trim_prefix("--kinds=").split(",")
		elif a.begins_with("--does="):
			_does = a.trim_prefix("--does=").split(",")
		elif a.begins_with("--hit="):
			_hit = true
		elif a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--wide="):
			wide = a.trim_prefix("--wide=").to_float()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.INK.lightened(0.16)
	var eye := Camera3D.new()
	eye.environment = env
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.size = wide * _look.metre
	eye.far = 1000.0
	add_child(eye)
	eye.rotation = Vector3(-deg_to_rad(_look.low_pitch), deg_to_rad(_look.yaw_deg + _look.low_turn - 90.0), 0.0)
	eye.position = eye.basis.z * 300.0 + eye.basis.y * 1.0
	_figures = RaidBoardFigures.new(_look)
	_figures.low = 1.0
	_figures.bulk = _look.low_bulk
	_figures.facing = eye.basis
	add_child(_figures)
	_debris = RaidBoardDebris.new(_look)
	_debris.bulk = _look.low_bulk
	add_child(_debris)
	_figures.blows.debris = _debris
	_process(0.0)
	if _hit:
		_process(0.02)
		var right := _figures.facing.x
		var high := _look.body_high * _look.low_bulk * _look.metre
		for i in _kinds.size():
			var at := right * APART * (i - (_kinds.size() - 1) * 0.5) * _look.metre
			_figures.hit(i, at + (right * -0.2 + _figures.facing.z * 0.3 + Vector3.UP * (0.8 if _kinds[i] == "TROOPER" else 0.45)) * high, right, 1.0)
	if _hit or not _does.is_empty():
		await _shoot()
		return
	await get_tree().create_timer(RUN_SECONDS + STOPS + FOAMS + FIRE_IN + BURNS).timeout
	print("MOCK DONE")
	get_tree().quit()


## Pictures of the acts --does, each by three troopers, at a few moments: one PNG for each moment.
func _shoot() -> void:
	for i in 5:
		while _t < [0.12, 0.32, 0.6, 1.2, 2.0][i]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_out, i])
	print("MOCK DONE")
	get_tree().quit()


## Three of a kind do each act of --does: one act a row, three rows to a column.
func _plays(delta: float) -> void:
	var units := {}
	var right := Vector2(_figures.facing.x.x, _figures.facing.x.z)
	var down := Vector2(-right.y, right.x)
	for n in _does.size():
		for k in 3:
			var id := n * 3 + k
			var spot := right * (k * 30.0 - 30.0 + (floori(n / 3.0) - 0.5) * 110.0) + down * ((n % 3) - 1) * 62.0
			units[id] = {"unit": {"id": id, "kind": _kinds[0] if _kinds.size() == 1 else "TROOPER", "hold": 0, "by": "", "dark": false, "back": 0}, "at": spot, "tint": _look.enemy, "look": (down + right * 0.4).normalized(), "does": _does[n], "since": _t}
	_figures.place(units, 1.0, delta)


func _process(delta: float) -> void:
	_t += delta
	_debris.advance(delta)
	if _hit:
		var units := {}
		var side := Vector2(_figures.facing.x.x, _figures.facing.x.z)
		for i in _kinds.size():
			units[i] = {"unit": {"id": i, "kind": _kinds[i], "hold": 0, "by": "", "dark": false, "back": 0}, "at": side * APART * (i - (_kinds.size() - 1) * 0.5), "tint": _look.enemy, "look": Vector2(-side.y, side.x)}
		_figures.place(units, 1.0, delta)
		return
	if not _does.is_empty():
		_plays(delta)
		return
	var right := Vector2(_figures.facing.x.x, _figures.facing.x.z)
	var way := Vector2(-right.y, right.x).rotated(0.7) if _kinds.size() > 1 else -right.rotated(-0.75)
	var foams := _t >= RUN_SECONDS + STOPS
	var burns := _t >= RUN_SECONDS + STOPS + FOAMS
	var units := {}
	for i in _kinds.size():
		var spot := right * APART * (i - (_kinds.size() - 1) * 0.5)
		if burns and not _lit:
			_figures.knock(i, FIRE_IN, "FIRE", spot + (right.rotated(-0.9) if _kinds.size() == 1 else -right.rotated(0.4)) * 130.0)
		elif foams and not _foamed:
			_figures.knock(i, 0.0001, "FOAM", spot)
		var u := {"id": i, "kind": _kinds[i], "hold": 3 if foams else 0, "by": "FIRE" if burns else ("FOAM" if foams else ""), "dark": false, "back": 0}
		units[i] = {"unit": u, "at": spot - way * RUN * (1.0 - smoothstep(0.0, 1.0, _t / RUN_SECONDS)), "tint": _look.enemy, "look": way}
	_foamed = foams
	_lit = burns
	_figures.place(units, 1.0, delta)
