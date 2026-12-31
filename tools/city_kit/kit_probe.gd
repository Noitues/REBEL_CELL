extends GutTest
## Art city kit 1: headless timing and census of CityKit208.plan per piece on seed 7's real city (a probe, not in the suite: it lives
## under tools/). Run: godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig= -gexit -gtest=res://tools/city_kit/kit_probe.gd

const CITY_CONFIG := preload("res://content/config/city_config.tres")


func test_probe() -> void:
	var sd := 7
	var t0 := Time.get_ticks_msec()
	var m := CityModel.build(CITY_CONFIG, sd)
	print("KITPROBE model seed=%d prisms=%d ms=%d" % [sd, m.prisms.size(), Time.get_ticks_msec() - t0])
	var base := CityKitConfigData.shipped()
	var ground := func(l: Vector2) -> float: return m.ground_at(l)
	for only: String in ["none", "blades", "billboards", "holo", "storefront", "clutter", "beacon", "life", "all"]:
		var kc := base.duplicate() as CityKitConfigData
		if only != "all":
			for p: String in ["blades", "billboards", "holo", "storefront", "clutter", "beacon", "life"]:
				kc.set("%s_on" % p, p == only)
		var t1 := Time.get_ticks_usec()
		var q := CityKit208.plan(CITY_CONFIG, kc, m.prisms, m.fields, m.streets, ground, sd)
		var t2 := Time.get_ticks_usec()
		var msh := CityKitLayer.mesh(q)
		print("KITPROBE %s plan_ms=%.0f mesh_ms=%.0f quads=%d census=%s" % [only, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0, q.size(), str(CityKit208.census(q))])
		msh = null
	pass_test("probe")
