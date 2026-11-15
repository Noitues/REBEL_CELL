class_name TakeoverSegmentState
extends RefCounted
## One of the 12 wheel segments of a Takeover fight (page `s.segs[i]`): owner, segment type, integrity,
## virus and its own statuses. Index 0 is the runner's start segment. Runtime copy; never a Resource.

const OWNER_US := "us"
const OWNER_CORP := "corp"

var owner: String = OWNER_CORP
## Segment type id (a BProtocolData proto id: NODE, ICE, ...).
var type: String = ""
var hp: int = 0
var virus: int = 0
## Segment statuses: status proto id -> stacks (int).
var st: Dictionary = {}


## A segment with these values.
static func make(p_owner: String, p_type: String, p_hp: int) -> TakeoverSegmentState:
	var g := TakeoverSegmentState.new()
	g.owner = p_owner
	g.type = p_type
	g.hp = p_hp
	return g


## A deep copy (the statuses dictionary is copied too).
func copy() -> TakeoverSegmentState:
	var g := TakeoverSegmentState.make(owner, type, hp)
	g.virus = virus
	g.st = st.duplicate()
	return g


## True when the runner owns it.
func is_ours() -> bool:
	return owner == OWNER_US


## The golden digest form `owner:TYPE:hp:virus:statuses` (statuses `NAME=n` sorted by name).
func digest() -> String:
	var keys: Array = st.keys()
	IdSort.sort_ids(keys)
	var parts: PackedStringArray = PackedStringArray()
	for k in keys:
		parts.append("%s=%s" % [k, str(st[k])])
	return "%s:%s:%d:%d:%s" % [owner.substr(0, 1), type, hp, virus, ",".join(parts)]


## Serializable form.
func to_dict() -> Dictionary:
	return {"owner": owner, "type": type, "hp": hp, "virus": virus, "st": st.duplicate()}


## Inverse of to_dict().
static func from_dict(d: Dictionary) -> TakeoverSegmentState:
	var g := TakeoverSegmentState.make(String(d["owner"]), String(d["type"]), int(d["hp"]))
	g.virus = int(d["virus"])
	g.st = (d["st"] as Dictionary).duplicate()
	return g
