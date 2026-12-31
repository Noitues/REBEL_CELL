class_name NetrunKitDef
extends Resource
## Netrun E13 (the 2D E7 kit, KIT_SPEC "Procgen compatibility" 1): the kit as read-only content: its grid numbers and its
## pieces (kit.json imported into `content/netrun_kit/netrun_kit.tres`; the sprites under res://art/netrun_kit/). Never
## modified at runtime. `stub` marks the Godot lane's placeholder kit (no sprites) until the kit lane's pass lands.

const CONTENT_PATH := "res://content/netrun_kit/netrun_kit.tres"
const ART_DIR := "res://art/netrun_kit/"

@export var version: int = 1
## One column (a run level) wide; an above-grade storey and a below-grade band row high; px per metre (kit px).
@export var col_w: float = 360.0
@export var storey_h: float = 240.0
@export var band_h: float = 260.0
@export var px_per_m: float = 80.0
## The kit lane's px per art unit (its sources' unit; kit pass 1: 50).
@export var px_per_au: float = 0.0
@export var stub: bool = true
@export var pieces: Array[NetrunKitPiece] = []


## The piece `id` (null none).
func piece(id: String) -> NetrunKitPiece:
	for p in pieces:
		if p.piece_id == id:
			return p
	return null


## The pieces of family `prefix` (their id starts with it), in piece id order (ties: none, ids are unique).
func family(prefix: String) -> Array[NetrunKitPiece]:
	var out: Array[NetrunKitPiece] = []
	for p in pieces:
		if p.piece_id.begins_with(prefix):
			out.append(p)
	out.sort_custom(func(a: NetrunKitPiece, b: NetrunKitPiece) -> bool: return a.piece_id < b.piece_id)
	return out


## The schema's errors (empty when valid): the grid numbers, every piece, no two pieces with one id.
func validate() -> PackedStringArray:
	var e := PackedStringArray()
	if col_w <= 0.0 or storey_h <= 0.0 or band_h <= 0.0 or px_per_m <= 0.0:
		e.append("NetrunKitDef: grid numbers must be positive.")
	var seen: Dictionary = {}
	var glows: Dictionary = {}  # a glow file -> the first piece naming it (a shared glow's sharers agree on its size)
	for p in pieces:
		if p == null:
			e.append("NetrunKitDef: a null piece.")
			continue
		e.append_array(p.validate())
		if seen.has(p.piece_id):
			e.append("NetrunKitDef: duplicate piece '%s'." % p.piece_id)
		seen[p.piece_id] = p
		if p.glow == "":
			continue
		if not glows.has(p.glow):
			glows[p.glow] = p
		elif (glows[p.glow] as NetrunKitPiece).glow_size() != p.glow_size() 				or (glows[p.glow] as NetrunKitPiece).glow_scale != p.glow_scale:
			e.append("NetrunKitDef: shared glow '%s': %s and %s differ in glow size or scale." % [p.glow,
				(glows[p.glow] as NetrunKitPiece).piece_id, p.piece_id])
	# kit pass 4's tags.glow_from: the piece it names, when this import kept it, has the same glow file
	for p in pieces:
		if p == null or p.tag_value("glow_from") == "":
			continue
		var src: NetrunKitPiece = seen.get(p.tag_value("glow_from"), null)
		if src != null and src.glow != p.glow:
			e.append("NetrunKitDef: %s glow_from %s but their glow files differ." % [p.piece_id, src.piece_id])
	return e
