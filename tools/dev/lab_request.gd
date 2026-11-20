extends RefCounted
## Lab capture server request parser (tools/dev/lab_server.py <-> lab_server.gd). Pure: text in,
## {ok, error, req} out, so a malformed request becomes an error reply and never a crash.
## Mirrors `validate_request` in tools/dev/lab_server.py (both are tested: tools/dev/test_dev_tools.py,
## tests/unit/test_lab_server_request.gd).
##
## A request is one JSON object:
##   {"id": "a1", "cmd": "capture" | "perf" | "motion" | "ping" | "quit",   (cmd defaults to capture)
##    "scene": "res://tools/city/city_lab.tscn",                 (capture / perf / motion: required)
##    "seed": 7, "size": [1280, 720], "frames": 40,              (optional; frames = settle frames first)
##    "args": ["--network=1"],                                   (extra lab user args, "--k=v")
##    "camera": {"pose": "solace:grid", "at": [x, y], "zoom": 300,
##               "position": [x, y, z], "rotation_deg": [x, y, z], "look_at": [x, y, z], "fov": 50},
##    "measure": 240,                                            (perf: frames timed after the settle frames)
##    "every": 6, "count": 12,                                   (motion: a tile every N frames, count tiles)
##    "out": "D:/rc_tmp/x.png", "sent_ms": 1700000000000, "ready_timeout_s": 120}

const CMDS: Array[String] = ["capture", "perf", "motion", "ping", "quit"]
## Commands that load a scene (and take every scene field).
const SCENE_CMDS: Array[String] = ["capture", "perf", "motion"]
const CAMERA_KEYS: Array[String] = ["pose", "at", "zoom", "position", "rotation_deg", "look_at", "fov"]
const KEYS: Array[String] = ["id", "cmd", "scene", "seed", "size", "args", "camera", "frames", "out", "sent_ms", "ready_timeout_s",
	"measure", "every", "count"]
const FRAMES_DEFAULT := 30
const FRAMES_MAX := 10000
const MEASURE_DEFAULT := 240
const MEASURE_MIN := 10
const MEASURE_MAX := 5000
const EVERY_DEFAULT := 6
const EVERY_MAX := 600
const COUNT_DEFAULT := 12
const COUNT_MIN := 2
const COUNT_MAX := 64
const SIZE_MIN := 16
const SIZE_MAX := 8192
const READY_TIMEOUT_DEFAULT := 120.0
const READY_TIMEOUT_MAX := 600.0


## Parses one request's JSON text. Returns {"ok": bool, "error": String, "req": Dictionary}; `req` holds
## every field with its default filled in (camera {}, args [], seed -1 when absent, size [] = keep).
static func parse(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return _err("bad json: %s (line %d)" % [json.get_error_message(), json.get_error_line()])
	return validate(json.data)


## Validates an already-decoded request (see `parse`).
static func validate(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY:
		return _err("request must be a JSON object")
	var d: Dictionary = data
	for k in d.keys():
		if not KEYS.has(str(k)):
			return _err("unknown field '%s'" % str(k))
	var id: Variant = d.get("id")
	if typeof(id) != TYPE_STRING or not _id_ok(id):
		return _err("id must be 1-64 chars of A-Z a-z 0-9 _ -")
	var req := {"id": id, "cmd": "capture", "scene": "", "seed": -1, "size": [], "args": [], "camera": {},
		"frames": FRAMES_DEFAULT, "out": "", "sent_ms": 0.0, "ready_timeout_s": READY_TIMEOUT_DEFAULT,
		"measure": MEASURE_DEFAULT, "every": EVERY_DEFAULT, "count": COUNT_DEFAULT}
	var cmd: Variant = d.get("cmd", "capture")
	if typeof(cmd) != TYPE_STRING or not CMDS.has(cmd):
		return _err("cmd must be one of %s" % str(CMDS), id)
	req["cmd"] = cmd
	if d.has("sent_ms"):
		if not _is_num(d["sent_ms"]):
			return _err("sent_ms must be a number", id)
		req["sent_ms"] = float(d["sent_ms"])
	if not SCENE_CMDS.has(cmd):
		return {"ok": true, "error": "", "req": req}
	var scene: Variant = d.get("scene")
	if typeof(scene) != TYPE_STRING or not String(scene).begins_with("res://") \
			or not (String(scene).ends_with(".tscn") or String(scene).ends_with(".scn")):
		return _err("scene must be a res:// path to a .tscn or .scn", id)
	req["scene"] = scene
	if d.has("seed"):
		if not _is_int(d["seed"]) or float(d["seed"]) < 0:
			return _err("seed must be a non-negative integer", id)
		req["seed"] = int(d["seed"])
	if d.has("size"):
		var s: Variant = d["size"]
		if typeof(s) != TYPE_ARRAY or (s as Array).size() != 2 or not _is_int(s[0]) or not _is_int(s[1]) \
				or int(s[0]) < SIZE_MIN or int(s[1]) < SIZE_MIN or int(s[0]) > SIZE_MAX or int(s[1]) > SIZE_MAX:
			return _err("size must be [w, h], integers %d-%d" % [SIZE_MIN, SIZE_MAX], id)
		req["size"] = [int(s[0]), int(s[1])]
	if d.has("frames"):
		if not _is_int(d["frames"]) or int(d["frames"]) < 0 or int(d["frames"]) > FRAMES_MAX:
			return _err("frames must be an integer 0-%d" % FRAMES_MAX, id)
		req["frames"] = int(d["frames"])
	if d.has("args"):
		if typeof(d["args"]) != TYPE_ARRAY:
			return _err("args must be a list of strings", id)
		var args: Array = []
		for a in d["args"]:
			if typeof(a) != TYPE_STRING or not String(a).begins_with("--"):
				return _err("args entries must be strings starting with --", id)
			args.append(a)
		req["args"] = args
	if d.has("camera"):
		var cam_check := _camera(d["camera"])
		if cam_check != "":
			return _err(cam_check, id)
		req["camera"] = d["camera"]
	if d.has("out"):
		var out: Variant = d["out"]
		if typeof(out) != TYPE_STRING or not String(out).ends_with(".png") or not String(out).is_absolute_path() \
				or String(out).begins_with("res://") or String(out).begins_with("user://"):
			return _err("out must be an absolute file path ending in .png", id)
		req["out"] = out
	if d.has("ready_timeout_s"):
		if not _is_num(d["ready_timeout_s"]) or float(d["ready_timeout_s"]) <= 0.0 \
				or float(d["ready_timeout_s"]) > READY_TIMEOUT_MAX:
			return _err("ready_timeout_s must be a number in (0, %d]" % int(READY_TIMEOUT_MAX), id)
		req["ready_timeout_s"] = float(d["ready_timeout_s"])
	for spec in [["measure", MEASURE_MIN, MEASURE_MAX], ["every", 1, EVERY_MAX], ["count", COUNT_MIN, COUNT_MAX]]:
		var k: String = spec[0]
		if d.has(k):
			if not _is_int(d[k]) or int(d[k]) < int(spec[1]) or int(d[k]) > int(spec[2]):
				return _err("%s must be an integer %d-%d" % [k, int(spec[1]), int(spec[2])], id)
			req[k] = int(d[k])
	return {"ok": true, "error": "", "req": req}


## The scene-reuse key: a request reuses the loaded scene when scene, seed and args match.
static func scene_key(req: Dictionary) -> String:
	return "%s|%d|%s" % [req["scene"], int(req["seed"]), ",".join(PackedStringArray(req["args"]))]


## The user args a lab sees: the request's args plus --seed=<n> when a seed is given and args lack one.
static func lab_args(req: Dictionary) -> PackedStringArray:
	var out := PackedStringArray(req["args"])
	if int(req["seed"]) >= 0:
		var has_seed := false
		for a in out:
			has_seed = has_seed or a.begins_with("--seed=")
		if not has_seed:
			out.append("--seed=%d" % int(req["seed"]))
	return out


static func _camera(cam: Variant) -> String:
	if typeof(cam) != TYPE_DICTIONARY:
		return "camera must be an object"
	for k in (cam as Dictionary).keys():
		if not CAMERA_KEYS.has(str(k)):
			return "unknown camera field '%s'" % str(k)
	if cam.has("pose") and typeof(cam["pose"]) != TYPE_STRING:
		return "camera.pose must be a string"
	for k in ["zoom", "fov"]:
		if cam.has(k) and (not _is_num(cam[k]) or float(cam[k]) <= 0.0):
			return "camera.%s must be a positive number" % k
	if cam.has("at") and not _vec(cam["at"], 2):
		return "camera.at must be [x, y]"
	for k in ["position", "rotation_deg", "look_at"]:
		if cam.has(k) and not _vec(cam[k], 3):
			return "camera.%s must be [x, y, z]" % k
	return ""


static func _vec(v: Variant, n: int) -> bool:
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != n:
		return false
	for x in v:
		if not _is_num(x):
			return false
	return true


static func _is_num(v: Variant) -> bool:
	return (typeof(v) == TYPE_FLOAT and is_finite(float(v))) or typeof(v) == TYPE_INT


static func _is_int(v: Variant) -> bool:
	return _is_num(v) and float(v) == roundf(float(v)) and absf(float(v)) < 1e15


static func _id_ok(s: String) -> bool:
	if s.length() < 1 or s.length() > 64:
		return false
	for c in s:
		if not (c == "_" or c == "-" or (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9")):
			return false
	return true


static func _err(msg: String, id: Variant = "") -> Dictionary:
	return {"ok": false, "error": msg, "req": {"id": id if typeof(id) == TYPE_STRING else ""}}
