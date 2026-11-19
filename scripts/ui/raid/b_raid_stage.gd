class_name BRaidStage
extends RefCounted
## Raid screen stage (S8c, pure maths, presentation only): lays a raid grid on the 3D city at raid zoom. Each raid
## cell covers `raid_cell_lots_min` x `raid_cell_lots_min` city lots round the raid's origin lot; the iso camera is fitted to the grid inside
## the board's rect and clamped to the raid zoom range (raid_fit_min / max). S8d: the origin is the raided place on
## the city (`target_lot`): the campaign's street grid (the rules' [col, row] stations: our HQ at col 0, the Corp HQ
## at col TIERS + 1) laid from our HQ's lot to the Corp HQ's lot on the city plan, the raid on the last station of
## its route (the site raided, or our HQ for a road raid). The board draws every cell at its projected corners; art's
## raid look replaces the placeholder marks, not this.

## City lots per raid cell side at least (`BCityConfigData.raid_cell_lots_min`; a raid cell is one lot, RC1); a small grid grows
## its cells until it fills FILL of the closest raid zoom's frame (raid_fit_min), so the board is never a postage stamp.
const FILL: float = 0.85
## The raid zoom view (CityConfig.views): its zoom frames the grid; its target is the origin when the campaign's
## city has no lot for the raided place.
const VIEW := "raid"
## Lots between two avenues (rows) of the campaign's street grid laid on the city (across the HQ-to-HQ axis).
const ROW_LOTS: float = 12.0


## The raid view's own target lot (the fallback origin).
static func view_lot(cfg: CityConfig) -> Vector2:
	var v: Array = cfg.views[VIEW]
	return Vector2(float(v[0]), float(v[1]))


## The city lot of campaign station (col, row): on the line from our HQ's lot (`home`, col 0, row `our_row`) to the
## Corp HQ's lot (`corp`, col `cols`, the middle row of `n_ch`), avenues ROW_LOTS apart across it.
static func station_lot(home: Vector2, corp: Vector2, cols: int, n_ch: int, our_row: int, col: float, row: float) -> Vector2:
	var f: float = col / float(maxi(1, cols))
	var ax: Vector2 = corp - home
	var across: Vector2 = ax.orthogonal().normalized() if ax.length() > 0.0 else Vector2.DOWN
	var mid: float = lerpf(float(our_row), float(n_ch / 2), f)
	return home.lerp(corp, f) + across * (row - mid) * ROW_LOTS


## Lots the land search steps out from a station that stands in the water (rings, nearest first).
const LAND_SEARCH_LOTS: int = 60


## The raided place of campaign state `c` on the city of `plan` (lots) for raid grid `g`: the last station of the
## raid's route (the target site, or our HQ at the end of a road raid), moved to the nearest point whose whole grid
## stands on land inside the city (`on_land`). The view target when the route, our HQ or the corp is not on the plan.
static func target_lot(cfg: CityConfig, plan: CityPlan, c: BCampaignState, g: RaidGrid) -> Vector2:
	if g.city.has("origin"):
		# RC1 city mode: the grid's center on the lots the rules cut it from (no projection, no land search)
		var o: Array = g.city["origin"]
		var cl: float = float(g.city["cell_lots"])
		return Vector2(float(o[0]) + g.w * cl * 0.5, float(o[1]) + g.h * cl * 0.5)
	var rt: Variant = c.rctx.get("route")
	if plan == null or not rt is Dictionary or ((rt as Dictionary).get("path", []) as Array).is_empty():
		return view_lot(cfg)
	var corp_id := StringName(c.corp.to_lower())
	if not plan.has_territory(NeonCity.FIST_TERRITORY) or not plan.has_territory(corp_id):
		return view_lot(cfg)
	var half := Vector2.ONE * NeonCity.HQ_LOTS * 0.5
	var at: Array = ((rt as Dictionary)["path"] as Array)[-1]
	var lot: Vector2 = station_lot(plan.hq_of(NeonCity.FIST_TERRITORY) + half, plan.hq_of(corp_id) + half,
		BCampaignSession.TIERS + 1, c.n_ch, c.our_row, float(at[0]), float(at[1]))
	return on_land(cfg, plan, g, lot)


## The nearest lot point to `lot` (whole-lot steps, rings outward; the first found in ring order) where grid `g` laid
## round it has its corners, edge middles and center on land inside the plan's city rect; `lot` itself when none is
## within LAND_SEARCH_LOTS (or the plan has no coast).
static func on_land(cfg: CityConfig, plan: CityPlan, g: RaidGrid, lot: Vector2) -> Vector2:
	var hw: float = g.w * 0.5 * cell_lots(cfg, g)
	var hh: float = g.h * 0.5 * cell_lots(cfg, g)
	for r in LAND_SEARCH_LOTS + 1:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o: Vector2 = lot + Vector2(dx, dy)
				if _grid_on_land(plan, o, hw, hh):
					return o
	return lot


static func _grid_on_land(plan: CityPlan, o: Vector2, hw: float, hh: float) -> bool:
	for fy in [-1.0, 0.0, 1.0]:
		for fx in [-1.0, 0.0, 1.0]:
			var p: Vector2 = o + Vector2(fx * hw, fy * hh)
			if plan.rect.size != Vector2i.ZERO and not Rect2(plan.rect).has_point(p):
				return false
			if plan.is_water(floori(p.x), floori(p.y)):
				return false
	return true


## The lot point of the center of grid cell (x, y) (grid centered on `origin`, lots).
static func cell_lot(cfg: CityConfig, g: RaidGrid, x: float, y: float, origin: Vector2) -> Vector2:
	return origin + Vector2(x - (g.w - 1) * 0.5, y - (g.h - 1) * 0.5) * cell_lots(cfg, g)


## Lots per cell side of grid `g`: `raid_cell_lots_min`, or more for a grid too small to fill the closest raid frame (the iso
## view shows a square grid's width + height along its diagonal).
static func cell_lots(cfg: CityConfig, g: RaidGrid) -> float:
	if g.city.has("cell_lots"):
		return float(g.city["cell_lots"])  # RC1 city mode: the cut's own cells, on exactly its lots
	return maxf(float(BCityConfigData.shipped().raid_cell_lots_min), cfg.raid_fit_min * FILL / (cfg.lot_bu * float(g.w + g.h) * sqrt(0.5)))


## The camera that frames grid `g` laid round `origin` (lots) in a view of `size` px (raid zoom, clamped to the
## config's raid range).
## RC1b: `extra` (lots) are framed too (the briefing's whole raid route on the city).
static func camera(cfg: CityConfig, g: RaidGrid, size: Vector2, origin: Vector2, extra: PackedVector2Array = PackedVector2Array()) -> CityIsoCamera:
	var cam := CityIsoCamera.for_view(cfg, VIEW, size)
	var pts: Array[Vector3] = []
	for c in [Vector2(-0.5, -0.5), Vector2(g.w - 0.5, -0.5), Vector2(-0.5, g.h - 0.5), Vector2(g.w - 0.5, g.h - 0.5)]:
		pts.append(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, c.x, c.y, origin)))
	cam.target = (pts[0] + pts[3]) * 0.5
	for lp in extra:
		pts.append(CityIsoCamera.lot_to_world(cfg, lp))
	var hi: float = cfg.raid_fit_route_max if not extra.is_empty() else cfg.raid_fit_max
	cam.fit(pts, cfg.raid_fit_margin, cfg.raid_fit_min, hi)
	if not extra.is_empty():
		# critic r1 (raid 5): the route's safe margin, a share of the framed extent each side
		cam.ortho = clampf(cam.ortho * (1.0 + cfg.raid_fit_margin_share * 2.0), cfg.raid_fit_min, hi)
	return cam


## Critic r3 (judge raid_ig2, B5's plan framing): the camera that frames grid `g` laid round `origin` and the lots
## `extra` in a view of `size` px with `margin` BU and a `share` of the framed extent each side, its ortho clamped to
## `lo`..`hi` (the plan step's tighter frame; camera() keeps the config's route numbers for the other steps).
static func camera_fit(cfg: CityConfig, g: RaidGrid, size: Vector2, origin: Vector2, extra: PackedVector2Array,
		margin: float, share: float, lo: float, hi: float) -> CityIsoCamera:
	var cam := CityIsoCamera.for_view(cfg, VIEW, size)
	var pts: Array[Vector3] = []
	for c in [Vector2(-0.5, -0.5), Vector2(g.w - 0.5, -0.5), Vector2(-0.5, g.h - 0.5), Vector2(g.w - 0.5, g.h - 0.5)]:
		pts.append(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, c.x, c.y, origin)))
	cam.target = (pts[0] + pts[3]) * 0.5
	for lp in extra:
		pts.append(CityIsoCamera.lot_to_world(cfg, lp))
	cam.fit(pts, margin, lo, hi)
	cam.ortho = clampf(cam.ortho * (1.0 + share * 2.0), lo, hi)
	return cam


## Screen centers of every cell (index = cell id) under `cam`, the grid laid round `origin`.
static func centers(cfg: CityConfig, g: RaidGrid, cam: CityIsoCamera, origin: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for cl in g.cells:
		out.append(cam.project(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, cl.x, cl.y, origin))))
	return out


## Screen corners of every cell (4 points each, index = cell id) under `cam`, the grid laid round `origin`.
static func polys(cfg: CityConfig, g: RaidGrid, cam: CityIsoCamera, origin: Vector2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for cl in g.cells:
		var p := PackedVector2Array()
		for d in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			p.append(cam.project(CityIsoCamera.lot_to_world(cfg, cell_lot(cfg, g, cl.x + d.x, cl.y + d.y, origin))))
		out.append(p)
	return out


## The cell under screen point `p` (-1 = none).
static func cell_at(polys_: Array[PackedVector2Array], p: Vector2) -> int:
	for i in polys_.size():
		if Geometry2D.is_point_in_polygon(p, polys_[i]):
			return i
	return -1
