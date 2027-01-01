extends RefCounted
## PTT1b: the talent wheel's geometry, pure numbers. A core (the ultimate talent slot) and rings of segments going outward. Each ring's
## segments are evenly spaced and the ring is turned half a step against the ring inside it, so every segment of rings 2 and up
## straddles the seam between two inner segments (a brickwork). Angles are compass degrees (0 = up, clockwise).

## Segments per ring (inner first) and each ring's turn in degrees. Equal counts and half-step turns are what make "exactly 2 inner
## segments" true; the designer's reference (4 / 8 / 8) cannot satisfy it (an outer ring with more segments has some that sit inside
## one inner segment), so the counts live here to be changed.
const COUNTS: Array[int] = [3, 3, 3]
const OFFSETS: Array[float] = [0.0, 60.0, 0.0]
## The core's radius and each ring's inner and outer radius (px at the wheel's reference size 250 = the outer edge).
const CORE_R := 46.0
const RING_R0: Array[float] = [54.0, 122.0, 190.0]
const RING_R1: Array[float] = [116.0, 184.0, 250.0]
## The dark gap between neighbouring segments (degrees).
const GAP_DEG := 6.0
## Overlaps closer than this (degrees) are not overlaps (two segments that only touch).
const EPS := 0.01


## The angular pitch of ring `ring` (degrees).
static func pitch(ring: int) -> float:
	return 360.0 / float(COUNTS[ring])


## The compass angle of the middle of segment `idx` of ring `ring`. Segments are centred on offset + pitch * idx + pitch / 2.
static func mid_deg(ring: int, idx: int) -> float:
	return fposmod(OFFSETS[ring] + pitch(ring) * (float(idx) + 0.5), 360.0)


## The inner segments segment (`ring`, `idx`) overlaps (their nominal spans, gaps ignored): indices into ring `ring - 1`.
## Ring 0 has no inner ring (it sits on the core): empty.
static func overlaps(ring: int, idx: int) -> Array[int]:
	var out: Array[int] = []
	if ring <= 0:
		return out
	var half: float = (pitch(ring) + pitch(ring - 1)) * 0.5
	for j in COUNTS[ring - 1]:
		var d: float = absf(fposmod(mid_deg(ring, idx) - mid_deg(ring - 1, j) + 180.0, 360.0) - 180.0)
		if d < half - EPS:
			out.append(j)
	return out


## The angular overlap of the two segments as [from, to] compass degrees (from < to, may exceed 360), or [] when they do not overlap.
static func shared_arc(ring: int, idx: int, inner_idx: int) -> Array[float]:
	var m: float = mid_deg(ring, idx)
	var mi: float = mid_deg(ring - 1, inner_idx)
	var d: float = fposmod(mi - m + 180.0, 360.0) - 180.0  # the inner middle, seen from this segment's middle
	var lo: float = maxf(-pitch(ring) * 0.5, d - pitch(ring - 1) * 0.5)
	var hi: float = minf(pitch(ring) * 0.5, d + pitch(ring - 1) * 0.5)
	if hi - lo <= EPS:
		return []
	return [m + lo, m + hi]


## The reference scale of the sketch's wheel (px per unit of the radii above) and the gap kept between the icon and its tag (px).
const REF_K := 0.93
const TAG_GAP := 4.0
## Room kept inside a sticker's edge (share of its depth) and the tallest a tag may be (share of its depth).
const TAG_EDGE := 0.1
const TAG_H_MAX := 0.62


## The side of the pictogram square a sticker on ring `ring` wears (the kit's rule: W_ICON of the short side of the wedge), px at scale `k`.
static func icon_size(ring: int, k: float) -> float:
	var r0: float = RING_R0[ring] * k
	var r1: float = RING_R1[ring] * k
	var s: float = minf(r1 - r0, (r0 + r1) * 0.5 * deg_to_rad(pitch(ring) - GAP_DEG))
	return s * HqStickerKit.W_ICON


## Where a tag of `w` x `h` px lies on a sticker of ring `ring` at scale `k`: BESIDE the icon, on the segment's mid radius, turned
## `off_deg` clockwise from the mid-angle (it never covers the icon), and whether it fits inside the sticker's edge.
## {off_deg: float, ok: bool}.
static func tag_slot(ring: int, k: float, w: float, h: float) -> Dictionary:
	var r0: float = RING_R0[ring] * k
	var r1: float = RING_R1[ring] * k
	var rmid: float = (r0 + r1) * 0.5
	var depth: float = r1 - r0
	var dist: float = icon_size(ring, k) * 0.5 + TAG_GAP + w * 0.5
	var off: float = rad_to_deg(dist / rmid)
	var reach: float = off + rad_to_deg(w * 0.5 / rmid)
	var room: float = (pitch(ring) - GAP_DEG) * (1.0 - HqStickerKit.W_INSET) * 0.5 - rad_to_deg(depth * TAG_EDGE / rmid)
	return {"off_deg": off, "ok": reach <= room and h <= depth * TAG_H_MAX}
