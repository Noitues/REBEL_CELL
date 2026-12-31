class_name HqBoard
extends RefCounted
## HQ B9a2 (A-202: a visual made outside Godot is reproduced by its own generator, not by eye): the B8b panel board,
## ported from the concept's generator (critic alts/hq_cyber/src/b8_parts.py.txt `_board`, used as is by alt_b9a2.py).
## A grid-routed circuit board inside a panel's box: from a random free cell a trace runs 2..9 cells straight, turns 90
## degrees through one 45-degree cell, for 1..3 legs (never through a taken cell); traces under 3 cells are dropped; each
## ends in a hollow pad (60 %) or a solder via, and starts on a small dot. The same steps as the concept's, in the same
## order, at the panel's real runtime size; the draws come from an RngStreams on-demand stream seeded by the panel's id
## and the concept's per-panel seed (B8_SEED), so the same panel draws the same board every time. Pure: no Node, no
## state. The numbers are the concept's, at its 1920-px frame, scaled to the 1280 stage by KIT_SCALE.

## The concept's frame is 1920 px wide; the stage is laid out at 1280.
const KIT_SCALE := 1280.0 / 1920.0
## The concept's grid (px), its inset inside the box (px), the share of cells tried as a start.
const GRID := 11.0
const INSET := 10.0
const TRIES := 0.55
## A leg's count and length (cells) as the concept draws them: `choice((1, 2, 2, 3))`, `randint(2, 9)`; the share of
## traces that end in a pad.
const LEGS: Array[int] = [1, 2, 2, 3]
const RUN_MIN := 2
const RUN_MAX := 9
const PAD_SHARE := 0.6
const MIN_CELLS := 3
## The concept's per-panel seeds (b8_parts B8_SEED), by HQ panel name.
const SEEDS := {"BUILD": 81, "BUILD_R": 81, "CREW": 82, "NEXTRAID": 83, "ORDER": 84, "SERVICES": 85, "WORKSHOP": 86,
	"REPAIR": 87}
## The on-demand stream's name (never saved, never advancing another stream).
const STREAM := &"hq_board"

const _D4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The board's traces inside `box` for panel `panel_id`: [[points (PackedVector2Array, the corners only), padded]].
static func paths(box: Rect2, panel_id: String) -> Array:
	var rng: RandomNumberGenerator = RngStreams.make_stream(int(SEEDS.get(panel_id, 0)), StringName("%s_%s" % [STREAM, panel_id]))
	var g: float = GRID * KIT_SCALE
	var inset: float = INSET * KIT_SCALE
	var nx: int = int((box.size.x - 2.0 * inset) / g)
	var ny: int = int((box.size.y - 2.0 * inset) / g)
	var out: Array = []
	if nx <= 0 or ny <= 0:
		return out
	var occ: Dictionary = {}
	for _t in int(nx * ny * TRIES):
		var c := Vector2i(rng.randi_range(0, nx - 1), rng.randi_range(0, ny - 1))
		if not _free(c, nx, ny, occ):
			continue
		var d: Vector2i = _D4[rng.randi_range(0, _D4.size() - 1)]
		var cells: Array[Vector2i] = [c]
		var taken: Dictionary = {c: true}
		for _leg in LEGS[rng.randi_range(0, LEGS.size() - 1)]:
			for _s in rng.randi_range(RUN_MIN, RUN_MAX):
				var nc: Vector2i = cells[cells.size() - 1] + d
				if not _free(nc, nx, ny, occ) or taken.has(nc):
					break
				cells.append(nc)
				taken[nc] = true
			# turn 90 degrees through one 45-degree cell
			var p := Vector2i(d.y, d.x) if rng.randf() < 0.5 else Vector2i(-d.y, -d.x)
			var tc: Vector2i = cells[cells.size() - 1] + d + p
			if not _free(tc, nx, ny, occ) or taken.has(tc):
				break
			cells.append(tc)
			taken[tc] = true
			d = p
		if cells.size() < MIN_CELLS:
			continue
		for k in taken:
			occ[k] = true
		var pts := PackedVector2Array()
		for cc in cells:
			pts.append(box.position + Vector2(inset + (float(cc.x) + 0.5) * g, inset + (float(cc.y) + 0.5) * g))
		out.append([_corners(pts), rng.randf() < PAD_SHARE])
	return out


static func _free(c: Vector2i, nx: int, ny: int, occ: Dictionary) -> bool:
	return c.x >= 0 and c.x < nx and c.y >= 0 and c.y < ny and not occ.has(c)


## The run's corners only (the concept's `simp`: a point is kept where the run turns).
static func _corners(pts: PackedVector2Array) -> PackedVector2Array:
	var simp := PackedVector2Array([pts[0]])
	for k in range(1, pts.size() - 1):
		var a: Vector2 = simp[simp.size() - 1]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[k + 1]
		if absf((b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)) > 1e-6:
			simp.append(b)
	simp.append(pts[pts.size() - 1])
	return simp
