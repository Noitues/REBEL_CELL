class_name ErrorEar
extends Logger
## Hears every script and engine error while the mouse plays. Errors can come from any thread.

var _lock := Mutex.new()
var _heard: Array[Dictionary] = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, kind: int, traces: Array[ScriptBacktrace]) -> void:
	if kind == ERROR_TYPE_WARNING:
		return
	var way := ""
	for t in traces:
		if t.get_frame_count() > 0:
			way = t.format(0, 4)
			break
	_lock.lock()
	_heard.append({"what": rationale if rationale != "" else code, "where": "%s:%d %s" % [file, line, function], "way": way})
	_lock.unlock()


## What was heard since the last call.
func take() -> Array[Dictionary]:
	_lock.lock()
	var out := _heard
	_heard = []
	_lock.unlock()
	return out
