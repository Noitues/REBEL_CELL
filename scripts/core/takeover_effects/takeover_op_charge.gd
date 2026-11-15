class_name TakeoverOpCharge
extends TakeoverOpHandler
## `charge`: a DELAYED charge on each selected segment: kind bomb {i, left, dmg, sp, k} on a corp segment, kind lock
## {i, left, hp, k} on yours; `left` through delayOf unless `fixed`; skip_charged skips a segment that has one.

func op_id() -> String:
	return "charge"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var C: TakeoverContent = x.C
	var kind: String = String(op["kind"])
	var base: int = int(TakeoverAmt.value(op["delay"], x, C))
	var left: int = base if bool(op.get("fixed", false)) else TakeoverRules.delay_of(s, base, C)
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		if bool(op.get("skip_charged", false)) and _charged(s, i):
			continue
		if kind == "bomb":
			s.charges.append({"i": i, "left": left, "dmg": int(TakeoverAmt.value(op["dmg"], x, C)), "sp": int(TakeoverAmt.value(op.get("splash", 0), x, C)), "k": kind})
		else:
			s.charges.append({"i": i, "left": left, "hp": int(TakeoverAmt.value(op["hp"], x, C)), "k": kind})
		n += 1
	return n


func _charged(s: TakeoverState, i: int) -> bool:
	for c in s.charges:
		if int(c["i"]) == i:
			return true
	return false
