class_name TakeoverOpHit
extends TakeoverOpHandler
## `hit`: damage to each selected segment through the E1 pipeline (TakeoverHit.hit; `src` tether / cm go straight
## to hit0 like the page's carried hits). `n` is evaluated per segment. A fire's own hits (src plain, your segment
## acting) take the fire_out modifiers first. A segment that changed side since the list was taken is skipped.
## Result: the total damage dealt.

const SRC_MAP: Dictionary = {"card": "", "plain": "", "area": "", "protocol": "pro", "virus": "virus", "counter": "counter", "tether": "tether", "cm": "cm", "tick": "virus", "plan": "pro"}


func op_id() -> String:
	return "hit"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var src_id: String = String(op.get("src", "card"))
	var src: String = String(SRC_MAP.get(src_id, src_id))
	var side: String = TakeoverEffects.sel_side(op, x)
	var fire_hit: bool = src_id == "plain" and x.ev.act_side == TakeoverEvent.SIDE_US and x.ev.act_i >= 0
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		if side != "" and s.segs[i].owner != side:
			continue
		var n: int = int(TakeoverAmt.value(op.get("n", 0), x.derive(i), x.C))
		if fire_hit:
			n = TakeoverHooks.damage(s, x.C, "fire_out", n, i, "", false, x)
		if n <= 0:
			continue
		if src == TakeoverHit.SRC_TETHER or src == TakeoverHit.SRC_CM:
			tot += TakeoverHit.hit0(s, i, n, x, src)
		else:
			tot += TakeoverHit.hit(s, i, n, x, src)
	return tot
