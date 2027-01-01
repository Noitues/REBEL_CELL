extends GutTest
## Lab capture server request parser (tools/dev/lab_request.gd): every shared case in
## tools/dev/lab_request_cases.json gives the same verdict as tools/dev/lab_server.py's validate_request
## (tools/dev/test_dev_tools.py), malformed text is an error reply (never a crash), defaults are filled in,
## and the scene-reuse key and lab args follow the request.

const LabRequest := preload("res://tools/dev/lab_request.gd")
const CASES := "res://tools/dev/lab_request_cases.json"


func test_shared_cases_match_the_python_parser() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASES))
	var cases: Array = data["cases"]
	assert_gt(cases.size(), 20, "the shared case table is loaded")
	for c in cases:
		var res := LabRequest.validate(c["req"])
		var want := String(c["error"])
		if want == "":
			assert_true(res["ok"], "%s: valid (%s)" % [c["name"], res["error"]])
		else:
			assert_false(res["ok"], "%s: rejected" % c["name"])
			assert_string_contains(String(res["error"]), want, "%s: message" % c["name"])


func test_malformed_text_is_an_error_reply() -> void:
	for text in ["", "{", "not json", "[1,", "null", "42", "\"x\""]:
		var res := LabRequest.parse(text)
		assert_false(res["ok"], "'%s' is rejected" % text)
		assert_ne(String(res["error"]), "", "'%s' has a message" % text)
		assert_true(res["req"] is Dictionary, "'%s' still gives a req dict for the reply" % text)


func test_defaults_and_typed_values() -> void:
	var res := LabRequest.parse('{"id": "a1", "scene": "res://tools/city/city_lab.tscn", "seed": 7, "size": [640, 360]}')
	assert_true(res["ok"], res["error"])
	var req: Dictionary = res["req"]
	assert_eq(req["cmd"], "capture")
	assert_eq(req["frames"], LabRequest.FRAMES_DEFAULT)
	assert_eq(req["seed"], 7)
	assert_eq(typeof(req["seed"]), TYPE_INT, "JSON numbers become ints")
	assert_eq(req["size"], [640, 360])
	assert_eq(req["camera"], {})
	assert_eq(req["out"], "")
	assert_eq(req["ready_timeout_s"], LabRequest.READY_TIMEOUT_DEFAULT)


func test_scene_key_and_lab_args() -> void:
	var a: Dictionary = LabRequest.parse('{"id": "a", "scene": "res://s.tscn", "seed": 3, "args": ["--day=1"]}')["req"]
	var b: Dictionary = LabRequest.parse('{"id": "b", "scene": "res://s.tscn", "seed": 3, "args": ["--day=1"], "camera": {"pose": "x"}}')["req"]
	var c: Dictionary = LabRequest.parse('{"id": "c", "scene": "res://s.tscn", "seed": 4, "args": ["--day=1"]}')["req"]
	assert_eq(LabRequest.scene_key(a), LabRequest.scene_key(b), "camera and id do not reload the scene")
	assert_ne(LabRequest.scene_key(a), LabRequest.scene_key(c), "a new seed reloads it")
	assert_eq(LabRequest.lab_args(a), PackedStringArray(["--day=1", "--seed=3"]))
	var d: Dictionary = LabRequest.parse('{"id": "d", "scene": "res://s.tscn", "seed": 3, "args": ["--seed=9"]}')["req"]
	assert_eq(LabRequest.lab_args(d), PackedStringArray(["--seed=9"]), "an explicit --seed arg wins")
	var e: Dictionary = LabRequest.parse('{"id": "e", "scene": "res://s.tscn"}')["req"]
	assert_eq(LabRequest.lab_args(e), PackedStringArray(), "no seed, no --seed arg")
