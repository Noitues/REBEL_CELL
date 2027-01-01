class_name AllTransitions
extends Node
## Tool: every transition of the game to be tried quickly, from one list (`all_transitions.json`). It opens the labs of the groups as they
## are and has nothing of its own to show but the list. Mouse and keyboard:
##   a click or a number key plays an entry, SPACE plays it again, F its other version, ESC goes back to the list.
##   godot --path . res://tools/transition_lab/all_transitions.tscn
## `--play <id> [--version <name>]` begins with that one; with `--quit` the program ends when it has ended, so that every group films alike:
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/all_transitions.tscn -- --play D3 --quit
## `--play all --quit` (or `--play A1,B1`) plays all of them, every version, and says which did not come to an end (`--most <s>`: after so long, 90).
## The labs' own scripts are changed only in memory (`tame`): there they ask and end at `LabArgs`.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
## A place of its own for saves and settings: nothing tried here touches the player's.
const HOME := "user://all_transitions"
## How the labs ask for their arguments and close the program, and what they do in here instead.
const SWAPS := {"OS.get_cmdline_user_args()": "LabArgs.of()", "get_tree().quit": "LabArgs.done", "tree.quit": "LabArgs.done"}

signal ended(code: int)

var list := TransitionList.new()
var page := AllTransitionsPage.new()
var playing: Dictionary = {}
var version := 0
var over := false
var _films := false
var _busy := false
var _kept: Array[Node] = []
var _was: Array[Dictionary] = []
var _lab: Node = null
static var _tamed: Dictionary = {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	add_to_group(LabArgs.HOST)
	page.fill(list)
	page.chosen.connect(func(id: String) -> void: play(id))
	add_child(page)
	SaveService.save_dir = HOME.path_join("saves")
	Settings.path = HOME.path_join("settings.json")
	var arg := asked(OS.get_cmdline_user_args())
	_films = arg.has("quit")
	page.visible = not arg.has("play")
	_move_up.call_deferred(arg)


## The program's own arguments, `--name value` or `--name=value`.
static func asked(args: PackedStringArray) -> Dictionary:
	var out := {}
	var last := ""
	for a in args:
		if a.begins_with("--"):
			last = a.trim_prefix("--").get_slice("=", 0)
			out[last] = a.get_slice("=", 1) if a.contains("=") else ""
		elif last != "":
			out[last] = a
	return out


## Out of the scene and under the root: the labs change scenes as the game does.
func _move_up(arg: Dictionary) -> void:
	var tree := get_tree()
	var root := tree.root
	get_parent().remove_child(self)
	root.add_child(self)
	_kept.assign(root.get_children())
	for of: Object in [Settings, SaveService, RunManager, AudioDirector]:
		var had := {}
		for p in of.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["type"] in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]:
				had[p["name"]] = of.get(p["name"])
		_was.append({"of": of, "had": had})
	if not arg.has("play"):
		return
	if arg["play"] == "all" or String(arg["play"]).contains(","):
		var all := list.entries()
		if arg["play"] != "all":
			all = Array(String(arg["play"]).split(",")).map(list.entry)
		await _all(all, float(arg.get("most", "90")))
	else:
		var e := list.entry(arg["play"])
		var at := TransitionList.version(e, arg["version"]) if arg.has("version") and not e.is_empty() else 0
		if e.is_empty() or at < 0 or (e["versions"] as Array).is_empty():
			push_error("nothing to play: %s %s" % [arg["play"], arg.get("version", "")])
			tree.quit(1)
			return
		play(arg["play"], at)
		if _films:
			tree.quit(await ended)


## Plays version `at` of entry `id` from the start of its lab.
func play(id: String, at: int = 0) -> void:
	var e := list.entry(id)
	if _busy or e.is_empty() or (e["versions"] as Array).is_empty():
		return
	_busy = true
	playing = e
	version = at
	over = false
	page.hide_all()
	await _clear()
	var v: Dictionary = e["versions"][at]
	LabArgs.given = PackedStringArray(v["args"])
	var scene := load(TransitionList.TOOLS + String(v["scene"])) as PackedScene
	tame(script_of(scene))
	_lab = scene.instantiate()
	print("PLAY %s, %s: from frame %d" % [e["id"], v["name"], Engine.get_process_frames()])
	_busy = false
	get_tree().root.add_child(_lab)
	if _lab.is_inside_tree() and get_tree().current_scene == null:
		get_tree().current_scene = _lab


## Called by the lab (`LabArgs`): its last picture stands until a key.
func lab_done(code: int) -> void:
	if playing.is_empty() or over or _busy:  # one that says it again while the next is on its way
		return
	over = true
	_lab.set_process(false)  # its own clock; what it shows goes on
	print("DONE %s, %s: at frame %d%s" % [playing["id"], playing["versions"][version]["name"], Engine.get_process_frames(), "" if code == 0 else ", FAILED %d" % code])
	if not _films:
		page.say_keys(playing, version)
	ended.emit(code)


## Back to the list.
func stop() -> void:
	if _busy:
		return
	_busy = true
	playing = {}
	await _clear()
	page.show_list()
	_busy = false


## The script of the first node of `scene`.
static func script_of(scene: PackedScene) -> GDScript:
	var state := scene.get_state()
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == &"script":
			return state.get_node_property_value(0, i) as GDScript
	return null


## Lets a lab's script, and those it extends, ask and end at `LabArgs`; in memory only. False when one of them does not compile that way.
static func tame(script: GDScript) -> bool:
	if script == null or not script.resource_path.begins_with(TransitionList.TOOLS) or _tamed.has(script.resource_path):
		return true
	if not tame(script.get_base_script() as GDScript):
		return false
	var code := script.source_code
	for what: String in SWAPS:
		code = code.replace(what, SWAPS[what])
	_tamed[script.resource_path] = true
	script.source_code = code
	return script.reload(true) == OK


func _process(_delta: float) -> void:
	if is_inside_tree() and get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)  # its keys come before the game's


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if _films or _busy or k == null or not k.pressed or k.echo:
		return
	if playing.is_empty():
		if page.key(k.keycode):
			get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_SPACE:
			play(playing["id"], version)
		KEY_F:
			play(playing["id"], (version + 1) % (playing["versions"] as Array).size())
		KEY_ESCAPE:
			stop()
		_:
			return
	get_viewport().set_input_as_handled()


## Takes away what the lab before left, wherever it put it. The city's meshes stay (`CityMeshes`), so the next one begins sooner.
func _clear() -> void:
	var tree := get_tree()
	tree.call_group(PanelLayer.GROUP, &"close_now")
	tree.paused = false
	Engine.time_scale = 1.0
	while true:
		for n in tree.root.get_children():
			if not n in _kept:
				n.queue_free()
		await tree.process_frame
		await tree.process_frame
		if not Fx.transitioning() and tree.root.get_child_count() == _kept.size():
			break  # a jack that still runs would bring one more scene
	Motion.force_live = false
	RunWorld.forced = false
	FIXTURE.waits = &""
	RunManager.reset()
	for q in _was:
		for name: StringName in q["had"]:
			if (q["of"] as Object).get(name) != q["had"][name]:
				(q["of"] as Object).set(name, q["had"][name])


## All of `entries`, one after the other.
func _all(entries: Array, most: float) -> void:
	var bad: PackedStringArray = []
	for e: Dictionary in entries:
		for i in (e["versions"] as Array).size():
			play(e["id"], i)
			var t := 0.0
			while not over and t < most:
				await get_tree().process_frame
				t += get_process_delta_time()
			if not over:
				bad.append("%s, %s" % [e["id"], e["versions"][i]["name"]])
				print("NO END %s" % bad[-1])
	print("ALL PLAYED, without an end: ", ", ".join(bad) if not bad.is_empty() else "none")
	if _films:
		get_tree().quit(0 if bad.is_empty() else 1)
	else:
		stop()
