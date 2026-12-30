extends GutTest
## The shortcut scene of every transition (tools/transition_lab/all_transitions.tscn): its list points only to what loads, one entry goes
## the whole way by keys, and the page ALL.md says what the list says.

const TOOL := preload("res://tools/transition_lab/all_transitions.gd")


func test_every_entry_points_to_something_that_loads() -> void:
	var list := TransitionList.new()
	var ids := {}
	for g: Dictionary in list.groups:
		assert_lte((g["entries"] as Array).size(), 10, "a number key for each in %s" % g["name"])
	for e: Dictionary in list.entries():
		assert_false(ids.has(e["id"]), "%s is there once" % e["id"])
		ids[e["id"]] = true
		assert_true(TransitionList.STATES.has(e["state"]), "%s has a state" % e["id"])
		assert_true(e["state"] == "missing" or not (e["versions"] as Array).is_empty(), "%s can be played" % e["id"])
		assert_true(e["state"] != "missing" or e["note"] != "", "%s says what is missing" % e["id"])
		for v: Dictionary in e["versions"]:
			var path := TransitionList.TOOLS + String(v["scene"])
			assert_true(ResourceLoader.exists(path), "%s: %s" % [e["id"], path])
			var scene := load(path) as PackedScene
			assert_not_null(scene)
			assert_true(TOOL.tame(TOOL.script_of(scene)), "%s asks and ends at LabArgs" % path)


func test_the_page_is_made_from_the_list() -> void:
	assert_eq(FileAccess.get_file_as_string(TransitionList.TABLE), TransitionList.new().table(), "run tools/transition_lab/all_transitions_table.gd")


func test_a_number_key_plays_and_escape_comes_back() -> void:
	var page := AllTransitionsPage.new()
	page.fill(TransitionList.new())
	add_child_autofree(page)
	watch_signals(page)
	page.key(KEY_DOWN)
	page.key(KEY_1)
	assert_signal_emitted_with_parameters(page, "chosen", ["B1"])
	assert_false(page.key(KEY_5), "nothing to play there")
	assert_true(page.key(KEY_UP))
	assert_signal_emit_count(page, "chosen", 1)


func test_the_arguments_of_one_film() -> void:
	assert_eq(TOOL.asked(["--play", "D3", "--quit"]), {"play": "D3", "quit": ""})
	assert_eq(TOOL.asked(["--play=D3", "--version", "in the World"]), {"play": "D3", "version": "in the World"})
