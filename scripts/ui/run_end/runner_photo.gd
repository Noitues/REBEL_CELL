class_name RunnerPhoto
extends Control
## A runner's photo at the end of a run or a campaign (storyboards D3, D4, H5): the city's own photo (`CityHandPhoto`) at whatever size
## this control is given, so nothing changes when the city takes it over. A lost runner's goes dim and is crossed out. View only.

var caption := ""
var class_id: StringName = &""
## How far the loss is written on it: 0 = whole, 1 = dim and crossed.
var crossed := 0.0:
	set(v):
		crossed = clampf(v, 0.0, 1.0)
		_card.person["lost"] = crossed > 0.0
		_card.written = crossed
		_card.queue_redraw()
var _card: CityHandPhoto = null


## `who`: `class_id`, `name`, as the run knows them.
func _init(who: Dictionary) -> void:
	caption = String(who.get("name", ""))
	class_id = StringName(who.get("class_id", &""))
	var trade: Variant = CityHandPhoto.FACES.find_key(class_id)
	_card = CityHandPhoto.new({"cls": trade if trade != null else CityHandPhoto.FACES.keys()[0], "sign": caption.to_upper()},
		load(CityViewLookData.CONFIG_PATH) as CityViewLookData)
	_card.pivot_offset = Vector2.ZERO
	add_child(_card)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)


## The city's photo at its full size (px).
func card_size() -> Vector2:
	return _card.size


func _fit() -> void:
	_card.scale = size / _card.size
