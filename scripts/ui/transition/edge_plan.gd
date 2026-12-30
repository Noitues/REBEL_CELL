class_name EdgePlan
extends RefCounted
## What one edge between two screens looks like (docs/storyboards/SHARED.md 2). Made by the screen that leaves, played by `Fx.cross`.

## HAZE: the city's night haze. STILL: a picture of the leaving screen under thin haze. PAPER: a sheet comes up over the screen.
## COLLAPSE: the jack's own. NONE: no cover, only what is carried flies.
enum Cover { HAZE, STILL, PAPER, COLLAPSE, NONE }

const MOST := 2

## The edge's name (`A4`). Its times are the motion entries `edge_<id>_out` and `edge_<id>_in`, or `edge_out` and `edge_in`.
var id: StringName
var cover := Cover.HAZE
## The side the cover comes from and goes back to: Vector2.DOWN, UP, LEFT or RIGHT.
var from_side := Vector2.DOWN
## What crosses with the eye. Usually one, never more than MOST.
var carry: Array[EdgeCarry] = []
## True: once the new screen shows, a press only ends the edge and does nothing else (for edges of 2 s and more).
var keep_press := false
## The line in terminal type while the new screen builds (translated). Empty: none.
var says := ""
## True: the line stands there from the first still frame (a load known to be long); false: only after `EdgeLook.says_after`.
var says_at_once := false
## True: the line stands there from the press on, while the cover still closes.
var says_on_the_way := false
## STILL: what is hidden while the picture is taken (the leaving screen's panels).
var without: Array[CanvasItem] = []
## PAPER: `func() -> Control`, the sheet, laid out for the whole screen.
var sheet := Callable()
## COLLAPSE: the jack's link and words (`Fx.jack_in_link`); `outward`: the way back (`Fx.jack_out_link`).
var link := {}
var outward := false
var destination := ""
var note := ""
var tier := 0
## NONE: who answers `edge_landing` and the rest, when it is not the current scene (a room inside a scene).
var host: Object = null


func _init(p_id: StringName, p_cover := Cover.HAZE, p_carry: Array[EdgeCarry] = []) -> void:
	id = p_id
	cover = p_cover
	carry = p_carry
	if carry.size() > MOST:
		push_warning("EdgePlan %s: carries %d things, at most %d" % [id, carry.size(), MOST])
		carry.resize(MOST)
