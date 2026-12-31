class_name TakeoverOpRuleMod
extends TakeoverOpHandler
## `rule_mod`: as a standing row it is read where its rule lives (TakeoverHooks.rule_n / has_row). Run as an action
## (a corp protocol, a turn.energy row) the next-turn rules act at once: draw_pen_next adds n to this END TURN's draw
## penalty (CACHE, JAMMED HAND), energy_pen_next takes n off the energy just set (THROTTLED, never below 0).

const RULE_DRAW_PEN := "draw_pen_next"
const RULE_ENERGY_PEN := "energy_pen_next"


func op_id() -> String:
	return "rule_mod"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op.get("n", 0), x, x.C))
	match String(op.get("rule", "")):
		RULE_DRAW_PEN:
			s.draw_pen += n
			return n
		RULE_ENERGY_PEN:
			s.en = maxi(0, s.en - n)
			return n
	return 0
