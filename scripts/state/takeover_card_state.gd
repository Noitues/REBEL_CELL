class_name TakeoverCardState
extends RefCounted
## One card instance in a Takeover fight (page `{id, k, up}`): a deck-unique id, the card's proto id and
## its upgrade tier (0, 1 = "+", 2 = "++").

var id: int = 0
## Card proto id (BCardData.proto_id, e.g. the page key).
var k: String = ""
var up: int = 0


## A card with these values.
static func make(p_id: int, p_k: String, p_up: int) -> TakeoverCardState:
	var c := TakeoverCardState.new()
	c.id = p_id
	c.k = p_k
	c.up = p_up
	return c


## A copy.
func copy() -> TakeoverCardState:
	return TakeoverCardState.make(id, k, up)


## The golden digest tag `id:KEY` + `+` / `++`.
func tag() -> String:
	return "%d:%s%s" % [id, k, "++" if up == 2 else ("+" if up == 1 else "")]


## Serializable form.
func to_dict() -> Dictionary:
	return {"id": id, "k": k, "up": up}


## Inverse of to_dict().
static func from_dict(d: Dictionary) -> TakeoverCardState:
	return TakeoverCardState.make(int(d["id"]), String(d["k"]), int(d["up"]))
