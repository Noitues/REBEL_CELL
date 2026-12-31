class_name StickerBits
extends RefCounted
## STFX1 (art NF43): bakes a sticker's texture into the shards the dissolve flies: a jittered lattice cut along one diagonal per
## cell into triangles, the ones under 6 % alpha coverage dropped, ONE ArrayMesh. Every random number is the kit's hash of the shard
## index (StickerFxCfg.hash_ik): no RNG service, no global RNG, so the same texture always bakes the same shards.
## Vertices are in px relative to the sticker's centre; UV is the place in the texture; CUSTOM0 = (centroid.x, centroid.y,
## distance / farthest, h(delay)), CUSTOM1 = (h(speed), h(dir), h(spin), 0) (what sticker_dissolve.gdshader reads).

const SAMPLE_STEPS := 4   ## barycentric alpha samples per triangle edge for the coverage test


## The shard data of `img`: {size: Vector2, count: int, verts: PackedVector2Array (3 per shard), uv: PackedVector2Array,
## custom0: PackedFloat32Array (4 per vertex), custom1: PackedFloat32Array (4 per vertex)}. Pure and deterministic.
static func bake_data(img: Image) -> Dictionary:
	var d: Dictionary = StickerFxCfg.section("dissolve")
	var w: float = float(img.get_width())
	var h: float = float(img.get_height())
	var cell: float = float(d.get("cell_share", 0.085)) * minf(w, h)
	var nx: int = maxi(1, ceili(w / cell))
	var ny: int = maxi(1, ceili(h / cell))
	var jit: float = float(d.get("jitter", 0.32))
	var cull: float = float(d.get("cull_coverage", 0.06))
	var cw: float = w / float(nx)
	var ch: float = h / float(ny)
	var vtx := PackedVector2Array()
	for vy in ny + 1:
		for vx in nx + 1:
			var vi: int = vy * (nx + 1) + vx
			var p := Vector2(vx * cw, vy * ch)
			if vx > 0 and vx < nx and vy > 0 and vy < ny:   # the outer ring stays put
				p += Vector2((StickerFxCfg.hash_ik(vi, StickerFxCfg.CH_JX) - 0.5) * 2.0 * jit * cw,
						(StickerFxCfg.hash_ik(vi, StickerFxCfg.CH_JY) - 0.5) * 2.0 * jit * ch)
			vtx.append(p)
	var tris: Array = []   # each [Vector2 a, b, c, int index]
	for cy in ny:
		for cx in nx:
			var ci: int = cy * nx + cx
			var v00: Vector2 = vtx[cy * (nx + 1) + cx]
			var v10: Vector2 = vtx[cy * (nx + 1) + cx + 1]
			var v01: Vector2 = vtx[(cy + 1) * (nx + 1) + cx]
			var v11: Vector2 = vtx[(cy + 1) * (nx + 1) + cx + 1]
			var pair: Array = []
			if StickerFxCfg.hash_ik(ci, StickerFxCfg.CH_DIAG) < 0.5:
				pair = [[v00, v10, v11], [v00, v11, v01]]
			else:
				pair = [[v00, v10, v01], [v10, v11, v01]]
			for k in 2:
				var tri: Array = pair[k]
				if _coverage(img, tri[0], tri[1], tri[2]) >= cull:
					tris.append([tri[0], tri[1], tri[2], ci * 2 + k])
	var half := Vector2(w, h) * 0.5
	var cens: Array[Vector2] = []
	var far: float = 0.0001
	for t: Array in tris:
		var c: Vector2 = ((t[0] as Vector2) + (t[1] as Vector2) + (t[2] as Vector2)) / 3.0 - half
		cens.append(c)
		far = maxf(far, c.length())
	var verts := PackedVector2Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for n in tris.size():
		var t: Array = tris[n]
		var idx: int = int(t[3])
		var c: Vector2 = cens[n]
		for j in 3:
			var p: Vector2 = (t[j] as Vector2) - half
			verts.append(p)
			uv.append(Vector2((p.x + half.x) / w, (p.y + half.y) / h))
			c0.append_array(PackedFloat32Array([c.x, c.y, c.length() / far, StickerFxCfg.hash_ik(idx, StickerFxCfg.CH_DELAY)]))
			c1.append_array(PackedFloat32Array([StickerFxCfg.hash_ik(idx, StickerFxCfg.CH_SPEED), StickerFxCfg.hash_ik(idx, StickerFxCfg.CH_DIR),
					StickerFxCfg.hash_ik(idx, StickerFxCfg.CH_SPIN), 0.0]))
	return {"size": Vector2(w, h), "count": tris.size(), "verts": verts, "uv": uv, "custom0": c0, "custom1": c1}


## ONE ArrayMesh from `bake_data` (null when the sticker is fully transparent).
static func bake(img: Image) -> ArrayMesh:
	var data: Dictionary = bake_data(img)
	if int(data["count"]) == 0:
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data["verts"]
	arrays[Mesh.ARRAY_TEX_UV] = data["uv"]
	arrays[Mesh.ARRAY_CUSTOM0] = data["custom0"]
	arrays[Mesh.ARRAY_CUSTOM1] = data["custom1"]
	var flags: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return m


## A content hash of the shard layout (tests: the same sticker bakes the same shards).
static func layout_hash(img: Image) -> int:
	var data: Dictionary = bake_data(img)
	return hash([data["count"], data["verts"], data["custom0"], data["custom1"]])


static func _coverage(img: Image, a: Vector2, b: Vector2, c: Vector2) -> float:
	var sum: float = 0.0
	var n: int = 0
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i in SAMPLE_STEPS + 1:
		for j in SAMPLE_STEPS + 1 - i:
			var u: float = (float(i) + 0.33) / float(SAMPLE_STEPS + 1)
			var v: float = (float(j) + 0.33) / float(SAMPLE_STEPS + 1)
			var p: Vector2 = a + (b - a) * u + (c - a) * v
			sum += img.get_pixel(clampi(int(p.x), 0, w - 1), clampi(int(p.y), 0, h - 1)).a
			n += 1
	return sum / float(maxi(n, 1))
