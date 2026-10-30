class_name WavesAction
extends RefCounted
## One player action in a Shifting Waves fight: a card play with its target, or END TURN with its soak set and SET step
## (GDD 2.2, 2.7, 2.8). A plain value: build it with play() / end(), compare with key(). to_dict / from_dict follow the
## FIXTURES.md action JSON (docs/design/v2/waves_port/FIXTURES.md).

enum Type { PLAY, END_TURN }

var type: Type = Type.PLAY
## PLAY: the card kind.
var card: StringName = &""
## PLAY: the target. TURN cards: the tower turn (+ or -); Strike / Trigger / Pull: a unit id (0 = the Adjuster);
## Shove: a unit id; Twist: a ring; Scorch: a sector; Brace: a tower slice index.
var target: int = 0
## PLAY: Shove's sector direction and Twist's extra turn (+1 / -1); 0 for every other card.
var direction: int = 0
## END_TURN: the tower slice indices that soak (sorted), and next turn's step (-1 = keep the printed one).
var soak: PackedInt32Array = PackedInt32Array()
var set_step: int = -1


## A card play.
static func play(p_card: StringName, p_target: int, p_direction: int = 0) -> WavesAction:
	var a := WavesAction.new()
	a.type = Type.PLAY
	a.card = p_card
	a.target = p_target
	a.direction = p_direction
	return a


## END TURN with `p_soak` soaking and next turn's step `p_set` (-1 = printed).
static func end(p_soak: PackedInt32Array = PackedInt32Array(), p_set: int = -1) -> WavesAction:
	var a := WavesAction.new()
	a.type = Type.END_TURN
	a.soak = p_soak.duplicate()
	a.soak.sort()
	a.set_step = p_set
	return a


## True for END TURN.
func is_end() -> bool:
	return type == Type.END_TURN


## A stable identity string (equal actions have equal keys).
func key() -> String:
	if is_end():
		return "end:%s:%d" % [",".join(Array(soak).map(func(x: int) -> String: return str(x))), set_step]
	return "play:%s:%d:%d" % [card, target, direction]


## True when `other` is the same action.
func equals(other: WavesAction) -> bool:
	return other != null and key() == other.key()


## The FIXTURES.md action dict. A play's target is an int, or [id / ring, direction] when it has a direction (Shove,
## Twist).
func to_dict() -> Dictionary:
	if is_end():
		return {"type": "end_turn", "soak": Array(soak), "set": set_step}
	var t: Variant = [target, direction] if direction != 0 else target
	return {"type": "play", "card": String(card), "target": t}


## Reads a FIXTURES.md action dict (JSON numbers may be floats).
static func from_dict(d: Dictionary) -> WavesAction:
	if String(d["type"]) == "end_turn":
		var sk := PackedInt32Array()
		for x in d["soak"]:
			sk.append(int(x))
		return end(sk, int(d["set"]))
	var t: Variant = d["target"]
	if t is Array:
		return play(StringName(d["card"]), int(t[0]), int(t[1]))
	return play(StringName(d["card"]), int(t))


## A readable line for logs and tests.
func _to_string() -> String:
	return key()
