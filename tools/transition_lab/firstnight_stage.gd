class_name FirstnightStage
extends CityViewStage
## Lab: the city view's stage with what the first night needs besides: a camera that can also stand low with a horizon (the title's
## pose), and Solace's HQ, the helix of the Genome Core, as a building (a stand-in for the one group "end" builds, `end_stills.patch`).

const TOWER := "res://tools/transition_lab/firstnight_tower.gdshader"
## Metres: how high the tower stands and how wide half its foot is.
const HIGH := 820.0
const FOOT := 120.0
const THICK := 24.0
const TURNS := 0.95
const STEPS := 48
const RUNGS: Array[float] = [0.12, 0.3, 0.46, 0.68, 0.86]

var tower := ShaderMaterial.new()


func raise_tower(at_metres: Vector2) -> void:
	tower.shader = load(TOWER)
	var node := MeshInstance3D.new()
	node.name = "Tower"
	node.mesh = _tower()
	node.material_override = tower
	node.position = Vector3(at_metres.x, 0, at_metres.y) * look.metre
	_view.add_child(node)


## Smoke over our ground: its puffs are made for the slant, from low down they are too large.
func smoke(on: bool) -> void:
	_smoke.visible = on


## City point `p` (metres) on px `on`, the picture `wide` metres across there; `lens` 0 = as the city view.
func low(p: Vector2, wide: float, on: Vector2, pitch: float, lens: float, turned: float = 0.0) -> void:
	camera.yaw_deg = look.yaw_deg + turned
	camera.pitch_deg = pitch
	camera.fov_deg = lens
	camera.ortho = wide * look.metre
	camera.target = Vector3(p.x, 0, p.y) * look.metre
	camera.target += camera.target - camera.unproject(on)
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE if lens > 0.0 else Camera3D.PROJECTION_ORTHOGONAL
	if lens > 0.0:
		_eye.fov = lens
	_eye.near = 1.0
	_eye.far = 5200.0


## Two strands and five rungs between them, one for every power their boss has. UV = share of its height, part (0 strand, 1 to 5 rung, 6 crown).
func _tower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		for i in STEPS:
			_tube(st, _strand(float(i) / STEPS, side), _strand(float(i + 1) / STEPS, side), THICK, 0.0)
	for i in 5:
		var t := RUNGS[i]
		_tube(st, _strand(t, 0), _strand(t, 1), THICK * 0.62, i + 1.0)
	_tube(st, _strand(1.0, 0), _strand(1.0, 1), THICK * 1.5, 6.0)
	return st.commit()


func _strand(share: float, side: int) -> Vector3:
	var turn := share * TURNS * TAU + PI * side + 0.6
	return Vector3(cos(turn) * FOOT, share * HIGH, sin(turn) * FOOT)


## A six-sided pipe from `a` to `b` (metres).
func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, part: float) -> void:
	var along := a.direction_to(b)
	var u := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := along.cross(u)
	for k in 6:
		var n0 := (u * cos(TAU * k / 6.0) + v * sin(TAU * k / 6.0))
		var n1 := (u * cos(TAU * (k + 1) / 6.0) + v * sin(TAU * (k + 1) / 6.0))
		for q: Array in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]:
			var p: Vector3 = (q[0] as Vector3) + (q[1] as Vector3) * r
			st.set_normal(q[1])
			st.set_uv(Vector2((q[0] as Vector3).y / HIGH, part))
			st.add_vertex(p * look.metre)
