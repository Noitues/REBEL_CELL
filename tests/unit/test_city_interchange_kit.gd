extends GutTest
## G1 round 10 (tier fast): the visual interchanges. Where two elevated highways cross or meet, ramps join deck to deck: each ramp starts on one road's polyline and ends on the other's, its height blends between
## the two deck lifts, a T end gets ramps only on the side where the road runs, near-parallel roads get none, and the same plan always gives the same ramps. The real plan builds flyover geometry.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const REACH := 600.0


func _road(id: String, pts: Array, lift: float, closed: bool = false) -> Dictionary:
	return {"id": StringName(id), "pl": PackedVector2Array(pts), "closed": closed, "lift": lift, "tunnels": [], "cls": &"motorway"}


func _cross() -> Array:
	return [_road("a", [Vector2(-2000, 0), Vector2(2000, 0)], 12.0), _road("b", [Vector2(0, -2000), Vector2(0, 2000)], 22.0)]


func _dist_to(pl: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for k in pl.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pl[k], pl[k + 1]).distance_to(p))
	return best


func test_a_crossing_gets_four_ramps_that_land_on_both_decks() -> void:
	var roads := _cross()
	var ramps := CityInterchangeKit.all_ramps(roads, 3.0, REACH, 0.42, 160.0, 160.0)
	assert_eq(ramps.size(), 4, "one ramp per quadrant")
	for rp in ramps:
		var pts: PackedVector2Array = rp["points"]
		assert_lt(_dist_to(roads[rp["from"]]["pl"], pts[0]), 0.5, "starts on the first deck")
		assert_lt(_dist_to(roads[rp["to"]]["pl"], pts[pts.size() - 1]), 0.5, "ends on the second deck")
		assert_gt(pts[0].distance_to(Vector2.ZERO), REACH * 0.9, "joins the deck short of the crossing, not on it")
	assert_almost_eq(CityInterchangeKit.lift_at(12.0, 22.0, 0.0), 12.0, 0.001)
	assert_almost_eq(CityInterchangeKit.lift_at(12.0, 22.0, 1.0), 22.0, 0.001)
	assert_between(CityInterchangeKit.lift_at(12.0, 22.0, 0.5), 12.0, 22.0)


func test_a_t_end_only_gets_the_side_where_the_road_runs() -> void:
	var roads := [_road("a", [Vector2(-2000, 0), Vector2(2000, 0)], 12.0), _road("b", [Vector2(0, -30), Vector2(0, 2000)], 22.0)]
	var cr := CityInterchangeKit.crossings(roads, 3.0, 160.0, 300.0)
	assert_eq(cr.size(), 1, "the end that stops 30 m short still joins")
	var ramps := CityInterchangeKit.all_ramps(roads, 3.0, REACH, 0.42, 160.0, 160.0)
	assert_eq(ramps.size(), 2, "two ramps, both on the side of the street that exists")
	for rp in ramps:
		var pts: PackedVector2Array = rp["points"]
		assert_gt(pts[pts.size() - 1].y, 0.0)


func test_near_parallel_roads_and_low_roads_get_none() -> void:
	var roads := [_road("a", [Vector2(-2000, 0), Vector2(2000, 0)], 12.0), _road("b", [Vector2(-2000, -200), Vector2(2000, 200)], 22.0)]
	assert_eq(CityInterchangeKit.all_ramps(roads, 3.0, REACH, 0.42, 160.0, 160.0).size(), 0)
	var low := _cross()
	low[0]["lift"] = 0.5
	assert_eq(CityInterchangeKit.all_ramps(low, 3.0, REACH, 0.42, 160.0, 160.0).size(), 0, "a street-level road is not a highway")


func test_ramps_are_deterministic() -> void:
	var a := CityInterchangeKit.all_ramps(_cross(), 3.0, REACH, 0.42, 160.0, 160.0)
	var b := CityInterchangeKit.all_ramps(_cross(), 3.0, REACH, 0.42, 160.0, 160.0)
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(a[i]["points"], b[i]["points"])


func test_the_real_plan_builds_flyovers_on_its_crossings() -> void:
	var cfg := CampaignConfigData.new()
	cfg = load(CityPlan.FIXED_CONFIG_PATH)
	var plan := CityPlan.for_seed(1)
	var built := CityA2Features.build(CITY_CONFIG, plan)
	var fl: Dictionary = built["parts"]["flyovers"]
	assert_gt(int(fl["quads"]), 100, "the plan's highway crossings get ramps")
	var again := CityA2Features.build(CITY_CONFIG, plan)
	assert_eq(int(again["parts"]["flyovers"]["quads"]), int(fl["quads"]), "deterministic")
