class_name RaidBoardTorn
extends Node3D
## What a shot leaves where it went into a machine: a plate of its armour hangs from its last edge, others are bent out, and cut cables hang from the
## opening, their copper bare. `RaidBoardBlows` puts it where the hole is. 1 = the machine's height; z: out of its hull. View only.

## The plates round the opening: each a side of it (turns), how long and how wide, how far bent out (radians).
const PLATES: Array[Vector4] = [Vector4(0.2, 0.06, 0.1, 1.0), Vector4(0.5, 0.07, 0.1, 1.1), Vector4(0.98, 0.06, 0.09, 0.8), Vector4(0.76, 0.15, 0.12, 0.7)]
const OPEN := 0.085
const THICK := 0.008
## The cables: where they come out (share of the opening), how long, which way they spring.
const CABLES: Array[Vector4] = [Vector4(-0.6, 0.0, 0.2, -0.5), Vector4(-0.1, -0.5, 0.26, 0.15), Vector4(0.35, 0.1, 0.17, 0.7), Vector4(0.6, -0.4, 0.22, 0.3)]
const PIECES := 8
## The ink round its plates is so fine (share of a machine's).
const INK := 0.45
const CABLE := 0.016
const COPPER := 0.03
## Sparks stand on every second end: so many.
const RAYS := 7
## All of it is so much larger, and sits so far out of the hull (own heights).
const BIG := 1.2
const OUT := 0.05
const TO_US := 0.9


func _init(look: RaidBoardLookData) -> void:
	var parts := RaidBoardParts.new(1.0)
	for q in PLATES:
		var side := Basis(Vector3.BACK, TAU * q.x)  # its x is out of the middle
		var bent := side * Basis(Vector3.UP, -q.w)
		var at := side * Vector3(OPEN, 0.0, 0.0)
		var poly := PackedVector2Array([Vector2(0.0, -q.z * 0.5), Vector2(q.y * 0.8, -q.z * 0.42), Vector2(q.y * 0.62, -q.z * 0.1), Vector2(q.y, q.z * 0.18), Vector2(q.y * 0.55, q.z * 0.5), Vector2(0.0, q.z * 0.5)])
		parts.plate(poly, THICK, Transform3D(bent, at), Palette.PAPER.darkened(0.12))
	var tones: Array[Color] = [look.trap_color("FOAM"), look.pavement.lightened(0.25), look.lamp, look.pavement.lightened(0.1)]
	_part(parts.commit(), RaidBoardParts.skin(look.body_high * look.low_bulk * look.metre, RaidBoardFigures.ORDER, true))
	var ink := ((get_child(0) as MeshInstance3D).material_override as ShaderMaterial).next_pass as ShaderMaterial
	ink.set_shader_parameter(&"width", float(ink.get_shader_parameter(&"width")) * INK)
	var ends := PackedVector3Array()
	var wires := SurfaceTool.new()
	wires.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CABLES.size():
		var q := CABLES[i]
		var p := Vector3(q.x * OPEN, q.y * OPEN, 0.0)
		var v := Vector3(q.w, 0.5, 1.3).normalized()
		for k in PIECES + 1:
			var bare := k == PIECES
			var to := p + v * (COPPER if bare else q.z / PIECES)
			_tube(wires, p, to, CABLE * (0.35 if bare else 0.5), look.rust.lightened(0.55) if bare else tones[i])
			p = to
			if bare:
				ends.append(p)
			v = (v + Vector3.DOWN * 0.42).normalized()
	var plain := StandardMaterial3D.new()
	for i in ends.size():  # the copper sparks
		for k in RAYS if i % 2 == 0 else 0:
			var ray := Vector3(cos(TAU * k / RAYS + i), sin(TAU * k / RAYS + i), 0.5).normalized()
			_tube(wires, ends[i] + ray * 0.008, ends[i] + ray * lerpf(0.03, 0.065, RaidBoardEffects.luck(i * 7 + k)), 0.0035, look.shot_color.lightened(0.4))
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # drawn after the machines, as all that stands in the streets
	plain.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	plain.render_priority = RaidBoardFigures.ORDER + 2
	_part(wires.commit(), plain)


func _part(mesh: ArrayMesh, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	add_child(node)


## A piece of cable from `a` to `b`, `half` thick from its middle: its sides light above, dark below.
static func _tube(into: SurfaceTool, a: Vector3, b: Vector3, half: float, tone: Color) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var over := side.cross(along)
	for k in 4:
		var u := side * cos(TAU * k / 4.0) + over * sin(TAU * k / 4.0)
		var w := side * cos(TAU * (k + 1) / 4.0) + over * sin(TAU * (k + 1) / 4.0)
		into.set_color(tone if (u + w).y > -0.1 and k != 3 else tone.darkened(0.6))
		for p: Vector3 in [a + u * half, b + u * half, b + w * half, a + u * half, b + w * half, a + w * half]:
			into.add_vertex(p)


## It sits at world point `at`, `out` of the hull and turned a little to the camera, on a machine `high` world units tall.
func sit(at: Vector3, out: Vector3, high: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		out = (out + camera.global_basis.z * TO_US).normalized()
	var right := Vector3.UP.cross(out)
	right = right.normalized() if right.length() > 0.05 else Vector3.RIGHT
	global_transform = Transform3D(Basis(right, out.cross(right), out).scaled(Vector3.ONE * high * BIG), at + out * high * OUT)
