class_name RaidBoardWorks
extends Node3D
## What the cell has built into the city for good, or what earlier raids left there: a STEEL GATE over a street, a walled up street,
## rubble, a one way street, gridlock. Real things in the street; the flat marks of RaidBoardMarks say the same from afar.
## A gate's leaves slide open and shut; nothing else moves.

const ORDER := 3
## Seconds a gate takes.
const GATE_SECONDS := 0.6
const GATE_LEAF := 1.5
const STONES := 6
const STONE_STEP := 17.0
const ARROWS := 1.6

var look: RaidBoardLookData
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
			_put(_dead(), at, look.wall_high)
		"RUBBLE":
			_rubble(at)
		"ONEWAY":
			_one_way(at, from)
		"GRID":
			var pile := props.pile({"at": at, "area": [at]}, true)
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
			(leaves[i] as Node3D).position.x = (-1.0 if i == 0 else 1.0) * (0.5 + 0.85 * smoothstep(0.0, 1.0, q["open"])) * look.gate_high * look.metre * GATE_LEAF * 0.5


func _put(mesh: ArrayMesh, e: int, high: float) -> MeshInstance3D:
	var node := _node(mesh, high)
	node.basis = props.over_street(e)
	node.position = props.at_street(e)
	add_child(node)
	return node


func _node(mesh: ArrayMesh, high: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := RaidBoardParts.skin(high * look.metre, ORDER)
	mat.set_shader_parameter(&"sign_color", look.border)
	node.material_override = mat
	return node


## Two leaves of steel between two posts; the leaves wear a lit bar.
func _gate(e: int) -> void:
	var h := look.gate_high * look.metre
	var p := RaidBoardParts.new(h)
	for x: float in [-1.0, 1.0]:
		p.box(Vector3(x * GATE_LEAF * 0.55, 0.55, -0.1), Vector3(0.18, 1.12, 0.24), look.stone.darkened(0.2))
		p.box(Vector3(x * GATE_LEAF * 0.55, 1.16, -0.1), Vector3(0.12, 0.12, 0.14), Color(look.border, RaidBoardParts.LAMP))
	var frame := _put(p.commit(), e, look.gate_high)
	var leaf := RaidBoardParts.new(h)
	leaf.box(Vector3(0, 0.5, 0), Vector3(GATE_LEAF * 0.5, 0.9, 0.1), look.steel)
	for i in 3:
		leaf.box(Vector3((i - 1) * 0.22, 0.5, 0.07), Vector3(0.05, 0.84, 0.05), look.steel.darkened(0.35))
	leaf.box(Vector3(0, 0.72, 0.1), Vector3(GATE_LEAF * 0.46, 0.13, 0.05), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
	var mesh := leaf.commit()
	var leaves: Array[Node3D] = []
	for i in 2:
		var n := _node(mesh, look.gate_high)
		frame.add_child(n)
		leaves.append(n)
	_gates[e] = {"leaves": leaves, "open": 0.0, "want": 0.0}


## A street that is walled up: courses of stone with a coping of our light.
func _dead() -> ArrayMesh:
	var p := RaidBoardParts.new(look.wall_high * look.metre)
	for row in 4:
		for i in 5:
			p.box(Vector3((i - 2) * 0.44 + (0.11 if row % 2 == 0 else -0.11), 0.13 + row * 0.25, 0), Vector3(0.42, 0.23, 0.34), look.stone.darkened(0.1 + 0.25 * RaidBoardEffects.luck(row * 5 + i)))
	p.box(Vector3(0, 1.1, 0.02), Vector3(2.3, 0.1, 0.4), Color(Palette.STICKER_DIE_CUT, RaidBoardParts.SIGN))
	return p.commit()


## Stones all along street `e`: they slow whoever goes there.
func _rubble(e: int) -> void:
	var line := _model.course(e)
	var long := PencilShapes.length_of(line)
	var p := RaidBoardParts.new(look.metre)
	var s := STONE_STEP
	var i := e * 7
	while s < long - STONE_STEP:
		var part := PencilShapes.trim(line, s, s + 1.0)
		for k in STONES if part.size() > 1 else 0:
			i += 1
			var big := 5.0 + 9.0 * RaidBoardEffects.luck(i)
			var at := part[0] + Vector2(RaidBoardEffects.luck(i + 31) - 0.5, RaidBoardEffects.luck(i + 57) - 0.5) * 30.0
			p.box(Vector3(at.x, big * 0.35, at.y), Vector3(big, big * 0.8, big * 1.2), look.stone.darkened(0.3 * RaidBoardEffects.luck(i + 11)), Vector3(RaidBoardEffects.luck(i + 3), RaidBoardEffects.luck(i + 5) * 3.0, 0.4))
		s += STONE_STEP
	if i == e * 7:
		return
	var node := _node(p.commit(), 1.0)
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
			props.arrow(st, part[0], (part[part.size() - 1] - part[0]).normalized(), s)
		s += step
	if not any:
		return
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardProps.ARROW
	mat.render_priority = ORDER - 1
	mat.set_shader_parameter(&"tone", look.border)
	node.material_override = mat
	add_child(node)
