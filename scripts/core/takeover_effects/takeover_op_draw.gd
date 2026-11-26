class_name TakeoverOpDraw
extends TakeoverOpHandler
## `draw`: drawN(n) (+ the build's ctrlDraw when `ctrl`); when now_or_next during END TURN: n more draws next turn.
## n x the context's echo multiplier (pmul: SLIPSTREAM). Result: cards drawn.

func op_id() -> String:
	return "draw"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op.get("n", 0), x, x.C)) * x.pmul * x.emp
	if bool(op.get("ctrl", false)):
		n += s.cfg.ctrl_draw
	if String(op.get("when", "now")) == "now_or_next" and s.ph == "end":
		s.bonus_d += n
		return 0
	var h0: int = s.deck.hand.size()
	TakeoverRules.draw_n(s, n, x.C)
	return s.deck.hand.size() - h0
