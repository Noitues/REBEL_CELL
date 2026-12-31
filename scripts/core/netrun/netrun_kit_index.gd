class_name NetrunKitIndex
extends RefCounted
## Netrun E13 (KIT_SPEC "Procgen compatibility"; coordinator: the kit lane's ids are canonical, never hard-coded): THE one
## lookup table NetrunKitCompose picks pieces through, built from the kit's own fields: kind, zone, room_kind, part, family and
## the flat tags ("key=value": material, type, age range, pg8a_kind / form, role, width, lit, view, node_types ...). A
## renamed or added piece needs no code change; a query names fields, never ids. Pure and read-only (the kit is content);
## every list comes back in piece id order, so a seeded draw over it (`choose`) is reproducible.

var kit: NetrunKitDef = null
var _all: Array[NetrunKitPiece] = []
var _tags: Dictionary = {}  # piece_id -> {key: PackedStringArray of values}

## Query keys that are piece fields, not tags. "age" (a float) matches a piece whose age range holds it; "stem" matches
## a family that begins with it; every other key is a tag (a value "" also matches a piece without the tag).
const FIELD_KEYS: Array[String] = ["kind", "zone", "room_kind", "part", "family", "stem", "age"]


func _init(p_kit: NetrunKitDef) -> void:
	kit = p_kit
	if kit == null:
		return
	_all = kit.pieces.duplicate()
	_all.sort_custom(func(a: NetrunKitPiece, b: NetrunKitPiece) -> bool: return a.piece_id < b.piece_id)
	for p in _all:
		var t: Dictionary = {}
		for kv in p.tags:
			var i: int = kv.find("=")
			var k: String = kv if i < 0 else kv.substr(0, i)
			var v: String = "" if i < 0 else kv.substr(i + 1)
			if not t.has(k):
				t[k] = PackedStringArray()
			var vs: PackedStringArray = t[k]
			vs.append(v)
			t[k] = vs  # a packed array is a value: store the grown copy
		_tags[p.piece_id] = t


## The values of tag `key` on `p` (empty: none).
func tag_values(p: NetrunKitPiece, key: String) -> PackedStringArray:
	return ((_tags.get(p.piece_id, {}) as Dictionary).get(key, PackedStringArray())) as PackedStringArray


## The first value of tag `key` on `p` ("" none).
func tag(p: NetrunKitPiece, key: String) -> String:
	var v: PackedStringArray = tag_values(p, key)
	return v[0] if not v.is_empty() else ""


## Whether `p`'s age range ("lo,hi"; none: every age) holds `age`.
func age_ok(p: NetrunKitPiece, age: float) -> bool:
	var v: String = tag(p, "age")
	if v == "":
		return true
	var a: PackedStringArray = v.split(",")
	return a.size() == 2 and age >= float(a[0]) and age <= float(a[1])


## Whether `p` matches query `want` (see FIELD_KEYS).
func matches(p: NetrunKitPiece, want: Dictionary) -> bool:
	for k: String in want:
		var w: Variant = want[k]
		match k:
			"kind":
				if p.kind != String(w):
					return false
			"zone":
				if p.zone != String(w) and p.zone != "any":
					return false
			"room_kind":
				if p.room_kind != String(w):
					return false
			"part":
				if p.part != String(w):
					return false
			"family":
				if p.family != String(w):
					return false
			"stem":
				if not p.family.begins_with(String(w)):
					return false
			"age":
				if not age_ok(p, float(w)):
					return false
			_:
				var vals: PackedStringArray = tag_values(p, k)
				if String(w) == "":
					if not vals.is_empty() and not vals.has(""):
						return false
				elif not vals.has(String(w)):
					return false
	return true


## The pieces matching `want` and none of `avoid` (tag key -> value; any piece carrying it is left out), in id order.
func find(want: Dictionary, avoid: Dictionary = {}) -> Array[NetrunKitPiece]:
	var out: Array[NetrunKitPiece] = []
	for p in _all:
		if not matches(p, want):
			continue
		var bad: bool = false
		for k: String in avoid:
			if tag_values(p, k).has(String(avoid[k])):
				bad = true
				break
		if not bad:
			out.append(p)
	return out


## `find`, relaxing the optional keys `loose` one at a time (in their order) until something matches.
func find_loose(want: Dictionary, loose: Array[String], avoid: Dictionary = {}) -> Array[NetrunKitPiece]:
	var w: Dictionary = want.duplicate()
	var hits: Array[NetrunKitPiece] = find(w, avoid)
	for k in loose:
		if not hits.is_empty():
			break
		w.erase(k)
		hits = find(w, avoid)
	return hits


## The families of `pieces` (family -> its pieces in id order), and their names sorted.
func families(pieces: Array[NetrunKitPiece]) -> Dictionary:
	var out: Dictionary = {}
	for p in pieces:
		if not out.has(p.family):
			var fam: Array[NetrunKitPiece] = []
			out[p.family] = fam
		(out[p.family] as Array[NetrunKitPiece]).append(p)
	return out


## The names of `fams` (a `families` result) in order.
static func names(fams: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: String in fams:
		out.append(k)
	IdSort.sort_ids(out)
	return out


## The piece of `pieces` a 0..1 draw `u` picks (null none). The draw is the caller's ArtSeed.derive on procgen ids.
static func choose(pieces: Array, u: float) -> NetrunKitPiece:
	if pieces.is_empty():
		return null
	return pieces[clampi(int(u * float(pieces.size())), 0, pieces.size() - 1)]
