class_name CityQuiet
extends RefCounted
## The city view while an edge plays on it (F1, F6, F7): it is held, somebody else moves the camera, the light and the marks. What it takes to show a
## CityViewModel in between two that the rules gave, without starting anything of the view's own. Shared by RaidAtHandCity and RaidOver.

## px the Heat line goes up to be out of sight.
const LIFT := 80.0

var city: CityView


## Takes `p_city` in hand: it stands still from now on.
func _init(p_city: CityView) -> void:
	city = p_city
	city.end_motion()
	city.hold(true)
	city.news = true


## The view is its own again and shows `model`, at its end.
func let_go(model: CityViewModel) -> void:
	city.news = false
	city.show_model(model)
	city.end_motion()
	city.hold(false)


## `model` without what is not to be seen yet: nothing can be taken; the places `without` are not ours, `gone` or not.
static func facts(model: CityViewModel, without: Array[int] = [], gone: Array[int] = []) -> CityViewModel:
	var m := CityViewModel.new()
	m.sites = model.sites
	m.ours = model.ours.filter(func(id: int) -> bool: return not id in without)
	m.gone = gone
	m.near = model.near
	m.crew = model.crew
	m.goods = model.goods
	m.heat = model.heat
	m.lines = model.lines
	m.money = model.money
	m.health = model.health
	m.open = model.open
	m.powers = model.powers
	return m


## The stand (as CityViewGround has it) that is `wide` metres across and has the city point `at` (metres) on px `px`.
static func near(ground: CityViewGround, at: Vector2, px: Vector2, wide: float) -> Vector3:
	ground.stand(Vector3(at.x, at.y, wide))
	var off := (ground.camera.target - ground.camera.unproject(px)) / ground.look.metre
	return Vector3(at.x + off.x, at.y + off.z, wide)


## The light of the ground as `model` has it, and of `lit` (district -> 0 to 1) as fronts that have run so far. Lamps only where a place can be taken.
func light(model: CityViewModel, lit: Dictionary[int, float] = {}) -> void:
	var ground := {}
	for id: int in model.sites:
		var part: float = lit.get(id, 1.0 if id in model.ours else 0.0)
		ground[id] = Vector4(1.0 if part > 0.0 else 0.0, 1.0 if model.free.has(id) else 0.0, 1.0 if city.moves.at("wake%d" % id) <= 0.0 else 0.0, 0.0)
		city.stage.set_front(id, city.stage.at(id), part)
	city.stage.set_ground(ground)
	city.stage.set_spots(model.places().map(func(id: int) -> Vector4: return Vector4(city.stage.at(id).x, city.stage.at(id).y, city.look.lamp_reach, city.look.lamp_rest)))


## Draws the marks of `model` where the camera stands now.
func mark(model: CityViewModel, health: int) -> void:
	city.marks.model = model
	city.marks.picked = CityViewModel.NOWHERE
	city.marks.hit = CityViewModel.NOWHERE
	city.marks.health = health
	city.marks.queue_redraw()


## The strings between the photos on the map and the places they hold, where both are now.
func tie() -> void:
	city.marks.posts.clear()
	for i in city.hand.photos.size():
		var p := city.hand.photos[i]
		var site := int(city.hand.model.crew[i].get("site", CityViewModel.NOWHERE))
		if site != CityViewModel.NOWHERE and p.visible and p.posted:
			city.marks.posts[site] = p.area().get_center()


## The Heat line at `heat`, with the raid's sign at `next` (`due`: that raid is at hand), lifted out of the picture by `gone` (0 to 1).
func warm(heat: float, next: int, due: bool = false, gone: float = 0.0) -> void:
	city.line.heat = heat
	city.line.add = 0
	city.line.next = next
	city.line.due = due
	city.line.position.y = -LIFT * gone
	city.line.visible = gone < 1.0
	city.line.queue_redraw()
