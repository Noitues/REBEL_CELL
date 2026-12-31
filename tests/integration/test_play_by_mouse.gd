extends GutTest
## The short version of the mouse that plays (tools/playtest/play_by_mouse.py): the game itself runs beside the tests, headless, and is played with real
## mouse presses alone. A new campaign with its first run, left for the title and continued, then a raid from its call on. Nobody may be stuck.

const SCENE := "res://tools/playtest/mouse/mouse_play.tscn"
const FPS := "20"
const HOMES: Array[String] = ["XDG_DATA_HOME", "APPDATA"]
## What only looks wrong (a sign under another one) is for the long runs to tell.
const BAD: Array[String] = ["STUCK", "ERROR", "NOT THE SAME"]


func _play(p_seed: int, from: String, steps: int) -> Dictionary:
	var out := ProjectSettings.globalize_path("user://by_mouse_%s_%d" % [from, p_seed])
	DirAccess.make_dir_recursive_absolute(out)
	var told := out.path_join("played.json")
	DirAccess.remove_absolute(told)
	var was: Dictionary = {}
	for h in HOMES:  # its saves and settings are its own
		was[h] = OS.get_environment(h)
		OS.set_environment(h, out)
	var said: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", FPS, SCENE, "--",
			"--seed=%d" % p_seed, "--steps=%d" % steps, "--brisk=1", "--from=%s" % from, "--out=%s" % out], said, true)
	for h in HOMES:
		if was[h] == "":
			OS.unset_environment(h)
		else:
			OS.set_environment(h, was[h])
	assert_true(FileAccess.file_exists(told), "it played to its end (exit code %d):\n%s" % [code, String(said[0]).right(3000)])
	if not FileAccess.file_exists(told):
		return {}
	var res: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(told))
	for f: Dictionary in res["findings"]:
		assert_false(f["kind"] in BAD, "%s in %s: %s\n%s" % [f["kind"], f["place"], f["what"], "\n".join(PackedStringArray(f["last"]))])
	return res


func test_a_first_run_is_played_left_and_continued() -> void:
	var res := _play(11, "title", 120)
	if res.is_empty():
		return
	assert_gt(int(res["moves"]), 15.0, "the campaign goes on")
	assert_gt(int(res["back"]), 0, "it was left for the title and continued")
	assert_true((res["been"] as Dictionary).has("fight"))


func test_a_raid_is_played_to_its_end() -> void:
	var res := _play(53, "raid_incoming", 170)
	if res.is_empty():
		return
	assert_true((res["been"] as Dictionary).keys().any(func(k: String) -> bool: return not k.begins_with("brief") and not k.begins_with("title")),
			"the raid is over and what follows is there: %s" % [res["been"]])
