class_name PassageTimelineDemo
extends Control
## Motion-lab demo of a room passage (`RoomPassage`, storyboard group "rooms"): its keyframes in `StreetRouteConfigData.passages`
## as one strip at their real times, a playhead crossing them once. The real thing runs over the street view (played whole by
## tools/transition_lab/rooms_lab.tscn); this shows the table a tuned time changes. Lab only.

const ROW_H := 34.0
const LEFT := 24.0
const TOP := 120.0
const FONT := 16
## The keys of a passage that are not keyframes.
const NOT_TIMES: Array[String] = ["motion", "still_level", "ring"]

var _rows: Array[Dictionary] = []
var _total := 0.0
var _t := 0.0


## The passage whose motion entry is `motion`.
func _init(motion: StringName) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var passages := StreetRouteConfigData.shipped().passages
	if motion == &"room_won":
		# The won room's table is in shares of its length.
		_total = Motion.seconds(motion)
		var won: Dictionary = passages["common"]["won"]
		for key: String in ["light", "door"]:
			_rows.append({"beat": key, "start": float(won[key][0]) * _total, "end": float(won[key][1]) * _total})
		return
	for id: String in passages:
		var plan: Dictionary = passages[id]
		if StringName(plan.get("motion", "")) != motion or not RoomPassage.plays(id):
			continue
		_total = Motion.seconds(motion)
		var k := _total / maxf(Motion.entry(motion).duration, 0.001)
		for key: String in plan:
			if key in NOT_TIMES:
				continue
			var at: Array = plan[key] if plan[key] is Array else [plan[key], plan[key]]
			_rows.append({"beat": key, "start": float(at[0]) * k, "end": float(at[1]) * k})


## The strip's length (s).
func length() -> float:
	return _total


func _process(delta: float) -> void:
	_t = minf(_t + delta, _total)
	queue_redraw()


func _draw() -> void:
	var f := Palette.mono()
	var k := (size.x - LEFT * 2.0) / maxf(_total, 0.001)
	var y := TOP
	for r in _rows:
		var a := float(r["start"])
		var b := float(r["end"])
		draw_rect(Rect2(LEFT + a * k, y, maxf((b - a) * k - 2.0, 2.0), ROW_H - 6.0), Palette.CELL_ACID if _t >= a and _t < b else Palette.NET_CYAN)
		draw_string(f, Vector2(LEFT, y + ROW_H - 12.0), "%s  %.2f - %.2f s" % [String(r["beat"]).to_upper(), a, b], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, Palette.TEXT_HI)
		y += ROW_H
	draw_line(Vector2(LEFT + _t * k, TOP - 20.0), Vector2(LEFT + _t * k, y + 8.0), Palette.TEXT_HI, 2.0)
