extends Control
## The raid's machines as they act (RaidBoardActs), without the city: each runs in, stops, FOAM catches it, then the fire that runs along the foam.
## The camera is that of a close look.
##   tools/run_windowed.py ... -- --resolution 1280x720 --fixed-fps 12 --write-movie <avi> res://tools/raid_board_lab/raid_acts_sheet.tscn -- [--kinds=SCOUT,TROOPER] [--wide=230]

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


func _ready() -> void:
	var wide := 230.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			_kinds = a.trim_prefix("--kinds=").split(",")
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
	_process(0.0)
	await get_tree().create_timer(RUN_SECONDS + STOPS + FOAMS + FIRE_IN + BURNS).timeout
	print("MOCK DONE")
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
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
