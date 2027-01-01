class_name CityOpenLotKit
extends RefCounted
## PG6 (designer 2026-11-19: "the city is supposed to be dense ... ok with a few of them which we can make parking lots or parks or
## fountains or monuments"): the placeholder dressing of the few open lots the builder leaves (CityA2Builder lots_for "open_lots":
## lot -> type). A park lot is K_PARK and CityParkKit lays it; this kit draws the other three from low-poly boxes and prisms in the
## city's own colours (CityConfig): a PARKING lot (asphalt, bay stripes, a pay kiosk), a PLAZA with a fountain (paving, a round basin,
## water, a centre column) and a MONUMENT (paving, a plinth, an obelisk). No people, no figures (A-213): every piece is an object form.
## Art replaces the pieces (PG6 dressing list in DECISIONS). Pure: no RNG, the lot's type comes from the builder's seeded draw.

## The prop ids this kit draws (A-213 guard: test_co2_cohesion keeps them object forms, never a figure).
const PROP_IDS: Array[StringName] = [&"parking_slab", &"parking_stripe", &"parking_kiosk", &"plaza_paving", &"fountain_basin",
	&"fountain_water", &"fountain_column", &"monument_paving", &"monument_plinth", &"monument_obelisk"]
## Placeholder sizes, in lots (heights too: x cfg.lot_bu): the paving inset from the lot edge, its lift over the ground.
const INSET := 0.06
const LIFT := 0.002
const SLAB_H := 0.003
## Parking: bays per row, the two rows' offset from the lot centre, the stripe width / length, the kiosk side / height.
const BAYS := 6
const ROW_OFF := 0.2
const STRIPE_W := 0.012
const STRIPE_L := 0.22
const KIOSK := 0.07
const KIOSK_H := 0.05
## Plaza: the basin radius / wall height, the water's drop under the wall top, the column radius / height.
const BASIN_R := 0.2
const BASIN_H := 0.025
const WATER_DROP := 0.008
const COLUMN_R := 0.035
const COLUMN_H := 0.09
const RING_SIDES := 12
## Monument: the plinth half side and height, the obelisk's base half side, its height and its top's share of the base.
const PLINTH := 0.14
const PLINTH_H := 0.04
const OBELISK := 0.05
const OBELISK_H := 0.45
const OBELISK_TOP := 0.55


## S8U: the margin (lots) an underground entrance keeps from its lot's edge.
const EDGE_MARGIN := 0.02


## S8U: the footprints the props of an open lot of type `t` cover, in lots from the lot centre (conservative: a parking lot's two
## stripe rows and its kiosk, a plaza's basin, a monument's plinth), so an underground entrance can keep clear of them.
static func prop_rects(t: StringName) -> Array[Rect2]:
	var out: Array[Rect2] = []
	match t:
		&"parking":
			var xe := 0.5 - INSET * 2.0 + STRIPE_W
			for row: float in [-ROW_OFF, ROW_OFF]:
				out.append(Rect2(-xe, row - STRIPE_L * 0.5, xe * 2.0, STRIPE_L))
			var kx := 0.5 - INSET * 2.0 - KIOSK
			out.append(Rect2(kx - KIOSK, -KIOSK, KIOSK * 2.0, KIOSK * 2.0))
		&"plaza":
			out.append(Rect2(-BASIN_R, -BASIN_R, BASIN_R * 2.0, BASIN_R * 2.0))
		&"monument":
			out.append(Rect2(-PLINTH, -PLINTH, PLINTH * 2.0, PLINTH * 2.0))
	return out


## The open lots of seed `city_seed` (lot -> type; {} without the A2 plan or with the stack off).
static func of(city_seed: int) -> Dictionary:
	var p := CityPlan.for_seed(city_seed)
	if p.a2 == null:
		return {}
	var lots := CityA2Builder.lots_for(p, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	return lots.get("open_lots", {})


## The props of the open lots `open` (lot -> type) on `terrain`, one mesh (null when nothing is drawn).
static func mesh(cfg: CityConfig, open: Dictionary, terrain: CityA2Terrain) -> ArrayMesh:
	if open.is_empty() or terrain == null:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var lots: Array = open.keys()
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	for l: Vector2i in lots:
		var t: StringName = open[l]
		var c := Vector2(l) + Vector2(0.5, 0.5)
		var u := cfg.lot_bu
		var g := terrain.height_at(c.x, c.y) + LIFT * u
		var s := SLAB_H * u
		match t:
			&"parking":
				_box(st, cfg, c, Vector2.ONE * (0.5 - INSET), g, s, cfg.street)
				for row: float in [-ROW_OFF, ROW_OFF]:
					for b in BAYS + 1:
						var x := lerpf(-0.5 + INSET * 2.0, 0.5 - INSET * 2.0, float(b) / float(BAYS))
						_box(st, cfg, c + Vector2(x, row), Vector2(STRIPE_W, STRIPE_L * 0.5), g + s, s * 0.5, cfg.traffic_lane_neutral)
				_box(st, cfg, c + Vector2(0.5 - INSET * 2.0 - KIOSK, 0.0), Vector2.ONE * KIOSK, g + s, KIOSK_H * u, cfg.ground)
			&"plaza":
				_box(st, cfg, c, Vector2.ONE * (0.5 - INSET), g, s, cfg.plaza)
				_ring(st, cfg, c, BASIN_R, g + s, BASIN_H * u, cfg.apron_quay_color)
				_ring(st, cfg, c, BASIN_R * 0.85, g + s, (BASIN_H - WATER_DROP) * u, cfg.park_pond_color)
				_ring(st, cfg, c, COLUMN_R, g + s, COLUMN_H * u, cfg.apron_quay_color)
			&"monument":
				_box(st, cfg, c, Vector2.ONE * (0.5 - INSET), g, s, cfg.plaza)
				_box(st, cfg, c, Vector2.ONE * PLINTH, g + s, PLINTH_H * u, cfg.apron_quay_color)
				_prism(st, cfg, c, OBELISK, OBELISK * OBELISK_TOP, g + s + PLINTH_H * u, OBELISK_H * u, cfg.plaza)
			_:
				continue
		n += 1
	if n == 0:
		return null
	st.generate_normals()
	return st.commit()


## A box over lot point `c` (half sizes `half`, lots) from height `y0` (BU) up `h`.
static func _box(st: SurfaceTool, cfg: CityConfig, c: Vector2, half: Vector2, y0: float, h: float, col: Color) -> void:
	_prism(st, cfg, c, half.x, half.x, y0, h, col, half.y / maxf(half.x, 1e-6))


## A square frustum over lot point `c`: base half side `r0`, top `r1` (lots, x `aspect` along y), from `y0` up `h` (BU).
static func _prism(st: SurfaceTool, cfg: CityConfig, c: Vector2, r0: float, r1: float, y0: float, h: float, col: Color, aspect: float = 1.0) -> void:
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	for k in 4:
		var d := Vector2([-1.0, 1.0, 1.0, -1.0][k], [-1.0, -1.0, 1.0, 1.0][k])
		lo.append(CityIsoCamera.lot_to_world(cfg, c + Vector2(d.x * r0, d.y * r0 * aspect), y0))
		hi.append(CityIsoCamera.lot_to_world(cfg, c + Vector2(d.x * r1, d.y * r1 * aspect), y0 + h))
	_faces(st, lo, hi, col)


## A low round drum over lot point `c` (radius `r`, lots) from `y0` up `h` (BU), RING_SIDES sides.
static func _ring(st: SurfaceTool, cfg: CityConfig, c: Vector2, r: float, y0: float, h: float, col: Color) -> void:
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	for k in RING_SIDES:
		var a := TAU * float(k) / float(RING_SIDES)
		var p := c + Vector2(cos(a), sin(a)) * r
		lo.append(CityIsoCamera.lot_to_world(cfg, p, y0))
		hi.append(CityIsoCamera.lot_to_world(cfg, p, y0 + h))
	_faces(st, lo, hi, col)


## The side walls and the top of a ring of corners `lo` (bottom) / `hi` (top).
static func _faces(st: SurfaceTool, lo: Array[Vector3], hi: Array[Vector3], col: Color) -> void:
	var n := lo.size()
	col.a = CityParkKit.TREE_TAG_ALPHA  # the ground shader's not-street class tag (as the park kit's trees)
	st.set_color(col)
	for k in n:
		var k1 := (k + 1) % n
		for v: Vector3 in [lo[k], hi[k1], hi[k], lo[k], lo[k1], hi[k1]]:
			st.add_vertex(v)
	var ctr := Vector3.ZERO
	for v in hi:
		ctr += v
	ctr /= float(n)
	for k in n:
		for v: Vector3 in [ctr, hi[k], hi[(k + 1) % n]]:
			st.add_vertex(v)
