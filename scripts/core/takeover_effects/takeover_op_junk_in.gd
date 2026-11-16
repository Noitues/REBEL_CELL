class_name TakeoverOpJunkIn
extends TakeoverOpHandler
## `junk_in` (plan step DUMP ...): n junk cards of `card` (ids 9001 and up, counted over the fight) are appended to
## the draw pile, then the pile is shuffled once on the fight stream (page junkIn). With a v45 fight plan they go in at
## fixed depths instead, without a random call.

## The first junk card id is JUNK_ID_BASE + 1 (page 9000 + ++jid).
const JUNK_ID_BASE := 9000


func op_id() -> String:
	return "junk_in"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var L: Array = Array(s.deck.draw)
	var planned: bool = TakeoverSetup.plan_of(s.cfg, x.C) != null
	for k in n:
		var jid: int = int(s.flags.get("jid", 0)) + 1
		s.flags["jid"] = jid
		var card := TakeoverCardState.make(JUNK_ID_BASE + jid, String(op["card"]), 0)
		if planned:
			# v45 fight plan (ENGINE_ORDER H.5): at the fixed depth floor((len + 1) * (k + 1) / (n + 1)), no random call
			L.insert(((L.size() + 1) * (k + 1)) / (n + 1), card)
		else:
			L.append(card)
	if not planned:
		s.rng.shuffle(L)
	var np: Array[TakeoverCardState] = []
	np.assign(L)
	s.deck.draw = np
	return n
