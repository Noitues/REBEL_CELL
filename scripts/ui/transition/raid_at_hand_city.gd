class_name RaidAtHandCity
extends Control
## A raid comes to hand on the real city view: F1, and F7 straight from a run (docs/storyboards/transitions). It holds the CityView under it, turns what
## RaidAtHandView asks for into camera, light, marks and Heat, and gives it back at the end: the player can buy and look, only no place can be taken; line,
## crosshair, order and TO THE POSTS stay over it (`CityViewModel.raid.told`). It changes no state: `ready_to_go` and `to_the_posts` say upward where the
## player is.

## All stands and waits for the player.
signal ready_to_go
## The player goes: F2.
signal to_the_posts

var city: CityView
var hand := RaidAtHandView.new()
var _quiet: CityQuiet
var _model: CityViewModel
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
	hand.ready_to_go.connect(_stands)
	hand.to_the_posts.connect(func() -> void: to_the_posts.emit())


## The raid: from `start` (metres) to the places `targets` (district numbers, in their order), each by its way in `ways` (metres, may be empty); `order`:
## their paper, without its stamp. `model`: the campaign as it is now, the run before it counted;
## its `raid` is written here.
func set_raid(model: CityViewModel, start: Vector2, targets: Array[int], ways: Array[PackedVector2Array], order: RaidPaper) -> void:
	_model = model
	_start = start
	_targets = targets
	var list: Array[Dictionary] = []
	for i in targets.size():
		list.append({"at": Vector2(model.sites[targets[i]]["at"]), "name": model.sites[targets[i]]["name"], "way": ways[i] if i < ways.size() else PackedVector2Array()})
	var way := ways.back() as PackedVector2Array if ways.size() == targets.size() else PackedVector2Array([start, Vector2(model.sites[targets.back()]["at"])])
	model.raid = {"to": targets.back(), "way": way, "told": true}
	if targets.size() > 1:
		model.raid["all"] = range(targets.size()).map(func(i: int) -> Dictionary: return {"to": targets[i], "way": ways[i] if i < ways.size() else PackedVector2Array()})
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
	_line = _model.last_line() if hand.said else _model.next_line(int(heat))
	_rest = city.stage.rest(CityQuiet.facts(_model))  # the whole city, before they are in the picture
	_room = city.stage.rest(_model)
	_near = CityQuiet.near(city.stage, city.stage.at(won), hand.LOOK.near_px, hand.LOOK.near_wide) if won != CityViewModel.NOWHERE else _rest
	hand.mark_at = Vector2(city.line.x_of(_line), city.look.heat_bar.get_center().y)


## All stands: the city is its own again under line and order.
func _stands() -> void:
	if _quiet != null:
		_quiet.let_go(_model)
		_quiet = null
		hand.redraw()
	ready_to_go.emit()


## The city stands still once more, for whoever moves it on from here (F2). `let_go` ends it.
func hold_city() -> void:
	if _quiet == null:
		_quiet = CityQuiet.new(city)


## The strings follow the photos.
func tie() -> void:
	if _quiet != null:
		_quiet.tie()


## The raid is off the picture, the city shows `model`.
func let_go(model: CityViewModel) -> void:
	hand.hide()
	if _quiet != null:
		_quiet.let_go(model)
		_quiet = null
	else:
		city.show_model(model)
		city.end_motion()


func _show(state: Dictionary) -> void:
	if _quiet == null:
		return
	if hand.said:  # it is dark, its Heat is counted and all of it is in the picture
		state.merge({"dark": 1.0, "heat": 1.0, "room": 1.0}, true)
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

