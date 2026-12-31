class_name CampaignPage
extends Control
## A new campaign: the cell's file on the Genome Core lies open before the tower itself, and START is on it. Whoever has played before also finds the
## file's number on its tab, the city's seed, and can take another. It only gathers; whoever shows it starts the campaign.

## {seed}
signal start_pressed(plan: Dictionary)
signal back_pressed

const START_PX := 74.0
const START_TILT := -5.0
## So many cities are one step apart here.
const SEEDS := 99
## Where the file lies (its corner, px at 1280 x 720, from the page's lower left) and how it is turned.
const FILE_AT := Vector2(-104.0, -536.0)
const FILE_TILT := -4.0
## The bend of the tower that is ringed in the photo (share of the page): where the title's camera has it once it stands before the Core.
const BEND := Vector2(0.695, 0.39)
## The middle of START, from the page's lower left.
const START_AT := Vector2(500.0, -78.0)
## BACK, and the seed on the tab (the file's px).
const BACK_AT := Vector2(76.0, 514.0)
const SEED_AT := Vector2(258.0, -40.0)
const SEED_PX := 24
const SEED_WIDE := 44.0
const ARROW_WIDE := 26.0
## The empty folder comes from down left within so many seconds, the photo is laid on it, then the pencil draws. (With the photo in it the dark and
## the light would run over the same spots again and again: over the limit for flashes.)
const FROM := Vector2(-420.0, 520.0)
const COMES := 0.3
const LAYS := 0.12
const DRAWS := 0.45
const ALL := COMES + LAYS + DRAWS
## START: the stamp falls within so many seconds, and the file goes down out of the picture until that second.
const STAMPS := 0.12
const GOES := 0.55
const DOWN := Vector2(-60.0, 760.0)

var city_seed: ChoiceRow
var start: VerbSticker
var file := CampaignFile.new()
var _t := ALL
var _gone := -1.0  # seconds since START; under 0: not pressed


## `at`: the seed it opens on. `first`: nobody has played here yet; a number would tell them nothing.
func _init(at: int = 1, first: bool = false) -> void:
	name = "CampaignPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(file)
	file.rotation_degrees = FILE_TILT
	var seeds: Array[Dictionary] = []
	for i in SEEDS:
		seeds.append({"name": str(i + 1)})
	city_seed = ChoiceRow.new("", seeds, clampi(at, 1, SEEDS) - 1)
	city_seed.name = "Seed"
	city_seed.position = SEED_AT
	city_seed.fit(SEED_PX, SEED_WIDE, ARROW_WIDE)
	city_seed.visible = not first
	file.add_child(city_seed)
	start = VerbSticker.new("START", VerbSticker.Fill.PINK, START_PX, START_TILT)
	start.pre_translated = true
	start.name = "Start"
	start.pressed.connect(func() -> void: start_pressed.emit(plan()))
	add_child(start)
	var back := TitlePaper.line("BACK")
	back.name = "Back"
	back.pressed.connect(back_pressed.emit)
	back.position = BACK_AT
	file.add_child(back)
	resized.connect(_aim)
	resized.connect(_lay)


func _ready() -> void:
	set_process(false)
	_aim()
	_lay()


## What is chosen now.
func plan() -> Dictionary:
	return {"seed": city_seed.index + 1}


## The file comes in and is drawn on; START can be pressed at once. Without motion it lies there.
func enter() -> void:
	if not Motion.animating():
		return
	_t = 0.0
	_lay()
	set_process(true)
	MotionSkip.register_passive(self)


## START was pressed: ACTIVE is stamped on the file, and it goes down while the camera leaves. Nothing on the page can be pressed any more.
func leave() -> void:
	propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	_t = ALL
	_gone = 0.0
	for c in get_children():
		if c != file and c is CanvasItem:
			(c as CanvasItem).hide()
	set_process(true)
	MotionSkip.register_passive(self)
	if not Motion.animating():
		complete_motion()


func _process(delta: float) -> void:
	if _gone >= 0.0:
		_gone = minf(_gone + delta, GOES)
	_t = minf(_t + delta, ALL)
	_lay()
	set_process(motion_running())


## MotionSkip: it is still on its way, in or out.
func motion_running() -> bool:
	return _t < ALL or _gone >= 0.0 and _gone < GOES


## MotionSkip: it lies there, or it is gone.
func complete_motion() -> void:
	_t = ALL
	_gone = GOES if _gone >= 0.0 else _gone
	_lay()


## The stroke ends on the tower however wide the window is.
func _aim() -> void:
	file.aim = Transform2D(deg_to_rad(FILE_TILT), Vector2(0.0, size.y) + FILE_AT).affine_inverse() * (size * BEND)


func _lay() -> void:
	var foot := Vector2(0.0, size.y)
	var left := 1.0 - minf(1.0, _t / COMES)
	var down := clampf((_gone - STAMPS) / (GOES - STAMPS), 0.0, 1.0)
	file.position = foot + FILE_AT + FROM * left * left * left + DOWN * down * down
	file.stamped = clampf(_gone / STAMPS, 0.0, 1.0)
	visible = _gone < GOES
	file.laid = clampf((_t - COMES) / LAYS, 0.0, 1.0)
	file.drawn = clampf((_t - COMES - LAYS) / DRAWS, 0.0, 1.0)
	start.size = start.get_combined_minimum_size()
	start.position = foot + START_AT - start.size * 0.5
