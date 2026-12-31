class_name RaidBoardWet
extends MeshInstance3D
## The neon of the street upside down in the wet of the road: each colour a column of flat rungs, wide and close at first, then narrow and far apart, as
## water breaks it. One mesh; it lies on the road and never moves. View only.

const RUNGS := 8
## How thick a rung is at the top of its column, of how wide it is; the points of its outline (of half its width, of half its thickness).
const THICK := 0.055
const OUTLINE: Array[Vector2] = [Vector2(-1, 0), Vector2(-0.72, 0.8), Vector2(0.1, 1), Vector2(0.8, 0.7), Vector2(1, 0), Vector2(0.65, -0.8), Vector2(-0.2, -1), Vector2(-0.8, -0.7)]


## `columns`: {at: city point of its top, long, wide: metres, tone}; `down` = the way (city) a column runs, to the camera; `fades` = what it fades into.
func _init(look: RaidBoardLookData, columns: Array[Dictionary], down: Vector2, thick: float, fades: Color) -> void:
	name = "Wet"
	var at := PackedVector3Array()
	var tones := PackedColorArray()
	var idx := PackedInt32Array()
	var side := down.orthogonal()
	for i in columns.size():
		var q := columns[i]
		for k in RUNGS:
			var share := pow((k + 0.5) / RUNGS, 1.25)
			var mid: Vector2 = q["at"] + down * float(q["long"]) * share + side * float(q["wide"]) * 0.7 * (RaidBoardEffects.luck(i * 5 + k * 3) - 0.5)
			var half := float(q["wide"]) * lerpf(1.0, 0.45, share) * lerpf(0.7, 1.25, RaidBoardEffects.luck(i * 17 + k))
			var first := at.size()
			var tone := (q["tone"] as Color).lerp(fades, lerpf(0.15, 0.75, share))
			for p in OUTLINE:
				var on := mid + side * p.x * half + down * p.y * thick * THICK * lerpf(1.0, 0.55, share)
				at.append(Vector3(on.x, 0.0, on.y) * look.metre)
				tones.append(tone)
			for n in OUTLINE.size() - 2:
				idx.append_array([first, first + n + 1, first + n + 2])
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
	mat.render_priority = RaidBoardTrails.ORDER + 1
	material_override = mat
