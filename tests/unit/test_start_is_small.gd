extends GutTest
## What the program reads before its first picture stays small (docs/TECH_SPEC.md, "The start"): a class named in code is read together with everything
## it names itself. One careless name in Settings once put the whole game, 247,000 lines, before the title.

const SCENE := "res://scenes/b/start.tscn"
## Lines of script. 37,000 when this was written.
const MOST := 45000
const DIR := "user://gut_start"

var _by_class := {}
var _from := {}  # path -> who asked for it


func after_each() -> void:
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		DirAccess.remove_absolute(DIR.path_join(f))


func test_the_start_does_not_read_the_game() -> void:
	assert_eq(String(ProjectSettings.get_setting("application/run/main_scene")), SCENE)
	for c: Dictionary in ProjectSettings.get_global_class_list():
		_by_class[String(c["class"])] = String(c["path"])
	var roots: Array[String] = []
	for p: Dictionary in ProjectSettings.get_property_list():
		if String(p["name"]).begins_with("autoload/"):
			var path := String(ProjectSettings.get_setting(p["name"])).trim_prefix("*")
			_by_class[String(p["name"]).trim_prefix("autoload/")] = path
			roots.append(path)
	roots.append_array(_scripts_in(SCENE))
	var lines := 0
	var open := roots.duplicate()
	for r in roots:
		_from[r] = ""
	while not open.is_empty():
		var path: String = open.pop_back()
		var text := FileAccess.get_file_as_string(path)
		lines += text.count("\n")
		for next in _named(text):
			if not _from.has(next):
				_from[next] = path
				open.append(next)
	gut.p("the start reads %d scripts, %d lines" % [_from.size(), lines])
	assert_gt(_from.size(), 50, "the scan works")
	assert_lt(lines, MOST, "lines read before the first picture")
	for heavy: String in ["BGame", "PlaytestBridge", "PanelLayer", "BCampaignSession", "RaidBoardStage", "RaidBoardView", "WorldRoom", "WorldStreet", "CityView3D",
			"NeonCity", "HudBar", "MapLegend"]:
		assert_false(_from.has(_by_class[heavy]), "%s is read at the start: %s" % [heavy, _way(_by_class[heavy])])


## The scripts that `text` has read with it: classes and autoloads it names, and what it preloads.
func _named(text: String) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("preload\\(\"(res://[^\"]+)\"\\)").search_all(text):
		var file := m.get_string(1)
		if file.ends_with(".gd"):
			out.append(file)
		elif file.ends_with(".tres") or file.ends_with(".tscn"):
			out.append_array(_scripts_in(file))
	var code := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\\n])*\"").sub(RegEx.create_from_string("(?m)#.*$").sub(text, "", true), "\"\"", true)
	for m in RegEx.create_from_string("\\b[A-Z]\\w+\\b").search_all(code):
		if _by_class.has(m.get_string()) and not _by_class[m.get_string()] in out:
			out.append(_by_class[m.get_string()])
	return out


func _scripts_in(file: String) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("path=\"(res://[^\"]+\\.gd)\"").search_all(FileAccess.get_file_as_string(file)):
		out.append(m.get_string(1))
	return out


func _way(path: String) -> String:
	var out := ""
	while path != "" and _from.has(path):
		out += path.get_file() + " < "
		path = _from[path]
	return out


func test_a_kind_is_asked_by_name() -> void:
	var sticker := HoloSticker.new()
	autofree(sticker)
	assert_true(ScriptKind.is_a(sticker, &"HoloSticker"))
	assert_false(ScriptKind.is_a(sticker, &"VerbSticker"))
	assert_false(ScriptKind.is_a(null, &"HoloSticker"))
	var world := World.new()
	autofree(world)
	assert_true(ScriptKind.is_any(world, [&"HudBar", &"CityViewGround"]), "what it extends counts")
	for kind: StringName in Fx.STICKERS + Fx.AVOIDED + Fx.BORDERED + [&"HudBar", &"HudStats", &"VinylSticker"] as Array[StringName]:
		assert_true(ProjectSettings.get_global_class_list().any(func(c: Dictionary) -> bool: return c["class"] == kind), "%s is still called so" % kind)
	assert_eq(Fx.JACK_TILE, Vector2(NeonCity.TILE_A, NeonCity.TILE_B))
	assert_eq(Settings.BRIDGE_ENV, PlaytestBridge.ENV)


func test_who_builds_on_threads_is_waited_for_at_the_end() -> void:
	assert_true(CityBakeCache.shutdown in ExitJobs._early)
	for job: Callable in [CityBakeCache.shutdown, CityPrewarm.finish_all, CityView3D.finish_jobs]:
		assert_true(job in ExitJobs._jobs, str(job))


func test_the_last_campaigns_end_is_found_without_the_rules() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var slots := BSaveSlots.new(DIR)
	assert_eq(BSlotFiles.last_result(DIR), "", "no campaign yet")
	for result: Variant in ["won", "lost", null]:
		var d := {"kind": BCampaignSave.KIND, "version": BCampaignSave.VERSION, "seed": 1, "inputs": [], "digest": {"hq": [3, 5], "crew": [], "result": result}}
		BSaveFile.write_atomic(slots.path_of(2), BCampaignSave.to_text(d))
		assert_eq(BSlotFiles.last_result(DIR), String(slots.summary(slots.latest())["result"]), str(result))
	FileAccess.open(slots.path_of(1), FileAccess.WRITE).store_string("no save")
	assert_eq(BSlotFiles.last_result(DIR), "", "a file that is no save ends nothing")


func test_what_goes_past_the_start_scene() -> void:
	for usual: bool in [false, true]:
		assert_eq(GameStart.city_first(usual, PackedStringArray(["--takeover"]), ""), usual, "as the config says")
		assert_true(GameStart.city_first(usual, PackedStringArray([GameStart.ON_A_THREAD]), ""))
		assert_false(GameStart.city_first(usual, PackedStringArray(["--at-once"]), ""))
		assert_false(GameStart.city_first(usual, PackedStringArray([GameStart.ON_A_THREAD, "--jump=hq_ready"]), ""))
		assert_false(GameStart.city_first(usual, PackedStringArray([GameStart.ON_A_THREAD]), "1"), "the playtest bridge wants the game")
	assert_eq(StartTimes.file_of(PackedStringArray(["--at-once", "--start-times=C:/a b/1.json"])), "C:/a b/1.json")
	assert_eq(StartTimes.file_of(PackedStringArray(["--at-once"])), "")
	assert_true("--jump=".begins_with(BJumpDriver.CMD_ARG) and "--boss1=" == BGame.BOSS1_ARG)


func test_the_content_is_there_when_it_is_asked_for() -> void:
	var registry: Node = (load("res://scripts/autoload/content_registry.gd") as GDScript).new()
	add_child_autofree(registry)
	assert_eq((registry._by_id as Dictionary).size(), 0, "nothing is read before that")
	registry.ahead()
	assert_eq(registry.all_ids(), ContentRegistry.all_ids(), "read on a worker, waited for")
	assert_not_null(registry.config)
	assert_eq((registry.validate() as PackedStringArray).size(), 0)
