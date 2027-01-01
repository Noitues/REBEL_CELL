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
## PZ1: the map's picture has left the jack-in's dive (map_over ended by itself): the host takes the map out of the tree.
signal map_released

## The jack-out's held frame draws over the game (and its overlays) on this canvas layer.
const FADE_LAYER := 90

var _pulse: BJackPulse = null
var _playing: bool = false
var _skip: bool = false
## PZ1: the map view lying over the street view through the jack's dive (map_over), the street view, and which way.
var _over_map: Control = null
var _over_street: Control = null
var _over_in: bool = true
var _over_seen: bool = false


## PZ1 (designer playtest 2026-11-28: one continuous zoom, no cut): the map view `map` (in the tree over the street view
## `street`) lies over the jack's dive: its own city follows the dive's camera (BMapView.jack_follow, the orthographic twin)
## and its picture dissolves into the street's over the dive's first stretch (zr_pz_in_fade, `jack_in`), or in from the
## street's over the dive back's last (zr_pz_out_fade). The two cities are the same model on the same camera, so no
## building moves: only the look changes. The jack-in's overlay ends by itself (map_released); the jack-out's at the switch.
func map_over(map: Control, street: Control, jack_in: bool) -> void:
	map_release()
	if map == null or street == null or not map.has_method("jack_follow") or not street.has_method("dive_share"):
		return
	_over_map = map
	_over_street = street
	_over_in = jack_in
	_over_seen = false
	map.call("jack_overlay", true)
	map.call("jack_picture", 1.0 if jack_in else 0.0)
	_follow()


## True while a map lies over the dive (map_over).
func map_over_on() -> bool:
	return _over_map != null and is_instance_valid(_over_map)


## PZ1: the map lying over the dive goes back to itself (its camera, its picture, its processing); the host moves it in the
## tree.
func map_release() -> void:
	if _over_map != null and is_instance_valid(_over_map):
		_over_map.call("jack_overlay", false)
	_over_map = null
	_over_street = null


func _process(_d: float) -> void:
	if _over_map != null:
		_follow()


func _follow() -> void:
	if not is_instance_valid(_over_map) or not is_instance_valid(_over_street) or not _over_street.is_inside_tree():
		map_release()
		map_released.emit()
		return
	var cfg: CityConfig = CityView3D.CONFIG
	var w: float = float(_over_street.call("dive_share", _over_in))
	if w >= 0.0:
		_over_seen = true
		var c: CityIsoCamera = _over_street.call("city_cam")
		if c != null:
			_over_map.call("jack_follow", c)
		var a: float = CityZoomTo.map_alpha(w, cfg.zr_pz_in_fade if _over_in else cfg.zr_pz_out_fade)
		_over_map.call("jack_picture", a)
		if _over_in and a <= 0.0:
			map_release()
			map_released.emit()
	elif _over_in and _over_seen:
		# the dive ended (landed or skipped) before the picture had gone
		map_release()
		map_released.emit()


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
		# weak refs: a lambda that captured a freed node logs "Lambda capture ... freed" when the map goes while the tween runs
		var wmap: WeakRef = weakref(map)
		await _tween(wipe_s, func(k: float) -> void:
			var m: Object = wmap.get_ref()
			if m != null:
				m.call("jack_wipe", k)
			_pulse_at(0.0, 1.0))
		if is_instance_valid(map):
			map.call("jack_wipe", 1.0)
	# the pulse runs over the map for a quarter of the dive's seconds (landing on the node), then the switch starts the zoom
	var dive_s: float = Motion.seconds_live(&"entry_dive")
	var run_s: float = dive_s * Motion.amplitude(&"pcn1_pulse_share")
	await _tween(run_s, _step_pulse_run)
	_pulse_at(1.0, 1.0)
	await switch.call()
	await _tween(Motion.seconds_live(&"pcn1_pulse_fade"), _step_pulse_fade)
	_done()


## Jack-out over `host` (NR14's last beat): `switch` (a coroutine: shows the map) under the street's last frame, then the map's
## pen and stickers slap down. `get_map` returns the map view once `switch` has shown it. `instant`: a press skipped the street's
## side (PCN1: one press, one end state), so the map shows at once.
func jack_out(switch: Callable, get_map: Callable, instant: bool = false) -> void:
	var pz: bool = map_over_on()
	map_release()  # PZ1: the map's picture has come in over the dive back: the switch shows that map
	if not BStreetMotion.animates() or instant:
		await switch.call()
		finished.emit()
		return
	_playing = true
	_skip = false
	# PCN1 NR14: no cut: the street's last frame (the city camera the zoom landed on) fades off over the map as its pen slaps.
	# PZ1: the dive back has landed on the map's own camera under its own picture: no held frame, the map's chrome fades in.
	var fade: TextureRect = null if pz else _freeze_frame()
	await switch.call()
	var map: Control = get_map.call()
	var fade_s: float = Motion.seconds_live(&"pcn1_end_fade")
	var chrome: bool = pz and map != null and is_instance_valid(map) and map.has_method("jack_chrome")
	if chrome:
		map.call("jack_chrome", 0.0)
	if map != null and is_instance_valid(map) and map.has_method("jack_slap"):
		map.call("jack_slap", 0.0)
		var wmap: WeakRef = weakref(map)
		var wfade: WeakRef = weakref(fade)
		await _tween(maxf(Motion.seconds_live(&"pcn1_end_slap"), fade_s), func(k: float) -> void:
			_fade_at(wfade.get_ref() as TextureRect, k)
			var m: Object = wmap.get_ref()
			if m != null:
				m.call("jack_slap", k)
				if chrome:
					m.call("jack_chrome", k))
		if is_instance_valid(map):
			map.call("jack_slap", 1.0)
			if chrome:
				map.call("jack_chrome", 1.0)
	else:
		var wfade2: WeakRef = weakref(fade)
		await _tween(fade_s, func(k: float) -> void: _fade_at(wfade2.get_ref() as TextureRect, k))
	if fade != null and is_instance_valid(fade):
		fade.get_parent().queue_free()
	_done()


## The frame on screen now, held over everything (a CanvasLayer of its own); null headless or with no picture.
func _freeze_frame() -> TextureRect:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var layer := CanvasLayer.new()
	layer.name = "JackOutFade"
	layer.layer = FADE_LAYER
	add_child(layer)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	layer.add_child(tr)
	return tr


## The held frame's fade at share `k` of the slap (gone by `pcn1_end_fade`).
func _fade_at(fade: TextureRect, k: float) -> void:
	if fade == null or not is_instance_valid(fade):
		return
	var slap_s: float = maxf(Motion.seconds_live(&"pcn1_end_slap"), Motion.seconds_live(&"pcn1_end_fade"))
	var share: float = clampf(k * slap_s / maxf(Motion.seconds_live(&"pcn1_end_fade"), 0.001), 0.0, 1.0)
	fade.modulate.a = 1.0 - share


func _make_pulse(host: Control, path: PackedVector2Array) -> void:
	if _pulse != null and is_instance_valid(_pulse):
		_pulse.queue_free()
	_pulse = BJackPulse.new()
	host.add_child(_pulse)
	var local := PackedVector2Array()
	for p in path:
		local.append(p - host.global_position)
	_pulse.set_path(local)


## Tween steps as method callables (a self-only lambda logged "Lambda capture ... freed" when the node was freed mid-dive).
func _step_pulse_run(k: float) -> void:
	_pulse_at(k, 1.0)


func _step_pulse_fade(k: float) -> void:
	_pulse_at(1.0, 1.0 - k)


func _pulse_at(run: float, fade: float) -> void:
	if _pulse != null and is_instance_valid(_pulse):
		_pulse.drive(run, fade)


## Runs `step(k)` for k 0..1 over `seconds` of frames (stops at once when skipped; the caller sets the end state).
func _tween(seconds: float, step: Callable) -> void:
	if seconds <= 0.0:
		return
	var t: float = 0.0
	while t < seconds and not _skip and is_inside_tree():
		await get_tree().process_frame
		# the run's node can leave the tree (and be freed) while the frame awaits: the step lambdas capture self, so never call them then
		if _skip or not is_inside_tree():
			return
		t += get_process_delta_time()  # the game's clock (a fixed-fps capture films it at its true pace)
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
