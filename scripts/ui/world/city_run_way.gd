class_name CityRunWay
extends Node
## City view and street as one place (B3 and E1): joins a `CityView` that runs on the `World` to the street of the run it starts. Its signs, photos and
## cards go as the eye comes down and are there again when it is up. It never changes the campaign: who starts a run and what it brought is told from outside.

## The camera stands in the street before the run's first houses.
signal arrived
## The camera is up again and the street is gone; the city view is awake.
signal returned

var view: CityView
var world: World
## The seed a site's street is drawn with: `func(site: int) -> int`.
var seed_of: Callable
## What the run has where, and which of the streets that share the place it takes: `func(site: int) -> Dictionary` ({"kinds", "stretch"}), as `World.prepare_street`
## wants them. Not set: a street without rooms, the first.
var run_of := Callable()
var site := CityViewModel.NOWHERE
var _down := false
var _up := false
var _back: WorldPose


func _init(p_view: CityView, p_world: World, p_seed_of: Callable) -> void:
	name = "CityRunWay"
	view = p_view
	world = p_world
	seed_of = p_seed_of
	view.site_picked.connect(_picked)


func _picked(id: int) -> void:
	if id != CityViewModel.NOWHERE and not _down:  # it is built while the player chooses who goes
		_prepare(id)


## Down from the city view as it stands into the street of `p_site`, to `to` (none: before the run's first rooms; the run's page may have its own stand).
func down(p_site: int, to: WorldPose = null) -> void:
	site = p_site
	_down = true
	WorldPanels.here(self, &"moving")
	_back = world.shown()
	_prepare(site)
	view.hold(true)
	world.descend(to if to != null else world.first_pose()).ended.connect(func(_skipped: bool) -> void:
		_fade()
		WorldPanels.here(self, &"run")  # until the street's own view says so itself
		arrived.emit(), CONNECT_ONE_SHOT)


func _prepare(id: int) -> void:
	var run: Dictionary = run_of.call(id) if run_of.is_valid() else {}
	world.prepare_street(id, seed_of.call(id), run.get("kinds", {}), run.get("stretch", 0))


## Up again from where the camera stands, to `to` (none: the stand it left the city from), in `seconds` (none: as the World has it).
func up(to: WorldPose = null, seconds: float = 0.0) -> void:
	_up = true
	WorldPanels.here(self, &"moving")
	world.ascend(to if to != null else _back, seconds).ended.connect(_over, CONNECT_ONE_SHOT)


## The street is somebody else's from now on, who brings the camera up again by themselves: the view is whole and awake, and may be put to sleep.
func hand_over() -> void:
	_down = false
	view.modulate.a = 1.0
	view.goal_share = -1.0
	view.visible = true
	view.hold(false)


func _over(_skipped: bool) -> void:
	_down = false
	_up = false
	world.drop_street()
	_fade()
	view.hold(false)
	WorldPanels.left(self)
	returned.emit()


func _process(_delta: float) -> void:
	if _down:
		_fade()


## The view's own drawing follows from how wide the picture is, like all the rest.
func _fade() -> void:
	view.modulate.a = 1.0 - World.falls(world.shown().wide / _back.wide, world.numbers.screen_out) if _down else 1.0
	view.visible = view.modulate.a > 0.0
	view.lamp_share = view.modulate.a
	view.goal_share = 1.0 - World.falls(world.shown().wide / _back.wide, view.look.goal_out) if _down else -1.0
	if view.visible and _down:  # what hangs on places goes with the camera
		view.hand.arrange()
		view.marks.queue_redraw()
