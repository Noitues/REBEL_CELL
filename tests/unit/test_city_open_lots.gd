extends GutTest
## PG6 (designer 2026-11-19, "the city is supposed to be dense ... ok with a few of them which we can make parking lots or parks or
## fountains or monuments"): the stack fills the lots the raster left open by chance (bare block ground takes parcels, every other
## open block lot past the share takes a whole-lot building) and dresses the few it leaves
## open with one seeded type each. COV2 (designer 2026-11-23, coverage-first metropolis): none stays open now. Checks: the share, the types, no open lot on a Site / HQ / Solace lot, no open ground left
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


## COV2 (designer 2026-11-23, "drop all city parks (not Solace HQ park), monuments, etc, and fill all with city ... Its a
## metropolis"; city_zones open_lot_share 0): no open lot stays. Was "a few open lots stay, typed" (PG6, 2026-11-19).
func test_no_open_lot_stays_and_no_park_outside_solace() -> void:
	var open: Dictionary = _lots["open_lots"]
	var kind: PackedByteArray = _lots["kind"]
	assert_eq(open.size(), 0, "no open lot stays (open_lot_share 0): %s" % [open.keys().slice(0, 6)])
	var R: Rect2i = _lots["rect"]
	var parks := 0
	for k in kind.size():
		var l := Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
		if kind[k] == CityA2Builder.K_PARK and _plan.a2.territory(l.x, l.y) != CitySolaceDistrict.TERR 				and _plan.terrain.outside_ring(l.x + 0.5, l.y + 0.5) <= 0.0:
			parks += 1
	assert_eq(parks, 0, "no park lot inside the ring outside the Solace park")


## COV2 (designer 2026-11-23 coverage-first city): every block-ground lot inside the ring is built or names a ruled carve
## (CityA2Coverage). Was "holds a building over its centre or is a dressed open lot": with the corridors clipping parcels by their own
## footprint a deck's ground lot keeps buildings beside the deck, not over the lot centre, and is carved as DECK where none fits.
func test_no_block_ground_is_left_undressed() -> void:
	var cs := CityA2Builder.pg_streets_if_built(_plan)
	assert_not_null(cs, "the stack built its streets")
	var kind: PackedByteArray = _lots["kind"]
	var front: Dictionary = _lots["front"]
	var R: Rect2i = _lots["rect"]
	var reasons: Dictionary = CityA2Coverage.tally(_lots, _plan, NeonCity.HQ_LOTS)["reasons"]
	var bare: Array[Vector2i] = []
	for k in kind.size():
		var l := Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
		if kind[k] != CityA2Builder.K_GROUND or front.has(k) or not cs.block_cell(l.x, l.y):
			continue
		if reasons.get(l, CityA2Coverage.BUILT) == CityA2Coverage.UNEXPLAINED:
			bare.append(l)
	assert_eq(bare.size(), 0, "every block-ground lot is built or carved: %s" % [bare.slice(0, 6)])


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
