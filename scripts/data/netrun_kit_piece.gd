class_name NetrunKitPiece
extends Resource
## Netrun E13 (the 2D E7 kit, D:/rc_tmp/critic/alts/netrun_E/kit/KIT_SPEC.md): one piece of the kit, as kit.json lists it.
## Read-only content (NetrunKitDef holds them); the stage never changes it. Sizes are kit px (2x in-game).

## The piece's id (a String, not a content id: the kit's own namespace), e.g. "room_server_rack_w1".
@export var piece_id: String = ""
## stratum, feature, room, facade, cut, stair, sky or prop.
@export var kind: String = ""
## A room piece's room kind (the run node's kit kind); "" for the rest.
@export var room_kind: String = ""
## above, below or any.
@export var zone: String = "any"
## The sprite and its glow layer (file names in the kit's folder; "" = none: a placeholder rect is drawn).
@export var file: String = ""
@export var glow: String = ""
## Size (w, h) and anchor (the bottom-left, px).
@export var size: Vector2 = Vector2.ZERO
@export var anchor: Vector2 = Vector2.ZERO
## none, h, v or hv.
@export var tile: String = "none"
@export var layer: int = 0
## Named points (name -> [x, y] px).
@export var slots: Dictionary = {}
@export var variant: int = 0
## The piece's procgen tags as kit.json's flat `tag_list`: "key=value" strings (a list tag one string per value; an age
## range "age=lo,hi"), KIT_SPEC 6. NetrunKitIndex reads them; nothing matches on the id.
@export var tags: PackedStringArray = PackedStringArray()
## The variant group (the pieces one choice draws among), the run part (l, m, r or ""), the glow layer's pad (px each side:
## the glow sprite is (w + 2 pad) x (h + 2 pad), centred), the 9-slice margins [l, t, r, b] (px; all 0: none) and a
## stratum's nominal band height (px; 0: its size).
@export var family: String = ""
@export var part: String = ""
@export var glow_pad: float = 0.0
@export var slice: Vector4 = Vector4.ZERO
@export var nominal_h: float = 0.0

const KINDS: Array[String] = ["stratum", "feature", "room", "facade", "cut", "stair", "sky", "prop"]
const TILES: Array[String] = ["none", "h", "v", "hv"]
const PARTS: Array[String] = ["", "l", "m", "r"]


## The schema's errors (empty when valid).
func validate() -> PackedStringArray:
	var e := PackedStringArray()
	if piece_id == "":
		e.append("NetrunKitPiece: no piece_id.")
	if not KINDS.has(kind):
		e.append("NetrunKitPiece %s: unknown kind '%s'." % [piece_id, kind])
	if not TILES.has(tile):
		e.append("NetrunKitPiece %s: unknown tile '%s'." % [piece_id, tile])
	if not PARTS.has(part):
		e.append("NetrunKitPiece %s: unknown part '%s'." % [piece_id, part])
	if glow_pad < 0.0 or slice.x < 0.0 or slice.y < 0.0 or slice.z < 0.0 or slice.w < 0.0:
		e.append("NetrunKitPiece %s: negative glow pad or slice." % piece_id)
	if size.x <= 0.0 or size.y <= 0.0:
		e.append("NetrunKitPiece %s: no size." % piece_id)
	return e
