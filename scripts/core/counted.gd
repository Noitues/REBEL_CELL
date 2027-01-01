class_name Counted
extends RefCounted
## A number with its word: "1 run", "3 runs", "1 RUN". Every counted word of the game's texts comes from here.


## `n` and what it counts. `many` is asked for where the plural is not `one` with an s: "way on", "ways on".
static func of(n: int, one: String, many: String = "") -> String:
	return "%d %s" % [n, word(n, one, many)]


## The word alone, where the number stands apart from it.
static func word(n: int, one: String, many: String = "") -> String:
	if absi(n) == 1:
		return one
	if many != "":
		return many
	return one + ("S" if one == one.to_upper() else "s")
