extends GutTest
## CityShelf: what is read back is what was built, and only this build's own whole files are read.

const LOOK := preload("res://content/config/raid_board_look.tres")
const HOME := Vector2(373.0, -296.0)

static var _far: CityFar
static var _packed: Variant


func before_all() -> void:
	CityShelf.folder = "user://gut_shelf_%d" % OS.get_process_id()
	var two := CityShelf.made(func() -> CityFar: return CityFar.build(RaidBoardCity.read(CityMeshes.CITY), LOOK))
	_far = two[0]
	_packed = two[1]


func after_all() -> void:
	for file in DirAccess.get_files_at(CityShelf.folder):
		DirAccess.remove_absolute(CityShelf.folder.path_join(file))
	DirAccess.remove_absolute(CityShelf.folder)
	CityShelf.folder = ""
	_far = null
	_packed = null


func _same_mesh(a: ArrayMesh, b: ArrayMesh, what: String) -> void:
	assert_eq(b.get_surface_count(), a.get_surface_count(), what)
	for i in a.get_surface_count():
		assert_eq(b.surface_get_format(i), a.surface_get_format(i), what + ": its form")
		assert_true(b.surface_get_arrays(i) == a.surface_get_arrays(i), what + ": its corners")
	assert_eq(b.get_aabb(), a.get_aabb(), what + ": its size")


func test_the_far_city_comes_back_as_it_was_built() -> void:
	assert_true(CityShelf.write("far", _packed))
	var back := CityShelf.fetch("far") as CityFar
	assert_not_null(back)
	assert_eq(back.masses.size(), _far.masses.size())
	for i in _far.masses.size():
		_same_mesh(_far.masses[i], back.masses[i], "masses %d" % i)
	assert_eq(back.quarters.texture().get_image().get_data(), _far.quarters.texture().get_image().get_data(), "the map of the quarters")
	_same_mesh(_far.soil, back.soil, "soil")
	_same_mesh(_far.road, back.road, "roads")
	assert_eq(back.blocks.image.get_data(), _far.blocks.image.get_data(), "the map of the blocks")
	assert_eq(back.blocks.middles, _far.blocks.middles)
	assert_eq(back.blocks.groups, _far.blocks.groups)
	assert_eq(back.city.footprints, _far.city.footprints)
	assert_eq(back.city.blocks.get_typed_builtin(), TYPE_PACKED_VECTOR2_ARRAY, "its lists keep their type")
	assert_eq(back.city.heights, _far.city.heights)


func test_the_houses_round_a_place_come_back_as_they_were_built() -> void:
	var two := CityShelf.made(func() -> CityNear: return CityNear.of_spot(HOME, CityMeshes.REACH, LOOK, _far))
	assert_true(CityShelf.write("home", two[1]))
	var near := two[0] as CityNear
	var back := CityShelf.fetch("home") as CityNear
	assert_not_null(back)
	assert_eq(back.tiles.size(), near.tiles.size())
	for i in near.tiles.size():
		_same_mesh(near.tiles[i], back.tiles[i], "tile %d" % i)
		_same_mesh(near.fittings[i], back.fittings[i], "fittings %d" % i)
	assert_eq(back.lamps, near.lamps)
	assert_eq(back.yard_cars, near.yard_cars)
	assert_eq(back.quarter, near.quarter)


func test_what_was_kept_no_longer_holds_its_arrays_twice() -> void:
	assert_false(_far.masses[0].has_meta(CityShelf.ARRAYS))
	assert_false(_far.soil.has_meta(CityShelf.ARRAYS))


func test_a_broken_file_and_no_file_are_not_there() -> void:
	assert_null(CityShelf.fetch("nobody"))
	assert_true(CityShelf.write("bad", {"plain": 1}))
	var path := CityShelf.path_of("bad")
	var bytes := FileAccess.get_file_as_bytes(path)
	for cut: int in [0, 3, bytes.size() / 2]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(bytes.slice(0, cut))
		f.close()
		assert_null(CityShelf.fetch("bad"), "cut after %d" % cut)
	assert_engine_error_count(get_errors().size(), "the engine's own words about them")


func test_an_older_builds_file_goes() -> void:
	var old := CityShelf.folder.path_join("old-0123.city")
	DirAccess.make_dir_recursive_absolute(CityShelf.folder)
	FileAccess.open(old, FileAccess.WRITE).store_string("x")
	assert_true(CityShelf.write("old", {"plain": 1}))
	assert_false(FileAccess.file_exists(old))
	assert_true(FileAccess.file_exists(CityShelf.path_of("old")))


func test_without_a_folder_nothing_is_kept() -> void:
	var there := CityShelf.folder
	CityShelf.folder = ""
	assert_null(CityShelf.made(func() -> RefCounted: return CityFar.new())[1])
	assert_false(CityShelf.write("far", _packed))
	assert_null(CityShelf.fetch("far"))
	CityShelf.folder = there
