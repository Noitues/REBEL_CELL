class_name TakenPiece
extends RefCounted
## The one thing the player took from a run's report (its chip, note or photo): it comes off the sheet while the papers go, goes round under our mark on the house, stops beside the runner's photo
## and slips behind it, so that it goes home with them. It is told how far it is and changes nothing else.

var piece: Control = null
var _stage: RunEndStage = null
var _look: RunEndLookData = null
var _from := Vector2.ZERO
var _tucked := false


## `p_piece` leaves the sheet for `over`, which lies over sheet and photo.
func _init(p_piece: Control, over: Control, p_stage: RunEndStage, p_look: RunEndLookData) -> void:
	piece = p_piece
	_stage = p_stage
	_look = p_look
	var box := box_of(piece)
	_from = piece.get_global_transform() * box.get_center()
	piece.reparent(over)
	piece.pivot_offset = box.get_center()
	piece.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_stand(_from, 1.0)


## `k` (0 .. 1) of the way from the sheet to its stop beside the photo at rest.
func fly(k: float) -> void:
	if is_instance_valid(piece):
		var e := smoothstep(0.0, 1.0, k)
		var to := _beside()
		_stand(Vector2(lerpf(_from.x, to.x, e), lerpf(_from.y, to.y, smoothstep(0.0, _look.piece_down, k))), lerpf(1.0, _look.piece_scale, e) + _look.piece_lift * sin(k * PI))


## `k` (0 .. 1) of the way behind the photo; there it is gone.
func tuck(k: float) -> void:
	if not is_instance_valid(piece):
		return
	if not _tucked:
		_tucked = true
		piece.reparent(_stage)
		_stage.move_child(piece, _stage.photo.get_index())
	_stand(_beside().lerp(_stage.photo_rest().get_center(), k * k), lerpf(_look.piece_scale, _look.piece_small, k))
	if k >= 1.0:
		piece.queue_free()


## Beside the photo, on the side that has more room, and lower than our mark: that is what the player has just done, nothing lies over it.
func _beside() -> Vector2:
	var rest := _stage.photo_rest()
	var side := -1.0 if rest.get_center().x > _stage.size.x * 0.5 else 1.0
	var at := rest.get_center() + Vector2(side * rest.size.x * _look.piece_beside, 0.0)
	var mark := _stage.mark_box()
	if mark.has_area():
		at.y = maxf(at.y, mark.end.y + box_of(piece).size.y * _look.piece_scale * 0.5)
	return at


func _stand(at: Vector2, k: float) -> void:
	piece.scale = Vector2.ONE * k
	piece.position += (piece.get_parent() as Control).get_global_transform().affine_inverse() * at - piece.get_transform() * piece.pivot_offset


## All that is seen of `of`, in its own space: a chip's note hangs out of it.
static func box_of(of: Control) -> Rect2:
	var out := Rect2(Vector2.ZERO, of.size)
	for c in of.get_children():
		var part := c as Control
		if part != null and part.visible:
			out = out.merge(part.get_transform() * box_of(part))
	return out
