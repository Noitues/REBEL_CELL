class_name BJackRun
extends Node
## PCN1 (designer playtest 2026-11-24, CY5 / NR14): the Campaign B jack's map side, replacing the terminal, rain and collapse
## (JackSequence stays for any other caller). View only.
## Jack-in over the map (CY5 beats 1-4): the picked node stays; the grease pen wipes and every other site goes (`pcn1_wipe`,
## BMapView.jack_wipe); `switch` (a coroutine: shows the street, whose dive, REVEAL, MARK and ZOOM follow, CityZoomToRun and
## BStreetMotion K_ENTRY) runs, and with the zoom the electric pulse (BJackPulse) runs fast from our HQ along the raid streets to
## the node, landing by `pcn1_pulse_share` of the dive; then the trail fades. Jack-out (NR14, after the street side's pen wipe, walls
## sealing and zoom out, BStreetMotion K_EXIT): `switch` shows the map and its grease pen and GO / STAY stickers slap down
## (`pcn1_end_slap`, BMapView.jack_slap). One press skips to the end (MotionSkip); headless or reduce effects: the switch at once.

## The map side ended (played or skipped).
signal finished

var _pulse: BJackPulse = null
var _playing: bool = false
var _skip: bool = false


func _init() -> void:
	name = "JackRun"
	MotionSkip.register(self)


## True while the map side plays.
func playing() -> bool:
	return _playing


## The words of the jack line for campaign state `c`: the runner's callsign to the street's name.
static func link_for(c: BCampaignState, runner_cs: String) -> Dictionary:
	var to: String = c.street.name if c.street != null else String(c.district.get("name", ""))
	return {"from": runner_cs, "to": to, "street": true, "build": to}


## Jack-in over `host` (the game root) from `map` (the map view) to site `site_id`: see the class comment. `switch` is a coroutine
## that shows the street.
func jack_in(host: Control, site_id: String, map: Control, switch: Callable) -> void:
	if not BStreetMotion.animates():
		await switch.call()
		finished.emit()
		return
	_playing = true
	_skip = false
	var path := PackedVector2Array()
	if map != null and is_instance_valid(map) and map.has_method("jack_path_px"):
		path = map.call("jack_path_px", site_id)
	_make_pulse(host, path)
	var wipe_s: float = Motion.seconds_live(&"pcn1_wipe")
	if map != null and is_instance_valid(map) and map.has_method("jack_wipe"):
		map.call("jack_wipe", 0.0)
		await _tween(wipe_s, func(k: float) -> void:
			if is_instance_valid(map):
				map.call("jack_wipe", k)
			_pulse_at(0.0, 1.0))
		if is_instance_valid(map):
			map.call("jack_wipe", 1.0)
	# the pulse runs over the map for a quarter of the dive's seconds (landing on the node), then the switch starts the zoom
	var dive_s: float = Motion.seconds_live(&"entry_dive")
	var run_s: float = dive_s * Motion.amplitude(&"pcn1_pulse_share")
	await _tween(run_s, func(k: float) -> void: _pulse_at(k, 1.0))
	_pulse_at(1.0, 1.0)
	await switch.call()
	await _tween(Motion.seconds_live(&"pcn1_pulse_fade"), func(k: float) -> void: _pulse_at(1.0, 1.0 - k))
	_done()


## Jack-out over `host` (NR14's last beat): `switch` (a coroutine: shows the map) under the street's last frame, then the map's
## pen and stickers slap down. `get_map` returns the map view once `switch` has shown it. `instant`: a press skipped the street's
## side (PCN1: one press, one end state), so the map shows at once.
func jack_out(switch: Callable, get_map: Callable, instant: bool = false) -> void:
	if not BStreetMotion.animates() or instant:
		await switch.call()
		finished.emit()
		return
	_playing = true
	_skip = false
	await switch.call()
	var map: Control = get_map.call()
	if map != null and is_instance_valid(map) and map.has_method("jack_slap"):
		map.call("jack_slap", 0.0)
		await _tween(Motion.seconds_live(&"pcn1_end_slap"), func(k: float) -> void:
			if is_instance_valid(map):
				map.call("jack_slap", k))
		if is_instance_valid(map):
			map.call("jack_slap", 1.0)
	_done()


func _make_pulse(host: Control, path: PackedVector2Array) -> void:
	if _pulse != null and is_instance_valid(_pulse):
		_pulse.queue_free()
	_pulse = BJackPulse.new()
	host.add_child(_pulse)
	var local := PackedVector2Array()
	for p in path:
		local.append(p - host.global_position)
	_pulse.set_path(local)


func _pulse_at(run: float, fade: float) -> void:
	if _pulse != null and is_instance_valid(_pulse):
		_pulse.drive(run, fade)


## Runs `step(k)` for k 0..1 over `seconds` of frames (stops at once when skipped; the caller sets the end state).
func _tween(seconds: float, step: Callable) -> void:
	if seconds <= 0.0:
		return
	var t: float = 0.0
	var last: int = Time.get_ticks_msec()
	while t < seconds and not _skip and is_inside_tree():
		await get_tree().process_frame
		var now: int = Time.get_ticks_msec()
		t += float(now - last) / 1000.0
		last = now
		step.call(clampf(t / seconds, 0.0, 1.0))


func _done() -> void:
	if _pulse != null and is_instance_valid(_pulse):
		_pulse.queue_free()
	_pulse = null
	_playing = false
	finished.emit()


func _input(event: InputEvent) -> void:
	if playing():
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return _playing


## MotionSkip: a press skips to the end (the switch runs at once if it has not).
func complete_motion() -> void:
	if _playing:
		_skip = true
