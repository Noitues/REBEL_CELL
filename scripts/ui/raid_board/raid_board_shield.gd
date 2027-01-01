class_name RaidBoardShield
extends Node3D
## The shield a commander holds up on the raid board: three panes of light before it. It cracks where it is struck, then bursts: its shards fly on the
## way of the blow and lie on the street until the camera leaves. Numbers: SHIELD_* (content/config/raid_shots/voice.tres). View only.

const LIGHT := preload("res://shaders/raid_board/raid_shield.gdshader")
## Behind the shots, before the machines.
const ORDER := 11
## Each pane: how far aside its middle is, how high, its size (own heights), how far it is turned back (radians).
const PANES: Array[Array] = [[0.0, 0.62, Vector2(0.44, 0.66), 0.0], [-0.34, 0.52, Vector2(0.3, 0.44), 0.7], [0.34, 0.52, Vector2(0.3, 0.44), -0.7]]
const FALLS := 9.0
const RIM := 0.035

var look: RaidBoardLookData
var _panes: Array[MeshInstance3D] = []
var _shards: Array[Dictionary] = []  # {node, v, spin}
var _high := 1.0
var _along := Vector3.FORWARD  # the way a blow comes
var _t := 0.0
var _hit := INF  # seconds since it was struck, less than 0: not yet


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Shield"


func clear() -> void:
	for n in _panes:
		n.queue_free()
	for q in _shards:
		(q["node"] as Node).queue_free()
	_panes.clear()
	_shards.clear()
	_hit = INF


func up() -> bool:
	return not _panes.is_empty()


func burst() -> bool:
	return not _shards.is_empty()


## It is held up at `foot` (world), against what comes along `along`, by one `high` (world units).
func hold(foot: Vector3, along: Vector3, high: float) -> void:
	clear()
	_high = high
	_along = Vector3(along.x, 0.0, along.z).normalized()
	_t = 0.0
	position = foot
	basis = Basis(Vector3.UP.cross(-_along), Vector3.UP, -_along)
	for i in PANES.size():
		var p := PANES[i]
		var size: Vector2 = p[2]
		var node := MeshInstance3D.new()
		node.mesh = _pane([Vector2(-size.x, -size.y + 0.1), Vector2(-size.x + 0.1, -size.y), Vector2(size.x - 0.1, -size.y), Vector2(size.x, -size.y + 0.1),
			Vector2(size.x, size.y - 0.1), Vector2(size.x - 0.1, size.y), Vector2(-size.x + 0.1, size.y), Vector2(-size.x, size.y - 0.1)])
		node.material_override = _light()
		node.transform = Transform3D(Basis(Vector3.UP, p[3]).scaled(Vector3.ONE * high), Vector3(p[0], p[1], -absf(p[0]) * 0.35) * high)
		add_child(node)
		_panes.append(node)


## Where on it (world) a shot from `from` strikes.
func struck_at() -> Vector3:
	return global_transform * Vector3(0.0, float(PANES[0][1]) * _high, 0.02 * _high)


## It has been struck for `since` seconds (less than 0: not yet).
func strike(since: float) -> void:
	_hit = since
	if since >= look.number(&"SHIELD_HOLDS") and up():
		_burst()


func advance(delta: float) -> void:
	_t += delta
	var shown := smoothstep(0.0, look.number(&"SHIELD_COMES"), _t)
	for i in _panes.size():
		var mat := _panes[i].material_override as ShaderMaterial
		mat.set_shader_parameter(&"shown", shown)
		if i == 0 and _hit >= 0.0 and _hit < INF:
			mat.set_shader_parameter(&"struck", Vector2.ZERO)
			mat.set_shader_parameter(&"cracks", clampf(_hit / look.number(&"SHIELD_HOLDS"), 0.0, 1.0))
	for q in _shards:
		if q.has("down"):  # it lies: asked by its height it would rise and fall for ever, by a rounding
			continue
		var node: MeshInstance3D = q["node"]
		if node.position.y <= 0.03 * _high and q["v"].y <= 0.0:
			node.position.y = 0.03 * _high
			node.basis = Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, float(q["lies"])).scaled(Vector3.ONE * _high)
			q["down"] = true
			continue
		q["v"] += Vector3.DOWN * FALLS * _high * delta
		node.position += q["v"] * delta
		node.basis = Basis.from_euler(q["spin"] * delta) * node.basis


## Each pane falls into shards round where its middle was; the first of them have nothing to hold them and fly the farthest. They scatter to both sides: they never lie in a row.
func _burst() -> void:
	var n := 0
	for i in _panes.size():
		var size: Vector2 = PANES[i][2]
		var turns: PackedFloat32Array = [0.0, 0.9, 2.0, 3.1, 4.1, 5.3] if i == 0 else PackedFloat32Array([0.3, 1.9, 3.4, 4.9])
		for k in turns.size():
			n += 1
			var a := turns[k]
			var b := turns[(k + 1) % turns.size()] + (TAU if k == turns.size() - 1 else 0.0)
			var pts: Array[Vector2] = [Vector2.ZERO, _to_edge(a, size), _to_edge((a + b) * 0.5, size) * 0.96, _to_edge(b, size)]
			var middle := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
			for j in pts.size():
				pts[j] = (pts[j] - middle) * look.number(&"SHIELD_SHARD")
			var node := MeshInstance3D.new()
			node.mesh = _pane(pts)
			node.material_override = _light()
			(node.material_override as ShaderMaterial).set_shader_parameter(&"body", 0.55)
			node.transform = _panes[i].transform * Transform3D(Basis.IDENTITY, Vector3(middle.x, middle.y, 0.0))
			add_child(node)
			var out := _panes[i].transform.basis.orthonormalized() * Vector3(middle.x, middle.y, 0.0).normalized()
			var fast := lerpf(0.6, 1.4, RaidBoardEffects.luck(n + 3))
			_shards.append({"node": node, "v": (out * look.number(&"SHIELD_OUT") + Vector3.FORWARD * look.number(&"SHIELD_ON") + Vector3.UP * 0.8) * fast * _high + Vector3.RIGHT * (RaidBoardEffects.luck(n + 61) - 0.5) * look.number(&"SHIELD_ASIDE") * _high,
				"spin": Vector3(RaidBoardEffects.luck(n) - 0.5, RaidBoardEffects.luck(n + 11) - 0.5, RaidBoardEffects.luck(n + 23) - 0.5) * 22.0, "lies": TAU * RaidBoardEffects.luck(n + 41)})
		_panes[i].queue_free()
	_panes.clear()


## Where the ray at `turn` from the middle of a pane of half size `size` meets its edge.
static func _to_edge(turn: float, size: Vector2) -> Vector2:
	var way := Vector2.from_angle(turn)
	return way * minf(size.x / maxf(absf(way.x), 0.001), size.y / maxf(absf(way.y), 0.001))


func _light() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = LIGHT
	mat.set_shader_parameter(&"tone", Palette.NET_CYAN)
	mat.render_priority = ORDER
	return mat


## A flat piece with the outline `pts`, and a rim that its shader draws.
static func _pane(pts: Array[Vector2]) -> ArrayMesh:
	var middle := Vector2.ZERO
	for p in pts:
		middle += p / pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(p: Vector2, rim: float) -> void:
		st.set_color(Color(rim, 0.0, 0.0))
		st.set_uv(p)
		st.add_vertex(Vector3(p.x, p.y, 0.0))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var a_in := a.move_toward(middle, RIM)
		var b_in := b.move_toward(middle, RIM)
		for q: Array in [[middle, 0.0], [a_in, 0.0], [b_in, 0.0], [a_in, 1.0], [a, 1.0], [b, 1.0], [a_in, 1.0], [b, 1.0], [b_in, 1.0]]:
			add.call(q[0], q[1])
	return st.commit()
