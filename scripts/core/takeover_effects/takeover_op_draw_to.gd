class_name TakeoverOpDrawTo
extends TakeoverOpHandler
## `draw_to`: draw until the hand holds n (or nothing is left to draw). Result: cards drawn.

func op_id() -> String:
	return "draw_to"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var h0: int = s.deck.hand.size()
	while s.deck.hand.size() < n:
		var k: int = s.deck.hand.size()
		TakeoverRules.draw_n(s, 1, x.C)
		if s.deck.hand.size() == k:
			break
	return s.deck.hand.size() - h0
