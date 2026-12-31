class_name RunnerPhoto
extends Control
## A runner's photo at the end of a run or a campaign (storyboards D3, D4, H5): the city's own photo (`CityHandPhoto`) at whatever size
## this control is given, so nothing changes when the city takes it over. A lost runner's goes dim and is crossed out. View only.

## How much darker the picture's field is on the back.
const BACK_DARK := 0.14

var caption := ""
var class_id: StringName = &""
## How far the loss is written on it: 0 = whole, 1 = dim and crossed.
var crossed := 0.0:
	set(v):
		crossed = clampf(v, 0.0, 1.0)
		_card.person["lost"] = crossed > 0.0
		_card.written = crossed
		_card.queue_redraw()
## Turned over, 0 (we see the face) .. 1 (we see its back); half way it stands on its edge.
var turned := 0.0:
	set(v):
		turned = clampf(v, 0.0, 1.0)
		_card.visible = turned < 0.5
		queue_redraw()
var _card: CityHandPhoto = null


## `who`: `class_id`, `name`, as the run knows them.
func _init(who: Dictionary) -> void:
	caption = String(who.get("name", ""))
	class_id = StringName(who.get("class_id", &""))
	_card = CityHandPhoto.new({"cls": class_id if class_id != &"" else CityHandPhoto.FACES.keys()[0], "sign": caption.to_upper()},
		load(CityViewLookData.CONFIG_PATH) as CityViewLookData)
	_card.pivot_offset = Vector2.ZERO
	add_child(_card)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)


## The city's photo at its full size (px).
func card_size() -> Vector2:
	return _card.size


## The back of the paper: blank, its picture's field a little darker.
func _draw() -> void:
	if _card.visible:
		return
	var by := size / _card.size
	draw_rect(Rect2(Vector2(3, 5) * by, size), _card.look.card_shade)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER_ALT)
	draw_rect(Rect2(Vector2(6, 6) * by, size - Vector2(12, 32) * by), Palette.NOTE_PAPER.darkened(BACK_DARK))


func _fit() -> void:
	_card.scale = size / _card.size
