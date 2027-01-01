extends GutTest
## PG4q, the plate-parity gate (designer 11-18: keep the visual of the whole city at every zoom level): the stack-on city keeps what the
## stack-off city reads by. `CityPlateCensus` counts neon crowns / screens / blades / roof logos / holos / masts, tall towers by
## whole-building height, the HQ landmarks per corp, roof props, storefront strips, exposed window units and the presence of rails, glow
## roads, parks and coast at the map, district and street poses on seeds 1 / 7 / 11. Every element's stack-on count must be at least its
## floor (`CityLookConfigData.floor_of`, default 0.9) of the stack-off count; a floor below 0.9 is a config row with a DECISIONS reason.

const SEEDS: Array[int] = [1, 7, 11]

var _gen: CampaignConfigData
var _saved: Array[bool] = []
var _look: CityLookConfigData


func before_all() -> void:
	_gen = CityPlan.plan_config()
	_saved = [_gen.pg_heights_from_field, _gen.pg_streets_graph, _gen.pg_parcels]
	_look = load(CityLookConfigData.CONFIG_PATH)


func after_all() -> void:
	_set_stack(_saved[0], _saved[1], _saved[2])
	CityA2Builder.forget()


func _set_stack(field: bool, streets: bool, parcels: bool) -> void:
	_gen.pg_heights_from_field = field
	_gen.pg_streets_graph = streets
	_gen.pg_parcels = parcels
	CityA2Builder.forget()


func _census(sd: int, stack: bool) -> Dictionary:
	_set_stack(stack, stack, stack)
	var cfg := CityView3D.CONFIG
	var m := CityModel.build(cfg, sd)
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		plaza_lots.append(pz["lot"])
	var quads := CityNeonKit.plan(cfg, m.prisms, m.streets, func(l: Vector2) -> float: return m.ground_at(l), sd, plaza_lots, m.crossings, m.fields)
	quads.append_array(CityNeonKit.masts(cfg, m.prisms))
	var plan := CityPlan.for_seed(sd)
	var lots := CityA2Builder.lots_for(plan, _gen, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / cfg.height_px_bu)
	return CityPlateCensus.census(m, quads, lots)


func test_the_look_config_floors_are_valid() -> void:
	assert_eq(_look.validate(), PackedStringArray())
	assert_true(_look.parity_floor <= 0.9 and _look.parity_floor > 0.0, "the default floor is 0.9 of stack-off")
	for el: Variant in _look.parity_floors:
		assert_true(float(_look.parity_floors[el]) > 0.0 and float(_look.parity_floors[el]) < 0.9, "floor %s is a documented relaxation (below 0.9)" % String(el))


func test_stack_on_keeps_the_plate_at_every_pose() -> void:
	var failures := PackedStringArray()
	var rows := 0
	for sd in SEEDS:
		var off := _census(sd, false)
		var on := _census(sd, true)
		for pose: StringName in CityPlateCensus.POSES:
			for el: StringName in (off[pose] as Dictionary):
				var a := int(off[pose][el])
				var b := int(on[pose][el])
				rows += 1
				if a == 0:
					continue
				var need := _look.floor_of(el, pose) * float(a)
				if float(b) + 0.0001 < need:
					failures.append("seed %d %s %s: stack on %d < %.2f x stack off %d" % [sd, pose, el, b, _look.floor_of(el, pose), a])
	assert_gt(rows, 200, "the census counted every element at every pose")
	assert_eq(failures.size(), 0, "plate parity: %d elements below their floor\n%s" % [failures.size(), "\n".join(failures)])
