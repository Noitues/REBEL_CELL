class_name TalentWheelHit
extends Control
## PTT2b: one hit area of the talent wheel: a Control over the whole wheel that only answers inside its polygon (a segment, the core, a
## tray sticker), so the mouse and the right-click look-up (ArchiveLookup) find the sticker under it. A view piece: no state.

const TRAY := 1000

var poly: PackedVector2Array = PackedVector2Array()
## The wheel cell this area is (TalentWheel's), or TRAY + the tray slot.
var cell: int = 0


func _has_point(point: Vector2) -> bool:
	return poly.size() >= 3 and Geometry2D.is_point_in_polygon(point, poly)
