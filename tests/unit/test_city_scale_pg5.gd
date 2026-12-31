extends GutTest
## PG5 (designer ruling 2026-11-19, plate scale): the procgen stack builds its lot as a building plot (`stack_block_m`), so the
## city's lot (36.36 BU), the plan metres of the real-world rules and every camera stay where PG0 put them while the stack's streets,
## parcels and buildings come out at the approved plate's grain (PG5b: zoned_a2.json, 14640 buildings, about 3.4 per built lot
## at a median 0.13 lot2, standing about three times their width). The Rebel Cell district glTF stands at
## the city's lot like any other district.

## The plate's census (zoned_a2.json, the data behind city_a2_night; D:/rc_tmp/port_b/pg5b/plate_probe.py): buildings, median
## base footprint (lots squared).
const PLATE_N := 14640
const PLATE_FP50 := 0.131
## The built-cover floor (0.9x the lot city, about 0.12-0.13 of the land) sits above the plate's own cover (about 0.104), so at the
## plate's count the median footprint runs over the plate's (PG5b: 0.17, +30 %): the band's top is the floor's price, not the aim.
## COV2 (designer 2026-11-23, "Its a metropolis" + the round33 title plate look everywhere): the WIP's deeper parcels (fill courts for
## every land use, ring gap 0, depth_max_share 0.5) and the coverage-first fill put the median base footprint at about 2.5x the A2 plate's
## 0.131 lot2 (seed 1: 0.32). Ceiling 1.4 -> 3.0; the floor stays.
const FP50_OVER := 3.0

var _scale: CityScaleConfigData = null
var _gen: CampaignConfigData = null
var _saved: Array[bool] = []


func before_all() -> void:
	_scale = load(CityScaleConfigData.CONFIG_PATH)
	_gen = CityPlan.plan_config()
	_saved = [_gen.pg_heights_from_field, _gen.pg_streets_graph, _gen.pg_parcels]


func after_all() -> void:
	_gen.pg_heights_from_field = _saved[0]
	_gen.pg_streets_graph = _saved[1]
	_gen.pg_parcels = _saved[2]
	CityA2Builder.forget()


func test_the_stack_metre_derives_from_one_field() -> void:
	assert_eq(_scale.validate(), PackedStringArray())
	assert_gt(_scale.stack_block_m, 0.0, "the stack has its plot metre")
	assert_almost_eq(_scale.stack_m_per_lot(), _scale.stack_block_m, 1e-9)
	assert_almost_eq(_scale.stack_bu_per_m(), _scale.lot_bu() / _scale.stack_block_m, 1e-9, "a lot is lot_bu at the stack metre")
	assert_almost_eq(_scale.stack_k(), _scale.stack_block_m / _scale.block_m(), 1e-9)
	assert_almost_eq(_scale.stack_height_bu_per_m(), _scale.stack_bu_per_m() * _scale.stack_height_k, 1e-9, "heights: the plot metre x the plate's vertical scale")
	var flat := CityScaleConfigData.new()
	flat.stack_height_k = 0.0
	assert_false(flat.validate().is_empty(), "a flat (0) vertical scale is refused")
	assert_almost_eq(CityView3D.CONFIG.lot_bu, _scale.lot_bu(), 1e-6, "the city's lot (cameras, chunks, step spans) is PG0's")
	var bad := CityScaleConfigData.new()
	bad.stack_block_m = bad.block_m() * 2.0
	assert_false(bad.validate().is_empty(), "a stack plot wider than the block is refused")
	var none := CityScaleConfigData.new()
	assert_almost_eq(none.stack_m_per_lot(), none.block_m(), 1e-9, "0 = the PG0 block")


func test_the_stack_reads_its_metre_and_the_rules_keep_plan_metres() -> void:
	var plan := CityPlan.for_seed(1)
	var cs := CityA2Builder.pg_streets(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
	assert_almost_eq(cs.mpc, _scale.stack_m_per_lot(), 1e-6, "the street graph's cell is the stack plot")
	assert_almost_eq(cs.bu_per_m, _scale.stack_bu_per_m(), 1e-9)
	var d: CityDensityConfigData = load(CityDensityConfigData.CONFIG_PATH)
	assert_almost_eq(d.bu_per_m(), _scale.stack_height_bu_per_m(), 1e-9, "field heights are the stack's buildings' heights (PG5b: at the plate's vertical scale)")
	var z: CityZonesConfigData = load(CityZonesConfigData.CONFIG_PATH)
	assert_eq(z.plan_k(), _scale.plan_scale, "land use / HQ distance rules keep the plan metres")
	assert_almost_eq(cs.zones.raster.metres_per_lot * z.plan_k(), _scale.block_m(), 1e-3, "the zone map's metre per lot is the block")


## DENSE3 (designer 2026-11-20, "narrow the road band / rails / walls", buildings come up to the structures): the count ceiling over the plate 115 -> 120 %
## (seed 1 reads 17295 against the plate 14640; the DENSE2 head read about 16.4k). The floor (85 %) is unchanged. DESIGNER to confirm or to ask for a wider wall / rail clearance.
## DENSE5 (designer 2026-11-21, morning sheet 1: "Raise the ceiling to 200 percent. I want a dense city, no blank areas."): 120 -> 200.
const PLATE_N_OVER_PCT := 200


func test_the_stack_builds_at_plate_grain_on_every_seed() -> void:
	# The plate-scale gate in grain terms (PG5b): the plate's building count (14640) and median base footprint (0.131 lot2): the count
	# within 15 % and the footprint from 0.85x to FP50_OVER, deterministic per seed, and never fewer buildings than the lot city (stack off).
	for sd in [1, 7]:
		_set_stack(false)
		var off := _grain(sd)
		_set_stack(true)
		var on := _grain(sd)
		var on2 := _grain(sd)
		assert_eq(on, on2, "seed %d: the stack's grain is deterministic" % sd)
		assert_between(int(on["n"]), PLATE_N * 85 / 100, PLATE_N * PLATE_N_OVER_PCT / 100, "seed %d: buildings on %d (plate %d, off %d)" % [sd, on["n"], PLATE_N, off["n"]])
		assert_gt(int(on["n"]), int(off["n"]), "seed %d: the stack never thins the lot city" % sd)
		assert_between(float(on["p50"]), PLATE_FP50 * 0.85, PLATE_FP50 * FP50_OVER, "seed %d: median base footprint (lots squared)" % sd)


func test_the_cell_district_stands_at_the_city_lot() -> void:
	# The district glTF was built at the legacy 6 BU lot (manifest footprint 192 BU = 32 lots); placed through its slot it covers
	# 32 of today's lots (it read as a 5-lot spike cluster before PG5).
	var cfg := CityView3D.CONFIG
	var basis := CityView3D.cell_district_basis(cfg)
	assert_almost_eq(basis.get_scale().x, _scale.retune_k(), 1e-6, "scaled by the lot ratio")
	var scene := load("res://assets/city/landmarks/rebel_cell/rebel_cell_district.glb") as PackedScene
	assert_not_null(scene)
	var node := scene.instantiate() as Node3D
	node.transform = Transform3D(basis, Vector3.ZERO)
	var box: Rect2 = CityView3D._ground_box(node)
	var lots := box.size.x / cfg.lot_bu
	assert_between(lots, 30.0, 34.0, "the district spans its 32 legacy lots at the city's lot (%.1f)" % lots)
	var src := FileAccess.get_file_as_string("res://scripts/city3d/city_view_3d.gd")
	assert_true(src.contains("cell_district_slot(centre)"), "the Cell's district is placed through its slot")
	node.free()


func _set_stack(on: bool) -> void:
	_gen.pg_heights_from_field = on
	_gen.pg_streets_graph = on
	_gen.pg_parcels = on
	CityA2Builder.forget()


## {"n": buildings, "p50": median base footprint (lots squared)} of seed `sd`'s model at the current switches.
func _grain(sd: int) -> Dictionary:
	CityA2Builder.forget()
	var m := CityModel.build(CityView3D.CONFIG, sd)
	var tops := CityPlateCensus._building_tops(m)
	var fp: Array = []
	for b: Dictionary in tops.values():
		fp.append(float(b["base"]))
	fp.sort()
	return {"n": tops.size(), "p50": snappedf(float(fp[fp.size() / 2]), 0.0001)}
