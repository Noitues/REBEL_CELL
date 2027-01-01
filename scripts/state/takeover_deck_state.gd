class_name TakeoverDeckState
extends RefCounted
## The four card piles of a Takeover fight. `draw` is drawn from its END (page `s.draw.pop()`).

var hand: Array[TakeoverCardState] = []
var draw: Array[TakeoverCardState] = []
var discard: Array[TakeoverCardState] = []
var exh: Array[TakeoverCardState] = []


## A deep copy.
func copy() -> TakeoverDeckState:
	var d := TakeoverDeckState.new()
	d.hand = _copy_pile(hand)
	d.draw = _copy_pile(draw)
	d.discard = _copy_pile(discard)
	d.exh = _copy_pile(exh)
	return d


## Card ids of a pile in array order (the golden digest form of the piles).
static func ids_of(pile: Array[TakeoverCardState]) -> Array:
	var out: Array = []
	for c in pile:
		out.append(c.id)
	return out


## Serializable form.
func to_dict() -> Dictionary:
	return {"hand": _dicts(hand), "draw": _dicts(draw), "discard": _dicts(discard), "exh": _dicts(exh)}


## Inverse of to_dict().
static func from_dict(d: Dictionary) -> TakeoverDeckState:
	var out := TakeoverDeckState.new()
	out.hand = _undicts(d["hand"])
	out.draw = _undicts(d["draw"])
	out.discard = _undicts(d["discard"])
	out.exh = _undicts(d["exh"])
	return out


static func _copy_pile(p: Array[TakeoverCardState]) -> Array[TakeoverCardState]:
	var out: Array[TakeoverCardState] = []
	for c in p:
		out.append(c.copy())
	return out


static func _dicts(p: Array[TakeoverCardState]) -> Array:
	var out: Array = []
	for c in p:
		out.append(c.to_dict())
	return out


static func _undicts(a: Array) -> Array[TakeoverCardState]:
	var out: Array[TakeoverCardState] = []
	for x in a:
		out.append(TakeoverCardState.from_dict(x))
	return out
