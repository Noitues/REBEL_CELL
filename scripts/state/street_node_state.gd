class_name StreetNodeState
extends RefCounted
## One node of a Campaign B street (page streetGen node): id = layer * 10 + index + 1, its row (0..3), its type
## (fight / elite / event / shop / rack / boss), its wheel (fight nodes), strength row (tier) and links forward.

const T_FIGHT := "fight"
const T_ELITE := "elite"
const T_EVENT := "event"
const T_SHOP := "shop"
const T_RACK := "rack"
const T_BOSS := "boss"

var id: int = 0
var layer: int = 0
var idx: int = 0
var row: int = 0
var type: String = T_FIGHT
## Wheel proto id; "" for a non-fight node.
var arch: String = ""
## Strength row (page `streetTier(st, layer)`).
var tier: int = 0
var links: Array[int] = []
var place: String = ""
## Boss variant letters ("" = none).
var pv: String = ""


## Page `isFightNode`: fight, elite, rack and boss nodes open a fight.
func is_fight() -> bool:
	return type == T_FIGHT or type == T_ELITE or type == T_RACK or type == T_BOSS


## Page `isEliteNode`: elite and rack nodes pay the rich reward and two implants.
func is_elite() -> bool:
	return type == T_ELITE or type == T_RACK


## The fixture / digest form `id:row:type:arch:tier:links(dot-joined):pv`.
func digest() -> String:
	var ls: PackedStringArray = PackedStringArray()
	for l in links:
		ls.append(str(l))
	return "%d:%d:%s:%s:%d:%s:%s" % [id, row, type, arch, tier, ".".join(ls), pv]


func copy() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = id
	n.layer = layer
	n.idx = idx
	n.row = row
	n.type = type
	n.arch = arch
	n.tier = tier
	n.links = links.duplicate()
	n.place = place
	n.pv = pv
	return n


## Inverse of digest(); `layer`, `idx` and `place` come from the position in the street.
static func from_digest(s: String, p_layer: int, p_idx: int, p_place: String) -> StreetNodeState:
	var p: PackedStringArray = s.split(":")
	var n := StreetNodeState.new()
	n.id = int(p[0])
	n.row = int(p[1])
	n.type = p[2]
	n.arch = p[3]
	n.tier = int(p[4])
	if p[5] != "":
		for l in p[5].split("."):
			n.links.append(int(l))
	n.pv = p[6] if p.size() > 6 else ""
	n.layer = p_layer
	n.idx = p_idx
	n.place = p_place
	return n
