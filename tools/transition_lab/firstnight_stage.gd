class_name FirstnightStage
extends CityViewStage
## Lab: the city view's stage with what the first night needs besides: a camera that can also stand low with a horizon (the title's
## pose), and Solace's tower as a building (a stand-in for the one group "answer" asks for in G3).

const TOWER := "res://tools/transition_lab/firstnight_tower.gdshader"
## Metres: how high the tower stands and how wide half its foot is.
const HIGH := 760.0
const FOOT := 130.0

var tower := ShaderMaterial.new()


func open(screen: Vector2) -> void:
	super.open(screen)
	tower.shader = load(TOWER)
	var node := MeshInstance3D.new()
	node.name = "Tower"
	node.mesh = _tower()
	node.material_override = tower
	var p := at(CityViewMarks.THEIRS)
	node.position = Vector3(p.x, 0, p.y) * look.metre
	_view.add_child(node)


## City point `p` (metres) on px `on`, the picture `wide` metres across there; `lens` 0 = as the city view.
func stand(p: Vector2, wide: float, on: Vector2, pitch: float, lens: float) -> void:
	camera.pitch_deg = pitch
	camera.fov_deg = lens
	aim(p, wide, on)
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE if lens > 0.0 else Camera3D.PROJECTION_ORTHOGONAL
	if lens > 0.0:
		_eye.fov = lens
	_eye.near = 1.0
	_eye.far = 5200.0


## Five steps, each narrower; UV = 0 to 1 along a side, share of its height.
func _tower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := 0.0
	var half := FOOT
	for share: float in [0.16, 0.24, 0.24, 0.2, 0.16]:
		var up := low + HIGH * share
		var top := half * 0.9
		for k in 4:
			var a := Vector2(half, half).rotated(PI * 0.5 * k)
			var b := Vector2(half, half).rotated(PI * 0.5 * (k + 1))
			var c := b * top / half
			var d := a * top / half
			var n := ((a + b) * 0.5).normalized()
			for v: Array in [[a, low, 0.0], [b, low, 1.0], [c, up, 1.0], [a, low, 0.0], [c, up, 1.0], [d, up, 0.0]]:
				_put(st, v[0], v[1], Vector3(n.x, 0, n.y), v[2])
			for v: Vector2 in [d, c, Vector2.ZERO]:
				_put(st, v, up, Vector3.UP, 0.5)
		low = up
		half = top * 0.8
	return st.commit()


func _put(st: SurfaceTool, p: Vector2, up: float, normal: Vector3, along: float) -> void:
	st.set_normal(normal)
	st.set_uv(Vector2(along, up / HIGH))
	st.add_vertex(Vector3(p.x, up, p.y) * look.metre)
