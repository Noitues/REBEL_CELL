class_name CampaignPage
extends VBoxContainer
## The choices of a new campaign beside the building it is about: target, ICE, home, first runner, the city's seed. It only gathers them;
## whoever shows it starts the campaign.

## {seed, corporation, ice, home, runner}
signal start_pressed(plan: Dictionary)
## The page with everything on it: what is still locked, today's run, share codes.
signal all_pressed
signal back_pressed

const START_PX := 40.0
const START_TILT := -3.0
## So many cities are one step apart here; the page with everything takes any number.
const SEEDS := 99

var target: ChoiceRow
var ice: ChoiceRow
var home: ChoiceRow
var runner: ChoiceRow
var city_seed: ChoiceRow
var start: VerbSticker
var _corps: Array[CorporationData] = []
var _homes: Array[HomeServerVariantData] = []
var _runners: Array[ClassData] = []


func _init() -> void:
	name = "CampaignPage"
	add_theme_constant_override(&"separation", UiTheme.SP_M)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_corps = RunManager.available_corporations()
	_homes = RunManager.available_home_variants()
	_runners = RunManager.available_classes()
	var win := CrtWindow.new("WHO, FROM WHERE, WITH WHOM")
	win.name = "Choices"
	add_child(win)
	target = _row(win, "Target", "Target", _named(_corps, "display_name", ""), _place_of(_corps, RunManager.DEFAULT_CORPORATION))
	ice = _row(win, "Ice", "ICE", _levels(), 0)
	home = _row(win, "Home", "Home", _named(_homes, "display_name", "description"), _place_of(_homes, RunManager.DEFAULT_HOME))
	runner = _row(win, "Runner", "Crew", _named(_runners, "display_name", "description"), _place_of(_runners, RunManager.DEFAULT_CLASS))
	var seeds: Array[Dictionary] = []
	for i in SEEDS:
		seeds.append({"name": str(i + 1), "tip": "The seed builds the campaign's city and runs: the same seed gives the same campaign. Share it with a friend to play the same city."})
	city_seed = _row(win, "Seed", "City seed", seeds, 0)
	target.changed.connect(func(_i: int) -> void: ice.fill(_levels(), ice.index))
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.add_theme_constant_override(&"separation", UiTheme.SP_L)
	add_child(foot)
	start = VerbSticker.new("START", VerbSticker.Fill.PINK, START_PX, START_TILT, "start")
	start.pre_translated = true
	start.outlined = false
	start.name = "Start"
	start.tooltip_text = UiTip.fold("Start a new campaign with this plan: the target, ICE, home server, crew and city seed.")
	start.pressed.connect(func() -> void: start_pressed.emit(plan()))
	foot.add_child(start)
	foot.add_child(_line("All", "More choices", all_pressed, "Locked targets, today's run and share codes."))
	foot.add_child(_line("Back", "Back", back_pressed, "Back to the main menu."))


## What is chosen now.
func plan() -> Dictionary:
	return {
		"seed": city_seed.index + 1,
		"corporation": _corps[target.index].id if not _corps.is_empty() else RunManager.DEFAULT_CORPORATION,
		"ice": ice.index,
		"home": _homes[home.index].id if not _homes.is_empty() else RunManager.DEFAULT_HOME,
		"runner": _runners[runner.index].id if not _runners.is_empty() else RunManager.DEFAULT_CLASS,
	}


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


## The levels that are open against the chosen target.
func _levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var id := _corps[target.index].id if target != null and not _corps.is_empty() else RunManager.DEFAULT_CORPORATION
	for i in RunManager.ice_cap(id) + 1:
		var rules := PackedStringArray()
		for l in RunManager.config().ice_ladder:
			if l != null and l.level <= i and l.level > 0 and l.description != "":
				rules.append(TextDb.t(l, "description"))
		out.append({"name": str(i), "tip": "ICE 0: the baseline rules." if i == 0 else "\n".join(rules)})
	return out


static func _named(list: Array, title: String, tip: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Resource in list:
		out.append({"name": TextDb.t(r, title), "tip": TextDb.t(r, tip) if tip != "" else ""})
	return out


static func _place_of(list: Array, id: StringName) -> int:
	for i in list.size():
		if list[i].get("id") == id:
			return i
	return 0
