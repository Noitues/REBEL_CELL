class_name FwWedge
extends RefCounted
## One wedge of the four-wedge wheel (runtime state; the engine's `w`). Owner "P" (yours) or "C" (the corp's).

var o: String = "C"
## The wedge's own type name (HEAL, DEFEND, STATUS, ATTACK).
var t: String = "ATTACK"
var hp: int = 0
var max_hp: int = 0
var blk: int = 0
## Block that stays through the wedge's side's next block reset.
var kb: int = 0
## Status counts by status id (VIRUS, JAM, MARK, HAYWIRE).
var st: Dictionary = {}
## Immunities by status id.
var res: Dictionary = {}
## Buff card ids sitting on the wedge, in the order they were put there.
var b: PackedStringArray = PackedStringArray()
## Just taken: sits out until the next turn.
var fl: bool = false
## Guard flags: reflect, counter, mirror, drain; hw = HARDWIRE; sd = corp mode for the turn (0 none, 1 WALL MODE, 2 FIELD MEDIC, 3 TURRET MODE, 4 SIGNAL MODE); core = the operative.
var rf: bool = false
var cm: bool = false
var mir: bool = false
var dr: bool = false
var hw: bool = false
var sd: int = 0
var core: bool = false
## Buffs taken from a corp wedge for next turn (dead path in the engine, kept for the digest layout's sake).
var sto: PackedStringArray = PackedStringArray()
## Unused counter that the digest layout still carries.
var fu: int = 0
## v24 FIELD REFIT: turns a changed corp wedge (a mode card of yours on it) stays changed (`sd` clears when this is 0); in the board digest.
var sr: int = 0
## v26 (ENGINE_ORDER L): turns the wedge is SEALED (0 = not; a sealed wedge does not act and nothing targets or changes it) and a SAPPER assist's charge.
var sl: int = 0
var ch: int = 0


## A fresh wedge with every status at 0.
static func make(owner: String, type_name: String, health: int, status_ids: PackedStringArray) -> FwWedge:
	var w := FwWedge.new()
	w.o = owner
	w.t = type_name
	w.hp = health
	w.max_hp = health
	for k in status_ids:
		w.st[k] = 0
	return w


func copy() -> FwWedge:
	var w := FwWedge.new()
	w.o = o
	w.t = t
	w.hp = hp
	w.max_hp = max_hp
	w.blk = blk
	w.kb = kb
	w.st = st.duplicate()
	w.res = res.duplicate()
	w.b = b.duplicate()
	w.fl = fl
	w.rf = rf
	w.cm = cm
	w.mir = mir
	w.dr = dr
	w.hw = hw
	w.sd = sd
	w.core = core
	w.sto = sto.duplicate()
	w.fu = fu
	w.sr = sr
	w.sl = sl
	w.ch = ch
	return w
