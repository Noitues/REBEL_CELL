class_name TakeoverAssist
extends RefCounted
## SY30 (prototype G3, ENGINE_ORDER AG 1, 3, 5, 6, 7; lever assist2, campaign): the class bench assists of a street fight. `cfg.assists`
## = {list: [{oid, cs, cls, rid}], uses, hit, guard, mend, draw} (BenchAssist.fight_cfg, built when the fight starts); `s.as_u` = {oid: uses
## spent}. An assist is a FREE move (no energy, no turn end, no card): SAPPER puts a TIME BOMB on a corp wedge (the card's own numbers),
## HACKER scrambles a corp wedge (its protocol does not run this END TURN), GUNNER hits a corp wedge (a single-target payload hit: shield and
## ADAPT apply, no talent, implant, GUNNER first-hit or AP ROUNDS adds), FIXER puts GUARD on a wedge of yours. Riders (the holder's bench
## major): MENDER mends your weakest wedge, BANKER makes the next payload free, FAST LEARNER draws. The forecast runs the same functions on
## a copy (`forecast`), so preview == result. Page names: asInfo, asLeft, asWhyNo, asOk, asTargets, assist.

const WHY_NONE := ""
const WHY_NO_SUCH := "no_such_assist"
const WHY_OVER := "fight_over"
const WHY_NOT_PLAY := "not_your_turn"
const WHY_USED := "already_used"
const WHY_NO_TARGET := "no_legal_target"
const SRC_LABEL := "ASSIST"


## Page `asInfo`: the bench row of operative `oid`, {} when it is not on this fight's bench.
static func info(s: TakeoverState, oid: int) -> Dictionary:
	for a in s.cfg.assists.get("list", []):
		if int((a as Dictionary)["oid"]) == oid:
			return a
	return {}


## Page `asLeft`: the uses this bench operative has left.
static func left(s: TakeoverState, a: Dictionary) -> int:
	return int(s.cfg.assists["uses"]) - int(s.as_u.get(int(a["oid"]), 0))


## Page `asWhyNo`: why this assist cannot be used now (WHY_*), "" = it can (a target may still be missing: why_no_target).
static func why_no(s: TakeoverState, a: Dictionary) -> String:
	if a.is_empty() or s.cfg.assists.is_empty():
		return WHY_NO_SUCH
	if s.outcome != "":
		return WHY_OVER
	if s.ph != "play":
		return WHY_NOT_PLAY
	if left(s, a) <= 0:
		return WHY_USED
	return WHY_NONE


## Page `asNetWhy`: the reason this bench operative cannot help now, "" = it can (a refusal, or no legal target).
static func why(s: TakeoverState, a: Dictionary) -> String:
	var w: String = why_no(s, a)
	if w != "":
		return w
	return WHY_NONE if not targets(s, int(a["oid"])).is_empty() else WHY_NO_TARGET


## Page `asOk`: this assist may go on wedge `i` (alive; a sealed wedge is no target).
static func ok(s: TakeoverState, a: Dictionary, i: int) -> bool:
	if i < 0 or i >= s.segs.size():
		return false
	var g: TakeoverSegmentState = s.segs[i]
	if g.hp <= 0:
		return false
	var cls: String = String(a["cls"])
	if cls == BenchAssist.CLS_FIXER:
		return g.is_ours() and not TakeoverHit.is_ps(s, i)
	if g.owner != TakeoverSegmentState.OWNER_CORP or TakeoverEffects.is_sealed(s, i):
		return false
	if cls == BenchAssist.CLS_SAPPER:
		for c in s.charges:
			if int(c["i"]) == i:
				return false
		return true
	if cls == BenchAssist.CLS_HACKER:
		return not s.scram.has(i)
	return true


## Page `asTargets`: the wedges (ascending) this bench operative's assist can go on now ([] when it cannot be used).
static func targets(s: TakeoverState, oid: int) -> Array[int]:
	var out: Array[int] = []
	var a: Dictionary = info(s, oid)
	if a.is_empty() or why_no(s, a) != WHY_NONE:
		return out
	for i in s.segs.size():
		if ok(s, a, i):
			out.append(i)
	return out


## Page `assist(s, oid, i)`: uses the assist of bench operative `oid` on wedge `i`. Returns the event (the wedges it took in `took`), or
## null (and nothing changes) when it is refused.
static func apply(s: TakeoverState, C: TakeoverContent, oid: int, i: int) -> TakeoverEvent:
	var a: Dictionary = info(s, oid)
	if a.is_empty() or why_no(s, a) != WHY_NONE or not ok(s, a, i):
		return null
	var as_cfg: Dictionary = s.cfg.assists
	var ev := TakeoverEvent.for_card()
	var x := TakeoverOpContext.make(s, C)
	x.ev = ev
	x.target = i
	s.as_u[oid] = int(s.as_u.get(oid, 0)) + 1
	match String(a["cls"]):
		BenchAssist.CLS_SAPPER:  # the TIME BOMB card's own chargeSet (turns through the delay rule, the card's numbers)
			TakeoverCharge.set_charge(s, x, i, TakeoverRules.delay_of(s, C.lv("bombDelay"), C), C.lv("bombDmg"), C.lv("bombSplash"), TakeoverCharge.KIND_BOMB)
		BenchAssist.CLS_HACKER:
			s.scram.append(i)
		BenchAssist.CLS_GUNNER:
			s.as_hit = true
			TakeoverHit.hit(s, i, int(as_cfg["hit"]), x)
			s.as_hit = false
		_:
			s.guard[i] = int(s.guard.get(i, 0)) + int(as_cfg["guard"])
	var riders: Array = a.get("rid", [])
	if riders.has(BenchAssist.RIDER_MENDER):
		var b: int = -1
		for j in s.segs.size():
			var g: TakeoverSegmentState = s.segs[j]
			if g.is_ours() and g.hp > 0 and not TakeoverHit.is_ps(s, j) and (b < 0 or g.hp < s.segs[b].hp):
				b = j
		if b >= 0:
			s.segs[b].hp += int(as_cfg["mend"])
	if riders.has(BenchAssist.RIDER_BANK):
		s.as_free = 1
	if riders.has(BenchAssist.RIDER_LEARN):
		TakeoverRules.draw_n(s, int(as_cfg["draw"]), C)
	TakeoverTrig2.on_assist(s, x)  # SY35 (PLATED)
	ev.act_side = ""
	TakeoverBoss1.boss_check(s, C)
	TakeoverSession.check_state(s)
	return ev


## The exact forecast of using this assist on wedge `i`: the assist on a copy of the fight, then END TURN on a copy of that (the same
## functions as the real moves). {state (after the assist), ev (the assist's event), end (TakeoverForecast.of the copy: the END TURN)};
## {} when the assist is refused.
static func forecast(s: TakeoverState, C: TakeoverContent, oid: int, i: int) -> Dictionary:
	var t: TakeoverState = s.copy()
	var ev: TakeoverEvent = apply(t, C, oid, i)
	if ev == null:
		return {}
	return {"state": t, "ev": ev, "end": TakeoverForecast.of(t, C)}
