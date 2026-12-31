extends SceneTree
## Holds RaidBNext against a file of tools/raid_b/next_fixture.js: godot --headless --path . -s tools/raid_b/compare_next.gd -- <file.json>


func _init() -> void:
	var check := RaidBNextCheck.new()
	for path in OS.get_cmdline_user_args():
		check.compare(path)
	for l in check.wrong.slice(0, 20):
		print(l)
	print("%d questions, %d differ" % [check.asked, check.wrong.size()])
	quit(1 if check.wrong.size() > 0 or check.asked == 0 else 0)
