class_name RaidAtHandCity
extends Control
## A raid comes to hand on the real city view: F1, and F7 straight from a run (docs/storyboards/transitions). It holds the CityView under it, turns what
## RaidAtHandView asks for into camera, light, marks and Heat, and leaves it standing at the end, with TO THE POSTS over it. It changes no state: `ready_to_go`
## and `to_the_posts` say upward where the player is. Whoever takes the city back calls `let_go`; F2 does not, the raid follows.

## All stands and waits for the player.
signal ready_to_go
## The player goes: F2.
signal to_the_posts

## Room (px) their start and a target's name need over and under them.
const START_ROOM := 24.0
const NAME_ROOM := 60.0

var city: CityView
var hand := RaidAtHandView.new()
var _quiet: CityQuiet
var _model: CityViewModel
var _facts: CityViewModel
var _start := Vector2.ZERO
var _targets: Array[int] = []
var _won: Array[int] = []
var _heat := 0.0
var _line := 0
var _rest := Vector3.ZERO
var _room := Vector3.ZERO
var _near := Vector3.ZERO


func _init(p_city: CityView) -> void:
	city = p_city
	name = "RaidAtHandCity"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hand)
	hand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.pixel = func(p: Vector2) -> Vector2: return city.stage.pixel(p)
	hand.moved.connect(_show)
	hand.ready_to_go.connect(func() -> void: ready_to_go.emit())
	hand.to_the_posts.connect(func() -> void: to_the_posts.emit())


## The raid: from `start` (metres) to the places `targets` (district numbers, in their order), each by its way in `ways` (metres, may be empty); `order`:
## their paper, without its stamp. `model`: the campaign as it is now, the run before it counted.
func set_raid(model: CityViewModel, start: Vector2, targets: Array[int], ways: Array[PackedVector2Array], order: RaidPaper) -> void:
	_model = model
	_start = start
	_targets = targets
	_facts = CityQuiet.facts(model)
	var list: Array[Dictionary] = []
	for i in targets.size():
		list.append({"at": Vector2(model.sites[targets[i]]["at"]), "name": model.sites[targets[i]]["name"], "way": ways[i] if i < ways.size() else PackedVector2Array()})
	hand.set_raid(start, list, order)


## Plays it from what the city shows. `first`: the campaign's first raid; `heat`: before what brought them; `won`: what a run has just won (F7; else NOWHERE).
func play(first: bool, heat: float, won: int = CityViewModel.NOWHERE) -> void:
	prepare(heat, won)
	hand.play(first, won != CityViewModel.NOWHERE)


## All but the clock: `hand.set_plan` and `hand.show_at` then show any second of it.
func prepare(heat: float, won: int = CityViewModel.NOWHERE) -> void:
	_quiet = CityQuiet.new(city)
	city.marks.model = _model
	city.stage.set_places(_model)
	city.hand.deal(_model)  # who made the run stands at what they won
	city.hand.arrange()
	city.moves.finish()
	_heat = heat
	_won.assign([won] if won != CityViewModel.NOWHERE else [])
	_line = _model.next_line(int(heat))
	_rest = city.stage.rest(_model)
	_room = _with_them(_rest)
	_near = CityQuiet.near(city.stage, city.stage.at(won), hand.LOOK.near_px, hand.LOOK.near_wide) if won != CityViewModel.NOWHERE else _rest
	hand.mark_at = Vector2(city.line.x_of(_line), city.look.heat_bar.get_center().y)


## The strings follow the photos, for whoever moves them on from here (F2).
func tie() -> void:
	if _quiet != null:
		_quiet.tie()


## The city is its own again and shows `model`.
func let_go(model: CityViewModel) -> void:
	hand.hide()
	if _quiet != null:
		_quiet.let_go(model)
		_quiet = null


## `pose` drawn out until their start and the names under the targets are in the picture too.
func _with_them(pose: Vector3) -> Vector3:
	var stage := city.stage
	var room := city.look.room
	for i in 3:  # the names keep their px when the picture grows
		stage.stand(pose)
		var pts := PackedVector2Array([stage.pixel(_start) + Vector2(0, START_ROOM), stage.pixel(stage.at(CityViewModel.THEIRS)) - Vector2(0, city.look.tower_room)])
		for id in _targets:
			pts.append(stage.pixel(stage.at(id)) + Vector2(0, NAME_ROOM))
		for id in _facts.in_sight():
			pts.append(stage.pixel(stage.at(id)))
		var box := PencilShapes.bounds(pts)
		pose = stage._on(box.get_center(), pose.z * maxf(1.0, maxf(box.size.x / room.size.x, box.size.y / room.size.y)), room.get_center())
	return pose


func _show(state: Dictionary) -> void:
	if _quiet == null:
		return
	var from := CityViewGround.between(_rest, _near, smoothstep(0.0, 1.0, state["near"]))
	city.stage.stand(CityViewGround.between(from, _room, smoothstep(0.0, 1.0, state["room"])))
	var dark: float = state["dark"]
	city.stage.set_hush(city.look.raid_dark * dark)
	city.stage.keep(_targets.back())
	var lit: Dictionary[int, float] = {}
	for id in _won:
		lit[id] = state["won"]
	var before := _won if float(state["won"]) <= 0.0 else ([] as Array[int])
	var facts := CityQuiet.facts(_model, before)
	if dark <= 0.0 and _won.is_empty():  # after a run the next lamps wait until the raid is over
		facts.free = city.model.free
	_quiet.light(facts, lit)
	_quiet.mark(facts, _model.health)
	_quiet.warm(roundf(lerpf(_heat, _model.heat, state["heat"])), _line, float(state["heat"]) >= 1.0)
	city.hand.arrange()
	_quiet.tie()

