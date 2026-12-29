class_name RaidBoardProps
extends Node3D
## What the traps that do not spread put into the city: a JAM's lights and the traffic it piles up, FALSE ORDERS' sign
## and the arrows down the way back, the BLACKOUT's dead mains, and the roadblocks as real barricades. Each object wears
## its sticker's glyph as its light, as the units wear their symbols. View only: it shows the frame it is given.

const CAR := preload("res://shaders/raid_board/raid_car.gdshader")
const ARROW := preload("res://shaders/raid_board/raid_arrow.gdshader")
const ORDER := 3
const IN_FRONT := 30.0
## Seconds a prop takes to come up or go.
const POP := 0.3
const GRAVITY := 260.0
const ALL := 100000.0
const LANE := 7.0
## A container's one bounce: seconds, metres.
const HOP := 0.16
const HOP_HIGH := 9.0

var look: RaidBoardLookData
var facing := Basis.IDENTITY
var _model: RaidBoardModel
var _signs: Dictionary = {}  # "KIND corner" -> {node, t, dying}
var _cars: Dictionary = {}  # corner -> {node, mat, front, dying, left}
var _darks: Dictionary = {}  # corner -> metres it has run
var _arrows: MeshInstance3D
var _walls: Dictionary = {}  # street -> MeshInstance3D
var _rammed: Dictionary = {}  # street -> seconds a ram goes on
var _boxes: Dictionary = {}  # street -> {node, t: seconds until it is down, less than 0 when it is}
var _chunks: Array[Dictionary] = []
var _meshes: Dictionary = {}
var _t := 0.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Props"


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	for d: Dictionary in [_signs, _cars, _darks, _walls, _rammed, _boxes]:
		d.clear()
	_chunks.clear()
	_arrows = null


## Shows frame `f`, that came after `before`; `jump` with everything as it is, not as it comes.
func show_frame(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var want := {}
	var jams := {}
	for z: Dictionary in f["jams"]:
		jams[int(z["at"])] = true
		want["JAM %d" % int(z["at"])] = int(z["at"])
		if not _cars.has(int(z["at"])):
			_cars[int(z["at"])] = pile(z, jump)
	for n: int in _cars:
		_cars[n]["dying"] = not jams.has(n)
	var darks := {}
	for z: Dictionary in f["dark"]:
		darks[int(z["at"])] = true
		want["DARK %d" % int(z["at"])] = int(z["at"])
		if not _darks.has(int(z["at"])):
			_darks[int(z["at"])] = ALL if jump else -look.hit_hold * look.spread_speed
	for n: int in _darks.keys():
		if not darks.has(n):
			_darks.erase(n)
	var turned := (f["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["back"]) > 0 and not u["out"])
	if not turned.is_empty():
		for key: String in _signs:
			if key.begins_with("ORDERS"):
				want[key] = int(key.get_slice(" ", 1))
		var stay := {}
		for t: Dictionary in f["traps"]:
			stay[int(t["corner"])] = true
		for t: Dictionary in before.get("traps", []):
			if t["kind"] == "ORDERS" and not stay.has(int(t["corner"])):
				want["ORDERS %d" % int(t["corner"])] = int(t["corner"])
	for key: String in want:
		if not _signs.has(key):
			_signs[key] = {"node": _put_sign(key.get_slice(" ", 0), want[key]), "t": POP if jump else -look.hit_hold, "dying": false}
			_grow(_signs[key])
	for key: String in _signs:
		_signs[key]["dying"] = not want.has(key)
	_lay_arrows(turned)
	_wall_news(f, before, jump)
	_box_news(f, jump)


## How far (metres) the BLACKOUT of corner `n` has run.
func dark_front(n: int) -> float:
	return float(_darks.get(n, ALL))


## Moves everything on; `near` = how close the camera is (0 the map, 1 the street).
func advance(delta: float, near: float) -> void:
	_t += delta
	for n: int in _darks:
		_darks[n] = float(_darks[n]) + delta * look.spread_speed * look.dark_speed
	for key: String in _signs.keys():
		var q: Dictionary = _signs[key]
		q["t"] = clampf(float(q["t"]) + (-delta if q["dying"] else delta), -look.hit_hold, POP)
		_grow(q)
		if q["dying"] and float(q["t"]) <= 0.0:
			(q["node"] as Node).queue_free()
			_signs.erase(key)
	for n: int in _cars.keys():
		var q: Dictionary = _cars[n]
		q["front"] = float(q["front"]) + delta * look.spread_speed
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"front", q["front"])
		if q["dying"]:
			q["left"] = float(q["left"]) - delta
			(q["mat"] as ShaderMaterial).set_shader_parameter(&"gone", 1.0 - clampf(float(q["left"]) / POP, 0.0, 1.0))
			if float(q["left"]) <= 0.0:
				(q["node"] as Node).queue_free()
				_cars.erase(n)
	for e: int in _walls:
		var w: MeshInstance3D = _walls[e]
		w.visible = near > 0.01
		w.scale = Vector3.ONE * maxf(0.01, near)
		w.position = at_street(e) + (facing.x * sin(_t * 46.0) * 0.5 if _rammed.has(e) and fmod(_t, look.ram_seconds) < 0.18 else Vector3.ZERO)
	for e: int in _boxes:
		_fall(e, delta)
	for c in _chunks:
		c["left"] -= delta
		var b: Node3D = c["node"]
		c["v"] += Vector3.DOWN * GRAVITY * delta
		b.position += c["v"] * delta
		b.rotation += c["spin"] * delta
		if c["left"] <= 0.0:
			b.queue_free()
	_chunks = _chunks.filter(func(c: Dictionary) -> bool: return c["left"] > 0.0)


## A sign is as tall as its time says; it overshoots a little.
func _grow(q: Dictionary) -> void:
	var s := maxf(0.0, float(q["t"]) / POP)
	(q["node"] as Node3D).scale = Vector3.ONE * maxf(0.01, s * (1.0 + 0.35 * sin(s * PI)))


func _world(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y) * look.metre


# --- signs ---------------------------------------------------------------------------------

## The glyph of trap `kind` as outlines, 1 in radius, y up.
static func glyph(kind: String) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match kind:
		"JAM":
			for i in 3:
				var disc := PackedVector2Array()
				for p in RaidBoardParts.ring(18, 0.3):
					disc.append(p + Vector2(0, (i - 1) * 0.74))
				out.append(disc)
		"ORDERS":
			var inner := PackedVector2Array()
			var bend := PackedVector2Array([Vector2(0.78, -0.9)])
			for i in 13:
				var d := Vector2.RIGHT.rotated(PI * i / 12.0)
				bend.append(Vector2(0, 0.2) + d * 0.78)
				inner.append(Vector2(0, 0.2) + d * 0.34)
			inner.reverse()
			bend.append_array([Vector2(-0.78, -0.2), Vector2(-1.05, -0.2), Vector2(-0.56, -0.95), Vector2(-0.07, -0.2), Vector2(-0.34, -0.2)])
			bend.append_array(inner)
			bend.append(Vector2(0.34, -0.9))
			out.append(bend)
		_:
			var moon := PackedVector2Array()
			for i in 17:
				moon.append(Vector2.RIGHT.rotated(PI * 0.32 + PI * 1.36 * i / 16.0))
			for i in range(1, 12):
				moon.append(Vector2(0.42, 0) + Vector2.RIGHT.rotated(PI * 1.6 - PI * 1.2 * i / 12.0) * 0.82)
			out.append(moon)
	return out


## The object of trap `kind` at corner `n`: a post with a lit box, beside the way.
func _put_sign(kind: String, n: int) -> MeshInstance3D:
	if not _meshes.has(kind):
		var p := RaidBoardParts.new(look.prop_high * look.metre)
		var metal := look.body_color.darkened(0.3)
		var tall := kind == "JAM"
		p.box(Vector3(0, 0.3, -0.06), Vector3(0.08, 0.62, 0.08), metal.lightened(0.2))
		p.box(Vector3(0, 0.03, -0.06), Vector3(0.34, 0.08, 0.28), metal)
		p.box(Vector3(0, 0.88, -0.05), Vector3(0.38 if tall else 0.74, 0.84 if tall else 0.74, 0.1), metal)
		p.box(Vector3(0, 1.33 if tall else 1.28, -0.02), Vector3(0.44 if tall else 0.8, 0.06, 0.2), Palette.STICKER_DIE_CUT)
		for shape in glyph(kind):
			var on := PackedVector2Array()
			for q in shape:
				on.append(q * (0.36 if tall else 0.28))
			p.plate(on, 0.02, Transform3D(Basis.IDENTITY, Vector3(0, 0.88, 0.03)), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
		_meshes[kind] = p.commit()
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	var mat := RaidBoardParts.skin(look.prop_high * look.metre, ORDER)
	mat.set_shader_parameter(&"sign_color", look.enemy if kind == "JAM" else look.trap_color(kind))
	node.material_override = mat
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	node.basis = Basis(upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), 0.6))
	node.position = _world(_model.corners[n]) + facing.x * look.prop_side * look.metre + facing.z * IN_FRONT
	add_child(node)
	return node


# --- traffic -------------------------------------------------------------------------------

## The cars a JAM piles up: a knot on its corners and queues down every street that meets there.
func pile(z: Dictionary, jump: bool) -> Dictionary:
	var spots: Array[Array] = []  # place, way it came, metres it came
	for n: float in z["area"]:
		var at := _model.corners[int(n)]
		for i in 5:
			var turn := i * 2.4 + 0.5
			spots.append([at + Vector2.RIGHT.rotated(turn) * (0.0 if i == 0 else look.car_step * 0.85), Vector2.RIGHT.rotated(turn * 1.7), 20.0])
		for s in (_model.data["streets"] as Array).size():
			var q: Dictionary = _model.data["streets"][s]
			if int(q["a"]) != int(n) and int(q["b"]) != int(n):
				continue
			var line := _model.course(s).duplicate()
			if int(q["b"]) == int(n):
				line.reverse()
			var most := minf(look.jam_queue, PencilShapes.length_of(line) * 0.8)
			var gone := look.car_step * 1.5
			while gone < most:
				var part := PencilShapes.trim(line, gone, gone + 1.0)
				if part.size() > 1:
					var d := (part[part.size() - 1] - part[0]).normalized()
					var side := LANE if spots.size() % 2 == 0 else -LANE
					spots.append([part[0] + d.orthogonal() * side, -d.rotated((RaidBoardEffects.luck(spots.size()) - 0.5) * 0.5), gone])
				gone += look.car_step * (0.8 + 0.4 * RaidBoardEffects.luck(spots.size() + 60))
	if not _meshes.has("car"):
		var p := RaidBoardParts.new(look.car_long * look.metre)
		p.box(Vector3(0, 0.16, 0), Vector3(0.48, 0.2, 1.0), Palette.STICKER_DIE_CUT)
		p.box(Vector3(0, 0.34, -0.06), Vector3(0.42, 0.2, 0.5), look.car_glass)
		for x: float in [-0.16, 0.16]:
			p.box(Vector3(x, 0.2, 0.5), Vector3(0.12, 0.1, 0.06), Color(look.headlight, RaidBoardParts.LAMP))
			p.box(Vector3(x, 0.28, -0.48), Vector3(0.14, 0.12, 0.08), Color(look.enemy, RaidBoardParts.LAMP))
			p.box(Vector3(x * 1.3, 0.3, 0.36), Vector3(0.09, 0.08, 0.12), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
		_meshes["car"] = p.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _meshes["car"]
	mm.instance_count = spots.size()
	for i in spots.size():
		var d: Vector2 = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)), _world(spots[i][0], 0.5)))
		mm.set_instance_custom_data(i, Color(spots[i][2], RaidBoardEffects.luck(i + 7), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"hazard", look.jam)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "mat": mat, "front": ALL if jump else -look.hit_hold * look.spread_speed, "dying": false, "left": POP}


# --- the way back --------------------------------------------------------------------------

## Lit arrows down the streets the `turned` units go back by.
func _lay_arrows(turned: Array) -> void:
	if _arrows != null:
		_arrows.queue_free()
		_arrows = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var done := {}
	for u: Dictionary in turned:
		var way: Array = [u["corner"]] + (u.get("way_back", []) as Array)
		var gone := 0.0
		for k in range(1, way.size()):
			var line := _model.path([way[k - 1], way[k]])
			var long := PencilShapes.length_of(line)
			var key := "%d %d" % [int(way[k - 1]), int(way[k])]
			if not done.has(key):
				done[key] = true
				var s := look.arrow_step * 0.5
				while s < long - 2.0:
					var part := PencilShapes.trim(line, s, s + 2.0)
					if part.size() > 1:
						arrow(st, part[0], (part[part.size() - 1] - part[0]).normalized(), gone + s)
					s += look.arrow_step
			gone += long
	if done.is_empty():
		return
	_arrows = MeshInstance3D.new()
	_arrows.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ARROW
	mat.render_priority = ORDER - 1
	mat.set_shader_parameter(&"tone", look.orders)
	_arrows.material_override = mat
	add_child(_arrows)


func arrow(st: SurfaceTool, at: Vector2, d: Vector2, gone: float) -> void:
	var n := d.orthogonal()
	var a := look.arrow_big
	for side: float in [-1.0, 1.0]:
		var q := [at + d * a * 0.5, at + d * a * 0.1, at - d * a * 0.5 + n * side * a * 0.62, at - d * a * 0.1 + n * side * a * 0.62]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(gone, 0))
			st.add_vertex(_world(q[i], 6.0))


# --- roadblocks ----------------------------------------------------------------------------

func at_street(e: int) -> Vector3:
	return _world(_model.middle(e)[0]) + facing.z * IN_FRONT


func _wall_news(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var stands := {}
	for e: float in f["roadblocks"]:
		if (_model.data["steel"] as Array).has(e):
			continue  # a gate, not a roadblock
		stands[int(e)] = true
		if not _walls.has(int(e)):
			_walls[int(e)] = _barricade(int(e))
	_rammed.clear()
	for u: Dictionary in f["units"]:
		if int(u["smash"]) >= 0 and not u["out"]:
			_rammed[int(u["smash"])] = true
	for e: int in _walls.keys():
		if stands.has(e):
			continue
		if not jump and (before.get("units", []) as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) == e):
			_burst(e)
		(_walls[e] as Node).queue_free()
		_walls.erase(e)


## The barricade of street `e`: concrete and a skip, with the striped bar of its sticker as the light on top.
func _barricade(e: int) -> MeshInstance3D:
	if not _meshes.has("wall"):
		var p := RaidBoardParts.new(look.wall_high * look.metre)
		for i in 3:
			p.box(Vector3((i - 1) * 0.66, 0.2, 0.1), Vector3(0.6, 0.42, 0.34), look.stone.darkened(0.12 * (i % 2)))
		p.box(Vector3(-0.42, 0.5, -0.24), Vector3(0.9, 0.7, 0.4), look.building[2].lightened(0.25))
		p.box(Vector3(0.5, 0.42, -0.24), Vector3(0.7, 0.56, 0.4), look.building[1].lightened(0.2), Vector3(0, 0.2, 0.06))
		p.box(Vector3(0, 0.74, 0.16), Vector3(2.0, 0.36, 0.1), Palette.STICKER_DIE_CUT)
		p.box(Vector3(0, 0.74, 0.2), Vector3(1.9, 0.27, 0.06), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
		for i in 5:
			var x := -0.78 + i * 0.39
			p.plate(PackedVector2Array([Vector2(x - 0.12, -0.135), Vector2(x + 0.04, -0.135), Vector2(x + 0.18, 0.135), Vector2(x + 0.02, 0.135)]), 0.02, Transform3D(Basis.IDENTITY, Vector3(0, 0.74, 0.24)), Palette.VINYL_INK)
		for x: float in [-0.9, 0.9]:
			p.box(Vector3(x, 1.0, 0.16), Vector3(0.14, 0.16, 0.14), Color(look.body_lamp, RaidBoardParts.LAMP))
		_meshes["wall"] = p.commit()
	var node := MeshInstance3D.new()
	node.name = "Wall%d" % e
	node.mesh = _meshes["wall"]
	var mat := RaidBoardParts.skin(look.wall_high * look.metre, ORDER)
	mat.set_shader_parameter(&"sign_color", look.border)
	mat.set_shader_parameter(&"blink", 1.0)
	node.material_override = mat
	node.basis = over_street(e)
	node.visible = false
	add_child(node)
	return node


## How a thing lies across street `e`: never edge on to the camera, and leaning to it.
func over_street(e: int) -> Basis:
	var d := _model.middle(e)[1]
	var across := Vector3(-d.y, 0, d.x)
	if across.dot(facing.x) < 0.0:
		across = -across
	across = across.lerp(facing.x, 0.35 if absf(across.dot(facing.x)) > 0.5 else 0.85).normalized()
	var upright := Basis(across, Vector3.UP, across.cross(Vector3.UP))
	return Basis(Quaternion(across, -deg_to_rad(look.pitch_deg) * 0.4)) * upright


# --- containers ----------------------------------------------------------------------------

## The containers of frame `f` that are not in the street yet come down, one after another: the first is the one that was dropped.
func _box_news(f: Dictionary, jump: bool) -> void:
	var late := 0
	var there := {}
	for q: float in f["containers"]:
		var e := int(q)
		there[e] = true
		if _boxes.has(e):
			continue
		_boxes[e] = {"node": _container(e), "t": 0.0 if jump else look.drop_seconds + look.drop_next * late}
		late += 1
		_fall(e, 0.0)
	for e: int in _boxes.keys():
		if not there.has(e):
			(_boxes[e]["node"] as Node).queue_free()
			_boxes.erase(e)


## Container `e` falls on; it bounces once and throws up stones.
func _fall(e: int, delta: float) -> void:
	var q: Dictionary = _boxes[e]
	var was: float = q["t"]
	q["t"] = was - delta
	var up := clampf(q["t"] / look.drop_seconds, 0.0, 1.0)
	var node: Node3D = q["node"]
	var hop := clampf(-float(q["t"]) / HOP, 0.0, 1.0)
	node.visible = float(q["t"]) <= look.drop_seconds
	node.position = at_street(e) + Vector3.UP * look.metre * (look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) + HOP_HIGH * sin(PI * hop))
	if was > 0.0 and up <= 0.0:
		_burst(e, look.chunks / 2, 1)


func _container(e: int) -> MeshInstance3D:
	var size := look.box_size / look.box_size.y
	if not _meshes.has("box"):
		var p := RaidBoardParts.new(look.box_size.y * look.metre)
		var mid := Vector3(0, 0.5, 0)
		p.box(mid, size, look.box_color)
		var ribs := 9
		for i in ribs:
			p.box(mid + Vector3((float(i) / (ribs - 1) - 0.5) * (size.x - 0.3), 0, size.z * 0.5), Vector3(0.09, 0.8, 0.08), look.box_color.darkened(0.3))
		for y: float in [0.03, 0.97]:
			p.box(Vector3(0, y, size.z * 0.5), Vector3(size.x + 0.04, 0.1, 0.14), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
		for x: float in [-0.5, 0.5]:
			p.box(Vector3(x * size.x, 0.5, size.z * 0.5), Vector3(0.1, 1.0, 0.16), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
		# the arrow of its mark on the map: it came from above
		p.plate(PackedVector2Array([Vector2(-0.1, 0.3), Vector2(0.1, 0.3), Vector2(0.1, 0.0), Vector2(0.3, 0.0), Vector2(0, -0.32), Vector2(-0.3, 0.0), Vector2(-0.1, 0.0)]), 0.06,
			Transform3D(Basis.IDENTITY, Vector3(0, 0.5, size.z * 0.5 + 0.08)), Palette.STICKER_DIE_CUT)
		_meshes["box"] = p.commit()
	var node := MeshInstance3D.new()
	node.name = "Container%d" % e
	node.mesh = _meshes["box"]
	node.material_override = RaidBoardParts.skin(look.box_size.y * look.metre, ORDER)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"sign_color", look.plan_line)
	node.basis = over_street(e)
	add_child(node)
	return node


## Pieces fly up from street `e`: a barricade's (`first` 0), or only stones (1).
func _burst(e: int, count: int = look.chunks, first: int = 0) -> void:
	var at := at_street(e)
	for n in count:
		var i := n if first == 0 else n * 3 + 1 + n % 2
		if not _meshes.has("chunk%d" % (i % 3)):
			var p := RaidBoardParts.new(look.wall_high * look.metre)
			if i % 3 == 0:
				p.box(Vector3.ZERO, Vector3(0.5, 0.26, 0.08), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
			else:
				p.box(Vector3.ZERO, Vector3(0.36, 0.3, 0.3) if i % 3 == 1 else Vector3(0.2, 0.18, 0.2), look.stone)
			_meshes["chunk%d" % (i % 3)] = p.commit()
		var b := MeshInstance3D.new()
		b.mesh = _meshes["chunk%d" % (i % 3)]
		var mat := RaidBoardParts.skin(look.wall_high * look.metre, ORDER + 5)
		mat.set_shader_parameter(&"sign_color", look.border)
		b.material_override = mat
		var way := Vector2.RIGHT.rotated(TAU * n / count + RaidBoardEffects.luck(i))
		b.position = at + Vector3(way.x, 0.6, way.y) * 2.0
		add_child(b)
		_chunks.append({"node": b, "v": Vector3(way.x * 30.0, 55.0 + 45.0 * RaidBoardEffects.luck(i + 20), way.y * 30.0), "spin": Vector3(way.y, way.x, 1.0) * 9.0, "left": 0.55 + 0.3 * RaidBoardEffects.luck(i + 40)})
