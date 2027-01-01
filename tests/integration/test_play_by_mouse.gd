extends GutTest
## The seams of a campaign with real mouse presses alone (tools/playtest/play_by_mouse.py --seams all): the game itself runs beside the tests, headless,
## several at once. Each seam is set up and never played for (`MouseSeam.ALL`): a run and a raid won and lost, a raid that is left in every part of it and
## goes on, the fall of our HQ, the last of the crew, the last site, the end of the campaign. Nobody may be stuck, and each comes out where it has to.

const SCENE := "res://tools/playtest/mouse/mouse_play.tscn"
const FPS := "20"
const HOMES: Array[String] = ["XDG_DATA_HOME", "APPDATA"]
## What only looks wrong (a sign under another one) is for the long runs to tell.
const BAD: Array[String] = ["STUCK", "NOT THERE", "ERROR", "NOT THE SAME", "BEGUN AGAIN", "ANOTHER RAID", "INNER NAME"]
const STEPS := 170
const AT_ONCE := 3
## Seconds for one seam (it takes 15 to 45).
const PATIENCE := 240.0

var _pids: Dictionary = {}  # seam -> process


func after_all() -> void:
	for seam: String in _pids:
		if OS.is_process_running(_pids[seam]):
			OS.kill(_pids[seam])


func _out(seam: String) -> String:
	return ProjectSettings.globalize_path("user://by_mouse_%s" % seam)


func _begin(seam: String) -> void:
	var out := _out(seam)
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute(out.path_join("played.json"))
	var was: Dictionary = {}
	for h in HOMES:  # its saves and settings are its own
		was[h] = OS.get_environment(h)
		OS.set_environment(h, out)
	_pids[seam] = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", FPS,
			"--log-file", out.path_join("log.txt"), SCENE, "--", "--seed=1", "--steps=%d" % STEPS, "--seam=%s" % seam, "--out=%s" % out])
	for h in HOMES:
		if was[h] == "":
			OS.unset_environment(h)
		else:
			OS.set_environment(h, was[h])


func _judge(seam: String) -> void:
	var told := _out(seam).path_join("played.json")
	assert_true(FileAccess.file_exists(told), "%s: it played to its end:\n%s" % [seam, FileAccess.get_file_as_string(_out(seam).path_join("log.txt")).right(3000)])
	if not FileAccess.file_exists(told):
		return
	var res: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(told))
	assert_gt(int(res["moves"]), 0, "%s: the campaign goes on" % seam)
	for f: Dictionary in res["findings"]:
		assert_false(f["kind"] in BAD, "%s: %s in %s: %s\n%s" % [seam, f["kind"], f["place"], f["what"], "\n".join(PackedStringArray(f["last"]))])
	if (MouseSeam.ALL[seam] as Dictionary).has("everywhere"):
		assert_gt(int(res["back"]), 2, "%s: it was left and continued" % seam)


func test_every_seam_is_gone_through_by_mouse() -> void:
	var waiting := MouseSeam.ALL.keys()
	var running: Array[String] = []
	while not waiting.is_empty() or not running.is_empty():
		while running.size() < AT_ONCE and not waiting.is_empty():
			running.append(waiting.pop_front())
			_begin(running[-1])
		var done := func() -> bool: return running.any(func(s: String) -> bool: return not OS.is_process_running(_pids[s]))
		if not await BoundedWait.until(get_tree(), done, PATIENCE):
			assert_true(false, "nothing comes to its end: %s" % [running])
			return
		for seam: String in running.duplicate():
			if not OS.is_process_running(_pids[seam]):
				running.erase(seam)
				assert_eq(OS.get_process_exit_code(_pids[seam]), 0, "%s: the program ends as it should" % seam)
				_judge(seam)
