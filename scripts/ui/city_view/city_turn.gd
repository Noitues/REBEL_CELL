class_name CityTurn
extends RefCounted
## What a run hands to the city when it is over: where it was, who made it and how it went, the campaign before it and after it. The rules fill it in; the
## city works out from the two models what there is to tell (`CityNews`). Read-only once made.

## The run's place and person (its place in the crew); lost: they did not come back. NOWHERE: no run, only news.
var site := CityViewModel.NOWHERE
var runner := 0
var lost := false
## They lost the fight and the safety net caught them: home alive, with nothing won.
var caught := false
var before: CityViewModel
var after: CityViewModel


static func of(p_site: int, p_runner: int, p_lost: bool, p_before: CityViewModel, p_after: CityViewModel, p_caught: bool = false) -> CityTurn:
	var out := CityTurn.new()
	out.site = p_site
	out.runner = p_runner
	out.lost = p_lost
	out.caught = p_caught
	out.before = p_before
	out.after = p_after
	return out


## The run took its place.
func won() -> bool:
	return site != CityViewModel.NOWHERE and not lost and not caught


## The news of it, in order, with their times.
func news(look: CityNewsLookData) -> Array[CityNewsItem]:
	return CityNews.between(before.shown(), after.shown(), look)


## The boss's power this run took (its length of the Core), -1: none.
func power_taken() -> int:
	for i in before.powers.size():
		if before.powers[i] and not after.powers[i]:
			return i
	return -1


## More waits to be chosen at our HQ than before.
func brings_choice() -> bool:
	return after.choices > before.choices
