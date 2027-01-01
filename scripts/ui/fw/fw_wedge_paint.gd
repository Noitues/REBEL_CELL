class_name FwWedgePaint
extends RefCounted
## FW3 wheel: one of our wedges baked once into an RGBA image, rebuilt per the art-pass PAINT_RECIPE.md (PK3) with only sample /
## multiply / mask / offset operations over the kit's stitched textures (kit/textures): a torn paper sector (torn_disp_k), a paint
## group displaced by tornp_disp_k and clipped to the paint sector (flat type colour, 10 blur-LUT blobs, white blot, grain, 46
## specks), the blurred category icon (mist). Blobs and specks are placed with the port's own seeds by the recipe's rules (section
## 3), so parity is by bands, not by pixels (designer 2026-12-06). Pure: the same (angle, type, k, seed) gives the same pixels.
## The bake runs on the CPU with the same operations a shader would do; the result is one texture per wedge.

const TILE_TORN := 512
const TORN_SCALE := 11.0          ## textures.json torn.scale
const TORNP_SCALE := 8.0          ## textures.json tornP.scale
const BLOB_COUNT := 10            ## SA.blobs
const BLOB_MAIN_SHARE := 0.62
const SPECK_COUNT := 46           ## SA.speck
## NULL wedge (NF24, PAINT_RECIPE "NULL wedge"): the same stack, 8 blobs (not 10), 20 specks (not 46), drips x0.5, under-splat clusters x0.6.
const NULL_TYPE := "NULL"
const NULL_BLOB_COUNT := 8
const NULL_SPECK_COUNT := 20
const NULL_DRIP_K := 0.5
const NULL_SPLAT_K := 0.6
const BLOT_ALPHA := 0.28
const GRAIN_ALPHA := 0.42
const GRAIN_COLOUR := "#3f3859"
const INK := "#0b0a10"
const MIST_ANCHOR_DEG := -3.4     ## mist icon slot = P(RA.icon, a - 3.4)
const PAPER_ALPHA_MIN := 127
const BBOX_PAD := 4.0


## Number of wedge bakes run so far (the bake-on-change rule: tests watch it, a redraw must never move it).
static var bake_count: int = 0
static var _mists: Dictionary[String, Texture2D] = {}
static var _mist_jobs: Dictionary[String, Dictionary] = {}  # type -> {box, task}


## Under-splat clusters (recipe 3.1) for one ours wedge, drawn under the paper: Array of {pos, r, col, a}.
static func under_splats(centre: Vector2, angle_deg: float, type_: String, p_seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var r0: float = FwKit.f(["wheel", "radii", "R0_inner"], 146.0)
	var r1: float = FwKit.f(["wheel", "radii", "R1_outer"], 372.0)
	var hues: Array = _hues(type_)
	var out: Array[Dictionary] = []
	for cl: Array in [[r1 + 18.0, 30.0, 14], [r0 - 14.0, 22.0, 10]]:
		var ang: float = deg_to_rad(angle_deg + (rng.randf() - 0.5) * 20.0)
		var cc: Vector2 = centre + Vector2(cos(ang), sin(ang)) * float(cl[0])
		var k: float = NULL_SPLAT_K if type_ == NULL_TYPE else 1.0
		out.append_array(splat_cluster(cc, float(cl[1]) * k, hues, roundi(float(cl[2]) * k), rng))
	return out


## splatWV(x, y, rad, hues, n): n discs (recipe 3.1). Array of {pos, r, col, a}.
static func splat_cluster(c: Vector2, rad: float, hues: Array, n: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		var t: float = rng.randf() * TAU
		var d: float = rad * (0.3 + rng.randf() * rng.randf() * 1.4)
		var r: float = 0.8 + rng.randf() * rng.randf() * 5.0
		var col: Color = Color(str(hues[int(rng.randf() * 4.0) % hues.size()]))
		out.append({"pos": c + Vector2(cos(t), sin(t)) * d, "r": r, "col": col, "a": 0.6 + rng.randf() * 0.4})
	return out


static func _hues(type_: String) -> Array:
	return FwKit.v(["wheel", "dv8_spray_hues", type_], ["#ffffff", "#ffffff", "#ffffff", "#ffffff"])


## 1 px smoothed sector coverage: polar (r, angle) of q about the centre against [rin, rout] and +-half.
static func _sector(q: Vector2, centre: Vector2, a0: float, half: float, rin: float, rout: float) -> float:
	var d: Vector2 = q - centre
	var r: float = d.length()
	var da: float = absf(wrapf(atan2(d.y, d.x) - a0, -PI, PI))
	return clampf(minf(minf(r - rin, rout - r), (half - da) * r) + 0.5, 0.0, 1.0)


static func _px(tex: Dictionary, x: int, y: int, ch: int) -> float:
	var w: int = tex["w"]
	var h: int = tex["h"]
	return float((tex["d"] as PackedByteArray)[((posmod(y, h)) * w + posmod(x, w)) * 4 + ch]) / 255.0


## Bakes one wedge. Returns {"image": Image, "off": Vector2i, "w": int, "h": int, "rgba": PackedByteArray, "paper": PackedByteArray,
## "paint": PackedByteArray (alpha 0..255 each), "centre": Vector2, "angle_deg": float, "type": String}. `k` = wedge index mod 4.
static func bake(centre: Vector2, angle_deg: float, type_: String, p_seed: int, k: int = 0, misted: bool = true) -> Dictionary:
	return paint(centre, angle_deg, type_, p_seed, sheets(type_, k, misted))


## What the kit gives to a bake of `type_`, read on the main thread (the kit's stores are not for two threads at once). Counts as a bake.
## Without `misted` the category icon is left out: it stands upright wherever the wedge is turned to, so who turns the picture draws it by itself (`draw_mist`).
static func sheets(type_: String, k: int, misted: bool = true) -> Dictionary:
	bake_count += 1
	var lut_cfg: Dictionary = FwKit.json("textures/blob_lut.json")
	var mist_cfg: Dictionary = FwKit.json("textures/mist.json").get("sprites", {}).get(type_, {})
	return {"paint_radii": FwKit.v(["wheel", "wedges", "paint_radii"]), "die_cut_radii": FwKit.v(["wheel", "wedges", "die_cut_radii"]),
			"half_paint": FwKit.f(["wheel", "wedges", "paint_half_angle_deg"], 14.2), "half_cut": FwKit.f(["wheel", "wedges", "die_cut_half_angle_deg"], 15.4),
			"hues": _hues(type_), "lut": FwKit.pixels("textures/blob_lut.png"), "r_min": int(lut_cfg.get("r_min", 8)), "r_max": int(lut_cfg.get("r_max", 80)),
			"torn": FwKit.pixels("textures/torn_disp_%d.png" % k), "tornp": FwKit.pixels("textures/tornp_disp_%d.png" % k),
			"grain": FwKit.pixels("textures/grain.png"), "blot": FwKit.pixels("textures/blot.png"),
			"mist": FwKit.pixels("textures/mist_%s.png" % type_) if misted else {}, "mist_a": float(mist_cfg.get("alpha_scale", 0.42)),
			"icon": FwKit.f(["wheel", "wedges", "radial_anchors", "icon"], 306.0),
			"paper": FwKit.col(str(FwKit.v(["wheel", "palette", "paper"], "#f4efe2")))}


## The bake itself, from `kit` (`sheets`) alone: any thread may run it.
static func paint(centre: Vector2, angle_deg: float, type_: String, p_seed: int, kit: Dictionary) -> Dictionary:
	var pr: Array = kit["paint_radii"]
	var cr: Array = kit["die_cut_radii"]
	var r_in_paint: float = float(pr[0])
	var r_out_paint: float = float(pr[1])
	var r_in_cut: float = float(cr[0])
	var r_out_cut: float = float(cr[1])
	var half_paint: float = deg_to_rad(float(kit["half_paint"]))
	var half_cut: float = deg_to_rad(float(kit["half_cut"]))
	var a0: float = deg_to_rad(angle_deg)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for ri: float in [r_in_cut, r_out_cut]:
		for j in range(-8, 9):
			var a: float = a0 + half_cut * float(j) / 8.0
			var pt: Vector2 = centre + Vector2(cos(a), sin(a)) * ri
			lo = lo.min(pt)
			hi = hi.max(pt)
	var off := Vector2i(int(floorf(lo.x)) - 8, int(floorf(lo.y)) - 8)
	var w: int = int(ceilf(hi.x)) + 8 - off.x
	var h: int = int(ceilf(hi.y)) + 8 - off.y
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var hues: Array = kit["hues"]
	var base: Color = Color(str(hues[0]))
	# --- paint group layers in buffer space (blobs over the flat base; specks over everything) ---
	var plo := Vector2(INF, INF)
	var phi := Vector2(-INF, -INF)
	for ri2: float in [r_in_paint, r_out_paint]:
		for j in range(-8, 9):
			var a2: float = a0 + half_paint * float(j) / 8.0
			var pt2: Vector2 = centre + Vector2(cos(a2), sin(a2)) * ri2
			plo = plo.min(pt2)
			phi = phi.max(pt2)
	plo -= Vector2(BBOX_PAD, BBOX_PAD)
	phi += Vector2(BBOX_PAD, BBOX_PAD)
	var rgb := PackedFloat32Array()
	rgb.resize(w * h * 3)
	for i in w * h:
		rgb[i * 3] = base.r
		rgb[i * 3 + 1] = base.g
		rgb[i * 3 + 2] = base.b
	# the pixel loops read the sheets' bytes in place: a call per texel was most of a bake
	var lut: PackedByteArray = kit["lut"]["d"]
	var lut_w: int = kit["lut"]["w"]
	var lut_h: int = kit["lut"]["h"]
	var r_min: int = kit["r_min"]
	var r_max: int = kit["r_max"]
	var blob_n: int = NULL_BLOB_COUNT if type_ == NULL_TYPE else BLOB_COUNT
	var speck_n: int = NULL_SPECK_COUNT if type_ == NULL_TYPE else SPECK_COUNT
	var main_n: int = roundi(float(blob_n) * BLOB_MAIN_SHARE)
	for bi in blob_n:
		var bc := Vector2(lerpf(plo.x, phi.x, rng.randf()), lerpf(plo.y, phi.y, rng.randf()))
		var col: Color
		var rad: float
		var alpha: float
		if bi < main_n:
			var q: float = rng.randf()
			col = base.lerp(FwKit.WHITE, 0.38) if q < 0.4 else (base.lerp(FwKit.BLACK, 0.22) if q < 0.7 else base)
			rad = 30.0 + rng.randf() * 44.0
			alpha = 0.8 + rng.randf() * 0.2
		else:
			col = Color(str(hues[1 + int(rng.randf() * 3.0)]))
			rad = 16.0 + rng.randf() * 26.0
			alpha = 0.55 + rng.randf() * 0.3
		var ri3: int = clampi(roundi(rad), r_min, r_max)
		var reach: int = int(ceilf(rad * 2.2))
		var lut_row: int = posmod(ri3 - r_min, lut_h) * lut_w
		for y in range(maxi(int(bc.y) - reach - off.y, 0), mini(int(bc.y) + reach - off.y, h)):
			for x in range(maxi(int(bc.x) - reach - off.x, 0), mini(int(bc.x) + reach - off.x, w)):
				var dd: int = int((Vector2(float(off.x + x) + 0.5, float(off.y + y) + 0.5) - bc).length())
				if dd >= lut_w:
					continue
				var ba: float = float(lut[(lut_row + dd) * 4]) / 255.0 * alpha
				if ba <= 0.0:
					continue
				var o: int = (y * w + x) * 3
				rgb[o] = lerpf(rgb[o], col.r, ba)
				rgb[o + 1] = lerpf(rgb[o + 1], col.g, ba)
				rgb[o + 2] = lerpf(rgb[o + 2], col.b, ba)
	# specks: premultiplied rgba, 'over' in list order
	var sp := PackedFloat32Array()
	sp.resize(w * h * 4)
	for si in speck_n:
		var sc := Vector2(lerpf(plo.x, phi.x, rng.randf()), lerpf(plo.y, phi.y, rng.randf()))
		var q2: float = rng.randf()
		if q2 < 0.42:
			var r: float = 2.0 + rng.randf() * 5.5
			var fill: Color = Color(str(hues[int(rng.randf() * 4.0) % 4]))
			_speck(sp, w, h, off, sc, r, fill, 0.9, true, 0.8 + r * 0.22, 0.75 * 0.9)
		elif q2 < 0.72:
			_speck(sp, w, h, off, sc, 0.8 + rng.randf() * 2.4, Color(INK), 0.85, false, 0.0, 0.0)
		else:
			_speck(sp, w, h, off, sc, 0.7 + rng.randf() * 1.8, FwKit.WHITE, 0.9, false, 0.0, 0.0)
	# --- textures ---
	var torn: PackedByteArray = kit["torn"]["d"]
	var torn_w: int = kit["torn"]["w"]
	var torn_h: int = kit["torn"]["h"]
	var tornp: PackedByteArray = kit["tornp"]["d"]
	var tornp_w: int = kit["tornp"]["w"]
	var tornp_h: int = kit["tornp"]["h"]
	var grain: PackedByteArray = kit["grain"]["d"]
	var grain_w: int = kit["grain"]["w"]
	var grain_h: int = kit["grain"]["h"]
	var blot: PackedByteArray = kit["blot"]["d"]
	var blot_w: int = kit["blot"]["w"]
	var blot_h: int = kit["blot"]["h"]
	var has_mist: bool = not (kit["mist"] as Dictionary).is_empty()
	var mist: PackedByteArray = kit["mist"].get("d", PackedByteArray())
	var mist_w: int = kit["mist"].get("w", 0)
	var mist_h: int = kit["mist"].get("h", 0)
	var mist_a: float = kit["mist_a"]
	var slot_r: float = kit["icon"]
	var slot_a: float = a0 + deg_to_rad(MIST_ANCHOR_DEG)
	var mist_c: Vector2 = centre + Vector2(cos(slot_a), sin(slot_a)) * slot_r
	var off_torn := Vector2i(int(rng.randf() * float(TILE_TORN)), int(rng.randf() * float(TILE_TORN)))
	var off_tornp := Vector2i(int(rng.randf() * float(TILE_TORN)), int(rng.randf() * float(TILE_TORN)))
	var off_grain := Vector2i(int(rng.randf() * 256.0), int(rng.randf() * 256.0))
	var off_blot := Vector2i(int(rng.randf() * float(TILE_TORN)), int(rng.randf() * float(TILE_TORN)))
	var paper_col: Color = kit["paper"]
	var g_col := Color(GRAIN_COLOUR)
	var ink := Color(INK)
	var rgba := PackedByteArray()
	rgba.resize(w * h * 4)
	var paper_a := PackedByteArray()
	paper_a.resize(w * h)
	var paint_a := PackedByteArray()
	paint_a.resize(w * h)
	# farther than this outside of both sectors no tear reaches: bare paper colour, alpha 0
	var spare: float = maxf(TORN_SCALE, TORNP_SCALE) + 1.0
	var far_in: float = minf(r_in_cut, r_in_paint) - spare
	var far_out: float = maxf(r_out_cut, r_out_paint) + spare
	var half_far: float = maxf(half_cut, half_paint)
	var along := Vector2(cos(a0), sin(a0))
	var bare: Array[int] = [int(clampf(paper_col.r, 0.0, 1.0) * 255.0), int(clampf(paper_col.g, 0.0, 1.0) * 255.0), int(clampf(paper_col.b, 0.0, 1.0) * 255.0)]
	var side_c: float = cos(half_far)
	var side_s: float = sin(half_far)
	var i4: int = -4
	var i1: int = -1
	for y in h:
		var uy: int = off.y + y
		var torn_row: int = posmod(uy + off_torn.y, torn_h) * torn_w
		var tornp_row: int = posmod(uy + off_tornp.y, tornp_h) * tornp_w
		for x in w:
			i4 += 4
			i1 += 1
			var ux: int = off.x + x
			var pw := Vector2(float(ux) + 0.5, float(uy) + 0.5)
			var from_c: Vector2 = pw - centre
			var r_plain: float = from_c.length()
			# how far beside the sector's nearer edge line
			if r_plain < far_in or r_plain > far_out or absf(along.cross(from_c)) * side_c - along.dot(from_c) * side_s > spare:
				rgba[i4] = bare[0]
				rgba[i4 + 1] = bare[1]
				rgba[i4 + 2] = bare[2]
				continue
			# paper: displaced sector coverage
			var t: int = (torn_row + posmod(ux + off_torn.x, torn_w)) * 4
			var d: Vector2 = Vector2(pw.x + TORN_SCALE * (float(torn[t]) / 255.0 - 0.5), pw.y + TORN_SCALE * (float(torn[t + 1]) / 255.0 - 0.5)) - centre
			var r: float = d.length()
			var cov: float = clampf(minf(minf(r - r_in_cut, r_out_cut - r), (half_cut - absf(wrapf(atan2(d.y, d.x) - a0, -PI, PI))) * r) + 0.5, 0.0, 1.0)
			# paint group: displaced position q
			t = (tornp_row + posmod(ux + off_tornp.x, tornp_w)) * 4
			var qg := Vector2(pw.x + TORNP_SCALE * (float(tornp[t]) / 255.0 - 0.5), pw.y + TORNP_SCALE * (float(tornp[t + 1]) / 255.0 - 0.5))
			d = qg - centre
			r = d.length()
			var ap: float = clampf(minf(minf(r - r_in_paint, r_out_paint - r), (half_paint - absf(wrapf(atan2(d.y, d.x) - a0, -PI, PI))) * r) + 0.5, 0.0, 1.0)
			var pc: Color = paper_col
			var out_a: float = cov
			if ap > 0.0:
				var qx: int = int(floorf(qg.x))
				var qy: int = int(floorf(qg.y))
				var at: int = clampi(qy - off.y, 0, h - 1) * w + clampi(qx - off.x, 0, w - 1)
				var bo: int = at * 3
				var c: Color = Color(rgb[bo], rgb[bo + 1], rgb[bo + 2])
				c = c.lerp(FwKit.WHITE, float(blot[(posmod(qy + off_blot.y, blot_h) * blot_w + posmod(qx + off_blot.x, blot_w)) * 4]) / 255.0 * BLOT_ALPHA)
				c = c.lerp(g_col, float(grain[(posmod(qy + off_grain.y, grain_h) * grain_w + posmod(qx + off_grain.x, grain_w)) * 4]) / 255.0 * GRAIN_ALPHA)
				var so: int = at * 4
				var sa: float = sp[so + 3]
				if sa > 0.0:
					c = Color(c.r * (1.0 - sa) + sp[so], c.g * (1.0 - sa) + sp[so + 1], c.b * (1.0 - sa) + sp[so + 2])
				# mist: the blurred category icon, clipped to the paint sector, not displaced
				if has_mist:
					var mx: int = int(floorf(pw.x - mist_c.x)) + mist_w / 2
					var my: int = int(floorf(pw.y - mist_c.y)) + mist_h / 2
					if mx >= 0 and my >= 0 and mx < mist_w and my < mist_h:
						c = c.lerp(ink, float(mist[(my * mist_w + mx) * 4]) / 255.0 * mist_a)
				# paint over paper (premultiplied), alpha = union of the two coverages
				out_a = cov * (1.0 - ap) + ap
				var pre: Color = Color(paper_col.r * cov * (1.0 - ap) + c.r * ap, paper_col.g * cov * (1.0 - ap) + c.g * ap,
						paper_col.b * cov * (1.0 - ap) + c.b * ap)
				pc = Color(pre.r / out_a, pre.g / out_a, pre.b / out_a) if out_a > 0.0 else paper_col
			rgba[i4] = int(clampf(pc.r, 0.0, 1.0) * 255.0)
			rgba[i4 + 1] = int(clampf(pc.g, 0.0, 1.0) * 255.0)
			rgba[i4 + 2] = int(clampf(pc.b, 0.0, 1.0) * 255.0)
			rgba[i4 + 3] = int(out_a * 255.0)
			paper_a[i1] = int(cov * 255.0)
			paint_a[i1] = int(ap * 255.0)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, rgba)
	return {"image": img, "off": off, "w": w, "h": h, "rgba": rgba, "paper": paper_a, "paint": paint_a,
			"centre": centre, "angle_deg": angle_deg, "type": type_}


## The blurred category icon over the paint of the wedge at `angle_deg`, upright and cut to the paint.
static func draw_mist(on: CanvasItem, centre: Vector2, angle_deg: float, type_: String) -> void:
	var tex := _mist(type_)
	if tex == null:
		return
	var radii: Array = FwKit.v(["wheel", "wedges", "paint_radii"])
	var half: float = FwKit.f(["wheel", "wedges", "paint_half_angle_deg"], 14.2)
	var slot: Vector2 = centre + Vector2.from_angle(deg_to_rad(angle_deg + MIST_ANCHOR_DEG)) * FwKit.f(["wheel", "wedges", "radial_anchors", "icon"], 306.0)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for j in 18:
		var out: bool = j < 9
		var a: float = angle_deg + half * (float(j) / 4.0 - 1.0 if out else 1.0 - float(j - 9) / 4.0)
		points.append(centre + Vector2.from_angle(deg_to_rad(a)) * float(radii[1 if out else 0]))
		uvs.append((points[j] - slot) / tex.get_size() + Vector2(0.5, 0.5))
	on.draw_colored_polygon(points, Color(INK), uvs, tex)


## The icon of a type as white with its alpha.
static func _mist(type_: String) -> Texture2D:
	if not _mists.has(type_):
		mist_ahead(type_)
		if not _mist_jobs.has(type_):
			return null
		var job: Dictionary = _mist_jobs[type_]
		WorkerThreadPool.wait_for_task_completion(job["task"])
		_mist_jobs.erase(type_)
		_mists[type_] = ImageTexture.create_from_image((job["box"] as Array[Image])[0])
	return _mists[type_]


## The blurred icon of a type, made now if it is not there yet.
static func make_mist(type_: String) -> void:
	_mist(type_)


## Starts to work out the blurred icon of a type, once.
static func mist_ahead(type_: String) -> void:
	if _mists.has(type_) or _mist_jobs.has(type_):
		return
	var px: Dictionary = FwKit.pixels("textures/mist_%s.png" % type_)
	if px.is_empty():
		return
	var k: float = float((FwKit.json("textures/mist.json").get("sprites", {}).get(type_, {}) as Dictionary).get("alpha_scale", 0.42))
	var w: int = px["w"]
	var h: int = px["h"]
	var from: PackedByteArray = px["d"]
	var box: Array[Image] = []
	_mist_jobs[type_] = {"box": box, "task": WorkerThreadPool.add_task(func() -> void:
		FirstRun.run(&"mist", func(_i: int) -> void: box.append(_mist_image(from, w, h, k)), 0))}


## True when the blurred icon of a type is there, or there is none to wait for.
static func is_mist_ready(type_: String) -> bool:
	return not _mist_jobs.has(type_) or WorkerThreadPool.is_task_completed(_mist_jobs[type_]["task"])


## The game ends: waits for what is still worked out.
static func drop_mists() -> void:
	for type_: String in _mist_jobs:
		WorkerThreadPool.wait_for_task_completion(_mist_jobs[type_]["task"])
	_mist_jobs.clear()


static func _mist_image(from: PackedByteArray, w: int, h: int, k: float) -> Image:
	var rgba := PackedByteArray()
	rgba.resize(w * h * 4)
	rgba.fill(255)
	for i in w * h:
		rgba[i * 4 + 3] = roundi(float(from[i * 4]) * k)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, rgba)


## One speck (disc, optional ring) composited 'over' into a premultiplied float rgba buffer in bake space.
static func _speck(buf: PackedFloat32Array, w: int, h: int, off: Vector2i, c: Vector2, r: float, fill: Color, a: float, ring: bool, ring_w: float, ring_a: float) -> void:
	var reach: int = int(ceilf(r + ring_w)) + 1
	for y in range(maxi(int(c.y) - reach - off.y, 0), mini(int(c.y) + reach - off.y + 1, h)):
		for x in range(maxi(int(c.x) - reach - off.x, 0), mini(int(c.x) + reach - off.x + 1, w)):
			var d: float = (Vector2(float(off.x + x) + 0.5, float(off.y + y) + 0.5) - c).length()
			var o: int = (y * w + x) * 4
			var fa: float = clampf(r - d + 0.5, 0.0, 1.0) * a
			if fa > 0.0:
				buf[o] = buf[o] * (1.0 - fa) + fill.r * fa
				buf[o + 1] = buf[o + 1] * (1.0 - fa) + fill.g * fa
				buf[o + 2] = buf[o + 2] * (1.0 - fa) + fill.b * fa
				buf[o + 3] = buf[o + 3] * (1.0 - fa) + fa
			if ring:
				var sa: float = clampf(ring_w * 0.5 - absf(d - r) + 0.5, 0.0, 1.0) * ring_a
				if sa > 0.0:
					buf[o] = buf[o] * (1.0 - sa) + sa
					buf[o + 1] = buf[o + 1] * (1.0 - sa) + sa
					buf[o + 2] = buf[o + 2] * (1.0 - sa) + sa
					buf[o + 3] = buf[o + 3] * (1.0 - sa) + sa
