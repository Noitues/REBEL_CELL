class_name FwEndStamp
extends Control
## FWB19 (designer 2026-12-09 ruling 3, NF5 kit): the VICTORY / DEFEAT spray-stencil stamp that replaces the plain end panel. It lies on
## a torn strip of paper (FwEndStrip) over the wheel, tilted by the kit's stamp angle (-7 deg), and plays the kit's 1.0 s timeline (end_stamp_motion.json via FwEndStampTimeline: the
## stencil drops, three coats of paint sweep on, the stencil peels away) over the three paint layers + FwEndStampSheet. Every timing, angle
## and word colour comes from the kit; the DEFEAT palette (blue, or the red alternative) is a kit param (`end_stamp_params.json`). One press
## lands the final frame (MotionSkip); headless / reduced motion shows it at once. View only.

signal landed

## The strip is slapped on in so many seconds, from so much larger.
const STRIP_S := 0.12
const STRIP_FROM := 1.2

const SWEEP_SHADER := """
shader_type canvas_item;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float r = 0.0;
uniform float softness = 0.28;
uniform vec2 half_size = vec2(524.0, 176.0);
uniform vec3 shift = vec3(0.0);
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float ext = abs(dir.x) * half_size.x + abs(dir.y) * half_size.y;
	float s = (dot(lp, dir) + ext) / (2.0 * ext);
	c.rgb = clamp(c.rgb + shift, 0.0, 1.0);
	c.a *= smoothstep(0.0, softness, r * (1.0 + softness) - s);
	COLOR = c;
}
"""

var word: String = ""
var palette: String = ""
var t: float = 0.0
var _running: bool = false
var _m: Dictionary = {}
var _root: Node2D = null
var _paint: Array[Sprite2D] = []
var _strip: FwEndStrip = null
var _sheet: FwEndStampSheet = null
static var _shadow_cache: Dictionary = {}
static var _sweep: Shader = null  ## one for all three paints of every stamp: each new one is compiled anew


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	MotionSkip.register(self)
	_m = FwEndStampTimeline.motion()
	palette = FwEndStampTimeline.default_defeat_palette()
	_root = Node2D.new()
	_root.name = "Stamp"
	var c: Array = _m["wheel"]["centre_xy"]
	_root.position = Vector2(float(c[0]), float(c[1]))
	_root.rotation_degrees = float(_m["stamp"]["angle_deg"])
	add_child(_root)
	_strip = FwEndStrip.new()
	_strip.name = "Strip"
	_root.add_child(_strip)
	if _sweep == null:
		_sweep = Shader.new()
		_sweep.code = SWEEP_SHADER
	for i in 3:
		var sp := Sprite2D.new()
		sp.name = "Paint%d" % (i + 1)
		var mat := ShaderMaterial.new()
		mat.shader = _sweep
		sp.material = mat
		_root.add_child(sp)
		_paint.append(sp)
	_sheet = FwEndStampSheet.new()
	_sheet.name = "Sheet"
	_root.add_child(_sheet)


## The word lies at this height (px of the frame) instead of over the wheel's middle, `k` times its size.
func lay(at: Vector2, k: float) -> void:
	_root.position = at
	_root.scale = Vector2(k, k)


## Starts the stamp for "VICTORY" or "DEFEAT"; `animate` false (headless, reduced motion) shows the final frame at once.
func play(word_: String, animate: bool = true) -> void:
	if _m.is_empty() or not FwEndStampTimeline.WORDS.has(word_):
		return
	word = word_
	_load_layers()
	visible = true
	t = 0.0
	if animate:
		_running = true
		set_process(true)
		apply(0.0)
	else:
		_land()


## Hides the stamp (the fight is not over).
func clear() -> void:
	word = ""
	_running = false
	set_process(false)
	visible = false


## Draws the stamp at time `t` (captures, tests).
func apply(t_: float) -> void:
	t = t_
	var st: Dictionary = FwEndStampTimeline.state_at(_m, word, t_)
	var slap := clampf(t_ / STRIP_S, 0.0, 1.0)
	_strip.scale = Vector2.ONE * lerpf(STRIP_FROM, 1.0, slap * slap)
	_strip.modulate.a = slap
	for i in 3:
		var p: Dictionary = FwEndStampTimeline.phase(_m, "paint_layer_%d" % (i + 1))
		var mat := _paint[i].material as ShaderMaterial
		var rev: Dictionary = p["reveal"]
		var a: float = deg_to_rad(float(rev["dir_deg"]))
		mat.set_shader_parameter("dir", Vector2(cos(a), sin(a)))
		mat.set_shader_parameter("softness", float(rev["softness"]))
		mat.set_shader_parameter("r", float(st["paint"][i]))
		_paint[i].visible = float(st["paint"][i]) > 0.0
	_sheet.st = st
	_sheet.queue_redraw()


func _process(delta: float) -> void:
	if not _running:
		return
	t += delta
	if t >= float(_m["total_s"]):
		complete_motion()
		return
	apply(t)


func _input(event: InputEvent) -> void:
	if _running:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return _running


## MotionSkip: the final frame at once (the painted word, the stencil gone).
func complete_motion() -> void:
	if _running:
		_land()


func is_running() -> bool:
	return _running


func _land() -> void:
	_running = false
	set_process(false)
	apply(float(_m["total_s"]))
	landed.emit()


func _load_layers() -> void:
	var dir: String = "end_stamp/%s" % word
	var cols: PackedStringArray = FwEndStampTimeline.paints(_m, word, palette)
	var base: PackedStringArray = FwEndStampTimeline.paints(_m, word)
	var csz: Array = _m["stamp"]["canvas_units"]
	var canvas := Vector2(float(csz[0]), float(csz[1]))
	for i in 3:
		_paint[i].texture = FwKit.texture("%s/paint_%d.png" % [dir, i + 1])
		var mat := _paint[i].material as ShaderMaterial
		var d: Color = Color(cols[i]) - Color(base[i])
		mat.set_shader_parameter("shift", Vector3(d.r, d.g, d.b))
		mat.set_shader_parameter("half_size", canvas * 0.5)
	_sheet.canvas = canvas
	_sheet.sheet = FwKit.texture("%s/sheet.png" % dir)
	_sheet.overspray = FwKit.texture("%s/overspray.png" % dir)
	if not _shadow_cache.has(word):
		var ink := Color(String(FwWheelSvg.glyphs()["WV"]["ink"]))
		_shadow_cache[word] = FwEndStampSheet.make_shadow(_sheet.sheet, ink)
	_sheet.shadow = _shadow_cache[word]
