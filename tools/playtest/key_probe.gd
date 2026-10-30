extends Node
## Playtest tooling probe: logs every InputEventKey the game receives, one line each, to the file named by
## --key-log=<path> (default user://key_probe.log). Used by tools/playtest/check_keys.py to prove that one
## harness key press reaches Godot as one logical key event.

var _log: FileAccess


func _ready() -> void:
	var path: String = "user://key_probe.log"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--key-log="):
			path = a.substr(10)
	_log = FileAccess.open(path, FileAccess.WRITE)


func _input(event: InputEvent) -> void:
	if _log == null or not (event is InputEventKey):
		return
	var e: InputEventKey = event
	_log.store_line("KEY keycode=%d phys=%d unicode=%d pressed=%s echo=%s shift=%s ctrl=%s" % [
		e.keycode, e.physical_keycode, e.unicode, e.pressed, e.echo, e.shift_pressed, e.ctrl_pressed])
	_log.flush()
