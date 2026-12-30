class_name AnswerNews
extends Control
## Lab: the marks only the city's answers have, over the city view's own: a choice that waits (at a photo, at our HQ), a power
## their boss has lost, the Heat line at the moment it is crossed, a level's number.

const WAITS := 13.0
## The bars of light on their tower, as `CityViewMarks` draws them: one for each power their boss has.
const POWERS := 5

var stage: CityViewStage
var state: Dictionary = {}


func _init(p_stage: CityViewStage) -> void:
	stage = p_stage
	name = "News"


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	var foot := stage.pixel(stage.at(CityViewMarks.THEIRS))
	var k := 1.0 if state.get("open", false) else 0.8
	for i in int(state.get("powers_lost", 0)):  # from the top down; the last one may be going right now
		var a := foot + Vector2(-12.0 - i, -58.0 + i * 12.0) * k
		var b := foot + Vector2(0.0, -58.0 + i * 12.0) * k
		var going: bool = state.get("power_goes", false) and i == int(state["powers_lost"]) - 1
		draw_line(a, b, Palette.TEXT_HI if going else Color("#1b0b12"), 5.0 if going else 4.0)
		if going:
			for j in 5:  # it bursts into the bits it was made of
				draw_string(Palette.display(), b + Vector2(5.0 + j * 7.0, 4.0 + (j % 3) * 8.0 - j * 3.0), str(j % 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.PENCIL_THREAT)
	for spot: Array in state.get("waits", []):  # [site, px beside it]
		_waits(stage.pixel(stage.at(int(spot[0]))) + (spot[1] as Vector2), float(spot[2]) if spot.size() > 2 else 1.0)
	if state.has("level_at"):
		var l: Array = state["level_at"]
		var at := stage.pixel(stage.at(int(l[0]))) + (l[1] as Vector2)
		draw_circle(at, WAITS, Palette.VINYL_EXTRUDE, true, -1.0, true)
		draw_string(Palette.display(), at + Vector2(-13, 7), str(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, Palette.CELL_ACID)
	if state.has("crossed"):
		var x := CityViewHud.BAR.position.x + CityViewHud.BAR.size.x * float(state["crossed"]) / 100.0
		var y := CityViewHud.BAR
		draw_line(Vector2(x, y.position.y - 12), Vector2(x, y.end.y + 12), Palette.VINYL_EXTRUDE, 12.0)
		draw_line(Vector2(x, y.position.y - 10), Vector2(x, y.end.y + 10), Palette.PENCIL_THREAT, 7.0)
		RaidBoardGlyphs.unit(self, "TROOPER", Vector2(x, y.end.y + 26), 15.0, Palette.PENCIL_THREAT)
		var words := "RAID"
		draw_string_outline(Palette.display(), Vector2(x + 26, y.end.y + 36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Palette.VINYL_EXTRUDE)
		draw_string(Palette.display(), Vector2(x + 26, y.end.y + 36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Palette.PENCIL_THREAT)


## Something is to be chosen here: two chevrons in our lime, the same sign wherever it stands.
func _waits(at: Vector2, k: float) -> void:
	draw_circle(at, (WAITS + 2.5) * k, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, WAITS * k, Palette.VINYL_EXTRUDE, true, -1.0, true)
	for y: float in [-2.5, 4.5]:
		draw_polyline(PackedVector2Array([at + Vector2(-6, y + 2) * k, at + Vector2(0, y - 4) * k, at + Vector2(6, y + 2) * k]), Palette.CELL_ACID, 3.4 * k, true)
