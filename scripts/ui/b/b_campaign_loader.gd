class_name BCampaignLoader
extends Node
## Makes a campaign, or plays a saved one back, on a worker while the screen goes on living. What is asked for early (the title: the campaign saved last,
## the seed that is shown) is there when it is wanted. One is worked on at a time; the last one asked for comes next. Without a picture it is made when it is taken.

## The campaign `key` is there (`take`).
signal made(key: String)

const NEW := "new"
const LOAD := "load"

## The netrun fight of new campaigns ("": as shipped).
var netrun_fight := ""
var _now: Dictionary = {}  # key, kind, seed, text, out, task
var _next: Dictionary = {}
var _there: Dictionary = {}  # key, out


func _init() -> void:
	name = "Loader"
	process_mode = Node.PROCESS_MODE_ALWAYS


## Asks for a new campaign of `p_seed`. Its key.
func ask_new(p_seed: int) -> String:
	return _ask({"key": "%s %d %s" % [NEW, p_seed, netrun_fight], "kind": NEW, "seed": p_seed})


## Asks for the campaign saved in `path`. Its key; "" when there is no such file.
func ask_saved(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var text := FileAccess.get_file_as_string(path)
	var d: Variant = BCampaignSave.from_text(text)
	var of := int((d as Dictionary).get("seed", 0)) if d is Dictionary and BCampaignSave.why_not(d).is_empty() else 0
	return _ask({"key": "%s %s %s" % [LOAD, path, text.md5_text()], "kind": LOAD, "seed": of, "save": d, "path": path})


## True when `key` can be taken.
func has(key: String) -> bool:
	return key != "" and _there.get("key", "") == key


## The campaign `key` as it waits here; null when it is not there or could not be loaded. Only to be read.
func look_at(key: String) -> BCampaignSession:
	var out: Variant = _out() if has(key) else null
	return out if out is BCampaignSession else null


## The campaign `key`, handed over once: a `BCampaignSession`, or why it could not be loaded ({why, text}); null when it is not there.
func take(key: String) -> Variant:
	if not has(key):
		return null
	var out: Variant = _out()
	_there = {}
	return out


func _out() -> Variant:
	var out: Dictionary = _there["out"]
	if not out.has("gs"):
		_work(_there)
	return out["gs"]


func _ask(job: Dictionary) -> String:
	var key: String = job["key"]
	if has(key) or _now.get("key", "") == key:
		return key
	job["out"] = {}
	_next = job
	set_process(true)
	if not CityView3D.can_render():
		_next = {}
		_there = job
	else:
		_go_on()
	return key


func _process(_delta: float) -> void:
	_go_on()


func _go_on() -> void:
	if _now.is_empty():
		if _next.is_empty():
			set_process(false)
			return
		_now = _next
		_next = {}
		var asked := BGame.city_seed_of(int(_now["seed"]))
		if asked != 0:
			if BCitySource.store == null:
				BCitySource.store = BCityStore.new()
			_now["look"] = WorkerThreadPool.add_task(_look.bind(_now, asked), true, "City on disk")
	if not _now.has("task"):
		var of := BGame.city_seed_of(int(_now["seed"]))
		if _now.has("look"):
			if not WorkerThreadPool.is_task_completed(int(_now["look"])):
				return
			WorkerThreadPool.wait_for_task_completion(int(_now["look"]))
			_now.erase("look")
			if not _now["at_hand"]:
				CityView3D.prefetch_model(CityView3D.CONFIG, of)
		if of != 0 and not _now["at_hand"]:
			CityView3D.advance_model_job(CityView3D.CONFIG, of)
			if CityView3D.model_job_running(CityView3D.CONFIG, of):
				if _next.is_empty():
					return
				_now = {}  # nobody waits for this one any more; its city stays asked for
				return
			CityView3D.join_model(CityView3D.CONFIG, of)
		_now["task"] = WorkerThreadPool.add_task(_work.bind(_now), true, "Campaign")
	elif WorkerThreadPool.is_task_completed(int(_now["task"])):
		WorkerThreadPool.wait_for_task_completion(int(_now["task"]))
		_there = _now
		_now = {}
		made.emit(_there["key"])


func _exit_tree() -> void:
	for task: String in ["look", "task"]:
		if _now.has(task):
			WorkerThreadPool.wait_for_task_completion(int(_now[task]))
	_now = {}


## On the worker: the city's model is built only when its data is not kept from an earlier time.
func _look(job: Dictionary, city_seed: int) -> void:
	job["at_hand"] = BCitySource.is_at_hand(city_seed)


## On the worker: rules and their data only, no node.
func _work(job: Dictionary) -> void:
	TakeoverEffects.registry()
	var gs: Variant = null
	if job["kind"] == NEW:
		gs = BCampaignSession.new_campaign(int(job["seed"]), null, null, BCitySource.maker(), true, netrun_fight)
		BGame.warm_routes(gs)
	else:
		gs = BOldRaidSave.open(job["save"], null, null, BCitySource.maker())
<<<<<<< HEAD
=======
		# one that opens elsewhere than it was saved keeps its file as it is, as a copy: the next move writes over it
		if gs is BCampaignSession and (gs as BCampaignSession).inputs.size() != (job["save"]["inputs"] as Array).size() and not BSaveFile.keep_copy(job["path"]):
			gs = {"why": "copy", "text": "This save cannot be loaded."}
>>>>>>> origin/claude/great-hopper-hlkzqz
	job["out"]["gs"] = gs
