class_name CampaignPage
extends VBoxContainer
## The choices of a new campaign beside the building it is about: the city's seed. It only gathers them; whoever shows it starts the campaign.

## {seed}
signal start_pressed(plan: Dictionary)
signal back_pressed

const START_PX := 40.0
const START_TILT := -3.0
## So many cities are one step apart here.
const SEEDS := 99

var city_seed: ChoiceRow
var start: VerbSticker


## `at`: the seed it opens on.
func _init(at: int = 1) -> void:
	name = "CampaignPage"
	add_theme_constant_override(&"separation", UiTheme.SP_M)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var win := CrtWindow.new("WHICH CITY")
	win.name = "Choices"
	add_child(win)
	var seeds: Array[Dictionary] = []
	for i in SEEDS:
		seeds.append({"name": str(i + 1), "tip": "The seed builds the campaign's city and runs: the same seed gives the same campaign. Share it with a friend to play the same city."})
	city_seed = _row(win, "Seed", "City seed", seeds, clampi(at, 1, SEEDS) - 1)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.add_theme_constant_override(&"separation", UiTheme.SP_L)
	add_child(foot)
	start = VerbSticker.new("START", VerbSticker.Fill.PINK, START_PX, START_TILT)
	start.pre_translated = true
	start.name = "Start"
	start.tooltip_text = UiTip.fold("Start a new campaign with this city seed.")
	start.pressed.connect(func() -> void: start_pressed.emit(plan()))
	foot.add_child(start)
	foot.add_child(_line("Back", "Back", back_pressed, "Back to the main menu."))


## What is chosen now.
func plan() -> Dictionary:
	return {"seed": city_seed.index + 1}


func _row(win: CrtWindow, id: String, head: String, options: Array[Dictionary], at: int) -> ChoiceRow:
	var r := ChoiceRow.new(head, options, at)
	r.name = id
	win.body.add_child(r)
	return r


func _line(id: String, words: String, on: Signal, tip: String) -> Button:
	var b := Button.new()
	b.name = id
	b.text = words.to_upper()
	b.theme_type_variation = &"MenuItem"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = UiTip.fold(tip)
	b.pressed.connect(func() -> void: on.emit())
	return b
