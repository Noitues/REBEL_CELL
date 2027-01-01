class_name StickerPeelBake
extends RefCounted
## STFX1 (art NF43): the import-time half of the hover peel. For one latched corner it finds the sticker's BODY (every connected
## opaque piece of the alpha with area >= 25 % of the largest, flattened), the fold anchor (the body pixel nearest the corner), the
## peel size (`piece_min` = min(w, h) of the body bbox) and which small bits ride along; then builds the >= 32 x 32 grid quad the
## peel shader bends, triangles ordered from the fold outward (so the flap paints over itself correctly). A bit never peels alone.

const GRID := 48            ## cells per axis (>= 32)
const MASK_PX := 160        ## the alpha is read on a mask of at most this many px a side
const STAY_T := 1.0e6       ## the CUSTOM0.x of a bit that stays put (the shader never flaps it)
const BODY_T := -1.0        ## the CUSTOM0.x of the body (uses its own fold distance)


## Fold direction (unit) for a corner sign (the shader's `d`).
static func fold_dir(corner_sign: float) -> Vector2:
	return Vector2(corner_sign, 1.0).normalized()


## {anchor: Vector2, piece_min: float, labels: PackedInt32Array (mask), mask_w/mask_h/step, ride: Dictionary label -> t value} for `img`
## and `corner_sign` (-1 top-right, +1 top-left). Pure and deterministic.
static func analyze(img: Image, corner_sign: float) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var step: int = maxi(1, ceili(float(maxi(w, h)) / float(MASK_PX)))
	var mw: int = ceili(float(w) / float(step))
	var mh: int = ceili(float(h) / float(step))
	var lab := PackedInt32Array()
	lab.resize(mw * mh)
	var solid := PackedByteArray()
	solid.resize(mw * mh)
	for y in mh:
		for x in mw:
			var px: int = mini(x * step + step / 2, w - 1)
			var py: int = mini(y * step + step / 2, h - 1)
			solid[y * mw + x] = 1 if img.get_pixel(px, py).a > 0.5 else 0
	var areas: Array[int] = [0]
	var sums: Array[Vector2] = [Vector2.ZERO]
	var boxes: Array[Rect2] = [Rect2()]
	var next: int = 1
	for y in mh:
		for x in mw:
			if solid[y * mw + x] == 0 or lab[y * mw + x] != 0:
				continue
			var stack: Array[int] = [y * mw + x]
			lab[y * mw + x] = next
			var area: int = 0
			var sm := Vector2.ZERO
			var lo := Vector2(1e9, 1e9)
			var hi := Vector2(-1e9, -1e9)
			while not stack.is_empty():
				var cur: int = stack.pop_back()
				var cx: int = cur % mw
				var cy: int = cur / mw
				area += 1
				sm += Vector2(cx, cy)
				lo = Vector2(minf(lo.x, cx), minf(lo.y, cy))
				hi = Vector2(maxf(hi.x, cx), maxf(hi.y, cy))
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = cx + o.x
					var ny: int = cy + o.y
					if nx < 0 or ny < 0 or nx >= mw or ny >= mh:
						continue
					var ni: int = ny * mw + nx
					if solid[ni] == 1 and lab[ni] == 0:
						lab[ni] = next
						stack.append(ni)
			areas.append(area)
			sums.append(sm / float(area))
			boxes.append(Rect2(lo, hi - lo + Vector2.ONE))
			next += 1
	var out: Dictionary = {"step": step, "mask_w": mw, "mask_h": mh, "labels": lab, "ride": {}, "anchor": Vector2(w if corner_sign < 0.0 else 0, 0),
			"piece_min": float(minf(w, h)), "body": []}
	if next == 1:
		return out
	var biggest: int = 0
	for i in range(1, next):
		biggest = maxi(biggest, areas[i])
	var body_ids: Array[int] = []
	var bb := Rect2()
	var first: bool = true
	for i in range(1, next):
		if float(areas[i]) >= float(StickerFxCfg.section("peel").get("body_min_area_share", 0.25)) * float(biggest):
			body_ids.append(i)
			bb = boxes[i] if first else bb.merge(boxes[i])
			first = false
	var bbox_px := Rect2(bb.position * float(step), bb.size * float(step))
	var corner_pt := Vector2(float(w) if corner_sign < 0.0 else 0.0, 0.0)
	var best: float = 1e18
	var anchor: Vector2 = corner_pt
	for y in mh:
		for x in mw:
			var l: int = lab[y * mw + x]
			if l != 0 and body_ids.has(l):
				var p := Vector2(x * step + step * 0.5, y * step + step * 0.5)
				var dd: float = p.distance_squared_to(corner_pt)
				if dd < best:
					best = dd
					anchor = p
	var d: Vector2 = fold_dir(corner_sign)
	var ride: Dictionary = {}
	for i in range(1, next):
		if body_ids.has(i):
			ride[i] = BODY_T
			continue
		var cpx: Vector2 = sums[i] * float(step) + Vector2(step, step) * 0.5
		var t_c: float = (cpx - anchor).dot(d)
		ride[i] = t_c if (bbox_px.has_point(cpx) and t_c >= 0.0) else STAY_T
	out["anchor"] = anchor
	out["piece_min"] = maxf(1.0, minf(bbox_px.size.x, bbox_px.size.y))
	out["ride"] = ride
	out["body"] = body_ids
	return out


## The grid quad for the peel shader: a `GRID` x `GRID` cell mesh over the rect (`size` px), UV 0..1, CUSTOM0.x = ride t per vertex,
## triangles ordered by increasing u = decreasing fold distance (the fold outward). Returns null for a transparent sticker.
static func grid_mesh(img: Image, corner_sign: float, size: Vector2, info: Dictionary) -> ArrayMesh:
	var anchor: Vector2 = info["anchor"]
	var d: Vector2 = fold_dir(corner_sign)
	var labels: PackedInt32Array = info["labels"]
	var step: int = int(info["step"])
	var mw: int = int(info["mask_w"])
	var mh: int = int(info["mask_h"])
	var ride: Dictionary = info["ride"]
	var iw: float = float(img.get_width())
	var ih: float = float(img.get_height())
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cust := PackedFloat32Array()
	for gy in GRID + 1:
		for gx in GRID + 1:
			var uv := Vector2(float(gx) / GRID, float(gy) / GRID)
			verts.append(uv * size)
			uvs.append(uv)
			var mx: int = clampi(int(uv.x * iw / step), 0, mw - 1)
			var my: int = clampi(int(uv.y * ih / step), 0, mh - 1)
			var l: int = labels[my * mw + mx]
			cust.append_array(PackedFloat32Array([float(ride.get(l, BODY_T)) if l != 0 else BODY_T, 0.0, 0.0, 0.0]))
	var cells: Array = []
	for cy in GRID:
		for cx in GRID:
			var c: Vector2 = (Vector2(cx + 0.5, cy + 0.5) / GRID) * size
			cells.append([(c - anchor).dot(d), cy * GRID + cx])
	cells.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	var idx := PackedInt32Array()
	for c: Array in cells:
		var ci: int = int(c[1])
		var cx: int = ci % GRID
		var cy: int = ci / GRID
		var i00: int = cy * (GRID + 1) + cx
		var i10: int = i00 + 1
		var i01: int = i00 + GRID + 1
		var i11: int = i01 + 1
		idx.append_array(PackedInt32Array([i00, i10, i11, i00, i11, i01]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = cust
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
