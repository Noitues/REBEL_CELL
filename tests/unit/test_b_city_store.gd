extends GutTest
## Cities kept on disk (`BCityStore`): what is read is what was written, and whatever is broken or made of something else is not there.

const FOLDER := "user://test_city_store"
const PARTS := "user://test_city_store_parts"
const CITY: Dictionary = {"seed": 7, "rect": Rect2i(-3, -4, 9, 8)}


func before_each() -> void:
	_empty(FOLDER)
	_empty(PARTS)


func after_all() -> void:
	before_each()


func _empty(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file)))


func _city() -> Dictionary:
	var out := CITY.duplicate()
	var cells: Array[Rect2i] = [Rect2i(1, 2, 1, 1), Rect2i(3, 2, 2, 1)]
	out["cells"] = cells
	out["tops"] = PackedFloat32Array([0.1, 1.0 / 3.0])
	return out


func test_what_is_read_is_what_was_written() -> void:
	var store := BCityStore.new(FOLDER)
	assert_eq(store.read("7"), {}, "nothing yet")
	assert_true(store.write("7", _city()))
	var back := BCityStore.new(FOLDER).read("7")
	assert_eq(back, _city())
	assert_true((back["cells"] as Array).is_same_typed(_city()["cells"]), "typed lists stay typed")
	assert_eq(store.read("8"), {}, "another city")
	assert_eq(DirAccess.get_files_at(FOLDER).size(), 1, "nothing half written is left")


func test_a_broken_file_is_not_there() -> void:
	var store := BCityStore.new(FOLDER)
	store.write("7", _city())
	var path := store.path_of("7")
	var good := FileAccess.get_file_as_bytes(path)
	var other := good.duplicate()
	other[good.size() - 3] ^= 1
	for bad: PackedByteArray in [good.slice(0, good.size() / 2), good.slice(0, 10), PackedByteArray(), other]:
		_lay(path, bad)
		assert_eq(store.read("7"), {}, "%d bytes" % bad.size())
	assert_true(store.write("7", _city()))
	assert_eq(store.read("7"), _city(), "the next one written takes its place")


func test_a_switch_flipped_in_memory_is_another_city() -> void:
	var config := BCityStore.now_of(CityView3D.CONFIG)
	var flipped: CityConfig = CityView3D.CONFIG.duplicate()
	assert_eq(BCityStore.now_of(flipped), config)
	flipped.height_px_bu *= 2.0
	assert_ne(BCityStore.now_of(flipped), config)


func test_any_changed_file_is_another_game() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PARTS))
	_lay(PARTS.path_join("a.gd"), "one".to_utf8_buffer())
	_lay(PARTS.path_join("b.png"), "picture".to_utf8_buffer())
	var first := _made_of()
	_lay(PARTS.path_join("b.png"), "other picture".to_utf8_buffer())
	assert_eq(_made_of(), first, "a picture makes no city")
	_lay(PARTS.path_join("a.gd"), "two".to_utf8_buffer())
	var second := _made_of()
	assert_ne(second, first)
	# an exported game: the script is a pointer to its compiled one
	_lay(PARTS.path_join("c.gdc"), "compiled".to_utf8_buffer())
	_lay(PARTS.path_join("c.gd.remap"), ("[remap]\n\npath=\"%s\"\n" % PARTS.path_join("c.gdc")).to_utf8_buffer())
	var third := _made_of()
	assert_ne(third, second)
	_lay(PARTS.path_join("c.gdc"), "compiled anew".to_utf8_buffer())
	assert_ne(_made_of(), third)


func test_only_the_newest_stay() -> void:
	var store := BCityStore.new(FOLDER)
	for n in BCityStore.KEPT + 3:
		store.write(str(n), _city())
		assert_eq(store.read(str(n)), _city(), "the one just written stays")
	assert_eq(DirAccess.get_files_at(FOLDER).size(), BCityStore.KEPT)


func test_tests_share_no_store() -> void:
	assert_null(BCitySource.store)


func _made_of() -> String:
	var all := HashingContext.new()
	all.start(HashingContext.HASH_SHA256)
	BCityStore.add_folder(PARTS, all)
	return all.finish().hex_encode()


func _lay(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
