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
