class_name RaidBoardWork
extends Node3D
## What somebody works at in BUSY HANDS: the box of our trap by the road, its door open, wires and light in it, and a cutter with the yellow of our
## pencil. View only.

## Heights of what stands there, in its own height; the box is one high.
const WIDE := 0.62
const DEEP := 0.36
const WALL := 0.05
const DOOR_OPEN := 2.6
## The cutter: how long it is and how thick its grips are (heights of who holds it).
const LONG := 0.72
const GRIP := 0.05

var boxes: Array[ArrayMesh] = []  # its door to the left, to the right
var box := MeshInstance3D.new()
var cutter := MeshInstance3D.new()
var second := MeshInstance3D.new()  # the cutter of who works at the other one


## `high`: how tall the box is, `held`: how tall those are who hold a cutter (world units).
func _init(look: RaidBoardLookData, high: float, held: float) -> void:
	name = "Work"
	boxes = [_cabinet(look, -1.0), _cabinet(look, 1.0)]
	box.material_override = RaidBoardParts.skin(high, RaidBoardProps.ORDER, true)
	cutter.mesh = _tool(look)
	cutter.material_override = RaidBoardParts.skin(held, RaidBoardProps.ORDER + 2, true)
	second.mesh = cutter.mesh
	second.material_override = cutter.material_override
	for node in [box, cutter, second]:
		(node as Node3D).visible = false
		add_child(node)


## The box, its open side to +z, its door on `side`.
func _cabinet(look: RaidBoardLookData, side: float) -> ArrayMesh:
	var parts := RaidBoardParts.new(1.0)
	var steel := look.pavement.lightened(0.25)
	var w := WIDE * 0.5
	parts.box(Vector3(0, 0.05, 0), Vector3(WIDE * 1.1, 0.1, DEEP * 1.15), steel.darkened(0.5))
	parts.box(Vector3(0, 0.55, -DEEP * 0.5), Vector3(WIDE, 0.9, WALL), steel.darkened(0.2))
	for x: float in [-w, w]:
		parts.box(Vector3(x, 0.55, 0), Vector3(WALL, 0.9, DEEP), steel)
	parts.box(Vector3(0, 1.0, 0.02), Vector3(WIDE * 1.12, WALL * 1.4, DEEP * 1.3), steel.lightened(0.15))
	parts.box(Vector3(0, 0.14, 0), Vector3(WIDE, WALL, DEEP), steel.darkened(0.3))
	var hinge := Vector3(side * w, 0.55, DEEP * 0.5)
	var open := Basis(Vector3.UP, side * DOOR_OPEN)
	parts.box(hinge + open * Vector3(-side * w, 0, 0), Vector3(WIDE, 0.86, WALL), steel.lightened(0.08), Vector3(0, side * DOOR_OPEN, 0))
	parts.box(hinge + open * Vector3(-side * w, 0.12, 0.035), Vector3(WIDE * 0.5, 0.22, WALL), Palette.PENCIL_PLAN, Vector3(0, side * DOOR_OPEN, 0))
	var lit := look.trap_color("FOAM")
	lit.a = RaidBoardParts.LAMP
	parts.box(Vector3(0, 0.62, -DEEP * 0.34), Vector3(WIDE * 0.8, 0.5, 0.02), lit)
	var tones: Array[Color] = [look.fire, Palette.PENCIL_PLAN, look.enemy, Palette.VINYL_INK]
	for i in tones.size():  # wires hang out of it
		var x := lerpf(-w * 0.6, w * 0.6, i / float(tones.size() - 1))
		parts.box(Vector3(x, 0.6, -DEEP * 0.2), Vector3(0.035, 0.46, 0.035), tones[i], Vector3(0, 0, 0.12 * (i % 2 * 2 - 1)))
		parts.box(Vector3(x * 0.9, 0.36, DEEP * 0.3), Vector3(0.035, 0.04, DEEP * 0.9), tones[i], Vector3(0.5, 0.2 * (i - 1.5), 0))
	return parts.commit()


## The cutter, its blades to +z: yellow grips, steel blades.
func _tool(look: RaidBoardLookData) -> ArrayMesh:
	var parts := RaidBoardParts.new(1.0)
	for side: float in [-1.0, 1.0]:  # spread like the grips of a bolt cutter, its jaws open
		parts.box(Vector3(side * 0.12, 0, LONG * 0.28), Vector3(GRIP, GRIP, LONG * 0.58), Palette.PENCIL_PLAN, Vector3(0, -side * 0.36, 0))
		parts.box(Vector3(side * 0.05, 0, LONG * 0.68), Vector3(GRIP * 1.5, GRIP * 1.1, LONG * 0.22), Palette.STICKER_DIE_CUT, Vector3(0, side * 0.42, 0))
		parts.box(Vector3(side * 0.06, 0, LONG * 0.87), Vector3(GRIP * 1.2, GRIP * 1.1, LONG * 0.22), Palette.STICKER_DIE_CUT, Vector3(0, -side * 0.38, 0))
	parts.box(Vector3(0, 0, LONG * 0.57), Vector3(GRIP * 2.4, GRIP * 1.6, GRIP * 1.8), Palette.VINYL_INK)
	return parts.commit()


## `node` lies in a hand at `at`, points at `to`, for somebody `high` tall (world units).
static func hold(node: Node3D, at: Vector3, to: Vector3, high: float) -> void:
	var way := to - at
	node.visible = way.length() > 0.001
	if node.visible:
		node.global_transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT, true).scaled(Vector3.ONE * high), at)
