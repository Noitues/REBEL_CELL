class_name TakeoverOpDrawUntilKind
extends TakeoverOpHandler
## `draw_until_kind`: draw one at a time up to `max`, stopping after a card of `kind` or when nothing is drawn.

func op_id() -> String:
	return "draw_until_kind"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var mx: int = int(TakeoverAmt.value(op["max"], x, x.C))
	var kind: String = String(op["kind"])
	var n: int = 0
	for k in mx:
		var n0: int = s.deck.hand.size()
		TakeoverRules.draw_n(s, 1, x.C)
		if s.deck.hand.size() == n0:
			break
		n += 1
		if x.C.card(s.deck.hand[s.deck.hand.size() - 1].k).kind == kind:
			break
	return n
