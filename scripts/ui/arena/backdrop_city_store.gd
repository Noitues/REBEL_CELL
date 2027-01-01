class_name BackdropCityStore
extends Node
## Keeps a run's one close-up city (`CombatBackdrop`'s own `CityView3D`) between the pages that show it: the fights, the loot, the event.
## A backdrop with a `store` borrows the city instead of building one, so the place of a fight is there with its first frame. One
## borrower at a time; while nobody visible holds it, it is not drawn (its chunks still build). View only.

## The city, a child of this node (null = none built yet).
var city: CityView3D = null
var _holder: CombatBackdrop = null


## The kept city for `to` (null when there is none: `to` builds one and `keep`s it). Its last borrower lets go of it.
func lend(to: CombatBackdrop) -> CityView3D:
	if _holder != null and is_instance_valid(_holder) and _holder != to:
		_holder.let_go_of_city()
	_holder = to
	return city


## `built`, a new city of `by`, is kept here from now on.
func keep(built: CityView3D, by: CombatBackdrop) -> void:
	if city != null and city != built:
		city.queue_free()
	city = built
	_holder = by


## Frees the kept city (another place needs another model).
func drop() -> void:
	if city != null and is_instance_valid(city):
		city.queue_free()
	city = null


func _process(_delta: float) -> void:
	if city != null and is_instance_valid(city):
		city.covered = _holder == null or not is_instance_valid(_holder) or not _holder.is_visible_in_tree()
