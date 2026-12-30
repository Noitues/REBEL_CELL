class_name RaidBoardWorks
extends Node3D
## What the cell has built into the city for good, or what earlier raids left there: a STEEL GATE over a street, a walled up street,
## rubble, a one way street, gridlock. Real things in the street; the flat marks of RaidBoardMarks say the same from afar.
## A gate's leaves slide open and shut; nothing else moves.

const ORDER := 3
const DEAD := preload("res://assets/raid/props/dead.glb")
const FRAME := preload("res://assets/raid/props/gate_frame.glb")
const LEAF := preload("res://assets/raid/props/gate_leaf.glb")
## Seconds a gate takes.
const GATE_SECONDS := 0.6
const GATE_LEAF := 1.5
const SHRINK := 0.5
const STONES := 6
const STONE_STEP := 17.0
const ARROWS := 1.6

var look: RaidBoardLookData
## What works are of their size on the map: smaller down in the street, but they still shut it.
var bulk := 1.0:
	set(v):
		bulk = lerpf(1.0, v, SHRINK)
		for c in get_children():
			if c.has_meta("high"):
				(c as Node3D).basis = (c.get_meta("basis") as Basis).scaled(Vector3.ONE * float(c.get_meta("high")) * look.metre * bulk)
var props: RaidBoardProps
var _model: RaidBoardModel
var _gates: Dictionary = {}  # street -> {leaves, open: 0 to 1, want}
var _mats: Array[ShaderMaterial] = []


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	props = p_props
	name = "Works"


func open(p_model: RaidBoardModel) -> void:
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


## The gates as frame `f` has them; `jump` at once.
func show_frame(f: Dictionary, jump: bool) -> void:
	for g: Dictionary in f["gates"]:
		for e: float in g["streets"]:
			if _gates.has(int(e)):
				_gates[int(e)]["want"] = 1.0 if g["open"] else 0.0
				if jump:
					_gates[int(e)]["open"] = _gates[int(e)]["want"]
	advance(0.0)


func advance(delta: float) -> void:
	for q: Dictionary in _gates.values():
		q["open"] = move_toward(q["open"], q["want"], delta / GATE_SECONDS)
		var leaves: Array = q["leaves"]
		for i in leaves.size():
			(leaves[i] as Node3D).position.x = (-1.0 if i == 0 else 1.0) * (0.5 + 0.85 * smoothstep(0.0, 1.0, q["open"])) * GATE_LEAF * 0.5


## The models are 1 high: they stand `high` metres in street `e`.
func _put(mesh: Mesh, e: int, high: float) -> MeshInstance3D:
	var node := _node(mesh, high)
	node.set_meta("basis", props.over_street(e))
	node.basis = props.over_street(e).scaled(Vector3.ONE * high * look.metre * bulk)
	node.set_meta("high", high)
	node.position = props.at_street(e)
	add_child(node)
	return node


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
	var leaves: Array[Node3D] = []
	for i in 2:
		var n := _node(RaidBoardDebris.mesh_of(LEAF), look.gate_high)
		frame.add_child(n)
		leaves.append(n)
	_gates[e] = {"leaves": leaves, "open": 0.0, "want": 0.0}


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
