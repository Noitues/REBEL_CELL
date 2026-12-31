class_name BCityStore
extends RefCounted
## Cities as plain data (`BCitySource.city`) kept on disk, so that a campaign that is gone on with does not have to build its city again. A file's name
## says what it was made of: the city's seed, every script and every content file of the game, the engine and what the city's configs hold right now.
## Whatever is broken, half written or made of something else is not there. Slow the first time (it reads the whole game): only to be asked on a worker.

const FOLDER := "user://city"
const ENDING := ".city"
const TMP := ".tmp"
## So many of the newest files stay.
const KEPT := 12
const SHA_BYTES := 32
const SIZE_BYTES := 4
## No city is bigger than this unpacked: another number is no size.
const MOST_BYTES := 1 << 26
const ROOTS: Array[String] = ["res://scripts", "res://content"]
const KINDS: Array[String] = ["gd", "tres", "json", "gdshader"]
## An exported game has a pointer of this ending in place of a script or resource.
const REMAP := "remap"

var folder := FOLDER
var _made_of := ""
var _lock := Mutex.new()


func _init(p_folder: String = FOLDER) -> void:
	folder = p_folder


## The city `of` (its seed and switches, `BCitySource.key_of`); empty when it is not here.
func read(of: String) -> Dictionary:
	var path := path_of(of)
	if not FileAccess.file_exists(path):
		return {}
	var all := FileAccess.get_file_as_bytes(path)
	if all.size() <= SHA_BYTES + SIZE_BYTES:
		return {}
	var body := all.slice(SHA_BYTES)
	if _sha(body) != all.slice(0, SHA_BYTES):
		return {}
	var size := body.decode_u32(0)
	if size > MOST_BYTES:
		return {}
	var out: Variant = bytes_to_var(body.slice(SIZE_BYTES).decompress(size, FileAccess.COMPRESSION_ZSTD))
	return out if out is Dictionary else {}


## Keeps `city`: written whole under another name first. False: it could not be written, and nothing has changed.
func write(of: String, city: Dictionary) -> bool:
	var raw := var_to_bytes(city)
	var body := PackedByteArray()
	body.resize(SIZE_BYTES)
	body.encode_u32(0, raw.size())
	body.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := path_of(of)
	var file := FileAccess.open(path + TMP, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(_sha(body))
	file.store_buffer(body)
	var whole := file.get_error() == OK
	file.close()
	if not whole or not BSaveFile.commit(path + TMP, path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + TMP))
		return false
	_tidy(path)
	return true


## The file of the city `of`.
func path_of(of: String) -> String:
	return folder.path_join((of + "|" + made_of() + "|" + now_of(CityView3D.CONFIG) + "|" + now_of(CityPlan.plan_config())).sha256_text() + ENDING)


## What the game is made of: one word for all its scripts and content and the engine. Read once.
func made_of() -> String:
	_lock.lock()
	if _made_of == "":
		var all := HashingContext.new()
		all.start(HashingContext.HASH_SHA256)
		all.update(str(Engine.get_version_info()["string"]).to_utf8_buffer())
		for root in ROOTS:
			add_folder(root, all)
		_made_of = all.finish().hex_encode()
	_lock.unlock()
	return _made_of


## Adds the names and contents of the scripts and content files in `at` and below it to `all`.
static func add_folder(at: String, all: HashingContext) -> void:
	var files := DirAccess.get_files_at(at)
	files.sort()
	for file in files:
		var path := at.path_join(file)
		var plain := file.trim_suffix("." + REMAP)
		if not KINDS.has(plain.get_extension()):
			continue
		if plain != file:
			var pointer := ConfigFile.new()
			if pointer.load(path) == OK:
				path = pointer.get_value(REMAP, "path", path)
		all.update(plain.to_utf8_buffer())
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			all.update(bytes)
	var below := DirAccess.get_directories_at(at)
	below.sort()
	for folder_name in below:
		add_folder(at.path_join(folder_name), all)


## What `config` holds right now, in one word: a tool may have flipped a switch in memory.
static func now_of(config: Resource) -> String:
	var all := PackedStringArray()
	for p in config.get_property_list():
		if p["usage"] & PROPERTY_USAGE_STORAGE and p["type"] != TYPE_OBJECT:
			all.append("%s=%s" % [p["name"], var_to_str(config.get(p["name"]))])
	return "\n".join(all).sha256_text()


## Only the newest `KEPT` stay; `last` is the one that was just written.
func _tidy(last: String) -> void:
	var old: Array[Array] = []
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.ends_with(ENDING) and path != last:
			old.append([FileAccess.get_modified_time(path), path])
	old.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	for gone in old.slice(KEPT - 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gone[1]))


static func _sha(bytes: PackedByteArray) -> PackedByteArray:
	var all := HashingContext.new()
	all.start(HashingContext.HASH_SHA256)
	all.update(bytes)
	return all.finish()
