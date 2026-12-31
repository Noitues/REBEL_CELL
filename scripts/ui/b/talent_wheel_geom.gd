class_name TalentWheelGeom
extends RefCounted
## PTT2b: the talent wheel's drawing geometry (the art's wheel_geom, ported). Counts and ring turns come from the wheel config
## (TalentWheel.cfg()); the radii below are the picture's (px at the reference size, outer edge 250). Angles are compass degrees
## (0 = up, clockwise). Cells are TalentWheel's: the core = -1, segments 0.. ring after ring.

const CORE_R := 46.0
const RING_R0: Array[float] = [54.0, 122.0, 190.0]
const RING_R1: Array[float] = [116.0, 184.0, 250.0]
## PTT2 (wheel2: one THICK major ring, two THIN minor rings; the same outer edge): the radii of a wheel2 wheel.
const W2_R0: Array[float] = [54.0, 156.0, 206.0]
const W2_R1: Array[float] = [150.0, 200.0, 250.0]
## The dark gap between neighbouring segments (degrees).
const GAP_DEG := 6.0
const EPS := 0.01
## The arc a drawn segment is sampled at (degrees), and the points of a seam line.
const ARC_DEG := 2.0
const SEAM_STEPS := 14
const NONE := -2


## The inner / outer radius of ring `ring` (a wheel2 wheel has its own: thick MAJOR ring, thin MINOR rings).
static func r0(ring: int, w2: bool = false) -> float:
	return W2_R0[ring] if w2 else RING_R0[ring]


static func r1(ring: int, w2: bool = false) -> float:
	return W2_R1[ring] if w2 else RING_R1[ring]


## The wheel's outer radius at the reference size.
static func outer() -> float:
	return RING_R1[TalentWheel.cfg().ring_counts.size() - 1]


## The angular pitch of ring `ring` (degrees).
static func pitch(ring: int) -> float:
	return 360.0 / float(TalentWheel.cfg().ring_counts[ring])


## The compass angle of the middle of segment `idx` of ring `ring`.
static func mid_deg(ring: int, idx: int) -> float:
	return fposmod(TalentWheel.cfg().ring_offsets[ring] + pitch(ring) * (float(idx) + 0.5), 360.0)


## The angular overlap of ring segment (`ring`, `idx`) and inner segment `inner_idx` as [from, to] compass degrees, or [] when none.
static func shared_arc(ring: int, idx: int, inner_idx: int) -> Array[float]:
	var out: Array[float] = []
	if ring <= 0:
		return out
	var m: float = mid_deg(ring, idx)
	var d: float = fposmod(mid_deg(ring - 1, inner_idx) - m + 180.0, 360.0) - 180.0
	var lo: float = maxf(-pitch(ring) * 0.5, d - pitch(ring - 1) * 0.5)
	var hi: float = minf(pitch(ring) * 0.5, d + pitch(ring - 1) * 0.5)
	if hi - lo <= EPS:
		return out
	out.append(m + lo)
	out.append(m + hi)
	return out


## The cell's ring and index in the ring ((-1, 0) for the core).
static func ring_idx(c: int) -> Vector2i:
	var r: int = TalentWheel.ring_of(c)
	return Vector2i(r, 0 if r < 0 else c - TalentWheel.ring_start(r))


## The cell under point `p` (wheel centre at the origin, reference scale 1), or NONE.
static func cell_at(p: Vector2, w2: bool = false) -> int:
	var r: float = p.length()
	if r <= CORE_R:
		return TalentWheel.CORE
	var deg: float = fposmod(rad_to_deg(atan2(p.x, -p.y)), 360.0)
	for ring in TalentWheel.cfg().ring_counts.size():
		if r < r0(ring, w2) or r > r1(ring, w2):
			continue
		for idx in TalentWheel.cfg().ring_counts[ring]:
			var d: float = absf(fposmod(deg - mid_deg(ring, idx) + 180.0, 360.0) - 180.0)
			if d <= (pitch(ring) - GAP_DEG) * 0.5:
				return TalentWheel.cell(ring, idx)
	return NONE


## The outline of a cell's sticker (the die-cut edge: HqStickerKit.wedge_outer's radii and span) round centre `c` at scale `k`; the
## core is a disc.
static func shape(c: Vector2, k: float, cell: int, w2: bool = false) -> PackedVector2Array:
	if cell == TalentWheel.CORE:
		var pts := PackedVector2Array()
		for i in 96:
			pts.append(c + Vector2.from_angle(TAU * float(i) / 96.0) * CORE_R * k)
		return pts
	var ri: Vector2i = ring_idx(cell)
	var a0: float = r0(ri.x, w2) * k
	var a1: float = r1(ri.x, w2) * k
	var span: float = pitch(ri.x) - GAP_DEG
	return HqStickerKit.sector(c, a0 + (a1 - a0) * HqStickerKit.W_INSET, a1 - (a1 - a0) * HqStickerKit.W_INSET, mid_deg(ri.x, ri.y),
		span * (1.0 - HqStickerKit.W_INSET), maxi(2, ceili(span / ARC_DEG)))


## The seam between cells `a` and `b` as a polyline round `c` at scale `k`: the shared arc of two overlapping segments, the radial gap
## of two neighbours in a ring, or the circle between the core and ring 0. Empty when they do not touch.
static func seam(c: Vector2, k: float, a: int, b: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var lo: int = mini(a, b)
	var hi: int = maxi(a, b)
	if lo == TalentWheel.CORE:
		var rr: float = (CORE_R + RING_R0[0]) * 0.5 * k
		var m0: float = mid_deg(0, ring_idx(hi).y)
		var h0: float = (pitch(0) - GAP_DEG) * 0.5
		for i in SEAM_STEPS + 1:
			pts.append(HqStickerKit.polar(c, rr, m0 - h0 + 2.0 * h0 * float(i) / float(SEAM_STEPS)))
		return pts
	var ra: Vector2i = ring_idx(lo)
	var rb: Vector2i = ring_idx(hi)
	if ra.x == rb.x:
		var ma: float = mid_deg(ra.x, ra.y)
		var d: float = fposmod(mid_deg(rb.x, rb.y) - ma + 180.0, 360.0) - 180.0
		var deg: float = ma + d * 0.5
		pts.append(HqStickerKit.polar(c, RING_R0[ra.x] * k, deg))
		pts.append(HqStickerKit.polar(c, RING_R1[ra.x] * k, deg))
		return pts
	if rb.x != ra.x + 1:
		return pts
	var arc: Array[float] = shared_arc(rb.x, rb.y, ra.y)
	if arc.is_empty():
		return pts
	var r: float = (RING_R0[rb.x] + RING_R1[ra.x]) * 0.5 * k
	var a0: float = arc[0] + GAP_DEG * 0.5
	var a1: float = arc[1] - GAP_DEG * 0.5
	for i in SEAM_STEPS + 1:
		pts.append(HqStickerKit.polar(c, r, lerpf(a0, a1, float(i) / float(SEAM_STEPS))))
	return pts


## The gap kept between a sticker's icon and its tag (px), the room kept inside the sticker's edge and the tallest a tag may be
## (shares of the sticker's depth).
const TAG_GAP := 4.0
const TAG_EDGE := 0.1
const TAG_H_MAX := 0.62


## The side of the pictogram square a sticker on ring `ring` wears (the kit's rule: W_ICON of the short side of the wedge), px at scale `k`.
static func icon_size(ring: int, k: float, w2: bool = false) -> float:
	var a0: float = r0(ring, w2) * k
	var a1: float = r1(ring, w2) * k
	var s: float = minf(a1 - a0, (a0 + a1) * 0.5 * deg_to_rad(pitch(ring) - GAP_DEG))
	return s * HqStickerKit.W_ICON


## Where a tag of `w` x `h` px lies on a sticker of ring `ring` at scale `k`: BESIDE the icon on the segment's mid radius, turned
## `off_deg` clockwise from the mid-angle, and whether it fits inside the sticker's edge ({off_deg: float, ok: bool}).
static func tag_slot(ring: int, k: float, w: float, h: float, w2: bool = false) -> Dictionary:
	var a0: float = r0(ring, w2) * k
	var a1: float = r1(ring, w2) * k
	var rmid: float = (a0 + a1) * 0.5
	var depth: float = a1 - a0
	var dist: float = icon_size(ring, k, w2) * 0.5 + TAG_GAP + w * 0.5
	var off: float = rad_to_deg(dist / rmid)
	var reach: float = off + rad_to_deg(w * 0.5 / rmid)
	var room: float = (pitch(ring) - GAP_DEG) * (1.0 - HqStickerKit.W_INSET) * 0.5 - rad_to_deg(depth * TAG_EDGE / rmid)
	return {"off_deg": off, "ok": reach <= room and h <= depth * TAG_H_MAX}
