extends GutTest
## KVG1: the SEND IT hit art is a pure function of its key (no global RNG), follows the recipe's counts and fades to nothing.

const ST := {"wedge": 3, "t0": 1.25, "kind": "act", "type": "ATTACK"}


func test_same_key_same_shapes() -> void:
	var a: Array[Dictionary] = FwSenditHitArt.cluster(FwSenditHitArt.rng_for(ST, 7, "splat"), FwSenditHitArt.hues("ATTACK"))
	var b: Array[Dictionary] = FwSenditHitArt.cluster(FwSenditHitArt.rng_for(ST, 7, "splat"), FwSenditHitArt.hues("ATTACK"))
	assert_eq(a.size(), FwSenditHitArt.CLUSTER_N)
	for i in a.size():
		assert_eq(a[i]["pos"], b[i]["pos"])
		assert_eq(a[i]["col"], b[i]["col"])
	var other: Array[Dictionary] = FwSenditHitArt.cluster(FwSenditHitArt.rng_for(ST, 8, "splat"), FwSenditHitArt.hues("ATTACK"))
	assert_ne(a[0]["pos"], other[0]["pos"], "another target is another splat")


func test_blob_is_irregular_and_sized() -> void:
	var p: PackedVector2Array = FwSenditHitArt.blob(FwSenditHitArt.rng_for(ST, 2, "splat"))
	assert_eq(p.size(), FwSenditHitArt.BLOB_POINTS)
	var lo: float = 1e9
	var hi: float = 0.0
	for q: Vector2 in p:
		lo = minf(lo, q.length())
		hi = maxf(hi, q.length())
	assert_gt(lo, FwSenditHitArt.BLOB_R * 0.9)
	assert_lt(hi, FwSenditHitArt.BLOB_R * 1.5)


func test_flake_fades_and_sparks_end() -> void:
	var key := func() -> FwRng8: return FwSenditHitArt.rng_for(ST, 1, "flake")
	assert_almost_eq(float(FwSenditHitArt.flake(key.call(), 0.0)["alpha"]), 1.0, 0.001)
	assert_almost_eq(float(FwSenditHitArt.flake(key.call(), FwSenditHitArt.FLAKE_S)["alpha"]), 0.0, 0.001)
	assert_eq(FwSenditHitArt.hit_sparks(key.call(), 0.01).size(), FwSenditHitArt.FLAKE_SPARKS)
	assert_eq(FwSenditHitArt.hit_sparks(key.call(), FwSenditHitArt.FLAKE_SPARK_S).size(), 0)


func test_dim_only_inside_its_window() -> void:
	assert_eq(FwSenditHitArt.dim_k(0.0, 1.0, 2.0), 0.0)
	assert_almost_eq(FwSenditHitArt.dim_k(1.5, 1.0, 2.0), FwSenditHitArt.DIM_ALPHA, 0.001)
	assert_eq(FwSenditHitArt.dim_k(2.5, 1.0, 2.0), 0.0)
