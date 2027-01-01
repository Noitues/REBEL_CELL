class_name RaidBoardCity
extends RefCounted
## The generated city a slow-burn raid plays in, read-only: corners, streets with their real course, blocks (what
## streets enclose), building footprints and the river, in metres (x east, y south). One file for every raid.

enum Kind { STREET, AVENUE, ALLEY, BRIDGE, OVERPASS, TUNNEL }

var corners: PackedVector2Array = []
## Per street: its course as points, from its first corner to its second.
var courses: Array[PackedVector2Array] = []
var kinds: PackedInt32Array = []
var ends: Array[Vector2i] = []
var blocks: Array[PackedVector2Array] = []
var footprints: Array[PackedVector2Array] = []
var heights: PackedFloat32Array = []
var river: PackedVector2Array = []
var decks: Array[PackedVector2Array] = []


## The city in JSON file `path` (null when it is missing or not a city).
static func read(path: String) -> RaidBoardCity:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not d is Dictionary or not (d as Dictionary).has("buildings"):
		return null
	var c := RaidBoardCity.new()
	c.corners = points(d["nodes"])
	for e: Array in d["streets"]:
		var line := PackedVector2Array([c.corners[int(e[0])]])
		line.append_array(points(e, 3))
		line.append(c.corners[int(e[1])])
		c.courses.append(line)
		c.ends.append(Vector2i(int(e[0]), int(e[1])))
		c.kinds.append(int(e[2]))
	for b: Array in d["blocks"]:
		c.blocks.append(points(b))
	for b: Array in d["buildings"]:
		c.heights.append(float(b[0]))
		c.footprints.append(points(b, 1))
	c.river = points(d["river"])
	for l: Array in d["decks"]:
		c.decks.append(points(l))
	return c


## A flat list x, y, x, y ... from index `from` as points.
static func points(flat: Array, from: int = 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(from, flat.size() - 1, 2):
		out.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return out
