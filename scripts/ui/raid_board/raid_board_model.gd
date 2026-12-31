class_name RaidBoardModel
extends RefCounted
## What the slow-burn raid board draws: one raid's ground (its corners, streets, sites, crew) and its frames, one per
## thing that happened. The contract between the raid's rules and its look: today the browser build's rules fill it
## (`tools/raid_board_lab/export_fixtures.js`), later the GDScript core fills the same fields. No rules in here.
## A unit that ran on to the site while the last evidence burned says by which corners in `way_in`. A unit that was sent back (`back` > 0) says by which corners in `way_back`; the other fields are always there.
## Endings: the `result` of a finished raid also holds `hq` {before, cost, back, after}, `lost_upgrade` (id or ""),
## `places` [{name, taken, burned, fell_step}], `holds` (the HQ was a target and stands) and `people` [{who, gone}]
## (gone: taken; false: stayed behind); `keep` and `built` hold `piece` (JAM, FOAM, ORDERS, FIRE, DARK, YARD, BLOCK,
## GATE, BRIDGE).
## Frames with something to say also hold `thrown` [{unit, combo, corner, came, street}] (BACKFIRE, WIPEOUT), `along`
## [{by, us}], `boat` {took, round}, `by` [{act, who | site, names}] (again, moved, boat, stall, container) and
## `stalls` (MARKET); a recording of one moment names its frame in `event`.
## Frames also hold `groups_known` (the groups the player knows of); `targets` hold `id` (the district's number in the
## campaign's world, the HQ 0).

enum Zone { CORP, DMZ, YOURS }

var data: Dictionary = {}
var city: RaidBoardCity
## The words of the raid (empty when it was read without).
var book := RaidBoardBook.new()
var frames: Array = []
## Corners of the raid's streets (metres) and whose ground each is on.
var corners: PackedVector2Array = []
var zones: PackedInt32Array = []
## Ground the city's own houses leave free: the lots of the raid's sites (RaidBoardLot.free), where their house is built.
var lots: Array[PackedVector2Array] = []
## Raid street index for the two corners it joins (Vector2i, smaller first).
var _street_of: Dictionary = {}


## The raid in JSON file `path` on `p_city` (null when it is missing or not a raid).
static func read(path: String, p_city: RaidBoardCity, p_book: RaidBoardBook = null) -> RaidBoardModel:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if p_city == null or not d is Dictionary or not (d as Dictionary).has("frames"):
		return null
	return of(d, p_city, p_book)


## The raid `d`: its ground, with its frames so far in `frames`; a live raid adds to those as it goes on.
static func of(d: Dictionary, p_city: RaidBoardCity, p_book: RaidBoardBook = null) -> RaidBoardModel:
	var m := RaidBoardModel.new()
	m.city = p_city
	if p_book != null:
		m.book = p_book
	m.data = d
	m.frames = d["frames"]
	for i in m.frames.size():  # the rules know at once whether one more play may be kept; the recording tells it with its next frame
		if m.frames[i]["phase"] == "kept":
			m.frames[i]["more"] = i + 1 < m.frames.size() and m.frames[i + 1]["phase"] == "keep"
	for c: Array in d["corners"]:
		m.corners.append(Vector2(float(c[0]), float(c[1])))
		m.zones.append(int(c[2]))
	for i in (d["streets"] as Array).size():
		var s: Dictionary = d["streets"][i]
		m._street_of[_key(int(s["a"]), int(s["b"]))] = i
	return m


static func _key(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


## Whose ground city block `i` is.
func block_zone(i: int) -> Zone:
	return (int(data["blocks"][i]) if i < (data["blocks"] as Array).size() else 0) as Zone  # the shore's blocks (WorldCityLayerData) are nobody's


## The course of raid street `i` in metres, from its corner a to its corner b.
func course(i: int) -> PackedVector2Array:
	return city.courses[int(data["streets"][i]["city"])]


## The street between corners `a` and `b`, -1 when none joins them.
func street_between(a: int, b: int) -> int:
	return int(_street_of.get(_key(a, b), -1))


## The way through the corners `way`, along the streets' real course.
func path(way: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(1, way.size()):
		var a := int(way[k - 1])
		var b := int(way[k])
		var i := int(_street_of.get(_key(a, b), -1))
		var line := course(i) if i >= 0 else PackedVector2Array([corners[a], corners[b]])
		if i >= 0 and int(data["streets"][i]["a"]) != a:
			line = line.duplicate()
			line.reverse()
		out.append_array(line if out.is_empty() else line.slice(1))
	return out


## The way unit `now` took since frame `before` had it at `was`: through the corner it came by when no street joins them.
func walked(was: Dictionary, now: Dictionary) -> PackedVector2Array:
	var a := int(was.get("corner", -1))
	var b := int(now["corner"])
	if a >= 0 and now.has("way_in"):
		return path([a] + (now["way_in"] as Array))
	if a < 0 or b < 0 or a == b:
		return PackedVector2Array()
	if _street_of.has(_key(a, b)):
		return path([a, b])
	var via := int(now["came"])
	return path([a, via, b]) if via >= 0 and _street_of.has(_key(a, via)) and _street_of.has(_key(via, b)) else PackedVector2Array()


## Which targets are lost in frame `f`: those that fell, and at the end of a raid that found something the last one.
func lost(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in (f["fell"] as Array).size():
		if int(f["fell"][i]) > 0:
			out.append(i)
	var result: Dictionary = f["result"]
	if not result.is_empty() and not result["clean"] and not result.get("holds", false):  # an HQ that stands is not lost
		out.append((data["targets"] as Array).size() - 1)
	return out


## Who is posted at site `i` of the raid's `sites` in frame `f` ("" = nobody).
static func who_at(f: Dictionary, i: int) -> String:
	for q: Array in f["posts"]:
		if int(q[1]) == i:
			return q[0]
	return ""


## The corners of the sites they still come for when frame `f` is in the last turn; none before it, nor once it is over.
func last_stand(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if int(f["round"]) < (data["joins"] as Array).size() or not f["phase"] in ["plan", "run"]:
		return out
	var gone := lost(f)
	for i in (data["targets"] as Array).size():
		if not gone.has(i):
			out.append(int(data["targets"][i]["corner"]))
	return out


## The place (metres) of the target `i`.
func target_at(i: int) -> Vector2:
	return corners[int(data["targets"][i]["corner"])]


## The middle of raid street `i` and the direction it runs there.
func middle(i: int) -> Array[Vector2]:
	var line := course(i)
	var half := PencilShapes.length_of(line) * 0.5
	for k in range(1, line.size()):
		var d := line[k - 1].distance_to(line[k])
		if half <= d and d > 0.0:
			return [line[k - 1].lerp(line[k], half / d), (line[k] - line[k - 1]) / d]
		half -= d
	return [line[0], Vector2.RIGHT]


## The band the evidence `left` falls in: 0 (most is left) to 5 (all burned).
func band(left: int) -> int:
	if left <= 0:
		return 5
	var b := 0
	for most: float in data["bands"]:
		if left <= int(most):
			b += 1
	return b
