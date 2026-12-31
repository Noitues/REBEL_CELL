extends GutTest
## G1 round 43: the chunk ground never shows through the lawn drawn over it, and the lots under a raised deck are dressed. Round 42 left a row of grey diamonds on the north park:
## the ground is two flat triangles per lot, the lawn follows the terrain's own samples, and on a twisted slope the asphalt rose over the lawn (0.1 to 0.2 BU on those lots, the
## lawn is only 0.024 above it). CityParkKit.ground_sink lowers the asphalt of a lawn lot under its lawn. The seed is the tide raid camera's city (campaign seed 7).

const CITY_SEED := 5046707608688524560
const DIAMOND_LOTS: Array[Vector2i] = [Vector2i(-77, -21), Vector2i(-76, -21), Vector2i(-75, -22), Vector2i(-73, -34), Vector2i(-72, -33)]

var _cfg: CityConfig
var _terrain: CityA2Terrain


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_terrain = CityPlan.for_seed(CITY_SEED).terrain


## The height of the ground mesh `m` at lot point (u, v) (barycentric over the triangle holding it), or NAN.
func _ground_y(m: ArrayMesh, at: Vector2) -> float:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: Variant = arr[Mesh.ARRAY_INDEX]
	var n := (idx as PackedInt32Array).size() if idx != null else v.size()
	for t in range(0, n, 3):
		var p: Array[Vector3] = []
		for k in 3:
			var i := (idx as PackedInt32Array)[t + k] if idx != null else t + k
			var lot := CityIsoCamera.world_to_lot(_cfg, v[i])
			p.append(Vector3(lot.x, v[i].y, lot.y))
		var d := (p[1].z - p[2].z) * (p[0].x - p[2].x) + (p[2].x - p[1].x) * (p[0].z - p[2].z)
		if absf(d) < 1e-9:
			continue
		var a := ((p[1].z - p[2].z) * (at.x - p[2].x) + (p[2].x - p[1].x) * (at.y - p[2].z)) / d
		var b := ((p[2].z - p[0].z) * (at.x - p[2].x) + (p[0].x - p[2].x) * (at.y - p[2].z)) / d
		var c := 1.0 - a - b
		if a >= -1e-4 and b >= -1e-4 and c >= -1e-4:
			return a * p[0].y + b * p[1].y + c * p[2].y
	return NAN


## The worst height (BU) the ground of lot `l`, lowered by `sink`, stands over the lawn's samples (positive = pokes through; the lawn is drawn at height_at + park_lawn_lift).
func _poke(l: Vector2i, sink: float) -> float:
	var m := CityMeshKit.ground_mesh_on(_cfg, Rect2i(l, Vector2i.ONE), [], [], _terrain, {l: sink} if sink > 0.0 else {})
	if m.get_surface_count() == 0:
		return -INF  # a lot under the sea has no ground
	var nd := maxi(_cfg.park_lawn_div, 1)
	var worst := -INF
	for vj in nd + 1:
		for vi in nd + 1:
			var at := Vector2(l) + Vector2(vi, vj) / float(nd)
			var g := _ground_y(m, at)
			if is_nan(g):
				continue
			worst = maxf(worst, g - (_terrain.height_at(at.x, at.y) + _cfg.park_lawn_lift))
	return worst


func test_the_round_42_diamond_lots_poked_through_and_no_longer_do() -> void:
	for l in DIAMOND_LOTS:
		assert_gt(_poke(l, 0.0), 0.0, "lot %s: the unsunk asphalt stands over its lawn (the bug this guards)" % str(l))
		var s := CityParkKit.ground_sink(_cfg, _terrain, l)
		assert_gt(s, 0.0, "lot %s needs a sink" % str(l))
		assert_lte(_poke(l, s), 0.0, "lot %s: with the sink the asphalt lies under the lawn" % str(l))


func test_every_park_lot_ground_lies_under_its_lawn() -> void:
	var parks := CityParkKit.parks_in(CITY_SEED, _cfg.city_rect)
	# COV2 (designer 2026-11-23, "Only park is the Solace HQ round park"): the camera city's parks are the Solace park alone (about
	# 600 lots; was > 1000 with the plan parks)
	assert_gt(parks.size(), 400, "the camera city has the Solace park")
	var sunk := 0
	var checked := 0
	for i in range(0, parks.size(), 7):  # every 7th lot: all slopes, a few hundred meshes
		var l: Vector2i = parks[i]
		var s := CityParkKit.ground_sink(_cfg, _terrain, l)
		sunk += 1 if s > 0.0 else 0
		checked += 1
		assert_lte(_poke(l, s), 1e-4, "park lot %s: the ground stays under the lawn" % str(l))
	assert_gt(sunk, 0, "some of the %d sampled lots needed the sink" % checked)


func test_flat_ground_needs_no_sink() -> void:
	var flat := 0
	var parks := CityParkKit.parks_in(CITY_SEED, _cfg.city_rect)
	for l: Vector2i in parks:
		if CityParkKit.ground_sink(_cfg, _terrain, l) == 0.0:
			flat += 1
	# COV2 (designer 2026-11-23, the Solace park is the only park): a share, not the old count of 2000 over every plan park
	assert_gt(flat * 2, parks.size(), "most park lots are smooth enough to need no sink (%d of %d)" % [flat, parks.size()])


func test_a_street_lot_under_a_deck_is_dressed_like_a_bare_lot() -> void:
	# Round 43 (the grey slab behind the quay): street lots under a raised deck draw no street quad, so they must not count as live streets (they are dressed).
	var set := {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true, Vector2i(5, 5): true}
	var live := CityApronDress.live_streets(set, func(l: Vector2i) -> bool: return false)
	assert_true(live.has(Vector2i(1, 0)) and live.has(Vector2i(0, 0)) and live.has(Vector2i(2, 0)), "a street of three lots is live")
	assert_false(live.has(Vector2i(5, 5)), "an isolated stub is not (round 42)")
	var under := CityApronDress.live_streets(set, func(l: Vector2i) -> bool: return l.x == 1)
	assert_false(under.has(Vector2i(1, 0)), "the deck lot is not a live street: it is dressed")
	var bare := CityApronDress.bare_lots(Rect2i(0, 0, 3, 1), {}, under, {}, {}, func(_i: int, _j: int) -> bool: return false)
	assert_true(bare.has(Vector2i(1, 0)), "so it counts as bare and gets the lawn")
