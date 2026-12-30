class_name CombatBackdrop
extends Control
## The combat backdrop (ART_BIBLE v2 §3.1, §3.14; DECISIONS D17 on its plan default): a close-up
## still of the place being attacked fills the screen (the corporation's HQ for a boss, the target
## Site otherwise, night or the cool day; BackdropCatalog picks it), softened in a pool behind each
## wheel (B1a: the pools' darkening and the darker bands under the top bar and the hand are the
## combat scene's UiScrimPools layer, drawn over this backdrop and its Heat lights). Once the fight is won
## the district dims and the target's own lights turn Cell colours, with a yellow pencilled
## "OURS NOW" over it (`play_won`).
## Layers, bottom to top: the still, `heat_layer` (Heat on combat, §3.15: ART-3 draws its beacons
## and searchlights there, behind the wheels' pools in spirit), the pencil.
## ART-8 8w (D17 on the city): where the city quality tier takes it (CityConfig.backdrop_city_tiers,
## BackdropCatalog.city_mode) the backdrop is a close-up of the one city (its own CityView3D:
## the corp's HQ for a boss, the DISPATCH canyon staged for the Cell, the run's Site lot for a
## regular fight) drawn through the same shader, so the pools and bands work on it as on a still;
## the still shows until the city's model is in, and stays the fallback below the tier. Won on the
## city: the Site's windows turn Cell colours (SiteWonLights, 5d) and the district dims outside an
## ellipse round the target (no mask).
## Parity fix S-ARENA: the close-up keeps the concept's lit city once it settles (its own lit
## night look and a canvas grade, CityConfig backdrop_*), frames the whole HQ landmark or the
## Site's building (BackdropCatalog.fit_box), and renders at most backdrop_render_height tall.
## View only: it reads the wheels it is given (`wheel_source`) and the campaign, never changes them.

const SHADER := preload("res://shaders/arena/combat_backdrop.gdshader")
## The fight-won lights (and the pencil coming in at their end).
const WON_MOTION := &"backdrop_won_lights"
## Pools at most (the shader's uniforms: the operative and up to three enemy wheels).
const POOL_UNIFORMS: Array[StringName] = [&"pool_a", &"pool_b", &"pool_c", &"pool_d"]
## A wheel's pool reaches this far past its disc (its needles' band), times its disc radius.
const POOL_REACH := 1.25
## The district outside the target dims to this once won (§3.14: about 62 %).
const DISTRICT_DIM := 0.62
## "OURS NOW": size at 720 px of height, tilt (rad) and the lowest share of the height it stands
## at (clear of the top bar). B1b: it is the kit's wax word (GreasePencilWord), written on.
const OURS_NOW_PX := 34
const OURS_NOW_TILT := -0.09
const OURS_NOW_MIN_Y := 0.16
## M14 12Q-WORDS (L61): OURS NOW's gap under a rect it stands clear of (px).
const OURS_NOW_CLEAR_GAP := 6.0
## The design height the pencil's size is given at.
const DESIGN_HEIGHT := 720.0
## plan1 1B-COMBAT F10: hold_step's answers (a wait in seconds is >= 0).
const HOLD_DONE := -1.0
const HOLD_GIVE_UP := -2.0
## D17 on the city: how far (lots) a Site's point looks for its building.
const SITE_SEARCH := 4

## Returns the WheelViews (or anything with `combatant`, `lookup`, `global_center()` and
## `disc_radius()`) whose pools this backdrop softens; the combat scene sets it.
var wheel_source: Callable = Callable()
## M14 12Q-WORDS (L61): returns the rects (global) OURS NOW stands clear of (ART_BIBLE v2 1.2: no
## UI covers grease pencil; at 1.0 the fight's subtitle box covered its top). The pencil moves
## under one it would meet. The combat scene sets it (its subtitle dock).
var keep_clear: Callable = Callable()
## Heat on combat (ART-3, §3.15) draws here: above the still, under the pencil.
var heat_layer: Control
## The place shown ({corp, kind, day}: BackdropCatalog.place).
var place: Dictionary = {}
## 0..1: the fight-won look (the shader's `won`).
var won: float = 0.0:
	set(v):
		won = v
		_sync_won()
## Plan 1 M5: 0..1, how far the close-up has crossfaded in over the night sky it replaces (1 when the
## sky was never on show: a cached city lands in the fight's first frame).
var reveal: float = 1.0:
	set(v):
		reveal = v
		if _still != null:
			_still.queue_redraw()
## True once a frame drew the night sky (the close-up then fades in over it, `reveal`).
var _sky_drawn: bool = false

var _mat: ShaderMaterial
var _still: Control
var _won_still: Control
var _ink: Control
var _ours: GreasePencilWord = null
## A-093: OURS NOW's fitted size (share) and side (offset in word widths / heights), from `fit_ours`; 1 / zero = its spot.
var _ours_k: float = 1.0
var _ours_side: Vector2 = Vector2.ZERO
var _tex: Texture2D = null
var _won_tex: Texture2D = null
var _enemy_key: String = ""
var _pools_sig: String = ""
var _won_tween: Tween = null
## D17 on the city: the close-up's city (null on the stills) and its shot (BackdropCatalog.city_shot).
var city: CityView3D = null
var shot: Dictionary = {}
## Storyboard group "rooms": where a run keeps its one close-up city between fights (null: this backdrop builds and owns its own).
var store: BackdropCityStore = null
var _city_ready: bool = false
## LOOK-TOOLBOX: the close-up's view cut (BackdropCatalog.view_cut; empty: none).
var _cut: Dictionary = {}
var _won_lights: SiteWonLights = null
var _site_lots: Dictionary = {}
var _ext_job: Dictionary = {}
## plan1 1B-COMBAT F10 (one backdrop per fight): seconds this place has waited on the night sky
## for its close-up (see hold_step); HOLD_DONE once the fight's one picture is chosen.
var _hold_s: float = HOLD_DONE
## B2: the subject's focus ellipse radius (share of the width) now.
var _focus_radius: float = CityView3D.CONFIG.backdrop_focus_radius


## B2 (art director): how much the city outside the subject's focus dims: a Site's block reads
## against a darker street (backdrop_site_focus_dim), an HQ by S-ARENA's own; none on the canyon.
func _focus_dim() -> float:
	if not _city_ready or String(shot.get("focus", "")) == "compound":
		return 0.0
	var cfg := CityView3D.CONFIG
	return cfg.backdrop_site_focus_dim if String(shot.get("focus", "")) == "site" else cfg.backdrop_focus_dim


func _init() -> void:
	name = "CombatBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"lime", Palette.CELL_ACID)
	_mat.set_shader_parameter(&"pink", Palette.CELL_PINK)
	_mat.set_shader_parameter(&"district_dim", DISTRICT_DIM)
	_mat.set_shader_parameter(&"pool_falloff", CityView3D.CONFIG.backdrop_pool_falloff)
	_still = _layer("Still", _draw_still)
	_still.material = _mat
	_won_still = _layer("WonStill", _draw_won_still)
	_won_still.material = _mat
	_won_still.visible = false
	heat_layer = _layer("HeatLayer", Callable())
	_ink = _layer("OursNow", Callable())
	_ours = GreasePencilWord.new()
	_ours.name = "Word"
	_ours.ink = GreasePencilMark.Ink.PLAN
	_ours.text_step = OURS_NOW_PX
	_ours.visible = false
	_ink.add_child(_ours)
	resized.connect(_on_resized)


func _ready() -> void:
	MotionSkip.register_passive(self)


func _layer(n: String, draw_fn: Callable) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if draw_fn.is_valid():
		c.draw.connect(draw_fn)
	add_child(c)
	return c


## Shows the still for `p` (BackdropCatalog.place); a new place (another fight) starts un-won.
func show_place(p: Dictionary) -> void:
	if p == place and _tex != null:
		return
	var fresh := place.is_empty()  # the first place keeps a won look already landed
	place = p.duplicate()
	var path := BackdropCatalog.still_path(place)
	_tex = load(path) as Texture2D if path != "" else null
	var won_path := BackdropCatalog.won_still_path(place)
	_won_tex = load(won_path) as Texture2D if won_path != "" else null
	var mask_path := BackdropCatalog.won_mask_path(place)
	_mat.set_shader_parameter(&"won_mask", load(mask_path) as Texture2D if mask_path != "" else null)
	_mat.set_shader_parameter(&"use_mask", true)
	# A won look that is another still crossfades to it; the district does not dim twice.
	_mat.set_shader_parameter(&"district_dim", 1.0 if _won_tex != null else DISTRICT_DIM)
	_use_city()
	# F10: a close-up still coming shows the night sky, never the still it would replace mid-fight.
	_hold_s = 0.0 if city != null and not _city_ready else HOLD_DONE
	if _tex != null:
		_mat.set_shader_parameter(&"aspect", float(_tex.get_width()) / float(_tex.get_height()))
	if not fresh:
		_stop_won()
		won = 0.0
	else:
		_sync_won()
	_pools_sig = ""
	_still.queue_redraw()


## The fight is won: the district dims and the target's lights turn Cell colours (D17), then the
## pencil writes OURS NOW. `instant` (a skip, no replay) shows it landed at once.
func play_won(instant: bool = false) -> void:
	if won >= 1.0:
		return
	_stop_won()
	if instant:
		won = 1.0
		_ours.complete_motion()
		return
	_won_tween = Motion.run(WON_MOTION, self, ^"won", 1.0)


## True while the won look is coming in (MotionSkip).
func motion_running() -> bool:
	return _won_tween != null and _won_tween.is_valid() and _won_tween.is_running()


## Lands the won look at once (MotionSkip).
func complete_motion() -> void:
	if motion_running():
		_stop_won()
		won = 1.0
		_ours.complete_motion()


func _stop_won() -> void:
	if _won_tween != null and _won_tween.is_valid():
		_won_tween.kill()
	_won_tween = null


func _sync_won() -> void:
	if _mat == null:
		return
	if _won_lights != null:
		_won_lights.visible = won > 0.0
	_mat.set_shader_parameter(&"won", won if _won_tex == null else 0.0)
	_won_still.visible = _won_tex != null and won > 0.0
	_won_still.modulate.a = won
	_won_still.queue_redraw()
	_place_ours()


func _process(delta: float) -> void:
	_poll_extension()
	_step_hold(delta)
	if not wheel_source.is_valid():
		return
	var views: Array = wheel_source.call()
	_follow_fight(views)
	_follow_pools(views)


## plan1 1B-COMBAT F10 (one backdrop per fight): the wait for the close-up after `delta` more
## seconds: HOLD_DONE once it is ready (it shows), HOLD_GIVE_UP when `wait_s` has passed first
## (the still shows for the rest of the fight), else the seconds waited. HOLD_DONE stays done.
static func hold_step(waited: float, delta: float, city_ready: bool, wait_s: float) -> float:
	if waited < 0.0 or city_ready:
		return HOLD_DONE
	var w := waited + maxf(0.0, delta)
	return HOLD_GIVE_UP if w >= wait_s else w


## True while the backdrop holds on the night sky for its close-up (F10).
func holding() -> bool:
	return _hold_s >= 0.0


func _step_hold(delta: float) -> void:
	if _hold_s < 0.0:
		return
	_hold_s = hold_step(_hold_s, delta, _city_ready, CityView3D.CONFIG.backdrop_city_wait_s)
	if _hold_s == HOLD_GIVE_UP:
		_hold_s = HOLD_DONE
		if store != null and store.city == city:
			let_go_of_kept()  # it goes on building for the run's next fight
			return
		_drop_city()  # too slow for this fight: the still is its one picture
		_still.queue_redraw()


## Picks the place from the fight the wheels show (a boss among the enemies: its HQ) and the
## campaign (its corporation, day or night); a fight with a living enemy is not won.
func _follow_fight(views: Array) -> void:
	var enemies: Array[EnemyData] = []
	var keys := PackedStringArray()
	var alive := false
	for v in views:
		var c: CombatantState = v.combatant
		if c == null or c.is_player or c.is_satellite or v.lookup == null:
			continue
		enemies.append(v.lookup.get_content(c.source_id) as EnemyData)
		keys.append(String(c.source_id))
		alive = alive or c.is_alive()
	if enemies.is_empty():
		return
	var key := ",".join(keys)
	if key != _enemy_key:
		_enemy_key = key
		var site: StringName = RunManager.netrun.run.site_id if RunManager.netrun != null else &""
		show_place(BackdropCatalog.place_for(RunManager.campaign, enemies, site))
	if alive and won > 0.0 and not motion_running():
		won = 0.0  # a fight going on (a new one with the same foes) is not won


func _follow_pools(views: Array) -> void:
	var cover := _cover_rect()
	if cover.size.x <= 0.0:
		return
	var pools: Array[Vector3] = []
	for v in views:
		if pools.size() >= POOL_UNIFORMS.size():
			break
		var c: CombatantState = v.combatant
		if c == null or not (v as CanvasItem).is_visible_in_tree():
			continue
		var at: Vector2 = (v.global_center() - global_position - cover.position) / cover.size
		pools.append(Vector3(at.x, at.y, float(v.disc_radius()) * POOL_REACH / cover.size.x))
	var sig := str(pools)
	if sig == _pools_sig:
		return
	_pools_sig = sig
	for k in POOL_UNIFORMS.size():
		_mat.set_shader_parameter(POOL_UNIFORMS[k], pools[k] if k < pools.size() else Vector3.ZERO)


## The still's rect (local): it covers the view, centred, keeping its aspect.
func _cover_rect() -> Rect2:
	if _tex == null or size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, size)
	var ts := Vector2(_tex.get_width(), _tex.get_height())
	var s := maxf(size.x / ts.x, size.y / ts.y)
	var d := ts * s
	return Rect2((size - d) * 0.5, d)


func _on_resized() -> void:
	_pools_sig = ""
	if city != null and size.x >= 2.0 and size.y >= 2.0:
		city.set_view_size(render_px(size))
		_frame_city()
	_still.queue_redraw()
	_won_still.queue_redraw()
	_place_ours()


func _draw_still() -> void:
	if _tex == null or holding():
		_still.draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT_SKY)
		_sky_drawn = true
		return
	if reveal < 1.0:
		_still.draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT_SKY)
	_still.draw_texture_rect(_tex, _cover_rect(), false, Color(Palette.WHITE_HOT, reveal))


func _draw_won_still() -> void:
	if _won_tex != null:
		_won_still.draw_texture_rect(_won_tex, _cover_rect(), false)


## Where OURS NOW stands (local), on the target's top, clear of the top bar.
func ours_now_spot() -> Vector2:
	if _city_ready and city != null and city.iso != null:
		var top := city.project(_target_top()) * (size / Vector2(city.size).max(Vector2.ONE))
		return Vector2(top.x, maxf(top.y, size.y * OURS_NOW_MIN_Y))
	var cover := _cover_rect()
	var a := BackdropCatalog.anchor(place) if not place.is_empty() else BackdropCatalog.ANCHOR_FALLBACK
	var p := cover.position + cover.size * a
	p.y = maxf(p.y, size.y * OURS_NOW_MIN_Y)
	return p


## The OURS NOW pencil (tests: the kit's wax word).
func ours_now() -> GreasePencilWord:
	return _ours


## OURS NOW in yellow grease pencil on the target's top: shown (and so written on, never faded
## in) once the lights have turned (the last part of the won motion).
func _place_ours() -> void:
	if _ours == null:
		return
	var show := won * 2.0 - 1.0 > 0.0 and not place.is_empty()
	if show:
		var k := size.y / DESIGN_HEIGHT
		var s := k / maxf(Settings.text_scale, 0.01) * _ours_k
		_ours.text = tr("OURS NOW")
		_ours.scale = Vector2(s, s)
		_ours.rotation = OURS_NOW_TILT
		var px := UiTheme.font_px(OURS_NOW_PX) * s
		var w := Palette.pencil().get_string_size(_ours.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(OURS_NOW_PX)).x * s
		_ours.position = ours_now_spot() + (Vector2(-w * 0.5, px * 0.35) + _ours_side * Vector2(w / _ours_k, px / _ours_k)).rotated(OURS_NOW_TILT)
		_clear_ours()
	_ours.visible = show


## A-093: fits OURS NOW where `blocked` (Callable(GreasePencilWord) -> bool: it meets UI) is false: its spot, then the
## look's other sides round the target (`RcPencilLook.word_fit_sides`), each size from 1 down to `word_fit_floor`. Keeps the
## first clear try and returns true; returns false (the word back on its spot) when even the floor meets UI. Deterministic:
## the tries run in a fixed order.
func fit_ours(blocked: Callable) -> bool:
	if _ours == null:
		return false
	var look := RcPencilLook.current()
	var steps := maxi(look.word_fit_steps, 1)
	for i in steps:
		var k := 1.0 if steps == 1 else lerpf(1.0, look.word_fit_floor, float(i) / float(steps - 1))
		for side: Vector2 in look.word_fit_sides:
			_ours_k = k
			_ours_side = side
			_place_ours()
			if _ours.visible and not bool(blocked.call(_ours)):
				return true
	_ours_k = 1.0
	_ours_side = Vector2.ZERO
	_place_ours()
	return false


## Places OURS NOW again (the combat scene's layout moved what it stands clear of).
func refresh_ours() -> void:
	_place_ours()


## Moves OURS NOW down under each `keep_clear` rect it meets (in the order given).
func _clear_ours() -> void:
	if not keep_clear.is_valid() or not _ours.is_inside_tree():
		return
	for r: Rect2 in keep_clear.call():
		var g := _ours.global_rect()
		if r.has_area() and g.intersects(r):
			_ours.global_position.y += r.end.y + OURS_NOW_CLEAR_GAP - g.position.y



# --- D17 on the city (ART-8 8w) -----------------------------------------------------------------

## True when this backdrop shows the city's close-up (else the stills).
func on_city() -> bool:
	return _city_ready


## Builds (or re-aims) the city close-up for `place` when the quality tier takes it.
func _use_city() -> void:
	var cfg := CityView3D.CONFIG
	if not BackdropCatalog.city_mode(cfg, cfg.tier_for(Settings.city_quality), CityView3D.can_render()):
		_drop_city()
		return
	var corp: StringName = place.get("corp", BackdropCatalog.DEFAULT_CORP)
	var corp_data := RunManager.lookup().get_content(corp) as CorporationData
	var lots := CityLayout.site_points(corp_data) if corp_data != null and corp_data.city_grid != null else {}
	var sz := size if size.x >= 2.0 and size.y >= 2.0 else Vector2(1280, 720)
	_site_lots = lots
	shot = BackdropCatalog.city_shot(cfg, place, lots, sz)
	if store != null and city == null:
		city = store.lend(self)
	if city != null and (shot["stage"] != &"") != city.compounds.has(CityView3D.CELL):
		_drop_city()
	elif city != null and city.model != null and _needs_extension(cfg):
		_drop_city()  # S-ARENA round 2: a new place past the city's edge needs its own recorded chunks
	if shot.is_empty():
		shot = BackdropCatalog.city_shot(cfg, place, lots, sz)  # _drop_city clears it
	if city == null:
		city = CityView3D.new()
		city.name = "BackdropCity"
		# LOOK-TOOLBOX (designer 2026-10-21): solid buildings at any close-up zoom; the see-through band is the
		# raid / netrun route look only (bible 4.1), never the combat backdrop.
		city.band_lock = CityLod.Band.GRID
		city.set_iso(shot["camera"])
		if shot["stage"] != &"":
			city.stage_compound(shot["stage"])
		if not _extend_city(cfg):
			_attach_city(sz)
	if not city.model_ready.is_connected(_on_city_ready):
		city.model_ready.connect(_on_city_ready)
	_light_city()
	city.set_site_landmark(StringName(shot.get("landmark", &"")), shot["lot"])
	_frame_city()
	if city.is_inside_tree() and city.model != null and city.chunks_built() > 0:
		_on_city_ready()


func _attach_city(sz: Vector2) -> void:
	if store != null:
		store.add_child(city)
		store.keep(city, self)
	else:
		add_child(city)
	city.set_view_size(render_px(sz))
	_frame_city()


## S-ARENA round 2: a Site or HQ shot near the city's edge records the city past city_rect round its
## target (BackdropCatalog.extension_keys) on worker threads, into its own copy of the shared
## model, before its close-up is attached (the still shows meanwhile). False when nothing is
## missing or the shared model is not built yet (the close-up then uses the shared one).
func _extend_city(cfg: CityConfig) -> bool:
	if not String(shot.get("focus", "")) in ["site", "hq"]:
		return false
	var base := CityModel.shared_if_built(cfg, city.city_seed)
	if base == null:
		return false
	var keys := BackdropCatalog.extension_keys(cfg, shot["lot"], base.chunks)
	if keys.is_empty():
		return false
	var recs: Array[CityLayoutRecorder] = []
	var rects: Array[Rect2i] = []
	for k in keys:
		recs.append(CityModel.recorder(city.city_seed))
		rects.append(Rect2i(k * cfg.chunk_lots, Vector2i(cfg.chunk_lots, cfg.chunk_lots)))
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: recs[i].record(rects[i]), keys.size(), -1, true, "BackdropCity")
	_ext_job = {"task": task, "recs": recs, "rects": rects, "keys": keys, "base": base}
	return true


## True when the shot's place needs chunks the current close-up's model lacks.
func _needs_extension(cfg: CityConfig) -> bool:
	return String(shot.get("focus", "")) in ["site", "hq"] and not BackdropCatalog.extension_keys(cfg, shot["lot"], city.model.chunks).is_empty()


## Lands a finished extension: the shared model's chunks with the recorded ones in place of
## (or beside) their cut or missing chunks, then attaches the close-up.
func _poll_extension() -> void:
	if _ext_job.is_empty() or not WorkerThreadPool.is_group_task_completed(int(_ext_job["task"])):
		return
	WorkerThreadPool.wait_for_group_task_completion(int(_ext_job["task"]))
	var job := _ext_job
	_ext_job = {}
	var recs: Array[CityLayoutRecorder] = job["recs"]
	if city == null:
		return  # CITY-A2 step 2: the recorders are RefCounted
	city.use_model(extended_model(job["base"], job["keys"], job["rects"], recs))
	_attach_city(size if size.x >= 2.0 and size.y >= 2.0 else Vector2(1280, 720))


## A copy of `base` (its prisms, streets, plazas and HQs shared, its chunk table copied) with
## chunks `keys` set to the recordings `recs` of `rects`.
static func extended_model(base: CityModel, keys: Array, rects: Array, recs: Array[CityLayoutRecorder]) -> CityModel:
	var m := CityModel.new()
	m.cfg = base.cfg
	m.city_seed = base.city_seed
	m.prisms = base.prisms.duplicate()
	m.streets = base.streets.duplicate()
	m.plazas = base.plazas.duplicate()
	m.hqs = base.hqs.duplicate()
	m.chunks = base.chunks.duplicate()
	m.buildings = base.buildings
	for i in keys.size():
		m.add_recording(keys[i], rects[i], recs[i])
	return m


func _frame_city() -> void:
	if city == null or shot.is_empty():
		return
	var cam: CityIsoCamera = (shot["camera"] as CityIsoCamera).copy()
	cam.viewport = Vector2(city.size)
	city.set_iso(cam)
	# B2 (review D1): the street-level camera looks over the rooftops at its subject; past the
	# city's edge at its horizon the night sky shows, not the asphalt plane.
	city.show_outer_ground(not cam.perspective())
	# ...and its view ends backdrop_close_far_bu past the subject (the skyline past it is haze;
	# the far chunks are the perspective's cost).
	if city.camera != null:
		city.camera.far = cam.eye_distance() + CityView3D.CONFIG.backdrop_close_far_bu if cam.perspective() else CityView3D.CONFIG.camera_far
	if shot.has("subject") and cam.perspective():
		var cut := BackdropCatalog.view_cut(CityView3D.CONFIG, cam, shot["subject"], StringName(shot.get("landmark", &"")))
		city.set_view_cut(BackdropCatalog.occludes.bind(cut), str(cut))
		_cut = cut
	else:
		city.set_view_cut(Callable())
		_cut = {}
	cut_landmarks(city, _cut, _keep_landmarks())
	dress_site(city, CityView3D.CONFIG, shot)
	city.set_far_lod(far_keep(CityView3D.CONFIG, shot), 0.0)
	var t := city.project(shot.get("centre", cam.target))
	var at := Vector2(t.x / maxf(1.0, float(city.size.x)), t.y / maxf(1.0, float(city.size.y)))
	_mat.set_shader_parameter(&"keep_at", at)
	_mat.set_shader_parameter(&"keep_radius", CityView3D.CONFIG.backdrop_keep_radius)
	# S-ARENA round 2: the subject reads first (the rest softened and dimmed round it).
	_mat.set_shader_parameter(&"focus_at", at)
	# B2 (art director): a Site's subject block is the focus: the ellipse reaches its own corners.
	_focus_radius = CityView3D.CONFIG.backdrop_focus_radius
	var axes := Vector2.ONE
	if String(shot.get("focus", "")) == "site" and shot.has("subject"):
		var px := BackdropCatalog.projected_box(city.iso, shot["subject"])
		if px.has_area():
			_focus_radius = px.size.x * 0.5 / maxf(1.0, float(city.size.x)) * CityView3D.CONFIG.backdrop_site_focus_reach
			axes = Vector2(1.0, px.size.y / px.size.x)
			# B2 b: the block lit by its own neon (window glow, a rim and the street in its colour).
			var sz := Vector2(city.size).max(Vector2.ONE)
			_mat.set_shader_parameter(&"subject_rect", Vector4(px.position.x / sz.x, px.position.y / sz.y, px.size.x / sz.x, px.size.y / sz.y))
	_mat.set_shader_parameter(&"subject_on", _city_ready and String(shot.get("focus", "")) == "site" and shot.has("subject"))
	_mat.set_shader_parameter(&"focus_radius", _focus_radius)
	_mat.set_shader_parameter(&"focus_axes", axes)
	_mat.set_shader_parameter(&"focus_dim", _focus_dim())


## M14 perf slice (art director's approach): the close-up's keep rect for the far LOD (world
## X/Z): the shot's subject (the fought building's block, or the HQ) grown by
## `backdrop_far_lod_reach_bu` (its neighbours); the distant blocks draw at the far LOD. No area
## (full quality everywhere) for a shot with no subject or an orthographic one.
static func far_keep(cfg: CityConfig, s: Dictionary) -> Rect2:
	if not s.has("subject") or not (s["camera"] as CityIsoCamera).perspective():
		return Rect2()
	var b: AABB = s["subject"]
	return Rect2(Vector2(b.position.x, b.position.z), Vector2(b.size.x, b.size.z)).grow(cfg.backdrop_far_lod_reach_bu)


func _on_city_ready() -> void:
	if city == null:
		return
	if String(shot.get("focus", "")) == "site" and city.model != null and not shot.has("landmark"):
		# S-ARENA round 2: the subject is the Site's own building, measured on the model, framed
		# large. B2 (art director): the Site's block: its tallest building and the buildings within
		# backdrop_site_reach lots of it (one procedural prism read as nothing between the wheels).
		var lot := _building_lot(city.model, shot["lot"])
		var box := block_box(city.model, Vector2i(lot.floor()), CityView3D.CONFIG.backdrop_site_reach)
		if box.size != Vector3.ZERO:
			var corp: StringName = place.get("corp", BackdropCatalog.DEFAULT_CORP)
			shot = BackdropCatalog.site_shot(CityView3D.CONFIG, corp, StringName(shot["won_site"]), _site_lots, Vector2(city.size), box)
			shot["lot"] = lot
			_frame_city()
	_city_ready = true
	_hold_s = HOLD_DONE
	_light_city()
	_tex = city.get_texture()
	# Plan 1 M5: the close-up crossfades in over the night sky that was on show (no pop); reduce
	# effects, headless and a city that landed before any sky was drawn show it whole at once.
	reveal = 1.0
	if _sky_drawn and Motion.live(&"backdrop_reveal"):
		reveal = 0.0
		Motion.run(&"backdrop_reveal", self, ^"reveal", 1.0)
	_won_tex = null
	_mat.set_shader_parameter(&"use_mask", false)
	_mat.set_shader_parameter(&"won_mask", null)
	_mat.set_shader_parameter(&"district_dim", DISTRICT_DIM)
	_mat.set_shader_parameter(&"aspect", float(city.size.x) / maxf(1.0, float(city.size.y)))
	_build_won_lights()
	_sync_won()
	_pools_sig = ""
	_still.queue_redraw()


## S-ARENA: the close-up's render size for a backdrop of `sz` px: at most
## CityConfig.backdrop_render_height px tall (the backdrop sits softened behind the wheels, so a
## 1080p view renders it at that height and draws it scaled: the wider lit close-up keeps the 8 ms
## city budget), never more than the view.
static func render_px(sz: Vector2) -> Vector2i:
	var cap := float(CityView3D.CONFIG.backdrop_render_height)
	var k := minf(1.0, cap / maxf(1.0, sz.y)) if cap > 0.0 else 1.0
	return Vector2i(maxi(2, roundi(sz.x * k)), maxi(2, roundi(sz.y * k)))


## S-ARENA (CMB-01, MOTION-07): the close-up keeps the concept's lit night (CityConfig
## backdrop_*) instead of the Grid's dark grade, so the still -> city hand-over no longer drops
## the scene to near black; the canvas grade (`city_grade`) applies once the city shows (the
## stills are the concept already).
func _light_city() -> void:
	var cfg := CityView3D.CONFIG
	city.set_night_share(0.0, BackdropCatalog.city_look(cfg, String(shot.get("focus", "hq"))))
	apply_post(city.post_material(), cfg)
	aim_key(city, cfg.backdrop_key_cam)
	hide_features(city, cfg.backdrop_hide_features)
	declutter(city, cfg, String(shot.get("focus", "")))
	cut_landmarks(city, _cut, _keep_landmarks())
	dress_site(city, cfg, shot)
	_mat.set_shader_parameter(&"city_exposure", cfg.backdrop_exposure * (cfg.backdrop_site_exposure_gain if String(shot.get("focus", "")) == "site" else 1.0))
	_mat.set_shader_parameter(&"city_white", cfg.backdrop_white)
	_mat.set_shader_parameter(&"city_tint", cfg.backdrop_tint_by_corp.get(place.get("corp", &""), cfg.backdrop_tint))
	_mat.set_shader_parameter(&"city_saturation", cfg.backdrop_saturation)
	_mat.set_shader_parameter(&"city_grade", _city_ready)
	_mat.set_shader_parameter(&"focus_radius", _focus_radius)
	_mat.set_shader_parameter(&"focus_blur", cfg.backdrop_focus_blur)
	var cfg_n := CityView3D.CONFIG
	_mat.set_shader_parameter(&"neon", Palette.corp_color(place.get("corp", BackdropCatalog.DEFAULT_CORP)))
	_mat.set_shader_parameter(&"window_gain", cfg_n.backdrop_site_window_gain)
	_mat.set_shader_parameter(&"rim_gain", cfg_n.backdrop_site_rim_gain)
	_mat.set_shader_parameter(&"subject_base", cfg_n.backdrop_site_subject_lift)
	_mat.set_shader_parameter(&"pool_dim", cfg_n.backdrop_pool_dim)
	var away := cfg_n.backdrop_away_cap if String(shot.get("focus", "")) == "hq" else 1.0
	if shot.has("landmark"):
		away = float(cfg_n.backdrop_site_away_cap_by_corp.get(StringName(shot["landmark"]), away))  # a corp's own Site: its by-corp tier
	_mat.set_shader_parameter(&"away_cap", away)
	_mat.set_shader_parameter(&"street_gain", cfg_n.backdrop_site_street_gain)
	_mat.set_shader_parameter(&"subject_on", _city_ready and String(shot.get("focus", "")) == "site" and shot.has("subject"))
	_mat.set_shader_parameter(&"focus_lift", cfg.backdrop_site_focus_lift if String(shot.get("focus", "")) == "site" else cfg.backdrop_focus_lift)
	_mat.set_shader_parameter(&"focus_dim", _focus_dim())


## LOOK-TOOLBOX (art-pass 2026-10-21, ART_BIBLE 3.14): hides the CITY-A2 feature parts named in `names` (children of
## the view's `features`: "Roads", "Pillars" ...) in the close-up, so no raised deck cuts across the wheels' gap.
## No-op before the features are built.
static func hide_features(view: CityView3D, names: PackedStringArray) -> void:
	if view.features == null:
		return
	for nm in names:
		var part := view.features.get_node_or_null(NodePath(nm)) as Node3D
		if part != null:
			part.visible = false


## LOOK-TOOLBOX (art-pass 2026-10-21, ART_BIBLE 3.14): the close-up drops the whole-city dressing (the port's gantry
## cranes outshone the Site) when backdrop_hide_dress.
static func declutter(view: CityView3D, cfg: CityConfig, focus: String) -> void:
	var dress := view.dress_node()
	if dress != null and cfg.backdrop_hide_dress:
		dress.visible = false


## Art-pass 2026-10-22 (Solace General): the close-up's Site landmark of a corp listed in backdrop_site_cross_by_corp
## carries a lit cross panel on each end wall that faces the camera (the S2 glb has none: its cross is only its plan),
## and the roof billboards in backdrop_site_hide_props_by_corp stay off. Idempotent; other corps: no change.
static func dress_site(view: CityView3D, cfg: CityConfig, s: Dictionary) -> void:
	var corp := StringName(s.get("landmark", &""))
	view.set_hidden_props(PackedStringArray(cfg.backdrop_site_hide_props_by_corp.get(corp, PackedStringArray())) if corp != &"" else PackedStringArray())
	var node := view.landmarks.get(CityView3D.SITE_KEY) as Node3D
	if node == null:
		return
	var old := node.get_node_or_null("SiteCross")
	if old != null:
		node.remove_child(old)
		old.free()
	if corp == &"" or not cfg.backdrop_site_cross_by_corp.has(corp) or not s.has("camera"):
		return
	var d: Dictionary = cfg.backdrop_site_cross_by_corp[corp]
	var fwd := (s["camera"] as CityIsoCamera).forward()
	var f2 := Vector2(fwd.x, fwd.z).normalized()
	var layers := 1
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		layers = (mi as MeshInstance3D).layers
		break
	var root := Node3D.new()
	root.name = "SiteCross"
	node.add_child(root)
	var panel_mat := StandardMaterial3D.new()
	panel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_mat.albedo_color = d["panel_color"]
	var cross_mat := StandardMaterial3D.new()
	cross_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cross_mat.albedo_color = d["color"]
	var panel := float(d["panel"])
	var span := float(d["span"])
	var arm := float(d["arm"])
	var lift := float(d["lift"])
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var wn := (node.global_transform.basis * n).normalized()
		if -Vector2(wn.x, wn.z).dot(f2) < float(d["facing"]):
			continue
		var face := Node3D.new()
		face.position = n * float(d["wall"]) + Vector3(0.0, float(d["y"]), 0.0)
		face.rotation.y = atan2(n.x, n.z)
		root.add_child(face)
		for part: Array in [[Vector3(panel, panel, lift), 0.0, panel_mat], [Vector3(span, arm, lift), lift, cross_mat], [Vector3(arm, span, lift), lift, cross_mat]]:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = part[0]
			m.mesh = bm
			m.material_override = part[2]
			m.position = Vector3(0.0, 0.0, lift * 0.5 + float(part[1]))
			m.layers = layers
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			face.add_child(m)
		# A glow halo (additive, radial) that bleeds past the panel, so the sign reads as a light at any blur (`halo` x panel; 0: none).
		if float(d.get("halo", 0.0)) > 0.0:
			var q := QuadMesh.new()
			q.size = Vector2.ONE * panel * float(d["halo"])
			var hm := StandardMaterial3D.new()
			hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.cull_mode = BaseMaterial3D.CULL_DISABLED
			hm.albedo_color = d["halo_color"]
			hm.albedo_texture = _halo_texture()
			var h := MeshInstance3D.new()
			h.mesh = q
			h.material_override = hm
			h.position = Vector3(0.0, 0.0, lift * 3.0)
			h.layers = layers
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			face.add_child(h)


## The radial falloff of a sign's glow halo (white in the middle, clear at the rim).
static func _halo_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var mid := Palette.NO_TINT
	mid.a = 0.55
	var rim := Palette.NO_TINT
	rim.a = 0.0
	g.colors = PackedColorArray([Palette.NO_TINT, mid, rim])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## LOOK-TOOLBOX (designer 2026-10-21: the netrun rule, "hide or flatten every obstacle between the camera and the
## subject", holds in combat): hides each placed landmark of `view` (corp HQs, the Site landmark, staged compounds)
## that view cut `cut` says hides the subject (BackdropCatalog.occludes on its ground centre and roof), except the
## keys in `keep`; shows the rest again. No cut: everything shows.
static func cut_landmarks(view: CityView3D, cut: Dictionary, keep: Array) -> void:
	for src: Dictionary in [view.landmarks, view.compounds]:
		for key: Variant in src:
			var node := src[key] as Node3D
			if node == null:
				continue
			var hide := false
			if not cut.is_empty() and not keep.has(key):
				var b := world_box(node)
				if b.size != Vector3.ZERO:
					var c := b.get_center()
					hide = BackdropCatalog.occludes(Vector2(c.x, c.z), b.end.y, cut)
					for k in 4:
						var p := b.get_endpoint(k * 2)
						hide = hide or BackdropCatalog.occludes(Vector2(p.x, p.z), b.end.y, cut)
			node.visible = not hide


## The world box of every mesh under `node` (empty when it has none).
static func world_box(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n in node.find_children("*", "VisualInstance3D", true, false):
		var vi := n as VisualInstance3D
		var b := vi.global_transform * vi.get_aabb() if vi.is_inside_tree() else vi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## The landmark keys the cut never hides: the subject's own (the staged Cell compound, the fought Site's landmark,
## the HQ's corp on a boss fight).
func _keep_landmarks() -> Array:
	var keep: Array = [CityView3D.CELL] if String(shot.get("focus", "")) == "compound" else []
	if shot.has("landmark"):
		keep.append(CityView3D.SITE_KEY)
	if String(shot.get("focus", "")) == "hq":
		keep.append(place.get("corp", BackdropCatalog.DEFAULT_CORP))
	return keep


## LOOK-TOOLBOX: the close-up's key light from `key_cam` (camera frame: x right, y up, z toward the viewer) on every
## directional light of `view` (its sun). No-op before the view has a camera.
static func aim_key(view: CityView3D, key_cam: Vector3) -> void:
	if view.camera == null or key_cam.is_zero_approx():
		return
	var to_light := (view.camera.global_transform.basis * key_cam).normalized()
	for n in view.find_children("*", "DirectionalLight3D", true, false):
		var l := n as DirectionalLight3D
		var up := Vector3.UP if absf(to_light.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
		l.global_transform = Transform3D(Basis.looking_at(-to_light, up), l.global_position)


## LOOK-TOOLBOX: the close-up's own post preset (CityConfig.backdrop_post) on its view's post material `m` (no-op
## when null: the scene is not built yet).
static func apply_post(m: ShaderMaterial, cfg: CityConfig) -> void:
	if m == null:
		return
	for k: String in cfg.backdrop_post:
		m.set_shader_parameter(StringName(k), cfg.backdrop_post[k])


## The shader's city grade (`graded`) on `c`, the sRGB value the shader samples, for the tests and the contrast
## checks: rc_look's RcLookGrade.grade with CityConfig's backdrop_exposure, backdrop_white, the tint (`corp`'s from
## backdrop_tint_by_corp) and backdrop_saturation.
static func graded(cfg: CityConfig, c: Color, corp: StringName = &"") -> Color:
	return RcLookGrade.grade(c, cfg.backdrop_exposure, cfg.backdrop_white, cfg.backdrop_tint_by_corp.get(corp, cfg.backdrop_tint),
			cfg.backdrop_saturation)


## 5d's fight-won lights on the run's Site (hidden until won).
func _build_won_lights() -> void:
	if _won_lights != null:
		_won_lights.queue_free()
		_won_lights = null
	var site: StringName = shot.get("won_site", &"")
	if site == &"" or city.model == null:
		return
	_won_lights = SiteWonLights.new()
	_won_lights.build(city.model, {site: shot["lot"]})
	city.add_to_layer(&"fx", _won_lights)
	_won_lights.visible = won > 0.0


func _drop_city() -> void:
	if city != null:
		if store != null and store.city == city:
			store.drop()
		else:
			city.queue_free()
	_forget_city()


## The close-up goes to another backdrop of the run (`BackdropCityStore`); this one falls back to its still.
func let_go_of_city() -> void:
	if city != null and is_instance_valid(city):
		if city.model_ready.is_connected(_on_city_ready):
			city.model_ready.disconnect(_on_city_ready)
		if _won_lights != null and is_instance_valid(_won_lights):
			_won_lights.queue_free()
	_forget_city()
	place = {}
	_tex = null


## Too slow for this fight: the still is its picture, and the city stays in the store.
func let_go_of_kept() -> void:
	var still := place
	let_go_of_city()
	place = still
	_tex = load(BackdropCatalog.still_path(place)) as Texture2D if BackdropCatalog.still_path(place) != "" else null
	_still.queue_redraw()


## True when the picture this fight keeps is there (the close-up, or the still that stands in for it).
func place_ready() -> bool:
	return not place.is_empty() and not holding()


func _exit_tree() -> void:
	if store != null and is_instance_valid(store) and city != null and store.city == city:
		let_go_of_city()


func _forget_city() -> void:
	city = null
	shot = {}
	_won_lights = null
	_city_ready = false
	_mat.set_shader_parameter(&"city_grade", false)
	_mat.set_shader_parameter(&"focus_dim", 0.0)
	_mat.set_shader_parameter(&"subject_on", false)


## The target's top (world): a fitted landmark's own top, the Site building's roof, or the
## HQ / canyon target raised.
func _target_top() -> Vector3:
	var cam: CityIsoCamera = shot["camera"]
	if shot.has("top"):
		return shot["top"]
	if String(shot.get("focus", "")) == "site":
		var lot: Vector2 = shot["lot"]
		return city.lot_world(lot, city.top_at(Vector2i(lot.floor())))
	return cam.target + Vector3(0.0, CityView3D.CONFIG.backdrop_hq_lift, 0.0)


## The world box of the building standing on lot `lot`: every prism whose cell holds the lot
## (footprint and the tallest top); AABB() when none.
static func _building_box(model: CityModel, lot: Vector2i) -> AABB:
	var cfg := model.cfg
	var key := Vector2i(floori(float(lot.x) / cfg.chunk_lots), floori(float(lot.y) / cfg.chunk_lots))
	if not model.chunks.has(key):
		return AABB()
	var out := AABB()
	var first := true
	for n: int in model.chunks[key]["prisms"]:
		var pr: Dictionary = model.prisms[n]
		var cell: Rect2i = pr["cell"]
		if not cell.has_point(lot):
			continue
		var a := CityIsoCamera.lot_to_world(cfg, Vector2(cell.position))
		var b := CityIsoCamera.lot_to_world(cfg, Vector2(cell.end), float(pr["y0"]) + float(pr["h"]))
		var box := AABB(a, Vector3.ZERO).expand(b)
		out = box if first else out.merge(box)
		first = false
	return out


## B2: the world box of every building standing within `reach` lots of lot `lot` (AABB() when none).
static func block_box(model: CityModel, lot: Vector2i, reach: int) -> AABB:
	var out := AABB()
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var b := _building_box(model, lot + Vector2i(dx, dy))
			if b.size == Vector3.ZERO:
				continue
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


## The lot centre of the Site's building: B2 (art director: a subject building between the wheels)
## the tallest roof within SITE_SEARCH lots of lot point `p` (the Site's block; a 1-lot shed on the
## point itself read as nothing), ties the nearest, then by y then x; else `p` itself.
static func _building_lot(model: CityModel, p: Vector2) -> Vector2:
	var at := Vector2i(p.floor())
	var best := Vector2i(-99999, -99999)
	var best_top := 0.0
	var best_d := INF
	for dy in range(-SITE_SEARCH, SITE_SEARCH + 1):
		for dx in range(-SITE_SEARCH, SITE_SEARCH + 1):
			var l := at + Vector2i(dx, dy)
			var top := model.top_at(l)
			if top <= 0.0:
				continue
			var d := float(dx * dx + dy * dy)
			if top > best_top or (is_equal_approx(top, best_top) and d < best_d):
				best_top = top
				best_d = d
				best = l
	return Vector2(best) + Vector2(0.5, 0.5) if best_d < INF else p
	return Vector2(best) + Vector2(0.5, 0.5) if best_d < INF else p

