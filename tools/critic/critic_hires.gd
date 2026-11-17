extends Node
## Critic loop (art, 2026-11-17): mounts a capture tool scene in a 1920 x 1080 quiet window. The user setting keeps
## `Settings.resolution` at 1280 x 720, so this sets it (in memory only, never saved) before the tool is built. The tool
## reads its own args from the same user args (`--tool=` is ignored by them). Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/critic/critic_hires.tscn -- \
##       --tool=res://tools/b_capture/<tool>.tscn --out=<dir>

const SIZE := Vector2i(1920, 1080)
## Frames for the window to take its new size before the tool is built.
const SIZE_SETTLE := 10

var tool_path: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tool="):
			tool_path = a.substr(7)
	Settings.resolution = SIZE
	Settings.apply_display()
	_mount.call_deferred()


func _mount() -> void:
	for i in SIZE_SETTLE:
		await get_tree().process_frame
	var ps: PackedScene = load(tool_path) as PackedScene
	if ps == null:
		print("critic_hires: no tool scene at ", tool_path)
		get_tree().quit(1)
		return
	add_child(ps.instantiate())
