class_name RaidBPartners
extends RefCounted
## What a piece in hand would combine with, for the marks on the board: facts about the pieces, whatever they will catch.
## `corners` and `streets`, the nearest first, and the `combos` (RaidBComboData.id) they stand for.

## Combos a JAM no longer makes once it is a REVOLVING DOOR: it holds nobody and shuts nothing.
const _NOT_BY_DOOR: Array[String] = ["CRUSH", "STAMPEDE", "BOOMERANG"]

var corners: PackedInt32Array = []
var streets: PackedInt32Array = []
var combos: PackedStringArray = []


## For a piece of that kind (a kind of trap, BOX a container, WALL a roadblock) held at corner `near`: the `most` nearest. Only combos that have a name for the player.
static func of(s: RaidBState, piece: String, near: int, most: int) -> RaidBPartners:
	var found: Dictionary[String, Array] = {}
	for c in s.rules.combos:
		if c.hint == "" or _is_over(s, c.id, piece):
			continue
		for p: String in c.with if c.by.has(piece) else c.by if c.with.has(piece) else [] as Array[String]:
			if _is_over(s, c.id, p):
				continue
			for spot in _places(s, p):
				if not found.has(spot):
					found[spot] = []
				found[spot].append(c.id)
	var spots := found.keys()
	var from := s.map.spots[near]
	var far: Dictionary[String, float] = {}
	for spot: String in spots:
		far[spot] = from.distance_to(_middle(s, spot))
	spots.sort_custom(func(a: String, b: String) -> bool: return far[a] < far[b] or far[a] == far[b] and a < b)
	var out := RaidBPartners.new()
	for spot: String in spots.slice(0, most):
		var i := int(spot.substr(1))
		if spot[0] == "n":
			out.corners.append(i)
		else:
			out.streets.append(i)
	for c in s.rules.combos:
		if spots.slice(0, most).any(func(spot: String) -> bool: return found[spot].has(c.id)):
			out.combos.append(c.id)
	return out


static func _is_over(s: RaidBState, combo: String, piece: String) -> bool:
	return piece == "JAM" and s.has_upgrade("DOOR") and _NOT_BY_DOOR.has(combo)


static func _middle(s: RaidBState, spot: String) -> Vector2:
	var i := int(spot.substr(1))
	return s.map.spots[i] if spot[0] == "n" else s.map.middle(i)


## Where such a piece stands or lies now: "n" and a corner, or "e" and a street.
static func _places(s: RaidBState, piece: String) -> PackedStringArray:
	var m := s.map
	match piece:
		"DOOR":
			return _traps(s, "JAM") if s.has_upgrade("DOOR") else PackedStringArray()
		"FOAM":
			return _traps(s, piece) + _zones(s.foams)
		"DARK":
			return _traps(s, piece) + _zones(s.dark)
		"FIRE":
			return _traps(s, piece) + _zones(s.fires)
		"JAM":
			return _traps(s, piece) + _zones(s.jams)
		"ORDERS":
			return _traps(s, piece)
		"BOX":
			return _spans(s, RaidBoardCity.Kind.OVERPASS) + _marked("e", s.shut)
		"BRIDGE":
			return _spans(s, RaidBoardCity.Kind.BRIDGE)
		"WALL":
			return _marked("e", Array(s.blocks).filter(func(e: int) -> bool: return not m.steel[e]))
		"STALL":
			return _marked("e", Array(s.thrown).filter(func(e: int) -> bool: return s.blocks.has(e)))
		"GRID":
			return _marked("n", m.jam)
		"ONEWAY":
			return _marked("e", range(m.ends.size()).filter(func(e: int) -> bool: return m.one[e] >= 0))
		"RUBBLE":
			return _marked("n", _rubble(m))
	return PackedStringArray()


static func _traps(s: RaidBState, kind: String) -> PackedStringArray:
	return _marked("n", s.traps.filter(func(t: RaidBTrap) -> bool: return t.kind == kind).map(func(t: RaidBTrap) -> int: return t.corner))


static func _zones(list: Array[RaidBZone]) -> PackedStringArray:
	return _marked("n", list.map(func(z: RaidBZone) -> int: return z.corner))


static func _spans(s: RaidBState, kind: RaidBoardCity.Kind) -> PackedStringArray:
	var out := PackedStringArray()
	for i in s.map.spans.size():
		if s.map.kinds[s.map.spans[i]] == kind and not RaidBTargets.is_spent(s, i):
			out.append("e%d" % s.map.spans[i])
	return out


static func _rubble(m: RaidBMap) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in m.zone.size():
		if n != m.exit and range(m.first[n], m.first[n + 1]).any(func(i: int) -> bool: return m.slow[m.by[i]] == 1):
			out.append(n)
	return out


static func _marked(mark: String, list: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	for i: int in list:
		out.append(mark + str(i))
	return out
