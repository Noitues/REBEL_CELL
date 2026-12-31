extends GutTest
## The holder of the browser city's meshes (CityMeshes), tier fast: every block is drawn by exactly one build, the thread builds what a direct call builds,
## everything is built once however often it is asked for, a great block is the same pyramid from far and from close, and a raid's quarter is let go.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SITE := Vector2(2389, 1107)

static var _holder: CityMeshes
static var _look: RaidBoardLookData
static var _model: RaidBoardModel


func before_all() -> void:
	_look = RaidBoardView.LOOK
	_model = RaidBoardModel.read(DIR + "raid_works.json", RaidBoardCity.read(DIR + "city.json"))
	_holder = CityMeshes.new()
	_holder.open(DIR + "city.json", _look)
	_holder.prepare_near("works", _model)  # before the masses stand: it waits its turn


func after_all() -> void:
	_holder.close()
	_holder = null
	_model = null


func _verts(m: ArrayMesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in m.get_surface_count():
		out.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
	return out


## The corners of all triangles of `meshes`, sorted.
func _corners(meshes: Array[ArrayMesh]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m in meshes:
		var a := m.surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i: int in a[Mesh.ARRAY_INDEX]:
			out.append(verts[i])
	out.sort()
	return out


## World middles of the houses of `m`, each once.
func _middles(m: ArrayMesh) -> Dictionary:
	var out := {}
	var who := PackedFloat32Array()
	for s in m.get_surface_count():
		who.append_array(m.surface_get_arrays(s)[Mesh.ARRAY_CUSTOM1])
	for i in range(0, who.size(), 4):
		if who[i + 3] > 0.0:
			out[Vector2(who[i], who[i + 1]) / _look.metre] = who[i + 3]
	return out


func test_each_is_built_once_and_says_so() -> void:
	watch_signals(_holder)
	var near := _holder.borrow_near("works")
	assert_not_null(near)
	assert_true(_holder.is_far_ready() and _holder.is_near_ready("works"))
	for i in 3:
		_holder.open(DIR + "city.json", _look)
		_holder.prepare_near("works", _model)
		assert_same(_holder.borrow_near("works"), near)
	assert_eq(_holder.built["far"], 1)
	assert_eq(_holder.built["near"], 1)
	assert_null(_holder.borrow_near("other"), "nobody prepared it")


func test_every_block_has_one_build() -> void:
	var far := _holder.borrow_far()
	var near := _holder.borrow_near("works")
	assert_between(near.quarter.size(), 30, 200)
	var lost := 0
	var houses := _middles(near.whole())
	var filled := {}
	for p: Vector2 in houses:
		var b := far.blocks.block_at(p)
		lost += int(not near.quarter.has(b))
		filled[b] = true
	assert_lt(lost, houses.size() / 100, "near houses stand in the quarter's blocks, where the shader shows them")
	var empty := 0
	var massed := {}
	for p: Vector2 in _middles(far.whole_mass()):
		massed[far.blocks.block_at(p)] = true
	assert_false(massed.has(-1), "a mass on nobody's ground would never give way to the houses")
	for b in near.quarter:
		empty += int(massed.has(b) and not filled.has(b))
	assert_eq(empty, 0, "a block whose masses sink has houses that rise")
	for g in CityGreatBlock.all(far.city):
		var under := 0
		var there := 0
		for i in far.city.blocks.size():
			if not Geometry2D.intersect_polygons(far.city.footprints[g], far.city.blocks[i]).is_empty():
				under += 1
				there += int(near.quarter.has(i))
		assert_true(there == 0 or there == under, "a great block changes whole")


func test_the_thread_builds_what_a_direct_call_builds() -> void:
	var city := RaidBoardCity.read(DIR + "city.json")
	(load(WorldCityLayerData.CONFIG_PATH) as WorldCityLayerData).lay_on(city)
	var far := CityFar.build(city, _look)
	var direct := CityNear.of_raid(_model, _look, far)
	var near := _holder.borrow_near("works")
	assert_true(_verts(far.whole_mass()) == _verts(_holder.borrow_far().whole_mass()))
	assert_true(_verts(direct.whole()) == _verts(near.whole()))
	assert_true(_verts(direct.shades) == _verts(near.shades))
	assert_eq(far.blocks.image.get_data(), _holder.borrow_far().blocks.image.get_data())


func test_the_masses_in_tiles_are_the_masses_in_one() -> void:
	var far := _holder.borrow_far()
	assert_gt(far.masses.size(), 20)
	var one := _verts(CityViewMesher.new(_look.metre).masses(far.city, far.blocks))
	var tiled := _verts(far.whole_mass())
	one.sort()
	tiled.sort()
	assert_true(one == tiled, "nothing lost, nothing twice")
	for t in far.masses:
		assert_lt(maxf(t.get_aabb().size.x, t.get_aabb().size.z), 2.0 * CityViewMesher.TILE * _look.metre)


func test_a_great_block_is_one_pyramid() -> void:
	var city := _holder.borrow_far().city
	var g := CityGreatBlock.all(city)[1]
	var mid := PencilShapes.bounds(city.footprints[g]).get_center()
	var tops := {}  # what the masses' mesher draws there
	for v in _verts(_holder.borrow_far().whole_mass()):
		var p := Vector2(v.x, v.z) / _look.metre
		if PencilShapes.bounds(city.footprints[g]).grow(1.0).has_point(p):
			tops[snappedf(v.y / _look.metre, 0.1)] = maxf(tops.get(snappedf(v.y / _look.metre, 0.1), 0.0), absf(p.x - mid.x))
	for block in city.blocks:
		var pieces := CityGreatBlock.pieces(city.footprints[g], block)
		for piece in pieces:
			var high := float(piece[1])
			assert_true(tops.has(snappedf(high, 0.1)), "no step of the masses at %.0f m" % high)
			for p: Vector2 in piece[0]:
				if absf(p.x - mid.x) > float(tops.get(snappedf(high, 0.1), 0.0)) + 0.5:
					fail_test("the piece at %.0f m is wider than its step" % high)
					return


func _bare(city: RaidBoardCity) -> RaidBoardModel:
	var out := RaidBoardModel.new()
	out.city = city
	out.data = {"blocks": CityFar.nobodys(city), "streets": [], "targets": [], "box": [0.0, 0.0, 0.0, 0.0]}
	return out


func test_a_spot_and_letting_go() -> void:
	var holder := CityMeshes.new()
	holder.open(DIR + "city.json", _look)
	watch_signals(holder)
	holder.prepare_spot(SITE)
	holder.prepare_spot(SITE + Vector2(900, 0))  # the player picks another site before the first is done
	assert_null(holder.borrow_spot(SITE))
	var spot := holder.borrow_spot(SITE + Vector2(900, 0))
	assert_gt(_verts(spot.whole()).size(), 1000)
	var mesher := CityNear.new()._houses(_bare(holder.borrow_far().city), _look, holder.borrow_far(), spot.quarter)
	assert_gt(spot.tiles.size(), 1)
	assert_true(_corners(spot.tiles + spot.fittings) == _corners([mesher._mesh()]), "in tiles stands what stood in one mesh")
	for two: Array in [[spot.tiles, false], [spot.fittings, true]]:
		var wrong := 0
		for mesh: ArrayMesh in two[0]:
			for uv2: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
				wrong += int((uv2.y > 3.5 and uv2.y < 8.5) != two[1])
		assert_eq(wrong, 0, "what the shader throws away from above is in the fittings, and nothing else is")
	var place := spot.stand("Houses", null)
	CityNear.fit(place, 0.0)
	assert_false((place.get_node("Fittings") as Node3D).visible)
	CityNear.fit(place, 0.1)
	assert_true((place.get_node("Fittings") as Node3D).visible)
	place.free()
	assert_signal_emitted_with_parameters(holder, "spot_ready", [SITE + Vector2(900, 0)])
	holder.drop_spot(SITE + Vector2(900, 0))
	var kept: WeakRef = weakref(spot)
	spot = null
	assert_null(kept.get_ref(), "nothing holds it any more")
	holder.close()


func test_the_signal_comes_by_itself() -> void:
	var holder := CityMeshes.new()
	holder.open(DIR + "city.json", _look)
	assert_false(holder.is_far_ready())
	await wait_for_signal(holder.far_ready, 20.0)
	assert_true(holder.is_far_ready())
	holder.close()


## The lights of near quarter `near` that stand in the wet, one for each four points: [what it is, city point, the way it looks, half its width, its number].
func _mirrored(near: CityNear) -> Array[Array]:
	var a := near.mirrors.surface_get_arrays(0)
	var out: Array[Array] = []
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for v in range(0, verts.size(), 4):
		var way: Vector3 = a[Mesh.ARRAY_NORMAL][v]
		out.append([float(a[Mesh.ARRAY_CUSTOM0][v * 4]), Vector2(verts[v].x, verts[v].z) / _look.metre, Vector2(way.x, way.z), float(a[Mesh.ARRAY_CUSTOM0][v * 4 + 1]), a[Mesh.ARRAY_TEX_UV2][v]])
	return out


## Nothing lies in the wet streets that has no lamp, shop or sign over it.
func test_only_what_is_there_stands_in_the_wet() -> void:
	var near := _holder.borrow_near("works")
	var lights := _mirrored(near)
	assert_eq(lights.filter(func(l: Array) -> bool: return l[0] == RaidBoardMirrors.LAMP).size(), near.lamps.size(), "every lamp that was put up, once")
	var shops := lights.filter(func(l: Array) -> bool: return l[0] == RaidBoardMirrors.SHOP)
	assert_gt(shops.size(), 20)
	assert_gt(lights.filter(func(l: Array) -> bool: return l[0] == RaidBoardMirrors.SIGN).size(), 3)
	var walls := {}  # its house's number -> its walls: [from, to, metres along the house, the way it looks]
	var whole := near.whole()
	for s in whole.get_surface_count():
		var a := whole.surface_get_arrays(s)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		for v in verts.size() - 1:
			if uv2[v].y == 0.0 and uv2[v + 1].y == RaidBoardMesher.WALL and uv2[v].x == uv2[v + 1].x and verts[v].y == 0.0 and verts[v + 1].y == 0.0:
				var way: Vector3 = a[Mesh.ARRAY_NORMAL][v]
				if not walls.has(uv2[v].x):
					walls[uv2[v].x] = []
				(walls[uv2[v].x] as Array).append([Vector2(verts[v].x, verts[v].z) / _look.metre, Vector2(verts[v + 1].x, verts[v + 1].z) / _look.metre, float((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[v].x), Vector2(way.x, way.z)])
	var lost := 0
	for l in shops:
		var number: Vector2 = l[4]
		var found := false
		for w: Array in walls.get(number.x, []):
			var on := Geometry2D.get_closest_point_to_segment(l[1], w[0], w[1])
			var along: float = w[2] + on.distance_to(w[0])
			found = found or (on.distance_to(l[1]) < 0.1 and (w[3] as Vector2).dot(l[2]) > 0.99 and floorf(along / RaidBoardMirrors.BAY) == number.y)
		lost += int(not found)
	assert_eq(lost, 0, "each is on a wall of its own house, in the bay whose number it has: the building's shader gives both one colour")


func test_where_no_raid_is_no_street_is_wet() -> void:
	assert_null(CityNear.of_spot(SITE, 60.0, _look, _holder.borrow_far()).mirrors)


func test_no_block_is_left_bare_and_a_yard_stands_beside_the_streets() -> void:
	var far := _holder.borrow_far()
	var whole := CityYards.empty(far.city)
	assert_gt(whole.size(), 50, "the city has blocks without a house")
	assert_true(far.yards == CityYards.boxes(far.city, _pieces(far)), "the same city gives the same yards")
	var held := {}
	for box: Array in far.yards:
		held[far.blocks.block_at(Vector2((box[0] as Vector3).x, (box[0] as Vector3).z))] = true
	var bare := 0
	for b in whole:
		bare += int(not held.has(b) and absf(CityViewMesher._area(far.city.blocks[b])) > 20000.0)
	assert_lt(bare, whole.size() / 20, "something stands on them")
	var kinds := {}
	for box: Array in far.yards:
		kinds[box[2]] = true
	for kind: int in WorldHarbour.Kind.values():
		assert_true(kinds.has(kind), "kind %d is there" % kind)


func test_the_high_houses_keep_together() -> void:
	var apart := 0
	var near := 0
	for tile in _holder.borrow_far().masses:
		var c1: PackedFloat32Array = tile.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM1]
		for i in range(0, c1.size(), 4):
			if c1[i + 3] < CityViewMesher.TOWER:
				continue
			var mid := Vector2(c1[i], c1[i + 1]) / _look.metre
			var close := CityViewMesher.SKYLINES.any(func(p: Vector2) -> bool: return p.distance_to(mid) < CityViewMesher.SKYLINE * 1.3)
			near += int(close)
			apart += int(not close)
	assert_gt(near, apart, "a few clusters, few elsewhere")


func _pieces(far: CityFar) -> Array[PackedVector2Array]:
	var mesher := CityViewMesher.new(_look.metre)
	mesher.masses(far.city, far.blocks)
	return mesher.bare
