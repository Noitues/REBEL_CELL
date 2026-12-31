class_name TakeoverOpAimLand
extends TakeoverOpHandler
## `aim_land` (plan step CRUSH / WAVE): the lock of this END TURN lands. CRUSH: n on the locked segment if it is
## still yours, ignoring GUARD and BULWARK; WAVE: the path TakeoverPlan.wave_path computes now, each hit at its own
## damage. Every segment it takes adds `pen` to this END TURN's health cost (ev.crush_pen). The lock is used up
## either way. Result: segments taken.


func op_id() -> String:
	return "aim_land"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var a: Dictionary = s.flags.get("aim", {})
	var kind: String = String(op["kind"])
	var lost: int = 0
	if not a.is_empty() and String(a["k"]) == kind and int(a["t"]) == s.turn:
		var pen: int = int(TakeoverAmt.value(op.get("pen", 0), x, x.C))
		if kind == TakeoverPlan.AIM_CRUSH:
			var i: int = int(a["i"])
			if s.segs[i].is_ours():
				s.flags["ignoreBlock"] = true
				TakeoverHit.hit(s, i, int(TakeoverAmt.value(op["n"], x, x.C)), x, TakeoverHit.SRC_PRO)
				s.flags.erase("ignoreBlock")
				if not s.segs[i].is_ours():
					lost += 1
		else:
			for p in TakeoverPlan.wave_path(s, a)["path"]:
				var j: int = int(p["j"])
				TakeoverHit.hit(s, j, int(p["d"]), x, TakeoverHit.SRC_PRO)
				if not s.segs[j].is_ours():
					lost += 1
		x.ev.crush_pen += lost * pen
	s.flags.erase("aim")
	return lost
