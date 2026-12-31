extends SceneTree
## Jack-in timing probe (art/jackin-prewarm). Non-headless only, through tools/run_windowed.py:
##   python tools/run_windowed.py --log <file> -- -s tools/jackin_probe.gd -- --probe-scene=res://scenes/hq/hq_scene.tscn --demo-hq --demo-anim=jack_in
## Adds the scene (the HQ on a demo campaign), logs every frame longer than HITCH_MS ("JACKIN hitch"), the frame the
## current scene changes to the netrun scene ("JACKIN scene") and, from that scene's first frame, the time until its city
## view reports its model ready ("JACKIN city_ready") and until the first run of SETTLED_FRAMES calm frames ("JACKIN settled").
## Ends QUIT_AFTER_S seconds after the process started. Uses the scene's own --demo-* save slot.

const HITCH_MS := 50.0
const SETTLED_FRAMES := 30
const QUIT_AFTER_S := 60.0

var _keep: PackedScene = null
var _launch_after_s: float = -1.0
var _launched: bool = false
var _t0: int = 0
var _last_us: int = 0
var _frame: int = 0
var _scene_name: String = ""
var _jack_us: int = -1
var _calm: int = 0
var _settled: bool = false
var _city_ready_logged: bool = false


func _initialize() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-launch-after="):
			_launch_after_s = float(a.trim_prefix("--probe-launch-after="))
		if a.begins_with("--probe-scene="):
			path = a.trim_prefix("--probe-scene=")
	var packed := load(path) as PackedScene
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe-load="):
			var t1 := Time.get_ticks_msec()
			var ps := load(a.trim_prefix("--probe-load=")) as PackedScene
			_keep = ps
			var t2 := Time.get_ticks_msec()
			var inst := ps.instantiate()
			print("JACKIN preload: load %d ms, instantiate (no _ready) %d ms" % [t2 - t1, Time.get_ticks_msec() - t2])
			inst.free()
	_t0 = Time.get_ticks_usec()
	_last_us = _t0
	var s := packed.instantiate()
	root.add_child(s)
	current_scene = s
	_scene_name = s.name
	print("JACKIN start scene=%s tick_ms=%d" % [_scene_name, _t0 / 1000])


func _process(_delta: float) -> bool:
	_frame += 1
	var now := Time.get_ticks_usec()
	var dt := (now - _last_us) / 1000.0
	_last_us = now
	var cs := current_scene
	if _launch_after_s >= 0.0 and not _launched and (now - _t0) / 1000000.0 > _launch_after_s:
		_launched = true
		var rm := root.get_node("RunManager")
		rm.set("scene_switching_enabled", true)
		var c: Object = rm.get("campaign")
		var sites: Array = rm.call("launchable_sites")
		var living: Array = c.call("living_operatives")
		print("JACKIN launch at t=%.0f ms tick=%d" % [(now - _t0) / 1000.0, now / 1000])
		cs.call("launch", sites[0].id, living[0].id)
	if cs != null and cs.name != _scene_name:
		_scene_name = cs.name
		_jack_us = now
		_calm = 0
		print("JACKIN scene -> %s at %.0f ms (frame %d, previous frame %.0f ms)" % [_scene_name, (now - _t0) / 1000.0, _frame, dt])
	if dt > HITCH_MS:
		print("JACKIN hitch %.0f ms at t=%.0f ms frame %d scene=%s" % [dt, (now - _t0) / 1000.0, _frame, _scene_name])
	if _jack_us >= 0:
		if not _city_ready_logged:
			var cv := _find_city(cs)
			if cv != null and cv.get("model") != null and (cv.get("_pending") as Array).is_empty():
				_city_ready_logged = true
				print("JACKIN city_ready %.0f ms after the scene switch" % ((now - _jack_us) / 1000.0))
		if dt < HITCH_MS:
			_calm += 1
		else:
			_calm = 0
		if _calm >= SETTLED_FRAMES and not _settled:
			_settled = true
			print("JACKIN settled %.0f ms after the scene switch (t=%.0f ms)" % [(now - _jack_us - SETTLED_FRAMES * 16000) / 1000.0, (now - _t0) / 1000.0])
	if (now - _t0) / 1000000.0 > QUIT_AFTER_S:
		print("JACKIN end")
		quit(0)
	return false


func _find_city(n: Node) -> Node:
	if n == null:
		return null
	if n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("city_view_3d.gd"):
		return n
	for c in n.get_children():
		var r := _find_city(c)
		if r != null:
			return r
	return null
