extends Node
## GA1 check runner (loaded by tools/playtest/check_moves.gd once the autoloads exist): walks the v2 game from the title through a
## whole netrun with MovesWalk (game moves only, seeded) and writes the per-screen table (screen -> moves -> acted -> changed -> dead)
## and the walk's coverage as JSON to --out=<file>. Scene changes are off; the walk mounts each scene the game asks for. Its own
## save slot; the title's new campaign slot is deleted again. Not game code.

const SLOT := "check_moves"
const MAX_STEPS := 900


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://check_moves.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	AudioDirector.muted = true
	RunManager.reset()
	var walk := MovesWalk.new()
	add_child(walk)
	await walk.start()
	await walk.walk(MAX_STEPS)
	var data := {"table": walk.table, "did": walk.did, "failures": Array(walk.failures), "steps": walk.steps.size(), "text": walk.table_text()}
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, " "))
		f.close()
	print(walk.table_text())
	walk.finish()
	RunManager.delete_save()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	get_tree().quit(0 if walk.failures.is_empty() else 1)
