class_name TakeoverOpHealthMod
extends TakeoverOpHandler
## `health_mod` (end.health rows, healthTick A5): changes this END TURN's health cost (ev.hp_cost) in the order the
## resolver runs the rows: add n (BURN, per card), double it (TRACED), or absorb up to n of it (SHROUD); with
## `consume` the absorbed amount is taken off the counted status's stacks.

const MODE_ADD := "add"
const MODE_DOUBLE := "double"
const MODE_ABSORB := "absorb"


func op_id() -> String:
	return "health_mod"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var ev: TakeoverEvent = x.ev
	var n: int = int(TakeoverAmt.value(op.get("n", 0), x, x.C))
	match String(op.get("mode", "")):
		MODE_ADD:
			ev.hp_cost += n
			ev.burn += 1
			return n
		MODE_DOUBLE:
			ev.hp_cost *= 2
			ev.traced = true
			return ev.hp_cost
		MODE_ABSORB:
			if ev.hp_cost <= 0 or n <= 0:
				return 0
			var p: int = mini(n, ev.hp_cost)
			ev.hp_cost -= p
			ev.shrouded += p
			var amt: Variant = op.get("n", 0)
			if bool(op.get("consume", false)) and amt is Dictionary and String((amt as Dictionary).get("count", "")) == "status_stacks":
				var st: String = String(amt["st"])
				var bag: Dictionary = x.s.cs if String(amt.get("sel", "runner")) == "wheel" else x.s.rs
				bag[st] = int(bag.get(st, 0)) - p
				if int(bag[st]) <= 0:
					bag.erase(st)
			return p
	assert(not op.has("mode"), "health_mod mode %s has no rule" % str(op.get("mode")))
	return 0
