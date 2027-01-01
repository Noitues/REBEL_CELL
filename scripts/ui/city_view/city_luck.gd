class_name CityLuck
extends RefCounted
## The city's dice for everything that is only looked at.


## A number from 0 to 1 that is always the same for `n`.
static func of(n: int) -> float:
	var v := sin(n * 12.9898) * 43758.5453
	return v - floorf(v)
