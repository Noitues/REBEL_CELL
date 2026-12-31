class_name RaidBoardWorks
extends Node3D
## What the cell has built into the city for good, or what earlier raids left there: a STEEL GATE over a street, a walled up street,
## rubble, a one way street, gridlock. Real things in the street; the flat marks of RaidBoardMarks say the same from afar.
## A gate's leaves run open and shut, are bent by every blow of a truck and at last torn off; nothing else moves. RaidBoardGates says when.

## Both leaves of the gate over street `street` have met.
signal met(street: int)

const ORDER := 3
const DEAD := preload("res://assets/raid/props/dead.glb")
const FRAME := preload("res://assets/raid/props/gate_frame.glb")
const LEAF := preload("res://assets/raid/props/gate_leaf.glb")
const GATE_LEAF := 1.5
## Half a leaf, and how far from the middle its post is (heights of the gate).
const LEAF_HALF := 0.375
const POST := 0.75
## How far (radians) a leaf is turned on its post by the last blow but one, and one that is left when the other is torn off.
const BENT := 0.6
const HANGS := Vector3(0.18, 1.15, 0.12)
## A leaf that was torn off falls flat ahead of the plough in so many seconds; how high it is carried (heights of the gate).
const FALLS := 0.22
const CARRIED := 0.12
const SHRINK := 0.5
## From close a gate is so much of its height, still as wide as its street: lower than the houses.
const LOW := 0.7
const STONES := 6
## The lit outline of rubble lies so far behind its stones (metres): one edge round the heap.
const RUBBLE_BACK := 6.0
const RUBBLE_EDGE := 1.7
const STONE_STEP := 17.0
const ARROWS := 1.6

var look: RaidBoardLookData
## What works are of their size on the map: smaller down in the street, but they still shut it.
var bulk := 1.0:
	set(v):
		bulk = lerpf(1.0, v, SHRINK)
		for q: Dictionary in _gates.values():
			if q["piece"] != null:
				_lay(q, clampf(float(q["falls"]) / FALLS, 0.0, 1.0))
		for c in get_children():
			if c.has_meta("high"):  # on the map they lean to the camera, before the city; from close they stand on the road
				(c as Node3D).basis = props.over_street(int(c.get_meta("street"))) * Basis.from_scale(_size(c, float(c.get_meta("high"))))
				(c as Node3D).position = props.at_street(int(c.get_meta("street")))
## How much of a gate is seen (0 to 1): on the map its symbol stands for it, the steel comes as the camera goes down.
var seen := 1.0:
	set(v):
		if v == seen:
			return
		seen = v
		for q: Dictionary in _gates.values():
			_show(q)
var props: RaidBoardProps
var _model: RaidBoardModel
var _slows: Array[ShaderMaterial] = []  # the rubble: on the map its edge is lit in amber, it slows them
var _gates: Dictionary = {}  # street -> {frame, leaves, open: 0 to 1, from, want, t: seconds since it was told to move, takes, bent: 0 to 1, blow: way (city), torn, piece: the leaf that was torn off, falls: seconds since the plough lost it}
var _mats: Array[ShaderMaterial] = []


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	props = p_props
	name = "Works"


func open(p_model: RaidBoardModel) -> void:
	_slows.clear()
	_model = p_model
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_gates.clear()
	_mats.clear()
	var w: Dictionary = _model.data["works"]
	for g: Array in w["steel"]:
		for e: float in g:
			add("STEEL", int(e))
	for e: float in w["dead"]:
		add("DEAD", int(e))
	for e: float in w["rubble"]:
		add("RUBBLE", int(e))
	for q: Array in w["oneway"]:
		add("ONEWAY", int(q[0]), int(q[1]))
	for n: float in w["grid"]:
		add("GRID", int(n))


## Builds the work `kind` on street (GRID: corner) `at`; ONEWAY: nobody goes in from corner `from`.
func add(kind: String, at: int, from: int = -1) -> void:
	match kind:
		"STEEL":
			_gate(at)
		"DEAD":
			_put(RaidBoardDebris.mesh_of(DEAD), at, look.dead_high)
		"RUBBLE":
			_rubble(at)
		"ONEWAY":
			_one_way(at, from)
		"GRID":
			var pile := props.jam.pile({"at": at, "area": [at]}, true)
			(pile["mat"] as ShaderMaterial).set_shader_parameter(&"hazard", look.jam.darkened(0.55))
			(pile["node"] as Node).reparent(self, false)


## Is street `e` closed by a gate of ours (so it is no roadblock)?
func is_gate(e: int) -> bool:
	return _gates.has(e)


## How gate `e` is just now: {open: 0 to 1, bent: 0 to 1, blow: the way (city) it is bent, torn, lit: 0 to 1, how bright its bars are}.
func gate(e: int) -> Dictionary:
	var q: Dictionary = _gates[e]
	var pressed := float(q["t"]) < look.number(&"GATE_PRESS") + float(q["wait"])
	return {"open": q["open"], "bent": q["bent"], "blow": q["blow"], "torn": q["torn"], "lit": 1.0 if pressed else lerpf(1.0, 0.25, q["open"])}


## The gates as frame `f` has them; `jump` at once. A pair moves one after the other; one that is shut and no roadblock was broken by a truck.
func show_frame(f: Dictionary, jump: bool) -> void:
	for g: Dictionary in f["gates"]:
		var after := 0.0
		for e: float in g["streets"]:
			if not _gates.has(int(e)):
				continue
			var q: Dictionary = _gates[int(e)]
			var want := 1.0 if g["open"] else 0.0
			if jump or want != q["want"]:
				q["want"] = want
				q["from"] = q["open"]
				q["wait"] = after
				q["takes"] = look.number(&"GATE_OPEN" if g["open"] else &"GATE_SHUT")
				q["t"] = INF if jump else 0.0
			if jump:
				q["open"] = want
				_whole(q)
				if not g["open"] and not (f["roadblocks"] as Array).has(e):
					tear(int(e), Vector2.ZERO)
			after += look.number(&"GATE_TWIN")
	advance(0.0)


func advance(delta: float) -> void:
	for mat in _slows:
		RaidBoardParts.light_edge(mat, look.jam, props.low, RaidBoardParts.ROUND * RUBBLE_EDGE, RUBBLE_BACK * look.metre)
	for e: int in _gates:
		var q: Dictionary = _gates[e]
		q["t"] = float(q["t"]) + delta
		if q["open"] != q["want"]:
			var share := clampf((float(q["t"]) - float(q["wait"]) - look.number(&"GATE_PRESS")) / float(q["takes"]), 0.0, 1.0)
			share = share * share if q["want"] == 0.0 else 1.0 - pow(1.0 - share, 2.0)  # it falls shut, and is dragged open
			q["open"] = lerpf(q["from"], q["want"], share)
			if share >= 1.0 and q["want"] == 0.0:
				met.emit(e)
		_put_leaves(q)
		if q["piece"] != null and float(q["falls"]) >= 0.0 and float(q["falls"]) < FALLS:
			q["falls"] = float(q["falls"]) + delta
			_lay(q, clampf(float(q["falls"]) / FALLS, 0.0, 1.0))


func _put_leaves(q: Dictionary) -> void:
	var frame: Node3D = q["frame"]
	var blow: Vector2 = q["blow"]
	var way := signf(frame.basis.z.dot(Vector3(blow.x, 0, blow.y))) if blow != Vector2.ZERO else 1.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leaf: Node3D = q["leaves"][i]
		var turn := Vector3(0, BENT * float(q["bent"]), 0)
		if q["torn"]:
			leaf.visible = i == 1
			turn = HANGS
		leaf.rotation = Vector3(turn.x, side * way * turn.y, side * turn.z)
		var post := side * (POST + (0.85 * GATE_LEAF * 0.5) * float(q["open"]))
		leaf.position = Vector3(post, 0, 0) - leaf.basis.x * side * LEAF_HALF


## The leaves of gate `e` are bent `share` (0 to 1) along `blow`, the way (city) a truck drives at them.
func bend(e: int, share: float, blow: Vector2) -> void:
	_gates[e]["bent"] = share
	_gates[e]["blow"] = blow


## A truck that drives along `blow` (city) has torn the first leaf off gate `e`; the other hangs on its post.
func tear(e: int, blow: Vector2) -> void:
	var q: Dictionary = _gates[e]
	q["torn"] = true
	if blow != Vector2.ZERO:
		q["blow"] = blow
	if q["piece"] == null:
		var piece := _node(RaidBoardDebris.mesh_of(LEAF), look.gate_high)
		add_child(piece)
		q["piece"] = piece
		_show(q)
	q["falls"] = FALLS
	var way: Vector2 = q["blow"] if q["blow"] != Vector2.ZERO else _model.middle(e)[1]
	carry(e, _model.middle(e)[0] + way * look.gate_high * bulk * 0.8, way)
	q["falls"] = FALLS
	_lay(q, 1.0)
	_put_leaves(q)


## The torn leaf of gate `e` hangs on a plough at city point `at` that goes along `way`.
func carry(e: int, at: Vector2, way: Vector2) -> void:
	var q: Dictionary = _gates[e]
	q["falls"] = -1.0
	q["at"] = at
	q["way"] = way
	_lay(q, 0.0)


## The plough loses it: it falls flat beside its way.
func drop(e: int) -> void:
	_gates[e]["falls"] = 0.0


## The leaf that was torn off, `share` of its fall done.
func _lay(q: Dictionary, share: float) -> void:
	var piece: Node3D = q["piece"]
	var way: Vector2 = q["way"]
	var high := look.gate_high * look.metre * bulk
	var ahead := Vector3(way.x, 0, way.y)
	var side := ahead.cross(Vector3.UP)
	var stands := Basis(side, Vector3.UP, side.cross(Vector3.UP)) * Basis(Vector3.BACK, 0.14)
	var fallen := share * share
	piece.basis = (Basis(Vector3.UP, 0.25 * fallen) * Basis(side, -PI * 0.5 * fallen) * stands) * Basis.from_scale(Vector3(1.0, _lowered(), 1.0) * high)
	piece.position = props.world(q["at"]) + Vector3.UP * high * lerpf(CARRIED, 0.06, fallen)


## Gate `q` is as it was built.
func _whole(q: Dictionary) -> void:
	q["torn"] = false
	(q["leaves"][0] as Node3D).visible = true
	if q["piece"] != null:
		(q["piece"] as Node).queue_free()
		q["piece"] = null


func _show(q: Dictionary) -> void:
	for n: MeshInstance3D in [q["frame"], q["leaves"][0], q["leaves"][1], q["piece"]]:
		if n == null:
			continue
		n.layers = 1 if seen > 0.0 else 0  # whether it is `visible` says whether the leaf is there
		for m: ShaderMaterial in [n.material_override, n.material_override.next_pass]:
			m.set_shader_parameter(&"seen", seen)


## The models are 1 high: they stand `high` metres in street `e`.
func _put(mesh: Mesh, e: int, high: float) -> MeshInstance3D:
	var node := _node(mesh, high)
	node.set_meta("street", e)
	node.set_meta("high", high)
	node.basis = props.over_street(e) * Basis.from_scale(_size(node, high))
	node.position = props.at_street(e)
	add_child(node)
	return node


## How large a work that is `high` metres high stands: a gate is lower from close than on the map.
func _size(node: Node3D, high: float) -> Vector3:
	return Vector3(1.0, _lowered() if node.has_meta("gate") else 1.0, 1.0) * high * look.metre * bulk


func _lowered() -> float:
	return remap(bulk, 1.0, lerpf(1.0, look.low_bulk, SHRINK), 1.0, LOW)


func _node(mesh: Mesh, high: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := RaidBoardParts.skin(high * look.metre, ORDER, true)
	mat.set_shader_parameter(&"wear", 0.95)
	mat.set_shader_parameter(&"paint_all", look.works_paint)
	mat.set_shader_parameter(&"stain", look.rust)
	mat.set_shader_parameter(&"sign_color", look.border)
	node.material_override = mat
	return node


## Two leaves of steel between two posts; the leaves wear a lit bar.
func _gate(e: int) -> void:
	var frame := _put(RaidBoardDebris.mesh_of(FRAME), e, look.gate_high)
	frame.set_meta("gate", true)
	var leaves: Array[Node3D] = []
	for i in 2:
		var n := _node(RaidBoardDebris.mesh_of(LEAF), look.gate_high)
		frame.add_child(n)
		leaves.append(n)
	_gates[e] = {"frame": frame, "leaves": leaves, "open": 0.0, "from": 0.0, "want": 0.0, "t": INF, "wait": 0.0, "takes": 1.0, "bent": 0.0, "blow": Vector2.ZERO, "torn": false, "piece": null, "falls": -1.0, "at": Vector2.ZERO, "way": Vector2.RIGHT}
	_show(_gates[e])


## Stones all along street `e`: they slow whoever goes there.
func _rubble(e: int) -> void:
	var line := _model.course(e)
	var long := PencilShapes.length_of(line)
	var spots: Array[Transform3D] = []
	var s := STONE_STEP
	var i := e * 7
	while s < long - STONE_STEP:
		var part := PencilShapes.trim(line, s, s + 1.0)
		for k in STONES if part.size() > 1 else 0:
			i += 1
			var big := (5.0 + 17.0 * pow(RaidBoardEffects.luck(i), 2.0)) * look.metre
			var at := part[0] + Vector2(RaidBoardEffects.luck(i + 31) - 0.5, RaidBoardEffects.luck(i + 57) - 0.5) * 30.0
			var turn := Basis.from_euler(Vector3(RaidBoardEffects.luck(i + 3) * 0.8, RaidBoardEffects.luck(i + 5) * TAU, 0.3))
			spots.append(Transform3D(turn.scaled(Vector3(1.2, 0.75, 1.0) * big), Vector3(at.x * look.metre, big * 0.3, at.y * look.metre)))
		s += STONE_STEP
	for n in 3:  # broken plates and stones, a third of each
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = RaidBoardDebris.mesh_of(RaidBoardDebris.SLABS[e % 2] if n == 0 else RaidBoardDebris.LUMPS[n])
		var mine := range(n, spots.size(), 3)
		mm.instance_count = mine.size()
		for k in mine.size():
			mm.set_instance_transform(k, spots[mine[k]].scaled_local(Vector3.ONE * (1.7 if n == 0 else 0.6)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = RaidBoardParts.skin(look.metre * 9.0, ORDER, true)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.8)
		if n > 0:
			(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.pavement * look.works_paint)
		_slows.append(node.material_override)
		add_child(node)


## Arrows painted down street `e` to corner `from`: nobody goes in there.
func _one_way(e: int, from: int) -> void:
	var line := _model.course(e).duplicate()
	if int(_model.data["streets"][e]["a"]) == from:
		line.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := look.arrow_step * ARROWS
	var s := step * 0.5
	var any := false
	while s < PencilShapes.length_of(line) - 2.0:
		var part := PencilShapes.trim(line, s, s + 2.0)
		if part.size() > 1:
			any = true
			props.arrows.arrow(st, part[0], (part[part.size() - 1] - part[0]).normalized(), s)
		s += step
	if not any:
		return
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardArrows.ARROW
	mat.render_priority = ORDER - 1
	mat.set_shader_parameter(&"tone", look.border)
	node.material_override = mat
	add_child(node)
