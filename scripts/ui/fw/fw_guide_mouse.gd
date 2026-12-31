class_name FwGuideMouse
extends Control
## The guided fight's lesson without a word: a mouse drawn in grease pencil at a card, its right button lit, and a stroke that touches it. The
## screen says where it stands; it is gone for good once the player has pressed the right button there.

## The mouse (frame px), where its middle is from the card's, and from there where its stroke begins and ends: on the card. It stands to the card's
## right, clear of the needle that is over the hand.
const BODY := Vector2(62.0, 86.0)
const BESIDE := Vector2(76.0, -136.0)
const STROKE_FROM := Vector2(-20.0, 48.0)
const STROKE_TO := Vector2(-46.0, 92.0)
## The barbs at its end (px, and how far they stand off), and how much of a box the body is (1: an ellipse, 0: a box).
const BARB := 16.0
const BARB_TURN := 0.6
const ROUND := 0.72
## Where its buttons end, from its top; the points of its outline; how far the hand shakes (px).
const BUTTONS := 0.42
const STEPS := 44
const SHAKE := 0.9
## The line under the buttons ends so far inside the rim (px).
const INSIDE := 5.0
const LIT := 0.92

## Over which point it teaches (the card's middle, frame px); INF: nowhere.
var card := Vector2.INF
var _known := false


func _init() -> void:
	name = "Mouse"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Stands over the card whose middle is `at` (Vector2.INF: over none).
func teach(at: Vector2) -> void:
	card = at if not _known else Vector2.INF
	visible = card.is_finite()
	if not visible:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var mid := card + BESIDE
	var top := mid - BODY * 0.5
	var line := top.y + BODY.y * BUTTONS
	var lit := PackedVector2Array([Vector2(mid.x, line), Vector2(mid.x, top.y)])
	var rim := _outline(mid)
	for p in rim:
		if p.x > mid.x and p.y < line:
			lit.append(p)
	lit.append(Vector2(mid.x + BODY.x * 0.5, line))
	var fill := Polygon2D.new()
	fill.polygon = lit
	fill.color = Color(Color(String(FwWheelSvg.glyphs()["WV"]["you"])), LIT)
	add_child(fill)
	_pen(rim, true)
	_pen(PackedVector2Array([Vector2(mid.x - BODY.x * 0.5 + INSIDE, line), Vector2(mid.x, line + SHAKE), Vector2(mid.x + BODY.x * 0.5 - INSIDE, line)]))
	_pen(PackedVector2Array([Vector2(mid.x, top.y), Vector2(mid.x + SHAKE, line)]))
	var end := mid + STROKE_TO
	var back := (STROKE_FROM - STROKE_TO).normalized() * BARB
	_pen(PackedVector2Array([mid + STROKE_FROM, mid + (STROKE_FROM + STROKE_TO) * 0.5 + Vector2(SHAKE * 2.0, SHAKE), end]))
	_pen(PackedVector2Array([end + back.rotated(BARB_TURN), end, end + back.rotated(-BARB_TURN)]))


## Whether point `p` of the frame is on the card it teaches at.
func is_at(p: Vector2) -> bool:
	return visible and Rect2(card - Vector2.ONE * FwHandCard.CARD_PX * 0.5, Vector2.ONE * FwHandCard.CARD_PX).has_point(p)


## The player knows it now.
func done() -> void:
	_known = true
	teach(Vector2.INF)


func _outline(mid: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in STEPS:
		var a := TAU * i / STEPS - PI * 0.5
		var c := Vector2(cos(a), sin(a))
		out.append(mid + Vector2(signf(c.x) * pow(absf(c.x), ROUND), signf(c.y) * pow(absf(c.y), ROUND)) * BODY * 0.5 + Vector2(sin(i * 2.3), cos(i * 1.7)) * SHAKE)
	return out


func _pen(points: PackedVector2Array, closed: bool = false) -> void:
	var d: Dictionary = FwNf44.data("fight_guide")["arrow"]["shaft"]
	var l := Line2D.new()
	l.texture_mode = Line2D.LINE_TEXTURE_TILE
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.texture = FwNf44.tex("fight_guide", String(d["file"]))
	l.width = float(d["size"][1]) * FwNf44.K
	l.closed = closed
	l.points = points
	add_child(l)
