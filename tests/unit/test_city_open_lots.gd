extends GutTest
## PG6 (designer 2026-11-19, "the city is supposed to be dense ... ok with a few of them which we can make parking lots or parks or
## fountains or monuments"): the stack fills the lots the raster left open by chance (bare block ground takes parcels, every other
## open block lot past the share takes a whole-lot building) and dresses the few it leaves
## open with one seeded type each. Checks: the share, the types, no open lot on a Site / HQ / Solace lot, no open ground left
## undressed, the replay (a rebuild from scratch gives the same lots), and the config.

const SEED := 1

var _lots: Dictionary = {}
var _plan: CityPlan


func before_all() -> void:
	CityA2Builder.forget()
	_plan = CityPlan.for_seed(SEED)
	_lots = CityA2Builder.lots_for(_plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)


func _k(l: Vector2i) -> int:
	var R: Rect2i = _lots["rect"]
	return (l.y - R.position.y) * R.size.x + (l.x - R.position.x)


func test_config_ships_on_at_the_plate_share() -> void:
	var z: CityZonesConfigData = load(CityZonesConfigData.CONFIG_PATH)
	assert_eq(z.validate(), PackedStringArray(), "city_zones.tres is valid")
	assert_true(z.open_fill, "the fill ships on")
	assert_lte(z.open_lot_share, CityZonesConfigData.OPEN_SHARE_MAX, "a few: at most the cap")
	assert_false(CityZonesConfigData.new().open_fill, "the schema default is off (the previous layer bit for bit)")


func test_open_lots_are_few_typed_and_off_the_ruled_lots() -> void:
	var open: Dictionary = _lots["open_lots"]
	var kind: PackedByteArray = _lots["kind"]
	assert_gt(open.size(), 0, "a few open lots stay")
	var land := 0
	for kd in kind:
		if kd == CityA2Builder.K_GROUND or kd == CityA2Builder.K_BUILDING:
			land += 1
	assert_lte(open.size(), int(ceil(CityZonesConfigData.OPEN_SHARE_MAX * land)), "open lots %d within the cap of %d ground lots" % [open.size(), land])
	var front: Dictionary = _lots["front"]
	var types := {}
	for l: Vector2i in open:
		var t: StringName = open[l]
		types[t] = true
		assert_true(CityZonesConfigData.OPEN_TYPES.has(t), "%s: a known type" % l)
		assert_false(_plan.a2_sites.has(l), "%s: no Site lot" % l)
		assert_ne(_plan.a2.territory(l.x, l.y), CitySolaceDistrict.TERR, "%s: not the Solace district" % l)
		assert_ne(kind[_k(l)], CityA2Builder.K_PLAZA, "%s: no HQ lot" % l)
		assert_ne(kind[_k(l)], CityA2Builder.K_BUILDING, "%s: no building homed there" % l)
		# S8U (designer 2026-11-18) overturned "no lot record": a parking / plaza lot may hold an underground seat (its entrance), never a
		# surface building: the record, when there is one, is the underground kind.
		if front.has(_k(l)):
			assert_true((_lots["cells"][int(front[_k(l)])] as Dictionary).has("underground"), "%s: a lot record is only an underground seat" % l)
		if t == &"park":
			assert_eq(kind[_k(l)], CityA2Builder.K_PARK, "%s: a park lot is K_PARK (the park kit lays it)" % l)
	assert_eq(types.size(), CityZonesConfigData.OPEN_TYPES.size(), "every type is drawn somewhere in the city")


func test_no_block_ground_is_left_undressed() -> void:
	var cs := CityA2Builder.pg_streets_if_built(_plan)
	assert_not_null(cs, "the stack built its streets")
	var kind: PackedByteArray = _lots["kind"]
	var front: Dictionary = _lots["front"]
	var open: Dictionary = _lots["open_lots"]
	var R: Rect2i = _lots["rect"]
	var bare := 0
	for k in kind.size():
		var l := Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
		if kind[k] != CityA2Builder.K_GROUND or front.has(k) or open.has(l) or _plan.a2_sites.has(l):
			continue
		if _plan.a2.territory(l.x, l.y) == CitySolaceDistrict.TERR or not cs.block_cell(l.x, l.y) \
				or _plan.terrain.outside_ring(l.x + 0.5, l.y + 0.5) > 0.0:
			continue
		if _covered(l):
			continue
		bare += 1
	assert_eq(bare, 0, "every block-ground lot holds a building or is a dressed open lot")


## A base footprint over the lot centre (a building homed on a neighbour lot).
func _covered(l: Vector2i) -> bool:
	var c := Vector2(l) + Vector2(0.5, 0.5)
	for rec: Dictionary in _lots["cells"]:
		for e: Dictionary in rec["extrusions"]:
			if float(e["z0"]) > 0.0:
				continue
			var base: PackedVector2Array = e["base"]
			if base.size() < 3:
				continue
			var lo := base[0]
			var hi := base[0]
			for p in base:
				lo = lo.min(p)
				hi = hi.max(p)
			if c.x >= lo.x and c.x <= hi.x and c.y >= lo.y and c.y <= hi.y and Geometry2D.is_point_in_polygon(c, base):
				return true
	return false


func test_a_rebuild_replays_the_same_lots() -> void:
	var open_a: Dictionary = (_lots["open_lots"] as Dictionary).duplicate()
	var kind_a: PackedByteArray = (_lots["kind"] as PackedByteArray).duplicate()
	var n_a: int = (_lots["cells"] as Array).size()
	CityA2Builder.forget()
	var again := CityA2Builder.lots_for(_plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	assert_eq(again["open_lots"], open_a, "the same open lots and types")
	assert_eq(again["kind"], kind_a, "the same lot kinds")
	assert_eq((again["cells"] as Array).size(), n_a, "the same lot records")
	_lots = again
