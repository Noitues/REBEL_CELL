class_name BSaveAhead
extends RefCounted
## Reads the save that is likely to be continued while the title stands, away from the main thread: every raid that was played is played again then, which takes
## seconds late in a campaign. While it reads, nobody else may make or load a campaign: `take` or `stop` first.

var _thread: Thread
var _path := ""
## The file as it was when it was read: if it is another one now, what was read counts for nothing.
var _text := ""


## Starts to read the save at `path`. The same file again starts nothing.
func read(path: String) -> void:
	var text := _file(path)
	if _thread != null and path == _path and text == _text:
		return
	stop()
	if text == "":
		return
	_path = path
	_text = text
	_thread = Thread.new()
	_thread.start(_load.bind(text))


## True when `take` need not wait.
func is_ready() -> bool:
	return _thread == null or not _thread.is_alive()


## What `BCampaignSave.load_save` says of the save at `path`; waits for it. Null when it was not read, or was written again since. Only once: a campaign is played on.
func take(path: String) -> Variant:
	if _thread == null:
		return null
	var out: Variant = _thread.wait_to_finish()
	_thread = null
	return out if path == _path and _file(path) == _text else null


## Waits for the end of it and forgets what was read.
func stop() -> void:
	if _thread != null:
		_thread.wait_to_finish()
	_thread = null


static func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func _load(text: String) -> Variant:
	return BCampaignSave.load_save(BCampaignSave.from_text(text), null, null, BCitySource.maker())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread != null:
		_thread.wait_to_finish()
