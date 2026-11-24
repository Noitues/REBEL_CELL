extends GutTest
## PG0 (procgen slice 0, one metre): the scale numbers derive from ONE config (CityScaleConfigData), every consumer reads
## them (CityConfig lot_bu / fr_m_per_bu, the campaign's metre fields, PG2's seams), the composition-bound BU constants keep
## their ratio to the lot (today's look at the new lot_bu), and the generated city stays deterministic per seed.

const SEEDS := [1, 2, 3]
## The lot the pre-PG0 BU constants were tuned to, and the tolerance of the "same composition" ratios.
const OLD_LOT_BU := 6.0
const RATIO_TOL := 0.02

var _scale: CityScaleConfigData = null
var _cc: CityConfig = null
var _camp: CampaignConfigData = null


func before_all() -> void:
	_scale = load(CityScaleConfigData.CONFIG_PATH)
	_cc = CityView3D.CONFIG
	_camp = CityPlan.plan_config()


func test_derived_scale_numbers() -> void:
	assert_eq(_scale.validate(), PackedStringArray(), "city_scale.tres is valid")
	assert_almost_eq(_scale.m_per_bu, 1.667, 1e-9, "1.667 m per BU")
	assert_almost_eq(_scale.plan_scale, 0.5, 1e-9, "option B: the plan at 1:2")
	assert_almost_eq(_scale.block_m(), 121.212 * 0.5, 1e-6, "a block is half an A2 lot")
	assert_almost_eq(_scale.lot_bu(), _scale.block_m() / 1.667, 1e-6, "lot_bu = block_m / m_per_bu")
	assert_almost_eq(_scale.lot_bu(), 36.36, 0.01, "about 36.4 BU")
	assert_almost_eq(_scale.bu_per_m(), 1.0 / 1.667, 1e-9, "bu_per_m")
	assert_almost_eq(_scale.retune_k(), _scale.lot_bu() / OLD_LOT_BU, 1e-9, "retune_k is the lot ratio")


func test_one_metre_is_read_everywhere() -> void:
	assert_eq(_cc.lot_bu, _scale.lot_bu(), "the city's lot is the derived lot")
	assert_eq(_cc.fr_m_per_bu, _scale.m_per_bu, "the facade metre is the scale's metre")
	assert_eq(_camp.city_a2_metres_per_lot, _scale.plan_m_per_lot, "one plan lot in metres")
	assert_almost_eq(_camp.bu(1.0), _scale.bu_per_m(), 1e-12, "the campaign's metre fields turn into BU through the scale")
	var z: CityZonesConfigData = load(CityZonesConfigData.CONFIG_PATH)
	var d: CityDensityConfigData = load(CityDensityConfigData.CONFIG_PATH)
	assert_eq(z.plan_k(), _scale.plan_scale, "PG2 distance rules read the plan scale")
	assert_eq(d.bu_per_m(), _scale.stack_height_bu_per_m(), "PG2 field heights turn into BU through the stack metre (PG5: the plate-scale plot; PG5b: its vertical scale)")
	assert_true(_camp.pg_heights_from_field, "the density heights are on (PG4 lands 0 + 3 + 4 together)")


## Heights are metres now; a tower is as many lots tall as it was (34 BU on a 6 BU lot).
func test_heights_keep_their_ratio_to_the_lot() -> void:
	var lots_tall := _camp.bu((_camp.city_a2_heights[&"corp"] as Vector2).y) / _cc.lot_bu
	# COV1 (2026-11-23, the title plate look): the corp towers stand half as tall (city_a2_heights corp 343 -> 170 m), 17 BU on a 6 BU lot
	assert_almost_eq(lots_tall, 17.0 / OLD_LOT_BU, 17.0 / OLD_LOT_BU * RATIO_TOL, "the corp tower's height in lots")
	var sprawl := _camp.bu((_camp.city_a2_heights[&"sprawl"] as Vector2).x) / _cc.lot_bu
	assert_almost_eq(sprawl, 2.2 / OLD_LOT_BU, 2.2 / OLD_LOT_BU * RATIO_TOL, "the sprawl's least height in lots")
	assert_almost_eq(_camp.bu(_camp.city_a2_setback_from) / _cc.lot_bu, 18.0 / OLD_LOT_BU, 3.0 * RATIO_TOL, "the setback height in lots")


## The composition-bound constants (camera orthos, snaps, chunk size) keep their ratio to the lot.
func test_composition_constants_keep_their_ratio_to_the_lot() -> void:
	var want := {"grid_ortho": 440.0, "lod_ortho_city": 820.0, "lod_ortho_raid": 176.0, "zoom_ortho_min": 60.0,
		"zoom_ortho_max": 1400.0, "far_lod_snap_bu": 16.0, "water_ripple_bu": 9.0, "hq_tier_bu": 7.0, "route_ortho_near": 130.0}
	for k: String in want:
		assert_almost_eq(float(_cc.get(k)) / _cc.lot_bu, float(want[k]) / OLD_LOT_BU, float(want[k]) / OLD_LOT_BU * RATIO_TOL, "%s in lots" % k)
	var g: Array = _cc.views["grid"]
	assert_almost_eq(float(g[2]) / _cc.lot_bu, 440.0 / OLD_LOT_BU, 440.0 / OLD_LOT_BU * RATIO_TOL, "the grid view's ortho in lots")
	assert_almost_eq(float(_cc.chunk_lots) * _cc.lot_bu, 24.0 * OLD_LOT_BU, 24.0 * OLD_LOT_BU * 0.1, "a chunk is as many BU wide as before")


func _lots_digest(s: int, fresh_scale: float) -> String:
	var plan := CityPlan.for_seed(s)
	var lots: Dictionary = CityA2Builder.lots_for(plan, _camp, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY,
			fresh_scale / _cc.height_px_bu)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for c: Dictionary in lots["cells"]:
		var cell: Rect2i = c["cell"]
		var line := "%s" % [cell]
		for e: Dictionary in c["extrusions"]:
			line += "|%.4f,%.4f" % [float(e["h"]), float(e["z0"])]
		ctx.update(line.to_utf8_buffer())
	return ctx.finish().hex_encode()


## The city of a seed is the same twice (a fresh scale key defeats the lots cache); three seeds differ.
func test_city_data_digests_are_deterministic() -> void:
	var seen: Dictionary = {}
	for s: int in SEEDS:
		var a := _lots_digest(s, 1.0)
		CityA2Builder.forget()
		var b := _lots_digest(s, 1.0)
		assert_eq(a, b, "seed %d: the same city twice" % s)
		seen[a] = true
	assert_eq(seen.size(), SEEDS.size(), "three seeds, three cities")
