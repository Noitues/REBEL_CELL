class_name CityShelf
extends RefCounted
## What CityMeshes has built once, kept in a file for the next start of the game: the city is the same every time, reading it takes a fraction of
## building it. A file is only read by the build that wrote it: its name holds a hash of all scripts and content a build reads. No file, a broken or a
## strange one: it is built. Tests and headless runs use none unless they set `folder`.

const FOLDER := "user://world"
const EXT := "city"
const MARK := "REBEL_CELL city 1"
## All that a build is made from; whole folders, so that nobody has to think of this list when a file is added.
const MADE_FROM: Array[String] = ["res://scripts/ui/city_meshes", "res://scripts/ui/raid_board", "res://scripts/ui/city_view", "res://scripts/ui/kit/materials",
	"res://scripts/data", "res://content/config", "res://content/city"]
## Where a mesh keeps what it was made from until it is put away: asked back from the card on a thread it could wait for ever.
const ARRAYS := &"shelf_arrays"

## Where the files lie; "": nothing is kept.
static var folder := FOLDER if DisplayServer.get_name() != "headless" else ""
static var _hash := ""
static var _guard := Mutex.new()
static var _noting := {}  # threads that build something to be kept


## `mesh` was just made from `arrays` with `flags`: noted if this thread builds something that is kept (`made`).
static func remember(mesh: ArrayMesh, arrays: Array, flags: int) -> void:
	_guard.lock()
	var noted := _noting.has(OS.get_thread_caller_id())
	_guard.unlock()
	if noted:
		mesh.set_meta(ARRAYS, [arrays, flags])


## What `build` makes, on this thread: [the thing, itself as plain data for `write`; null: it is not kept].
static func made(build: Callable) -> Array:
	if folder == "":
		return [build.call(), null]
	var me := OS.get_thread_caller_id()
	_guard.lock()
	_noting[me] = true
	_guard.unlock()
	var thing := build.call() as RefCounted
	_guard.lock()
	_noting.erase(me)
	_guard.unlock()
	var packed: Variant = _packed(thing) if thing != null else null
	_forget(thing)
	return [thing, packed]


## The thing kept as `named`; null: there is none for this build. Runs on any thread.
static func fetch(named: String) -> RefCounted:
	if folder == "":
		return null
	var path := path_of(named)
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_length() == 0:
		return null
	var all: Variant = bytes_to_var(f.get_buffer(f.get_length()))
	if not all is Array or (all as Array).size() != 3 or not (all as Array)[0] is String or all[0] != MARK or not all[2] is String or all[2] != MARK:
		return null
	return _opened(all[1]) as RefCounted


## Writes `packed` (`made`) as `named`, in place of what an older build left there. Runs on any thread.
static func write(named: String, packed: Variant) -> bool:
	if folder == "" or packed == null:
		return false
	var path := path_of(named)
	DirAccess.make_dir_recursive_absolute(folder)
	var early := "%s.%d.new" % [path, OS.get_process_id()]
	var f := FileAccess.open_compressed(early, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	f.store_buffer(var_to_bytes([MARK, packed, MARK]))
	var well := f.get_error() == OK
	f.close()
	if not well or DirAccess.rename_absolute(early, path) != OK:
		DirAccess.remove_absolute(early)
		return false
	for file in DirAccess.get_files_at(folder):
		if file.begins_with(named + "-") and file != path.get_file() and file.get_extension() == EXT:
			DirAccess.remove_absolute(folder.path_join(file))
	return true


static func path_of(named: String) -> String:
	return folder.path_join("%s-%s.%s" % [named, made_from(), EXT])


## The hash of all a build is made from.
static func made_from() -> String:
	_guard.lock()
	if _hash == "":
		var all := PackedStringArray([Engine.get_version_info()["string"]])
		for root in MADE_FROM:
			_sum(root, all)
		_hash = "\n".join(all).md5_text()
	_guard.unlock()
	return _hash


static func _sum(at: String, into: PackedStringArray) -> void:
	var files: Array[String] = []
	files.assign(DirAccess.get_files_at(at))
	IdSort.sort_ids(files)
	for file in files:
		if not file.get_extension() in ["uid", "import"]:
			into.append(at.path_join(file) + " " + FileAccess.get_md5(at.path_join(file)))
	var folders: Array[String] = []
	folders.assign(DirAccess.get_directories_at(at))
	IdSort.sort_ids(folders)
	for next in folders:
		_sum(at.path_join(next), into)


## `v` as plain data; null: it holds something that cannot be kept.
static func _packed(v: Variant) -> Variant:
	if v is ArrayMesh:
		var mesh := v as ArrayMesh
		if mesh.get_surface_count() == 0:
			return {"mesh": []}
		return {"mesh": mesh.get_meta(ARRAYS)} if mesh.has_meta(ARRAYS) and mesh.get_surface_count() == 1 else null
	if v is Image:
		var i := v as Image
		return {"image": [i.get_width(), i.get_height(), i.has_mipmaps(), i.get_format(), i.get_data()]}
	if v is Array:
		var list := []
		for one: Variant in v:
			var p: Variant = _packed(one)
			if p == null:
				return null
			list.append(p)
		return {"list": list}
	if v is Object:
		var thing := v as Object
		var script := thing.get_script() as Script
		if script == null or script.resource_path == "":
			return null
		var has := {}
		for prop in _variables(script):
			var value: Variant = thing.get(prop)
			if value is Texture2D or value is Object and not is_instance_valid(value) or typeof(value) == TYPE_NIL:
				continue  # a picture for the card is made again when it is asked for
			var p: Variant = _packed(value)
			if p == null:
				return null
			has[prop] = p
		return {"script": script.resource_path, "has": has}
	return {"plain": v} if typeof(v) != TYPE_CALLABLE and typeof(v) != TYPE_SIGNAL else null


static func _opened(d: Dictionary) -> Variant:
	if d.has("plain"):
		return d["plain"]
	if d.has("mesh"):
		var mesh := ArrayMesh.new()
		if not (d["mesh"] as Array).is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d["mesh"][0], [], {}, d["mesh"][1])
		return mesh
	if d.has("image"):
		var i: Array = d["image"]
		return Image.create_from_data(i[0], i[1], i[2], i[3], i[4])
	if d.has("list"):
		var list := []
		for one: Dictionary in d["list"]:
			list.append(_opened(one))
		return list
	var thing: Object = (load(d["script"]) as GDScript).new()
	for prop: StringName in d["has"]:
		var value: Variant = _opened(d["has"][prop])
		if value is Array:  # it keeps the type its class gave it
			(thing.get(prop) as Array).assign(value)
		else:
			thing.set(prop, value)
	return thing


static func _variables(script: Script) -> Array[StringName]:
	var out: Array[StringName] = []
	for p in script.get_script_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append(p["name"])
	return out


## The meshes of `v` no longer hold what they were made from.
static func _forget(v: Variant) -> void:
	if v is ArrayMesh:
		(v as ArrayMesh).remove_meta(ARRAYS)
	elif v is Array:
		for one: Variant in v:
			if one is Object or one is Array:
				_forget(one)
	elif v is Object and (v as Object).get_script() != null:
		for prop in _variables((v as Object).get_script()):
			_forget((v as Object).get(prop))
