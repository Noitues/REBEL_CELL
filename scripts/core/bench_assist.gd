class_name BenchAssist
extends RefCounted
## SY30 (prototype G3, ENGINE_ORDER AG 1-2, 5-6; master lever assist2): the class bench assists. One assist per class, the same for every
## operative of the class; a BENCHED operative offers it once per fight (a street fight) and once per raid state (one stop of a route),
## as a free move. This class builds who is on the bench and which bench majors (wheel2) ride on each assist; the rules of the two
## modes are TakeoverAssist (fights) and RaidAssist (raids). Page names: asRiders, asHasTrainer, asCfg, asRaidBench.

const CLS_SAPPER := "SAPPER"
const CLS_HACKER := "HACKER"
const CLS_GUNNER := "GUNNER"
const CLS_FIXER := "FIXER"
## The wheel2 sticker ids of the three bench majors that ride on an assist (page asRiders order: MENDER, BANK, LEARN).
const RIDER_MENDER := "MENDER"
const RIDER_BANK := "BANK"
const RIDER_LEARN := "LEARN"
const RIDERS: Array[String] = [RIDER_MENDER, RIDER_BANK, RIDER_LEARN]
## The wheel2 sticker that makes each bench assist usable twice in a netrun fight when the RUNNER holds it.
const TRAINER := "TRAINER"


## Page `asRiders(o)`: the bench majors on the wheel2 wheel of operative record `o` ({wheel}); [] for a plain wheel.
static func riders_of(wheel: Dictionary) -> Array:
	var out: Array = []
	if not TalentWheel2.is_w2(wheel):
		return out
	var seg: Array = wheel.get("seg", [])
	for r in RIDERS:
		if seg.has(r):
			out.append(r)
	return out


## Page `asHasTrainer(op)`: the runner's wheel2 wheel holds TRAINER.
static func has_trainer(wheel: Dictionary) -> bool:
	return TalentWheel2.is_w2(wheel) and (wheel.get("seg", []) as Array).has(TRAINER)


## One bench row of operative `o` (page {oid, cs, cls, rid}).
static func row_of(o: BOperativeState) -> Dictionary:
	return {"oid": o.id, "cs": o.cs, "cls": o.cls, "rid": riders_of(o.wheel)}


## Page `asCfg(C, op)`: the bench of a street fight = every other operative of the crew, in id order (alive = in the crew; a stationed or
## pinned operative helps too: the assist needs nobody to move). `uses` = assistTrainer when the runner holds TRAINER, else assistUses;
## the other numbers are the fight numbers of the assists. {} when the lever is off or the bench is empty.
static func fight_cfg(crew: Array, runner: BOperativeState, K: TakeoverContent) -> Dictionary:
	if K.lv("assist2") == 0:
		return {}
	var list: Array = []
	for o in crew:
		if (o as BOperativeState).id != runner.id:
			list.append(row_of(o))
	if list.is_empty():
		return {}
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["oid"]) < int(b["oid"]))
	return {"list": list, "uses": K.lv("assistTrainer") if has_trainer(runner.wheel) else K.lv("assistUses"), "hit": K.lv("assistHit"),
		"guard": K.lv("assistGuard"), "mend": K.lv("assistMend"), "draw": K.lv("assistDraw")}


## Page `asRaidBench(C, roster)`: the crew that is not in the raid (`roster_cs` = the raid crew's callsigns) and not away on a netrun
## (`away_cs`, "" = none), in id order.
static func raid_bench(crew: Array, roster_cs: Array, away_cs: String) -> Array:
	var out: Array = []
	for o in crew:
		var op: BOperativeState = o
		if roster_cs.has(op.cs) or (away_cs != "" and op.cs == away_cs):
			continue
		out.append(row_of(op))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["oid"]) < int(b["oid"]))
	return out
