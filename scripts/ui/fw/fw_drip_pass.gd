class_name FwDripPass
extends RefCounted
## FW1 wheel drips: the DripPass rule (scripts/ui/kit/notebook_art/drip_pass.gd, art/notebook-nb1 @ 9eca36563, which is a text-word
## pass needing GraffitiTitle / NbGlyphRaster that this branch does not have) ported to a wedge's paint mask. A drip roots only at
## the LOWEST paint pixel of a column that has paint directly above it (probe 3 px above must be paint, 3 px below must not),
## starting ATTACH_OVERLAP px up inside the paint, in that pixel's colour, runs straight down the screen to the die-cut stop line
## (the paper sector's end in that column), and ends in a flat pool laid along the stop line. Counts, widths, pool factors and
## probes come from port_params.json `drips`. Pure: the same bake + seed gives the same drips.

const SPACING_PX := 7
const SLOPE_WINDOW := 3
const STEM_FLARE_K := 1.5
const STEM_TIP_K := 0.8


## Drips for one baked wedge (FwWedgePaint.bake result). Each: {"root": Vector2, "stop": Vector2, "width": float, "colour": Color,
## "length": float, "pool_rx": float, "pool_ry": float, "pool_tilt": float}, in canvas coordinates.
static func for_wedge(bake: Dictionary, p_seed: int) -> Array[Dictionary]:
	var w: int = bake["w"]
	var h: int = bake["h"]
	var off: Vector2i = bake["off"]
	var paint: PackedByteArray = bake["paint"]
	var paper: PackedByteArray = bake["paper"]
	var rgba: PackedByteArray = bake["rgba"]
	var probe: int = int(FwKit.f(["drips", "root_probe_px"], 3.0))
	var overlap: int = int(FwKit.f(["drips", "root_attach_overlap_px"], 2.0))
	var min_len: float = FwKit.f(["drips", "min_length_px"], 3.0)
	var count: int = int(FwKit.f(["drips", "count_per_wedge"], 6.0))
	if String(bake.get("type", "")) == FwWedgePaint.NULL_TYPE:
		count = roundi(float(count) * FwWedgePaint.NULL_DRIP_K)   # NF24: a NULL wedge drips half as much
	var hang: float = FwKit.f(["drips", "pool", "hang_px"], 1.2)
	var pool_h_k: float = FwKit.f(["drips", "pool", "height_k"], 0.85)
	var lowest := PackedInt32Array()
	lowest.resize(w)
	lowest.fill(-1)
	for x in w:
		for y in range(h - 1, probe - 1, -1):
			if paint[y * w + x] > PAPER_ALPHA:
				if y + probe < h and paint[(y + probe) * w + x] > PAPER_ALPHA:
					break
				if paint[(y - probe) * w + x] > PAPER_ALPHA:
					lowest[x] = y
				break
	# candidates with weight (normal y)^1.3 (the bottom edge's slope gives the normal)
	var cands: Array[Vector2i] = []
	var weights: Array[float] = []
	for x in range(SLOPE_WINDOW, w - SLOPE_WINDOW):
		if lowest[x] < 0:
			continue
		var l: int = lowest[x - SLOPE_WINDOW]
		var r: int = lowest[x + SLOPE_WINDOW]
		var slope: float = 0.0
		if l >= 0 and r >= 0:
			slope = float(r - l) / float(2 * SLOPE_WINDOW)
		var ny: float = 1.0 / sqrt(1.0 + slope * slope)
		cands.append(Vector2i(x, lowest[x]))
		weights.append(pow(ny, 1.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var out: Array[Dictionary] = []
	var picked_x: Array[int] = []
	var tries: int = 0
	while out.size() < count and not cands.is_empty() and tries < 400:
		tries += 1
		var total: float = 0.0
		for wt in weights:
			total += wt
		var t: float = rng.randf() * total
		var idx: int = 0
		for k in weights.size():
			t -= weights[k]
			if t <= 0.0:
				idx = k
				break
		var cd: Vector2i = cands[idx]
		var near: bool = false
		for px_ in picked_x:
			if absi(px_ - cd.x) < SPACING_PX:
				near = true
				break
		if near:
			continue
		var u: float = rng.randf()
		var wid: float = 2.2 + 3.2 * u
		var pk: float = (1.5 + 1.7 * rng.randf())
		# stop line: first row below the paint where the paper sector ends in this column
		var stop_y: int = cd.y
		while stop_y < h - 1 and paper[stop_y * w + cd.x] > PAPER_ALPHA:
			stop_y += 1
		var root_y: int = cd.y - overlap
		var length: float = float(stop_y - root_y)
		if length < min_len:
			continue
		picked_x.append(cd.x)
		var ci: int = (cd.y * w + cd.x) * 4
		var col := Color8(rgba[ci], rgba[ci + 1], rgba[ci + 2])
		var tilt: float = 0.0
		var yl: int = lowest[maxi(cd.x - 4, 0)]
		var yr: int = lowest[mini(cd.x + 4, w - 1)]
		if yl >= 0 and yr >= 0:
			tilt = atan2(float(yr - yl), 8.0)
		out.append({"root": Vector2(float(off.x + cd.x) + 0.5, float(off.y + root_y)),
				"stop": Vector2(float(off.x + cd.x) + 0.5, float(off.y + stop_y)),
				"width": wid, "colour": col, "length": length,
				"pool_rx": wid * pk, "pool_ry": wid * pool_h_k, "pool_tilt": tilt, "hang": hang})
	return out


const PAPER_ALPHA := 127
## A pool radius under this (px) is hidden under the rim anyway, and the engine fails to triangulate a polygon that thin at screen
## coordinates ("Invalid polygon data, triangulation failed"): the colour ellipse is skipped, the rim ellipse still draws.
const POOL_MIN_PX := 1.0


## Draws one drip onto a CanvasItem: a stem narrowing from the root width, a darker rim under the colour, and the pool at the
## stop line. `k` in 0..1 grows the drip root to stop (the pool appears over the last share).
static func draw_drip(ci: CanvasItem, d: Dictionary, k: float = 1.0) -> void:
	var root: Vector2 = d["root"]
	var stop: Vector2 = d["stop"]
	var wid: float = d["width"]
	var col: Color = d["colour"]
	var rim_px: float = FwKit.f(["drips", "rim", "darker_rim_px"], 1.3)
	var mix: float = FwKit.f(["drips", "rim", "mix_toward_black"], 0.55)
	var rim_col: Color = col.lerp(FwKit.BLACK, mix)
	var tip: Vector2 = root.lerp(stop, k)
	var top_h: float = wid * 0.5 * STEM_FLARE_K
	var bot_h: float = wid * 0.5 * STEM_TIP_K
	for pass_i in 2:
		var grow: float = rim_px if pass_i == 0 else 0.0
		var c: Color = rim_col if pass_i == 0 else col
		var poly := PackedVector2Array([
			root + Vector2(-top_h - grow, 0.0), root + Vector2(top_h + grow, 0.0),
			tip + Vector2(bot_h + grow, 0.0), tip + Vector2(-bot_h - grow, 0.0)])
		ci.draw_colored_polygon(poly, c)
	var grow_start: float = 1.0 - FwKit.f(["drips", "pool", "grows_in_last_share"], 0.45)
	if k >= grow_start:
		var pk: float = clampf((k - grow_start) / (1.0 - grow_start), 0.0, 1.0)
		var rx: float = float(d["pool_rx"]) * pk
		var ry: float = float(d["pool_ry"]) * pk
		var t := Transform2D(float(d["pool_tilt"]), stop + Vector2(0.0, float(d.get("hang", 0.0)) * 0.5))
		var pts := PackedVector2Array()
		for i in 16:
			var a: float = TAU * float(i) / 16.0
			pts.append(t * Vector2(cos(a) * (rx + rim_px), sin(a) * (ry + rim_px)))
		ci.draw_colored_polygon(pts, rim_col)
		pts = PackedVector2Array()
		for i in 16:
			var a2: float = TAU * float(i) / 16.0
			pts.append(t * Vector2(cos(a2) * rx, sin(a2) * ry))
		if rx >= POOL_MIN_PX and ry >= POOL_MIN_PX:
			ci.draw_colored_polygon(pts, col)
