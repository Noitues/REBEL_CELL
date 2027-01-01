class_name TakeoverEvent
extends RefCounted
## What one action of a Takeover fight did (page `newEv()`): the segments it took and flipped, the ones taken
## during END TURN (`fresh`: they do nothing until the next END TURN), the segments that fired, the hits a
## GUARD blocked, and the act in progress (who is acting: a card, your segment firing, a corp protocol).
## Transient: built per card play (or per END TURN in S4), never saved. S4's forecast trace records into it.

const SIDE_US := "us"
const SIDE_CORP := "corp"

var took: Array[int] = []
var flips: Array[int] = []
var fresh: Array[int] = []
var fired: Array[int] = []
## GUARD blocks: {i, d}.
var gb: Array[Dictionary] = []
## Why the last hit did no damage ("" = it did): GUARD, SEALED, BULWARK, "cut to 0".
var blk: String = ""
## The act in progress: side ("" none, "us", "corp"), segment (-1 = a card), segment type.
var act_side: String = ""
var act_i: int = -1
var act_type: String = ""
## Health the player paid for a unique at play (page ev.uqHp).
var uq_hp: int = 0
## Per-END-TURN once flags of the hooks (page ev.dm and the like): key -> true.
var once: Dictionary = {}
## True while a spike fire runs (page ev.inSpk): it never triggers another spike.
var in_spike: bool = false

# ---- END TURN (slice S4: TakeoverResolver; page newEv fields of resolve) ----
## The turn the END TURN resolved (page ev.t0).
var t0: int = 0
## Segments the pointers landed on (each pass, pointer order) and the extra fires (GHOST, boss CORE, LOCK ON).
var ptr: Array[int] = []
var extra: Array[int] = []
## PRP2 (CB22): your wedges a pointer landed on this END TURN (they fire `pointed_acts` times; ascending segment id).
var pointed: Array[int] = []
## Armed corp types: {i (-1 = escalation), type, pass, esc}; types run (in order) and types disarmed.
var arm: Array[Dictionary] = []
var ran: Array[String] = []
var dis: Array[String] = []
## SY35 (CORPACT, lever corpAllAct 1; page `ev.cmark` / `ev.cstun` / `ev.cn`): corp wedges a pass-1 pointer marked (their pass-2 pointer adds no
## second double), corp wedges a STUN stopped (they do not act again this END TURN), and the activations that really ran per corp wedge
## (wedge index -> count; the forecast markers and the wedge tooltip read it).
var cmark: Array[int] = []
var cstun: Array[int] = []
var cn: Dictionary = {}
## Escalation step number this END TURN, whether it applies (+escHp), and the damage ramp step.
var esc: int = 0
var esc_step: bool = false
var ramp: int = 0
## The spins (spin2 = -1000 when the wheel has no second spin).
var spin: int = 0
var spin2: int = SPIN_NONE
## The counterattack per hit (page ev.counter).
var counter: int = 0
## Unspent energy OVERCHARGE turned into integrity (page ev.oc).
var oc: int = 0
## Health terms of healthTick (A5): baseline health, segments lost (own0 us -> corp now), the cost, BURN cards,
## TRACED doubling, SHROUD absorbed, the plan's CRUSH / WAVE penalty, the direct trace, thrown out, the result.
var hp0: int = 0
var hp1: int = 0
var hp_lost: int = 0
var hp_segs: Array[int] = []
var hp_cost: int = 0
var burn: int = 0
var traced: bool = false
var shrouded: int = 0
var crush_pen: int = 0
var trace_hp: int = 0
var thrown: bool = false
var hp_wipe: int = 0
var dead: bool = false
## Walls and seals that fell / rose this END TURN; the boss phase changes (2: purge, 3).
var walls_down: Array = []
var walls_up: Array = []
var seals_down: Array = []
var seals_up: Array = []
var purge: bool = false
## SY26 (page ev.b1x / ev.b1): the wedges an AUTOCLAVE barrier crossing took this END TURN (ascending, per spin) and what each
## lost: {i, own, virus, st, mark, guard, cm, charges, regain} (only wedges that lost something).
var b1x: Array = []
var b1: Array[Dictionary] = []
var p3: bool = false
## The source label of the act in progress (page ev.src) and why each segment was retaken: index -> label.
var src: String = ""
var cause: Dictionary = {}
## The per-segment contribution trace (TakeoverForecast reads it): one entry per change, in resolution order:
## {n: "step.order", step, order, src, src_seg, label, target, kind (damage | heal | virus | flip | health), amount}.
var trace: Array[Dictionary] = []
## FXW1: the moments of the resolution that change no number, so `trace` (board changes only) never carries them: a hit stopped by a
## seal / BULWARK, a FIREWALL's cut, a charge counting down, a status expiring. {at (index of the next trace entry: the stop
## happened after trace[at - 1]), step, kind (STOP_*), seg (-1 = none), amount, id}. Recorded as the resolver runs, never read by it.
var stops: Array[Dictionary] = []
var _tr_order: Dictionary = {}

const STOP_SEAL := "seal"
const STOP_BULWARK := "bulwark"
const STOP_FIREWALL := "firewall"
const STOP_TICK := "tick"
const STOP_EXPIRE := "expire"
## A wedge's second (or later) firing in one pointer pass (PRP2 "x2"); `amount` = which firing it is.
const STOP_DOUBLE := "double"

const SPIN_NONE := -1000


## A fresh event with a card act (side us, segment -1).
static func for_card() -> TakeoverEvent:
	var ev := TakeoverEvent.new()
	ev.act_side = SIDE_US
	ev.act_i = -1
	return ev


## True when the act in progress is a card being played.
func is_card_act() -> bool:
	return act_side == SIDE_US and act_i == -1


## Saves the act (to restore after a nested act).
func push_act(side: String, i: int, type: String) -> Array:
	var prev: Array = [act_side, act_i, act_type]
	act_side = side
	act_i = i
	act_type = type
	return prev


## Restores an act saved by push_act.
func pop_act(prev: Array) -> void:
	act_side = prev[0]
	act_i = prev[1]
	act_type = prev[2]


## A snapshot of the board for the trace (begin_act / end_act around each act of the resolver).
static func board(s: TakeoverState) -> PackedInt32Array:
	var b := PackedInt32Array()
	for g in s.segs:
		b.append(g.hp)
		b.append(g.virus)
		b.append(1 if g.is_ours() else 0)
	b.append(s.rhp)
	return b


## Records what changed since snapshot `b0` as trace entries of A3 step `step` (source kind `src_kind`, acting
## segment `src_seg` (-1 = none), its label).
func record(s: TakeoverState, b0: PackedInt32Array, step: int, src_kind: String, src_seg: int, label: String) -> void:
	var b1: PackedInt32Array = board(s)
	for i in s.segs.size():
		var o: int = i * 3
		if b1[o + 2] != b0[o + 2]:
			_add(step, src_kind, src_seg, label, i, "flip", b1[o + 2])
		var dh: int = b1[o] - b0[o]
		if dh != 0:
			_add(step, src_kind, src_seg, label, i, "damage" if dh < 0 else "heal", absi(dh))
		var dv: int = b1[o + 1] - b0[o + 1]
		if dv != 0:
			_add(step, src_kind, src_seg, label, i, "virus", dv)
	var dr: int = b1[b1.size() - 1] - b0[b0.size() - 1]
	if dr != 0:
		_add(step, src_kind, src_seg, label, -1, "health", dr)


## Records a stop (see `stops`) at the current place in the trace.
func add_stop(step: int, kind: String, seg: int, amount: int = 0, id: String = "") -> void:
	stops.append({"at": trace.size(), "step": step, "kind": kind, "seg": seg, "amount": amount, "id": id})


func _add(step: int, src_kind: String, src_seg: int, label: String, target: int, kind: String, amount: int) -> void:
	var o: int = int(_tr_order.get(step, 0)) + 1
	_tr_order[step] = o
	trace.append({"n": "%d.%d" % [step, o], "step": step, "order": o, "src": src_kind, "src_seg": src_seg, "label": label,
		"target": target, "kind": kind, "amount": amount})
