extends GutTest
## PG4p3: the procgen stages that run in chunks on worker threads (S4 parcels, S5 buildings, the density field beside the street
## graph) give the same city with threads on, with threads off and when built twice: every digest and the whole `lots_for` result.
## Seeds 1 / 2 / 7 / 11 are built on the main thread with threads off, on the main thread with threads on, and from a
## WorkerThreadPool task (the city view's model job) with threads on: every digest is the same (DetMath makes exp / pow thread-proof).

const SEEDS: Array[int] = [1, 2, 7, 11]

var _on_worker: Dictionary = {}


func after_each() -> void:
	CityParallel.threaded = true


func _fresh() -> void:
	CityA2Builder._pg.clear()
	CityA2Builder._pg_streets.clear()
	CityA2Builder._pg_build.clear()
	CityA2Builder.forget()


func _digests(sd: int) -> Dictionary:
	_fresh()
	var plan := CityPlan.for_seed(sd)
	var cfg: CampaignConfigData = CityPlan.plan_config()
	var t0 := Time.get_ticks_usec()  # fixed-wait-ok: logged build time, not asserted
	var lots := CityA2Builder.lots_for(plan, cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0  # fixed-wait-ok: logged build time, not asserted
	var pgd := CityA2Builder.pg_data(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
	var cs := CityA2Builder.pg_streets(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
	var built := CityA2Builder.pg_buildings(plan)
	return {"ms": ms, "zones": (pgd["zones"] as CityZoneMap).digest(), "field": (pgd["density"] as CityDensityField).digest(),
		"streets": cs.digest(), "parcels": (built["parcels"] as CityParcels).digest(), "buildings": (built["buildings"] as CityBuildings).digest(),
		"lots": _lots_hash(lots)}


func _lots_hash(lots: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(lots["kind"] as PackedByteArray)
	var s := PackedStringArray()
	for c: Dictionary in lots["cells"]:
		s.append("%s" % [c["cell"]])
		for e: Dictionary in c["extrusions"]:
			s.append("%s|%s|%s|%s|%s" % [e["base"], e["z0"], e["h"], e["ink"], e["key"]])
	ctx.update("\n".join(s).to_utf8_buffer())
	var a: Dictionary = lots.get("frontage_alias", {})
	var ks := a.keys()
	ks.sort()
	ctx.update(("%s" % [ks]).to_utf8_buffer())
	var vs := []
	for k in ks:
		vs.append(a[k])
	ctx.update(("%s" % [vs]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 12)


func test_threads_off_on_and_pool_task_give_the_same_city() -> void:
	for sd in SEEDS:
		CityParallel.threaded = false
		var off := _digests(sd)
		CityParallel.threaded = true
		var on := _digests(sd)
		var tid := WorkerThreadPool.add_task(func() -> void: _on_worker = _digests(sd))
		WorkerThreadPool.wait_for_task_completion(tid)
		gut.p("seed %d: threads off %.0f ms, on %.0f ms, on from a pool task %.0f ms" % [sd, off["ms"], on["ms"], _on_worker["ms"]])
		for k: String in ["zones", "field", "streets", "parcels", "buildings", "lots"]:
			assert_eq(on[k], off[k], "seed %d %s: threads on == off" % [sd, k])
			assert_eq(_on_worker[k], off[k], "seed %d %s: from a pool task == main thread" % [sd, k])


func test_ranges_split_by_size_only() -> void:
	assert_eq(CityParallel.ranges(10, 4), [Vector2i(0, 4), Vector2i(4, 8), Vector2i(8, 10)] as Array[Vector2i], "chunks in order")
	assert_eq(CityParallel.ranges(0, 4).size(), 0, "nothing to split")
