class_name StickerPeel
extends Control
## Reward A2: the pick, peeled off the page into the deck pocket (concept: the picked sticker peeling, its tether the
## yellow marker arrow into the pocket's mouth, 13 + 1 = 14). Two beats, both Motion entries named by the look:
## 1. peel (`peel_motion`): the sticker lifts (scale and a small turn) as its corner comes up;
## 2. fly (`fly_motion`): it travels the tether's curve into the pocket's mouth, shrinking as it goes in; the pocket
##    swells (`DeckPocket.pulse`) and `landed` is emitted.
## The tether is the pick's path from the sticker to the mouth, drawn from the moment the pick is made and kept while
## the page shows. CO2 batch 3 (house rules 1 and 6: one wax pencil for paths, no pointing arrows): it is a wax pencil
## path (PencilSet, the selection loop's PLAN ink), with no arrowhead, not the felt-tip marker arrow. Under reduce effects (Motion not live) the sticker lands at once.
## Place this control over the page (full rect, mouse ignored); `start(sticker, pocket)` runs it. View only: it moves
## the sticker's look, never game state (the choice is already the session's).

signal landed

const LIFT_SCALE := 1.06
const LIFT_TURN := -0.05
const LAND_SCALE := 0.25
## The tether's wax: the selection loop's ink (SelectionLoop), one fixed seed (the path is the same each time it shows).
const TETHER_INK := GreasePencilMark.Ink.PLAN
const TETHER_SEED := 7

var look: NotebookLook = NotebookLook.shared()
var sticker: Control = null
var pocket: DeckPocket = null
## 0 at rest, 1 fully lifted (peel beat).
var lift: float = 0.0:
	set(v):
		lift = v
		_pose()
## 0 lifted on the page, 1 in the pocket (fly beat).
var travel: float = 0.0:
	set(v):
		travel = v
		_pose()
var _from: Vector2 = Vector2.ZERO
var _rest_scale: Vector2 = Vector2.ONE
var _rest_rot: float = 0.0
var _beat: Tween = null
var _done: bool = true
var _lift_only: bool = false


func _init() -> void:
	name = "StickerPeel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register_passive(self)  # ANIM-R6 D7: the pick lands with any press that ends a motion


## Draws the tether from `p_sticker` to `p_pocket` (no motion yet).
func tether(p_sticker: Control, p_pocket: DeckPocket) -> void:
	sticker = p_sticker
	pocket = p_pocket
	queue_redraw()


## The pick made, the page still open (SC5b `pick_selected`): the peel beat only. The sticker's corner comes up and it
## stays lifted on the page, tethered to the pocket (a press settles it lifted; nothing lands).
func lift_beat(p_sticker: Control, p_pocket: DeckPocket) -> void:
	_hold(p_sticker, p_pocket)
	lift = 0.0
	_lift_only = true
	_done = false
	_beat = Motion.run(look.peel_motion, self, ^"lift", 1.0)
	if _beat == null:
		_done = true


## The pick already made when the page is (re)built: tethered and lifted at once, no motion.
func show_lifted(p_sticker: Control, p_pocket: DeckPocket) -> void:
	_hold(p_sticker, p_pocket)
	lift = 1.0


func _hold(p_sticker: Control, p_pocket: DeckPocket) -> void:
	if p_sticker == sticker:
		pocket = p_pocket
		return  # already held: its rest pose is read
	tether(p_sticker, p_pocket)
	_rest_scale = sticker.scale
	_rest_rot = sticker.rotation
	sticker.pivot_offset = sticker.size * 0.5


## SC5e's flight takes the sticker: back to its rest pose (the flight redoes the lift), the tether no longer drawn.
func release() -> void:
	if _beat != null and _beat.is_valid():
		_beat.kill()
	_beat = null
	_done = true
	if is_instance_valid(sticker):
		sticker.scale = _rest_scale
		sticker.rotation = _rest_rot
	sticker = null
	queue_redraw()


## Peels `p_sticker` and flies it into `p_pocket` along the tether.
func start(p_sticker: Control, p_pocket: DeckPocket) -> void:
	tether(p_sticker, p_pocket)
	_from = sticker.global_position
	_rest_scale = sticker.scale
	_rest_rot = sticker.rotation
	sticker.pivot_offset = sticker.size * 0.5
	_done = false
	_lift_only = false
	if not Motion.live(look.peel_motion):
		_land()
		return
	_beat = Motion.run(look.peel_motion, self, ^"lift", 1.0)
	if _beat != null:
		await _beat.finished
	if _done or not is_instance_valid(sticker):
		return
	_beat = Motion.run(look.fly_motion, self, ^"travel", 1.0)
	if _beat != null:
		await _beat.finished
	if not _done:
		_land()


## MotionSkip (ANIM-R6 D7, a short motion: `register_passive`): the peel or the fly runs.
func motion_running() -> bool:
	return not _done and _beat != null and _beat.is_valid() and _beat.is_running()


## MotionSkip: the pick in the pocket.
func complete_motion() -> void:
	if _done or sticker == null:
		return
	Motion.settle(self, ^"lift")
	_beat = null
	if _lift_only:
		_done = true
		return
	Motion.settle(self, ^"travel")
	_land()


func _land() -> void:
	_done = true
	if is_instance_valid(sticker):
		sticker.visible = false
	if is_instance_valid(pocket):
		pocket.pulse()
	landed.emit()


## The tether's ends (this control's local px): the sticker's top (its centre once it flies) and the pocket's mouth.
func _ends() -> Array[Vector2]:
	var inv: Transform2D = get_global_transform().affine_inverse()
	var g: Rect2 = sticker.get_global_rect()
	var a: Vector2 = inv * (Vector2(g.get_center().x, g.position.y) if travel <= 0.0 else _from + sticker.size * 0.5)
	var b: Vector2 = inv * pocket.mouth()
	return [a, b]


func _pose() -> void:
	if not is_instance_valid(sticker) or not is_instance_valid(pocket):
		return
	sticker.scale = _rest_scale * lerpf(1.0, LIFT_SCALE, lift) * lerpf(1.0, LAND_SCALE, travel)
	sticker.rotation = _rest_rot + LIFT_TURN * lift * (1.0 - travel)
	if travel > 0.0:
		var e: Array[Vector2] = _ends()
		var mid: Vector2 = e[0].lerp(e[1], 0.5) + (e[1] - e[0]).orthogonal() * look.tether_bend
		var p: Vector2 = e[0].lerp(mid, travel).lerp(mid.lerp(e[1], travel), travel)
		sticker.global_position = get_global_transform() * p - sticker.size * 0.5
	queue_redraw()


func _draw() -> void:
	PencilSet.show_on(self, tether_strokes(), TETHER_INK, TETHER_SEED)


## The tether's wax strokes (this control's local px): one path along the flight's curve; none when nothing is tethered
## or the sticker is in the pocket.
func tether_strokes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not is_instance_valid(sticker) or not is_instance_valid(pocket) or travel >= 1.0:
		return out
	var e: Array[Vector2] = _ends()
	var mid: Vector2 = e[0].lerp(e[1], 0.5) + (e[1] - e[0]).orthogonal() * look.tether_bend
	out.append(PencilShapes.bezier(e[0], mid, e[1]))
	return out
