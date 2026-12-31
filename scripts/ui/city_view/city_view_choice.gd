class_name CityViewChoice
extends RefCounted
## What the player has chosen so far: a place, somebody to send, in either order; and whether the hand holds people or goods.
## No clock and no picture: the view shows what stands here, at once or on its way.

const NOBODY := -1

var site := CityViewModel.NOWHERE
var person := NOBODY
var market := false


## Takes place `id` of `m`. False when it cannot be taken or already is.
func pick(m: CityViewModel, id: int) -> bool:
	if not m.can_take(id) or id == site:
		return false
	site = id
	if person != NOBODY and m.too_far(person, id) != "":
		person = NOBODY
	return true


## Sends (or, without a place, takes up) person `i` of `m`. False when they are not free or already chosen.
func send(m: CityViewModel, i: int) -> bool:
	if i == person or not i in m.at_hand() or (site != CityViewModel.NOWHERE and m.too_far(i, site) != ""):
		return false
	person = i
	return true


## One step back: first the person, then the place. False when there was nothing to take back.
func undo() -> bool:
	if person != NOBODY:
		person = NOBODY
	elif site != CityViewModel.NOWHERE:
		site = CityViewModel.NOWHERE
	else:
		return false
	return true


## Both are chosen: the run can start.
func ready() -> bool:
	return site != CityViewModel.NOWHERE and person != NOBODY


## Keeps what is still possible in `m`.
func fit(m: CityViewModel) -> void:
	if not m.can_take(site):
		site = CityViewModel.NOWHERE
	if not person in m.at_hand() or (site != CityViewModel.NOWHERE and m.too_far(person, site) != ""):
		person = NOBODY


## The place `step` further on in `m`'s order, from the one chosen.
func next_site(m: CityViewModel, step: int) -> int:
	var all := m.places()
	if all.is_empty():
		return CityViewModel.NOWHERE
	var i := all.find(site)
	return all[posmod(i + step, all.size())] if i >= 0 else all[0 if step > 0 else -1]
