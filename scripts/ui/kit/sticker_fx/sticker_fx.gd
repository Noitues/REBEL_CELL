class_name StickerFx
extends Control
## STFX1 (art NF43, designer standing rule 2026-12-11): the one overlay every sticker wears. Hover peels a corner back, select / drag
## lifts it, execute slams it down and dissolves it into shards; no outline in any state. A host sticker adds one of these as a
## child, feeds it its art (`set_texture` for a sticker that has a texture, `set_painter` for one drawn in code) and forwards its
## pointer / focus / pick / execute events to the matching methods here. While the fx has anything to show it draws the sticker
## itself and the host's own draw is hidden (`host.self_modulate.a = 0`); at rest it shows nothing. View only: it never changes
## game state; `dissolved` tells the host the run is over. All numbers come from content/config/sticker_fx.json (StickerFxCfg).

signal dissolved
## STFX6: a sticker that stays on screen finished its slam (it is at rest again, nothing dissolved).
signal slammed

const PEEL_SHADER := preload("res://shaders/ui/sticker_peel.gdshader")
const DISSOLVE_SHADER := preload("res://shaders/ui/sticker_dissolve.gdshader")
const INK := Palette.INK   ## the kit shadow ink (22, 20, 30)
const SHADOW_TAPS := 9
## STFX5: frames the painted snapshot waits before it is read back (the viewport renders it a frame or two later; an early read is junk).
const SNAP_FRAMES := 2
## STFX6: the snapshot is painted at the host's on-screen scale (rounded up, never under 1, never over this): a 1x snapshot shown
## larger lost a small chip's thin shapes (a four-point star read as a plus).
const SNAP_SCALE_MAX := 4.0
## A code-drawn sticker is painted into a transparent viewport this many px larger on every side (its drop shadow, its tape).
const PAINT_MARGIN := 16.0

var state := StickerFxState.new()
var _tex: Texture2D = null
var _img: Image = null
var _rect := Rect2()                 ## the sticker's texture rect in this control's space
var _host: Control = null
var _stage: Node2D = null            ## scale / tilt / offset of the whole sticker, at the rect's centre
var _body: MeshInstance2D = null
var _flap: MeshInstance2D = null
var _shards: MeshInstance2D = null
var _dust: Node2D = null
var _shadow: Node2D = null
var _peel_meshes: Dictionary = {}    ## corner sign -> {mesh, anchor, piece_min}
var _shard_mesh: ArrayMesh = null
var _painter: Callable = Callable()  ## func(ci: CanvasItem, origin: Vector2): paints the sticker with its top-left at `origin`
var _face := Rect2()                 ## the sticker's own rect (the corner is picked over it)
var hides_host: bool = true          ## false: the host keeps drawing its own plate and skips the art while this shows
var _vp: SubViewport = null
var _snap_k: float = 1.0             ## the snapshot's texels per local px
var _snap_frame: int = -1            ## the frame the snapshot was asked for (it is drawn the next one)


## Adds a StickerFx to `host` covering it; `host`'s own draw is hidden while the fx shows.
static func attach(host: Control) -> StickerFx:
	var fx := StickerFx.new()
	fx.name = "StickerFx"
	host.add_child(fx)
	fx._host = host
	return fx


## STFX4: a code-drawn sticker in one call. `paint` is `func(ci: CanvasItem, origin: Vector2)`; the fx covers the host's own rect,
## hover on `hover_from` (the host unless it ignores the mouse and a parent takes it) peels a corner, the host resizing repaints it.
static func wear(host: Control, paint: Callable, hover_from: Control = null, hides: bool = true) -> StickerFx:
	var fx: StickerFx = attach(host)
	fx.hides_host = hides
	fx.set_painter(paint, Rect2(Vector2.ZERO, host.size))
	host.resized.connect(func() -> void: fx.set_painter(paint, Rect2(Vector2.ZERO, host.size)))
	var src: Control = hover_from if hover_from != null else host
	src.mouse_entered.connect(func() -> void: fx.hover_enter(host.get_local_mouse_position()))
	src.mouse_exited.connect(fx.hover_exit)
	return fx


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	state.reduce_motion = Settings.reduce_motion
	_shadow = Node2D.new()
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	_stage = Node2D.new()
	add_child(_stage)
	_body = _mesh_node(0)
	_flap = _mesh_node(1)
	_flap.z_index = 1
	_shards = MeshInstance2D.new()
	var sm := ShaderMaterial.new()
	sm.shader = DISSOLVE_SHADER
	_shards.material = sm
	_shards.visible = false
	_stage.add_child(_shards)
	_dust = Node2D.new()
	_dust.draw.connect(_draw_dust)
	add_child(_dust)
	MotionSkip.register_passive(self)
	set_process(false)
	if state.is_active():  # it was picked up before it came into the tree
		_wake()


func _mesh_node(pass_mode: int) -> MeshInstance2D:
	var mi := MeshInstance2D.new()
	var m := ShaderMaterial.new()
	m.shader = PEEL_SHADER
	m.set_shader_parameter("pass_mode", pass_mode)
	mi.material = m
	_stage.add_child(mi)
	return mi


## The sticker's art (its texture, the die-cut is its alpha) and where it sits in this control. A new texture drops the baked shards.
func set_texture(tex: Texture2D, rect: Rect2) -> void:
	_rect = rect
	_face = rect
	_painter = Callable()
	if tex != _tex:
		_tex = tex
		_drop_bakes()


## The sticker's rect only (the host moved or resized it, e.g. a hovered card enlarged).
func set_rect(rect: Rect2) -> void:
	_rect = rect


## A sticker drawn in code: `paint` is `func(ci: CanvasItem, origin: Vector2)` drawing the sticker at rest with the HOST's (0, 0) at
## `origin`; `face` is the sticker's own rect in the host's space (the peel corner is picked over it). The fx paints it once into a
## transparent viewport (`face` grown by `margin` px: its drop shadow, its tape) and uses that as the texture. Call `invalidate`
## when the sticker's look changes.
func set_painter(paint: Callable, face: Rect2, margin: float = PAINT_MARGIN) -> void:
	var rect: Rect2 = face.grow(margin)
	if _painter != paint or _rect != rect:
		_painter = paint
		_rect = rect
		_face = face
		invalidate()
	_face = face


## Drops the painted snapshot (it is taken again at the next hover / lift / execute).
func invalidate() -> void:
	if _painter.is_valid():
		_tex = null
		_drop_bakes()
		if _vp != null:
			_vp.queue_free()
			_vp = null


## True when the art is there to show (a texture, or a painted snapshot that has been drawn once).
func has_art() -> bool:
	if _rect.size.x <= 1.0 or _rect.size.y <= 1.0:
		return false
	if _painter.is_valid() and (not _snapshot_ready() or _image() == null):
		return false
	return _tex != null


func _drop_bakes() -> void:
	_img = null
	_peel_meshes.clear()
	_shard_mesh = null


## Takes the painted snapshot if it has not been taken (a no-op for a textured sticker and headless).
func _ensure_snapshot() -> void:
	if not _painter.is_valid() or _vp != null or DisplayServer.get_name() == "headless":
		return
	_snap_k = snap_scale(_host.get_screen_transform() if _host != null and _host.is_inside_tree() else Transform2D.IDENTITY)
	_vp = SubViewport.new()
	_vp.size = Vector2i((_rect.size * _snap_k).ceil())
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var proxy := Node2D.new()
	proxy.scale = Vector2(_snap_k, _snap_k)
	proxy.draw.connect(func() -> void: _painter.call(proxy, -_rect.position))
	_vp.add_child(proxy)
	add_child(_vp)
	_tex = _vp.get_texture()
	_snap_frame = Engine.get_frames_drawn()


## STFX6: the snapshot's texels per local px for a host drawn under `screen` (its screen transform): the larger axis scale, rounded
## up, within 1..SNAP_SCALE_MAX. Pure.
static func snap_scale(screen: Transform2D) -> float:
	var s: Vector2 = screen.get_scale().abs()
	return clampf(ceilf(maxf(s.x, s.y) - 0.001), 1.0, SNAP_SCALE_MAX)


func _snapshot_ready() -> bool:
	return _vp != null and _tex != null and Engine.get_frames_drawn() > _snap_frame + SNAP_FRAMES


## The pointer entered the sticker at `local` (this control's space): latches the peel corner.
func hover_enter(local: Vector2) -> void:
	_ensure_snapshot()
	state.hover_enter((local.x - _face.position.x) / maxf(_face.size.x, 1.0))
	_wake()


func hover_exit() -> void:
	state.hover_exit()
	_wake()


func focus_enter() -> void:
	_ensure_snapshot()
	state.focus_enter()
	_wake()


func focus_exit() -> void:
	state.focus_exit()
	_wake()


## Select / pick up / drag on or off.
func set_lifted(on: bool) -> void:
	if on:
		_ensure_snapshot()
	state.set_lifted(on)
	_wake()


func set_disabled(on: bool) -> void:
	state.set_disabled(on)
	_wake()


## A refused drop or press: it returns, nothing dissolves.
func refuse() -> void:
	state.refuse()
	_wake()


## Execute / drop: slam, then dissolve. Returns false for a disabled sticker.
func execute() -> bool:
	_ensure_snapshot()
	if not state.execute():
		return false
	_wake()
	return true


## STFX6: execute for a sticker that STAYS on screen after use (title verbs, sticker buttons): the slam (fall, squash, rebound,
## dust) and no dissolve; it is at rest again after 220 ms and `slammed` fires. Consumed stickers use `execute()`.
func slam() -> bool:
	_ensure_snapshot()
	state.reduce_motion = Settings.reduce_motion
	if not state.execute(true):
		return false
	_wake()
	return true


## STFX5: a driver (the SEND IT playback) sets the run itself: slam clock `ms` since the slap and the dissolve progress `q` (0..1).
## Deterministic: the same arguments give the same frame. Nothing steps; the fx never takes a press.
func scrub(ms: float, dissolve_q: float) -> void:
	_ensure_snapshot()
	state.reduce_motion = Settings.reduce_motion
	state.scrub(ms, dissolve_q)
	_refresh()


## MotionSkip: a motion is running while the slam plays.
func motion_running() -> bool:
	return state.phase == StickerFxState.Phase.SLAM


## MotionSkip: the press lands the end state at once.
func complete_motion() -> void:
	var was_slam: bool = state.phase == StickerFxState.Phase.SLAM
	var stays: bool = state.persistent
	state.land()
	_refresh()
	if was_slam:
		_finish(stays)


func _wake() -> void:
	state.reduce_motion = Settings.reduce_motion
	if DisplayServer.get_name() == "headless":
		var stays: bool = state.persistent
		state.land()   # headless never waits
		_refresh()
		if state.phase == StickerFxState.Phase.DONE or (stays and state.phase == StickerFxState.Phase.REST):
			_finish(stays)
		return
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	var was_slam: bool = state.phase == StickerFxState.Phase.SLAM
	var stays: bool = state.persistent
	if has_art():
		state.step(delta * 1000.0)
	_refresh()
	if was_slam and (state.phase == StickerFxState.Phase.DONE or (stays and state.phase == StickerFxState.Phase.REST)):
		_finish(stays)
	if not state.is_animating() and not (_painter.is_valid() and _vp != null and not has_art()):
		set_process(false)


func _finish(stays: bool = false) -> void:
	set_process(false)
	if stays:
		slammed.emit()
	else:
		dissolved.emit()


func _refresh() -> void:
	var active: bool = has_art() and state.is_active()
	if state.phase == StickerFxState.Phase.DONE:
		active = true   # a dissolved sticker stays gone: the host's own draw stays hidden
	if _host != null and is_instance_valid(_host):
		var sm: Color = _host.self_modulate
		sm.a = 0.0 if (active and hides_host) else 1.0
		_host.self_modulate = sm
	visible = active and has_art()
	if not visible or _stage == null:
		return
	var pose: Dictionary = state.pose()
	var q: float = state.q()
	_stage.position = _rect.get_center() + (pose["offset"] as Vector2) + (pose["shake"] as Vector2)
	_stage.rotation = deg_to_rad(float(pose["tilt_deg"]))
	_stage.scale = pose["scale"] as Vector2
	var half: Vector2 = _rect.size * 0.5
	var corner: float = float(pose["corner"])
	var peel_v: float = float(pose["peel"])
	var dissolving: bool = state.phase == StickerFxState.Phase.SLAM or state.phase == StickerFxState.Phase.DONE
	var use_dissolve: bool = dissolving and q > 0.0 and state.phase != StickerFxState.Phase.DONE and not state.reduce_motion
	var fading: bool = dissolving and state.reduce_motion
	var gone: bool = state.phase == StickerFxState.Phase.DONE
	_body.visible = not use_dissolve and not gone
	_flap.visible = _body.visible and peel_v > 0.0001
	_shards.visible = use_dissolve
	_stage.modulate.a = (1.0 - q) if fading else 1.0
	if _body.visible and _image() != null:
		_ensure_peel(corner)
		var rec: Dictionary = _peel_meshes[corner]
		for mi: MeshInstance2D in [_body, _flap]:
			mi.mesh = rec["mesh"]
			mi.position = -half
			var m := mi.material as ShaderMaterial
			m.set_shader_parameter("tex", _tex)
			m.set_shader_parameter("rect_size", _rect.size)
			m.set_shader_parameter("anchor_px", rec["anchor"])
			m.set_shader_parameter("corner_sign", corner)
			m.set_shader_parameter("piece_min", rec["piece_min"])
			m.set_shader_parameter("peel", peel_v)
			_peel_params(m, float(rec["piece_min"]))
	if use_dissolve and _image() != null:
		if _shard_mesh == null:
			_shard_mesh = StickerBits.bake(_image())
		_shards.mesh = _shard_mesh
		var dm := _shards.material as ShaderMaterial
		dm.set_shader_parameter("tex", _tex)
		dm.set_shader_parameter("q", q)
		_dissolve_params(dm)
	_shadow.queue_redraw()
	_dust.queue_redraw()


func _peel_params(m: ShaderMaterial, piece_min: float = 0.0) -> void:
	var p: Dictionary = StickerFxCfg.section("peel")
	var back: Dictionary = p.get("back", {}) as Dictionary
	var paper: Array = back.get("paper", [244, 242, 236]) as Array
	m.set_shader_parameter("depth_share", StickerFxCfg.fold_share(piece_min))
	m.set_shader_parameter("radius_share", float(p.get("radius_share", 0.055)))
	m.set_shader_parameter("view_lift_k", float(p.get("view_lift_k", 0.55)))
	m.set_shader_parameter("paper", Vector3(float(paper[0]), float(paper[1]), float(paper[2])) / 255.0)
	m.set_shader_parameter("bleed", float(back.get("bleed", 0.12)))
	m.set_shader_parameter("flat_shade", float(back.get("flat_shade", 0.95)))
	m.set_shader_parameter("roll_gloss", float(back.get("roll_gloss", 0.22)))
	m.set_shader_parameter("roll_gloss_width", float(back.get("roll_gloss_width", 0.35)))
	m.set_shader_parameter("front_roll_light", float(back.get("front_roll_light", 0.18)))


func _dissolve_params(m: ShaderMaterial) -> void:
	var d: Dictionary = StickerFxCfg.section("dissolve")
	var sp: Array = d.get("speed_px_s", [70, 260]) as Array
	var delay: Dictionary = d.get("delay", {}) as Dictionary
	var fade: Dictionary = d.get("fade", {}) as Dictionary
	m.set_shader_parameter("duration_s", float(d.get("duration_ms", 520.0)) / 1000.0)
	m.set_shader_parameter("delay_max_share", float(delay.get("max_share", 0.38)))
	m.set_shader_parameter("delay_radial", float(delay.get("radial", 0.55)))
	m.set_shader_parameter("delay_random", float(delay.get("random", 0.45)))
	m.set_shader_parameter("speed_px_s", Vector2(float(sp[0]), float(sp[1])))
	m.set_shader_parameter("up_bias_px_s", float(d.get("up_bias_px_s", 80.0)))
	m.set_shader_parameter("gravity_px_s2", float(d.get("gravity_px_s2", 620.0)))
	m.set_shader_parameter("spin_rad_s", float(d.get("spin_rad_s", 9.0)))
	m.set_shader_parameter("dir_jitter", float(d.get("dir_jitter", 0.5)))
	m.set_shader_parameter("fade_from", float(fade.get("from_share", 0.45)))
	m.set_shader_parameter("end_scale", float(d.get("end_scale", 0.6)))


func _image() -> Image:
	if _img == null and _tex != null:
		var raw: Image = _tex.get_image()
		if raw == null or raw.is_empty():
			return null
		if _painter.is_valid() and raw.get_used_rect().size == Vector2i.ZERO:
			return null   # STFX5: the viewport has not rendered the painted sticker yet (a blank grab would bake no peel): look again next frame
		_img = raw
		if _img.is_compressed():
			_img.decompress()
		var tw: int = int(_rect.size.x)
		var th: int = int(_rect.size.y)
		if tw > 0 and th > 0 and (_img.get_width() != tw or _img.get_height() != th):
			_img = _img.duplicate()
			_img.resize(tw, th)
	return _img


func _ensure_peel(corner: float) -> void:
	if _peel_meshes.has(corner):
		return
	var img: Image = _image()
	var info: Dictionary = StickerPeelBake.analyze(img, corner)
	_peel_meshes[corner] = {"mesh": StickerPeelBake.grid_mesh(img, corner, _rect.size, info), "anchor": info["anchor"] as Vector2,
			"piece_min": float(info["piece_min"])}


## The shadow: the sticker's own alpha in ink, softened by a ring of taps; no edge stroke, the die-cut is the only edge.
func _draw_shadow() -> void:
	if not visible or _tex == null or state.phase == StickerFxState.Phase.DONE:
		return
	var pose: Dictionary = state.pose()
	var sh: Dictionary = pose["shadow"] as Dictionary
	var a: float = float(sh.get("alpha", 0.0))
	if a <= 0.001:
		return
	var sigma: float = float(sh.get("blur", 0.0))
	var off := Vector2(float(sh.get("dx", 0.0)), float(sh.get("dy", 0.0)))
	var sc: Vector2 = pose["scale"] as Vector2
	var r := Rect2(_rect.get_center() + (pose["shake"] as Vector2) + off - _rect.size * sc * 0.5, _rect.size * sc)
	var per: float = a / float(SHADOW_TAPS) * 1.6
	_shadow.draw_texture_rect(_tex, r, false, Color(INK, per))
	for k in SHADOW_TAPS - 1:
		var ang: float = TAU * float(k) / float(SHADOW_TAPS - 1)
		_shadow.draw_texture_rect(_tex, Rect2(r.position + Vector2.from_angle(ang) * sigma * 0.8, r.size), false, Color(INK, per))


func _draw_dust() -> void:
	if not visible:
		return
	var col: Array = ((StickerFxCfg.section("slam").get("dust", {}) as Dictionary).get("colour", [236, 233, 225]) as Array)
	var c := Color(float(col[0]) / 255.0, float(col[1]) / 255.0, float(col[2]) / 255.0)
	for p: Dictionary in state.dust(_rect.size):
		_dust.draw_circle(_rect.position + (p["pos"] as Vector2), float(p["radius"]), Color(c, float(p["alpha"])))
