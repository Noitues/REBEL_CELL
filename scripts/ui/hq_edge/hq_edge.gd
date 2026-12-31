class_name HqEdge
extends Control
## The base of the sequences round their HQ (storyboards H1, H3, H6) over the `World`: THE GENOME CORE stands in it. The picture is a function
## of one clock (`seek`), so that a press, reduce effects and headless all land on the same last picture. An open panel or pause lets the
## clock stand, and so does a street that is not built yet. View only: it is told the facts and says when it is over.

## It has come to its last picture; `skipped`: by a press.
signal rested(skipped: bool)

const LOOK: HqEdgeLookData = preload("res://content/config/hq_edge_look.tres")
const STEP_MOST := 0.1
## The look of the street when nobody has built it before.
const ART := 7

var world: World
var facts: HqFacts
var pencil: PencilSet
var _t := 0.0
var _playing := false
var _knocks: Array[Vector2] = []  # when, how strong


func _ready() -> void:
	WorldPanels.here(self, panel_mode())


## What it is to PAUSE, HQ and CREW (PanelLayer.MODES).
func panel_mode() -> StringName:
	return &"city"


## Lays the sequence over `p_world`; it stands on its first picture until `play`. The street at their HQ is best built before (`World.prepare_street`).
func setup(p_world: World, p_facts: HqFacts) -> void:
	world = p_world
	facts = p_facts
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world.prepare_street(CityViewModel.THEIRS, ART)
	world.core.set_powers(facts.burning())
	_build()
	pencil = PencilSet.under(self)
	MotionSkip.register(self)
	seek(0.0)


## Plays it; at once at its end under reduce effects, without camera moves, or headless.
func play() -> void:
	_playing = true
	if not Motion.animating() or not Motion.camera_moves_allowed():
		_finish.call_deferred(false)


## The sequence's length in seconds.
func length() -> float:
	return 0.0


## The second at which it waits for the street, high over the city.
func waits_at() -> float:
	return length()


## Shows the picture of second `t`.
func seek(t: float) -> void:
	_t = t
	_show(t)
	var shift := Vector2.ZERO
	for k in _knocks:
		var since := (t - k.x) / LOOK.knock_seconds
		if since >= 0.0 and since < 1.0:
			shift.y += k.y * cos(since * PI * 1.5) * (1.0 - since)
	position = shift
	world.position = shift


## MotionSkip: it plays.
func motion_running() -> bool:
	return _playing


## MotionSkip: a press goes to the last picture, and does nothing else.
func complete_motion() -> void:
	_finish(true)


## Builds what lies over the city.
func _build() -> void:
	pass


## Shows the picture of second `_now`.
func _show(_now: float) -> void:
	pass


func _process(delta: float) -> void:
	if not _playing or MotionSkip.pause_open(self):
		return
	var next := minf(_t + minf(delta, STEP_MOST), length())
	seek(next if world.has_street(CityViewModel.THEIRS) else minf(next, maxf(_t, waits_at())))
	if _t >= length():
		_finish(false)


func _input(event: InputEvent) -> void:
	if _playing:
		MotionSkip.handle(event, self)


func _finish(skipped: bool) -> void:
	if not _playing:
		return
	_playing = false
	world.finish_street()
	seek(length())
	rested.emit(skipped)


## How far beat `b` is at `t`, 0 to 1.
static func part(t: float, b: Vector2) -> float:
	return clampf((t - b.x) / maxf(b.y - b.x, 0.001), 0.0, 1.0)


## The word `text` as a sticker with its middle at `at`.
func _word(text: String, fill: VinylSticker.Fill, px: float, at: Vector2, tilt: float) -> VinylSticker:
	var w := VinylSticker.new()
	w.text = text
	w.fill = fill
	w.font_step = roundi(px)
	w.tilt_deg = tilt
	add_child(w)
	w.set_meta(&"at", at)
	w.visible = false
	return w


## Brings sticker `w` down: `k` 0 to 1; `off` 0 to 1 takes it off again.
func _slap(w: VinylSticker, k: float, off := 0.0) -> void:
	w.visible = k > 0.0 and off < 1.0
	if not w.visible:
		return
	w.place_center(w.get_meta(&"at"))
	w.pivot_offset = w.size * 0.5
	w.scale = Vector2.ONE * lerpf(LOOK.drop_from, 1.0, k * k)
	w.modulate.a = minf(k * 3.0, 1.0) * (1.0 - off * off)
	w.position += Vector2(-46.0, 64.0) * off * off
	w.rotation_degrees = w.tilt_deg - 24.0 * off * off


## The place of the point `up` metres over the Core's middle, `right` metres to the side as we see it, on this screen.
func _px(up: float, right := 0.0) -> Vector2:
	var across := world.camera.right()
	var p := GenomeCore.SITE + Vector2(across.x, across.z).normalized() * right
	return world.pixel(p, up) * size / world.camera.viewport


## The four corners of power `i`'s length on the screen, from the upper left round.
func _length(i: int) -> PackedVector2Array:
	var l := world.core.length_of(i)
	var half := world.core.look.wide * LOOK.length_wide
	return PackedVector2Array([_px(l.y, -half), _px(l.y, half), _px(l.x, half), _px(l.x, -half)])


## Our pencil over the dead length `i`, drawn as far as `k`.
func _strike(i: int, k: float) -> void:
	if k <= 0.0:
		return
	var c := _length(i)
	if c[0].distance_to(c[1]) < LOOK.strike_least:
		return
	var strokes: Array[PackedVector2Array] = [PackedVector2Array([c[3], c[1]]), PackedVector2Array([c[0], c[2]])]
	pencil.stroke("length%d" % i, strokes, GreasePencilMark.Ink.PLAN, k, 0.0, false, i + 1, true)
