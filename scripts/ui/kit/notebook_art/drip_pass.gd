class_name DripPass
extends RefCounted
## NB1g: the running-paint drips as a per-pixel pass over the letters. The word's letter pixels (`NbGlyphRaster`, from the font's
## own outlines, with each letter's tilt and bounce) are the input; every column is looked up in the seeded drip list
## (`GraffitiTitle.drips_for`: clumps and singles, varied lengths), and a drip pixel is written only in a column that has letter ink
## directly above it, starting from that column's lowest ink pixel (so a drip can never float under an open counter or between a
## letter's legs: a root is moved to the nearest column that has ink at the letter's bottom, or dropped). The result is an RGBA
## image (white, alpha = coverage) drawn under the letters in the drip colour, plus the letter mask for tests.
##
## Why code and not a canvas_item shader: the cover paints tags inside one `_draw` call under rotation transforms (a draw call
## cannot carry its own material), the cache bake and the tests run headless (no render target to read), and the same pixels must be
## checkable. The pass is cached per (text, size, seed, cap) and drawn as one texture. Pure: same input = same pixels.

## Rows the drip starts above the lowest ink pixel (hidden under the outline and the fill).
const ATTACH_OVERLAP := 2
## How far (share of the letter's advance) a root may slide to find a column with ink at the letter's bottom, and how far above the
## letter's lowest point (share of the font size) a column's ink may end and still count as its bottom.
const SHIFT_K := 0.3
const BOTTOM_TOL_K := 0.12
## A neighbouring column whose ink ends more than this (share of the font size) above the drip's own root ends the drip's root.
const RISE_K := 0.06
## Floors: neck half-width (px) and the bead radius as a share of the neck half-width.
const MIN_NECK_PX := 0.9
const BEAD_MIN_K := 1.25
## Cache size; clearing it when full is safe since NB1m (`NbTexHold`: the drawing item keeps its textures).
const CACHE_MAX := 96

static var _cache: Dictionary = {}


## The pass for a word: Dictionary with "image" (RGBA8 drips, white with alpha), "mask" (L8 letter ink, same size), "off" (the
## images' top-left from the word's baseline-left, px), "tex" (ImageTexture of "image"), "roots" (Array of [column, bottom row,
## length px] actually drawn). `cap` < 0: every drip, else about that many (whole clumps, spread along the word).
static func for_word(p_text: String, px: int, p_seed: int, cap: int = -1) -> Dictionary:
	var key: String = "%s|%d|%d|%d" % [p_text, px, p_seed, cap]
	if _cache.has(key):
		return _cache[key]
	var res: Dictionary = build(p_text, px, p_seed, cap)
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	_cache[key] = res
	return res


## The textures in the cache now (tests).
static func cached_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for r: Dictionary in _cache.values():
		out.append(r["tex"] as Texture2D)
	return out


static func clear_cache() -> void:
	_cache.clear()


## Uncached `for_word`.
static func build(p_text: String, px: int, p_seed: int, cap: int = -1) -> Dictionary:
	var f := GraffitiTitle.face()
	var lay: Array[Dictionary] = GraffitiPaint.layout(f, p_text, px, p_seed)
	var list: Array = capped(GraffitiTitle.drips_for(p_text, px, p_seed), cap)
	var longest: float = 0.0
	for d in list:
		longest = maxf(longest, float(d[1]))
	# each letter's outline in baseline-left coordinates (its tilt and bounce applied)
	var shapes: Array = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for l in lay:
		var adv: float = l["adv"]
		var t := Transform2D(float(l["rot"]), Vector2(float(l["x"]), float(l["dy"]) - float(px) * 0.3))
		var polys: Array[PackedVector2Array] = []
		for g in NbGlyphRaster.glyph_polys(f, String(l["c"]), px):
			var p := PackedVector2Array()
			for v in g:
				var q: Vector2 = t * (v + Vector2(-adv * 0.5, float(px) * 0.3))
				p.append(q)
				lo = lo.min(q)
				hi = hi.max(q)
			polys.append(p)
		shapes.append(polys)
	var empty := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	if shapes.is_empty() or lo.x == INF:
		return {"image": empty, "mask": Image.create(1, 1, false, Image.FORMAT_L8), "off": Vector2.ZERO, "tex": ImageTexture.create_from_image(empty), "roots": []}
	var neck_h: float = maxf(float(px) * GraffitiTitle.DRIP_W_K * GraffitiTitle.DRIP_NECK_K * 0.5, MIN_NECK_PX)
	var bead_r: float = maxf(float(px) * GraffitiTitle.DRIP_W_K * GraffitiTitle.DRIP_TIP_K, neck_h * BEAD_MIN_K)
	var off := Vector2(floorf(lo.x) - 2.0, floorf(lo.y) - 2.0)
	var w: int = int(ceilf(hi.x - off.x)) + 3
	var h: int = int(ceilf(hi.y - off.y + longest + bead_r)) + 4
	var mask := PackedByteArray()
	mask.resize(w * h)
	var bottoms := PackedInt32Array()
	bottoms.resize(w)
	bottoms.fill(-1)
	for polys in shapes:
		var moved: Array[PackedVector2Array] = []
		for p in polys:
			var m := PackedVector2Array()
			for v in p:
				m.append(v - off)
			moved.append(m)
		NbGlyphRaster.fill(moved, mask, bottoms, w, h)
	var alpha := PackedByteArray()
	alpha.resize(w * h)
	var by_index: Dictionary = {}
	for l in lay:
		by_index[int(l["i"])] = l
	var taken: Array[int] = []
	var roots: Array = []
	var root_h: float = neck_h * GraffitiTitle.DRIP_ROOT_K / GraffitiTitle.DRIP_NECK_K
	for d in list:
		var l: Dictionary = by_index[int(d[0])]
		var adv: float = l["adv"]
		var x0: float = float(l["x"]) + (float(d[2]) - 0.5) * adv - off.x
		var col: int = _root_column(bottoms, x0, adv, px, taken, int(ceilf(neck_h * 2.0)) + 1)
		if col < 0:
			continue
		taken.append(col)
		roots.append([col, bottoms[col], float(d[1])])
		_stamp(alpha, bottoms, w, h, col, float(d[1]), neck_h, root_h, bead_r, px)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_L8, mask)
	var rgba := PackedByteArray()
	rgba.resize(w * h * 4)
	for i in w * h:
		rgba[i * 4] = 255
		rgba[i * 4 + 1] = 255
		rgba[i * 4 + 2] = 255
		rgba[i * 4 + 3] = alpha[i]
	var out_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, rgba)
	return {"image": out_img, "mask": img, "off": off, "tex": ImageTexture.create_from_image(out_img), "roots": roots}


## About `cap` drips (a capped count keeps whole clumps spread along the word: an even stride over the letters); the list when
## `cap` is negative or not exceeded.
static func capped(list: Array, cap: int) -> Array:
	if cap == 0:
		return []
	if cap < 0 or list.size() <= cap:
		return list
	var groups: Array = []
	for d in list:
		if groups.is_empty() or int((groups[groups.size() - 1] as Array)[0][0]) != int(d[0]):
			groups.append([])
		(groups[groups.size() - 1] as Array).append(d)
	var kept: Array = []
	var g: int = groups.size()
	var want: int = maxi(1, ceili(float(cap) / 2.5))
	for k in mini(want, g):
		for d in groups[int((float(k) + 0.5) * float(g) / float(mini(want, g)))]:
			kept.append(d)
	return kept


## The column a drip wanted at `x0` resolved to ink: the nearest column (within SHIFT_K of the letter's advance) whose ink reaches
## the bottom of the letter, not next to an earlier root. -1 when none.
static func _root_column(bottoms: PackedInt32Array, x0: float, adv: float, px: int, taken: Array[int], gap: int) -> int:
	var reach: int = maxi(int(adv * SHIFT_K), 1)
	var lo_c: int = maxi(int(x0 - adv * 0.5), 0)
	var hi_c: int = mini(int(x0 + adv * 0.5), bottoms.size() - 1)
	var low: int = -1
	for c in range(lo_c, hi_c + 1):
		low = maxi(low, bottoms[c])
	if low < 0:
		return -1
	var tol: int = int(float(px) * BOTTOM_TOL_K)
	var c0: int = int(roundf(x0 - 0.5))
	for s in range(0, reach + 1):
		for sign in [1, -1]:
			if s == 0 and sign == -1:
				continue
			var c: int = c0 + s * sign
			if c < 0 or c >= bottoms.size() or bottoms[c] < 0 or bottoms[c] < low - tol:
				continue
			var near: bool = false
			for t in taken:
				if absi(t - c) < gap:
					near = true
					break
			if not near:
				return c
	return -1


## Writes one drip rooted at column `col`: the stem's half-width falls from the root's to the neck's (as `GraffitiTitle.drip_poly`),
## then the bead. A pixel is written only in a column with ink, reached without crossing a column that has none, from
## ATTACH_OVERLAP rows above that column's lowest ink pixel down.
static func _stamp(alpha: PackedByteArray, bottoms: PackedInt32Array, w: int, h: int, col: int, length: float, neck_h: float,
		root_h: float, bead_r: float, px: int) -> void:
	var y_ref: float = float(bottoms[col])
	var flare: float = minf(length * 0.5, neck_h * 2.0 * 10.0)
	var end_h: float = neck_h * 0.8
	var reach: float = maxf(root_h, bead_r) + 1.0
	var rise: int = int(float(px) * RISE_K)
	var cx: float = float(col) + 0.5
	for dirn in [1, -1]:
		var x: int = col if dirn == 1 else col - 1
		while x >= 0 and x < w and absf(float(x) + 0.5 - cx) <= reach:
			var b: int = bottoms[x]
			if b < 0 or int(y_ref) - b > rise:
				break
			var dx: float = absf(float(x) + 0.5 - cx)
			var y_from: int = maxi(b - ATTACH_OVERLAP, 0)
			var y_to: int = mini(int(y_ref + length + bead_r) + 1, h - 1)
			for y in range(y_from, y_to + 1):
				var t: float = float(y) + 0.5 - y_ref
				var a: float = 0.0
				if t <= length:
					var hw: float = _half_width(t, length, flare, neck_h, root_h, end_h)
					a = clampf(hw - dx + 0.5, 0.0, 1.0)
				var db: float = Vector2(dx, float(y) + 0.5 - (y_ref + length)).length()
				a = maxf(a, clampf(bead_r - db + 0.5, 0.0, 1.0))
				var v: int = int(a * 255.0)
				if v > alpha[y * w + x]:
					alpha[y * w + x] = v
			x += dirn


## The stem's half-width `t` px below the root (the keys mirror `GraffitiTitle.drip_poly`).
static func _half_width(t: float, length: float, flare: float, neck_h: float, root_h: float, end_h: float) -> float:
	if t <= 0.0:
		return root_h
	if t < flare * 0.35:
		return lerpf(root_h, neck_h * 1.9, t / (flare * 0.35))
	if t < flare * 0.75:
		return lerpf(neck_h * 1.9, neck_h * 1.25, (t - flare * 0.35) / (flare * 0.4))
	if t < flare:
		return lerpf(neck_h * 1.25, neck_h, (t - flare * 0.75) / (flare * 0.25))
	return lerpf(neck_h, end_h, clampf((t - flare) / maxf(length - flare, 0.001), 0.0, 1.0))
