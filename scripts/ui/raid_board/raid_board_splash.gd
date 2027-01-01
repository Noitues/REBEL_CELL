class_name RaidBoardSplash
extends Node3D
## Foam thrown up where something ran into it or fell on it: a torn crown of it leaps, stands for a while and sinks back into a rim, with drops
## of it in the air. It is low towards the camera, so what it is about stays in sight. `RaidBoardDebris.splash` makes one. View only.

const SHEET := preload("res://shaders/raid_board/raid_splash.gdshader")
## The sheet's points round it and up it.
const ROUND := 120
const UP := 14
const ORDER := 6

static var _sheet: ArrayMesh

var _look: RaidBoardLookData
var _big := 1.0
var _along := Vector2.ZERO
var _stays := 0.0
var _t := 0.0
var _mat := ShaderMaterial.new()
var _drops: Array[MeshInstance3D] = []


## `big` world units wide to each side and high; thrown `along` (world), to all sides when that is zero; it stands `stays` seconds.
func _init(look: RaidBoardLookData, big: float, along: Vector3, stays: float) -> void:
	_look = look
	_big = big
	_along = Vector2(along.x, along.z).limit_length(1.0)
	_stays = stays
	_mat.shader = SHEET
	_mat.render_priority = ORDER
	_mat.set_shader_parameter(&"tone", look.foam_body)
	_mat.set_shader_parameter(&"big", big)
	_mat.set_shader_parameter(&"along", _along)
	_mat.set_shader_parameter(&"open", look.number(&"SPLASH_OPEN"))
	var sheet := MeshInstance3D.new()
	sheet.mesh = _shape()
	sheet.material_override = _mat
	sheet.custom_aabb = AABB(Vector3.ONE * -3.0 * big, Vector3.ONE * 6.0 * big)
	add_child(sheet)
	var wet := ShaderMaterial.new()
	wet.shader = RaidBoardFoam.DROP
	wet.render_priority = ORDER
	wet.set_shader_parameter(&"loose", 1.0)
	wet.set_shader_parameter(&"tone", look.foam_body)
	for i in int(look.number(&"SPLASH_DROPS")):
		var drop := MeshInstance3D.new()
		drop.mesh = RaidBoardFoam.ball()
		drop.material_override = wet
		drop.scale = Vector3.ONE * big * lerpf(0.05, 0.17, pow(RaidBoardEffects.luck(i + 3), 2.0))
		add_child(drop)
		_drops.append(drop)
	advance(0.0)


## It goes on by `delta` seconds, but does not sink while a name stands on it (`held`); false once it is gone.
func advance(delta: float, held: bool = false) -> bool:
	_t = minf(_t + delta, maxf(_t, _stays)) if held else _t + delta
	var leaps := clampf(_t / _look.number(&"SPLASH_LEAPS"), 0.0, 1.0)
	var up := 1.0 - pow(1.0 - leaps, 3.0)
	var sunk := clampf((_t - _stays) / _look.number(&"SPLASH_SINKS"), 0.0, 1.0)
	_mat.set_shader_parameter(&"up", up)
	_mat.set_shader_parameter(&"sunk", sunk * sunk)
	for i in _drops.size():
		var way := Vector2.RIGHT.rotated(TAU * (i + RaidBoardEffects.luck(i)) / _drops.size()) + _along * 0.8
		var far := lerpf(0.8, 1.5, RaidBoardEffects.luck(i + 21)) * up
		var high := lerpf(0.35, 1.25, RaidBoardEffects.luck(i + 40)) * up * (1.0 - sunk * sunk)
		_drops[i].position = Vector3(way.x * far, high, way.y * far) * _big
		_drops[i].visible = sunk < 1.0
	return sunk < 1.0


static func _shape() -> ArrayMesh:
	if _sheet != null:
		return _sheet
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in UP + 1:
		for i in ROUND + 1:
			made.set_uv(Vector2(float(i) / ROUND, float(row) / UP))
			made.add_vertex(Vector3(cos(TAU * i / ROUND), float(row) / UP, sin(TAU * i / ROUND)))
	for row in UP:
		for i in ROUND:
			var n := row * (ROUND + 1) + i
			for k: int in [n, n + 1, n + ROUND + 1, n + 1, n + ROUND + 2, n + ROUND + 1]:
				made.add_index(k)
	_sheet = made.commit()
	return _sheet
