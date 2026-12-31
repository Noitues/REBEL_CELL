class_name HqFacts
extends RefCounted
## What the sequences round their HQ are told of the campaign; the view reads it and never writes it.
##   boss     what the boss is called; five are possible, the campaign says which
##   powers   the boss's five, from the lowest length of the Core up: {name, out, by (name), class_id, id, place, seen (its strike was shown before)};
##            `by` and `class_id` are empty when nobody knows who won the site
##   crew     everybody who was ever in it, in the order they came: {name, class_id, id, lost}
##   fallen   who fell at their HQ in earlier tries, in that order: the same keys
##   tries    how often we were up there before; somebody can come back from it, so it can be more than have fallen
##   ours     the districts that are ours, by id
##   who      the one who goes in, or who has beaten the boss: the same keys

var corp_name := ""
var boss := ""
var powers: Array[Dictionary] = []
var crew: Array[Dictionary] = []
var fallen: Array[Dictionary] = []
var tries := 0
var ours: Array[int] = []
var who: Dictionary = {}


## Which powers still burn.
func burning() -> Array[bool]:
	var out: Array[bool] = []
	for p in powers:
		out.append(not p.get("out", false))
	return out


## The districts that are not ours.
func theirs() -> Array[int]:
	return everywhere().filter(func(id: int) -> bool: return not id in ours)


## Every number a district can have.
static func everywhere() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(CityViewGround.MOST))
	return out


## The crew as the last picture shows it: in the order they came, the winner last.
func row() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in crew:
		if c.get("name", "") != who.get("name", ""):
			out.append(c)
	out.append(who)
	return out
