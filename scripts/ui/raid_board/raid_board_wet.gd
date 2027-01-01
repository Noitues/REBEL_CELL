class_name RaidBoardWet
extends MeshInstance3D
## The neon of the street upside down in the wet of the road: each colour a bundle of long thin streaks that run to the camera, broken, with soft ends.
## One mesh; it lies on the road and never moves. View only.

const STREAKS := 6
## How long a streak is (shares of its column), how wide (of the column's width), and how much of it shows in its middle.
const LONG := Vector2(0.22, 0.55)
const THIN := Vector2(0.1, 0.28)
const SHOWS := Vector2(0.35, 0.85)
## So much of a streak from each end is soft.
const SOFT := 0.35


## `columns`: {at: city point of its top, long, wide: metres, tone}; `down` = the way (city) a column runs, to the camera; `fades` = what it fades into.
func _init(look: RaidBoardLookData, columns: Array[Dictionary], down: Vector2, fades: Color) -> void:
	name = "Wet"
	var at := PackedVector3Array()
	var tones := PackedColorArray()
	var idx := PackedInt32Array()
	var side := down.orthogonal()
	for i in columns.size():
		var q := columns[i]
		for k in STREAKS:
			var long := float(q["long"]) * lerpf(LONG.x, LONG.y, RaidBoardEffects.luck(i * 7 + k))
			var from := (float(q["long"]) - long) * RaidBoardEffects.luck(i * 5 + k * 3)
			var at_side := side * float(q["wide"]) * (RaidBoardEffects.luck(i * 17 + k * 2) - 0.5) * 2.0
			var half := side * float(q["wide"]) * lerpf(THIN.x, THIN.y, RaidBoardEffects.luck(i * 11 + k))
			var tone := (q["tone"] as Color).lerp(fades, 0.3 * from / float(q["long"]))
			var first := at.size()
			for step: float in [0.0, SOFT, 1.0 - SOFT, 1.0]:
				var mid: Vector2 = q["at"] + at_side + down * (from + long * step)
				var shows := lerpf(SHOWS.x, SHOWS.y, RaidBoardEffects.luck(i + k * 13)) if step > 0.0 and step < 1.0 else 0.0
				for p: float in [-1.0, 0.0, 1.0]:
					var on := mid + half * p
					at.append(Vector3(on.x, 0.0, on.y) * look.metre)
					tones.append(Color(tone, shows * (1.0 - absf(p))))
			for n in 3:
				for m in 2:
					var c := first + n * 3 + m
					idx.append_array([c, c + 1, c + 3, c + 1, c + 4, c + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_COLOR] = tones
	a[Mesh.ARRAY_INDEX] = idx
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = made
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = RaidBoardTrails.ORDER + 1
	material_override = mat
