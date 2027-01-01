class_name ReasonSlip
extends Control
## Why something does not go, on the paper strip a locked sticker wears, where no sticker stands: one reason for a whole page, said once.

var why := ""


func _init(p_why: String) -> void:
	name = "ReasonSlip"
	why = p_why
	size = KitState.reason_rect(Rect2(), why).size
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	KitState.draw_reason(self, Rect2(size.x * 0.5, KitState.REASON_TUCK, 0.0, 0.0), why)
