class_name BRaidStage
extends RefCounted
## Raid screen stage (S8c, pure maths, presentation only): lays a raid grid on the 3D city at raid zoom. Each raid
## cell covers CELL_LOTS x CELL_LOTS city lots round the config's raid view target (CityConfig.views["raid"]); the
## iso camera is fitted to the grid inside the board's rect and clamped to the raid zoom range (raid_fit_min / max).
## The board draws every cell at its projected corners; art's raid look replaces the placeholder marks, not this.

## City lots per raid cell side at least (a raid cell is a street block's frontage at raid zoom); a small grid grows
## its cells until it fills FILL of the closest raid zoom's frame (raid_fit_min), so the board is never a postage stamp.
const CELL_LOTS: float = 2.0
const FILL: float = 0.85
## The view whose target the raid is centered on (CityConfig.views).
const VIEW := "raid"


## The lot point of the center of grid cell (x, y) (grid centered on the raid view's target).
static func cell_lot(cfg: CityConfig, g: RaidGrid, x: float, y: float) -> Vector2:
	var v: Array = cfg.views[VIEW]
	var o := Vector2(float(v[0]), float(v[1]))
	return o + Vector2(x - (g.w - 1) * 0.5, y - (g.h - 1) * 0.5) * cell_lots(cfg, g)


## Lots per cell side of grid `g`: CELL_LOTS, or more for a grid too small to fill the closest raid frame (the iso
## view shows a square grid's width + height along its diagonal).
static func cell_lots(cfg: CityConfig, g: RaidGrid) -> float:
	return maxf(CELL_LOTS, cfg.raid_fit_min * FILL / (cfg.lot_bu * float(g.w + g.h) * sqrt(0.5)))


## The camera that frames grid `g` in a view of `size` px (raid zoom, clamped to the config's raid range).
static func camera(cfg: CityConfig, g: RaidGrid, size: Vector2) -> CityIsoCamera:
	var cam := CityIsoCamera.for_view(cfg, VIEW, size)
	var pts: Array[Vector3] = []
	for c in [Vector2(-0.5, -0.5), Vector2(g.w - 0.5, -0.5), Vector2(-0.5, g.h - 0.5), Vector2(g.w - 0.5, g.h - 0.5)]:
		pts.append(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, c.x, c.y)))
	cam.target = (pts[0] + pts[3]) * 0.5
	cam.fit(pts, cfg.raid_fit_margin, cfg.raid_fit_min, cfg.raid_fit_max)
	return cam


## Screen centers of every cell (index = cell id) under `cam`.
static func centers(cfg: CityConfig, g: RaidGrid, cam: CityIsoCamera) -> PackedVector2Array:
	var out := PackedVector2Array()
	for cl in g.cells:
		out.append(cam.project(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, cl.x, cl.y))))
	return out


## Screen corners of every cell (4 points each, index = cell id) under `cam`.
static func polys(cfg: CityConfig, g: RaidGrid, cam: CityIsoCamera) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for cl in g.cells:
		var p := PackedVector2Array()
		for d in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			p.append(cam.project(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, cl.x + d.x, cl.y + d.y))))
		out.append(p)
	return out


## The cell under screen point `p` (-1 = none).
static func cell_at(polys_: Array[PackedVector2Array], p: Vector2) -> int:
	for i in polys_.size():
		if Geometry2D.is_point_in_polygon(p, polys_[i]):
			return i
	return -1
