class_name FwWedgePaint
extends RefCounted
## FW1 wheel: one of our wedges baked once into an RGBA image (paint on torn paper): a die-cut paper sector, a paint sector
## inside it, both with a noise-displaced (torn) edge, spray blobs in the type's hue family, a fine granulation. Pure: the same
## (wedge angle, type, seed) gives the same pixels. UNREACHABLE.md items 1, 6 and 7: the edge shape and blob placement are
## NOT byte-equal to the HTML reference, parity is by region bands.

const PAPER_ALPHA_MIN := 127
const BLOB_COUNT_FALLBACK := 10
const TORN_AMP_PX := 2.4
const TORN_FREQ := 0.09
const PAINT_EDGE_AMP_PX := 1.5
const GRAIN_FREQ := 0.45
const GRAIN_AMP := 0.07
const PASTEL_K := 0.14
const PAINT_ALPHA := 0.93
const BLOB_GAIN := 0.7


## Bakes one wedge. Returns {"image": Image, "off": Vector2i, "w": int, "h": int, "rgba": PackedByteArray, "paper": PackedByteArray,
## "paint": PackedByteArray (alpha 0..255 each), "centre": Vector2, "angle_deg": float, "type": String}.
static func bake(centre: Vector2, angle_deg: float, type_: String, p_seed: int) -> Dictionary:
	var r_in_paint: float = float((FwKit.v(["wheel", "wedges", "paint_radii"]) as Array)[0])
	var r_out_paint: float = float((FwKit.v(["wheel", "wedges", "paint_radii"]) as Array)[1])
	var r_in_cut: float = float((FwKit.v(["wheel", "wedges", "die_cut_radii"]) as Array)[0])
	var r_out_cut: float = float((FwKit.v(["wheel", "wedges", "die_cut_radii"]) as Array)[1])
	var half_paint: float = deg_to_rad(FwKit.f(["wheel", "wedges", "paint_half_angle_deg"], 14.2))
	var half_cut: float = deg_to_rad(FwKit.f(["wheel", "wedges", "die_cut_half_angle_deg"], 15.4))
	var a0: float = deg_to_rad(angle_deg)
	# bounding box of the die-cut sector
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for ri: float in [r_in_cut, r_out_cut]:
		for k in range(-8, 9):
			var a: float = a0 + half_cut * float(k) / 8.0
			var p: Vector2 = centre + Vector2(cos(a), sin(a)) * ri
			lo = lo.min(p)
			hi = hi.max(p)
	var off := Vector2i(int(floorf(lo.x)) - 8, int(floorf(lo.y)) - 8)
	var w: int = int(ceilf(hi.x)) + 8 - off.x
	var h: int = int(ceilf(hi.y)) + 8 - off.y
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var torn := FastNoiseLite.new()
	torn.seed = p_seed
	torn.frequency = TORN_FREQ
	torn.fractal_octaves = 2
	var edge := FastNoiseLite.new()
	edge.seed = p_seed + 11
	edge.frequency = TORN_FREQ * 1.6
	var grain := FastNoiseLite.new()
	grain.seed = p_seed + 23
	grain.frequency = GRAIN_FREQ
	# spray blobs
	var hues: Array = FwKit.v(["wheel", "dv8_spray_hues", type_], [])
	var n_blobs: int = int(FwKit.f(["wheel", "style", "blobs"], float(BLOB_COUNT_FALLBACK)))
	var soft: float = FwKit.f(["drips", "colour_blend", "blob_soft"], 0.6)
	var reach: float = FwKit.f(["drips", "colour_blend", "blob_reach"], 1.15)
	var blobs: Array = []
	for i in n_blobs:
		var br: float = lerpf(r_in_paint + 8.0, r_out_paint - 8.0, rng.randf())
		var ba: float = a0 + (rng.randf() * 2.0 - 1.0) * half_paint
		var hue: Color = Color(str(hues[rng.randi() % maxi(hues.size(), 1)])) if not hues.is_empty() else Color.WHITE
		var rad: float = lerpf(34.0, 84.0, rng.randf()) * reach
		blobs.append([centre + Vector2(cos(ba), sin(ba)) * br, rad, hue])
	var base: Color = FwKit.type_colour(type_).lerp(Color.WHITE, PASTEL_K)
	var paper_col: Color = FwKit.col(str(FwKit.v(["wheel", "palette", "paper"], "#f4efe2")))
	var rgba := PackedByteArray()
	rgba.resize(w * h * 4)
	var paper_a := PackedByteArray()
	paper_a.resize(w * h)
	var paint_a := PackedByteArray()
	paint_a.resize(w * h)
	var i4: int = 0
	var i1: int = 0
	for y in h:
		for x in w:
			var px := Vector2(float(off.x + x) + 0.5, float(off.y + y) + 0.5)
			var d: Vector2 = px - centre
			var r: float = d.length()
			var da: float = absf(wrapf(atan2(d.y, d.x) - a0, -PI, PI))
			var nt: float = torn.get_noise_2d(px.x, px.y)
			var ne: float = edge.get_noise_2d(px.x, px.y)
			var dist_cut: float = minf(minf(r - r_in_cut + nt * TORN_AMP_PX, r_out_cut + nt * TORN_AMP_PX - r), (half_cut - da) * r + nt * TORN_AMP_PX)
			var a_cut: float = clampf(dist_cut + 0.5, 0.0, 1.0)
			var dist_p: float = minf(minf(r - r_in_paint + ne * PAINT_EDGE_AMP_PX, r_out_paint + ne * PAINT_EDGE_AMP_PX - r), (half_paint - da) * r + ne * PAINT_EDGE_AMP_PX)
			var a_p: float = clampf(dist_p + 0.5, 0.0, 1.0) * PAINT_ALPHA
			if a_cut <= 0.0:
				i4 += 4
				i1 += 1
				continue
			var c: Color = paper_col
			if a_p > 0.0:
				var pc: Color = base
				for b: Array in blobs:
					var dd: float = (px - (b[0] as Vector2)).length()
					var rad: float = b[1]
					if dd < rad:
						var wt: float = exp(-(dd / rad) * (dd / rad) * 2.2)
						pc = pc.lerp(b[2] as Color, wt * soft * BLOB_GAIN)
				var g: float = 1.0 - GRAIN_AMP * (0.5 + 0.5 * grain.get_noise_2d(px.x, px.y))
				pc = Color(pc.r * g, pc.g * g, pc.b * g)
				c = c.lerp(pc, a_p)
			rgba[i4] = int(c.r * 255.0)
			rgba[i4 + 1] = int(c.g * 255.0)
			rgba[i4 + 2] = int(c.b * 255.0)
			rgba[i4 + 3] = int(a_cut * 255.0)
			paper_a[i1] = int(a_cut * 255.0)
			paint_a[i1] = int(a_p * 255.0 / PAINT_ALPHA)
			i4 += 4
			i1 += 1
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, rgba)
	return {"image": img, "off": off, "w": w, "h": h, "rgba": rgba, "paper": paper_a, "paint": paint_a,
			"centre": centre, "angle_deg": angle_deg, "type": type_}
