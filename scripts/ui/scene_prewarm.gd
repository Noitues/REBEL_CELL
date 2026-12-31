class_name ScenePrewarm
extends RefCounted
## Jack-in prewarm (art/jackin-prewarm, B-083): loads a scene file (and the scripts, textures and shaders it names) on
## ResourceLoader's worker threads ahead of the switch to it, and keeps the PackedScene alive, so `change_scene_to_file` finds
## it cached instead of spending seconds of the jack's cover frame on the load. View-only: it reads files and touches no game
## state. The instantiate itself (_ready) stays on the main thread. Skipped headless, where nothing is drawn.

## Loaded scenes kept alive, by path (a cached resource is dropped once nothing references it).
static var _held: Dictionary = {}
## Paths whose threaded request is still running.
static var _asked: Dictionary = {}


## Asks for `path` to be loaded in the background (once; a path already held or asked for does nothing).
static func request(tree: SceneTree, path: String) -> void:
	if tree == null or DisplayServer.get_name() == "headless" or _held.has(path) or _asked.has(path):
		return
	if ResourceLoader.load_threaded_request(path) != OK:
		return
	_asked[path] = true
	tree.process_frame.connect(_poll.bind(tree, path), CONNECT_ONE_SHOT)


## True once `path` has landed and is held.
static func is_held(path: String) -> bool:
	return _held.has(path)


## Drops the held scenes and forgets the requests (tests).
static func forget_all() -> void:
	_held.clear()
	_asked.clear()


static func _poll(tree: SceneTree, path: String) -> void:
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		tree.process_frame.connect(_poll.bind(tree, path), CONNECT_ONE_SHOT)
		return
	_asked.erase(path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_held[path] = ResourceLoader.load_threaded_get(path)
