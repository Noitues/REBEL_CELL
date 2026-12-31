class_name TakeoverState
extends RefCounted
## The whole state of one Takeover fight (page `s` of `newFight`): the wheel, the piles, the runner, the
## statuses, marks / charges / walls / seals and the per-turn counters. Pure data: TakeoverRules and the
## operation handlers change it; views only read it. `copy()` is the forecast's copy (S4) and the undo.

const N := 12

var cfg: TakeoverFightConfig = null
## The fight stream (page `s.rng`); the spin and escalation streams derive from `iseed`.
var rng: ProtoRng = null
var iseed: int = 0
var turn: int = 1
var rot: int = 0
var segs: Array[TakeoverSegmentState] = []
## Pointer intent display (page `s.intent` / `s.intent2`): the spins of turns 1..n, generated on demand.
var intent: Array[int] = []
var intent2: Array[int] = []
## v42 opening rule: the spin sequence starts this many steps further along (spin index = turn index + spin_off;
## page `s.spinOff`); the guard's verdict: the shift used (-1 = no start point passed) and the start-segment
## integrity it added (page `s.openShift` / `s.openHp`).
var spin_off: int = 0
var open_shift: int = 0
var open_hp: int = 0
var en: int = 0
var bonus_e: int = 0
var free_n: int = 0
var esc_steps: int = 0
var esc_order: PackedStringArray = PackedStringArray()
var bonus_d: int = 0
var draw_pen: int = 0
var jam: bool = false
var nudge: int = 0
var rev: bool = false
var blackout: bool = false
var stall: bool = false
var esc_delay: int = 0
var esc_d: int = 0
## Runner statuses and wheel (corp) statuses: id -> value (int; ADAPT holds a source name).
var rs: Dictionary = {}
var cs: Dictionary = {}
## Marked segment indexes -> 1.
var marks: Dictionary = {}
## Delayed charges (TIME BOMB / TIME LOCK): Dictionaries in the page's shape.
var charges: Array = []
## Corp walls (WALL) and player walls (PWALL): page entries.
var walls: Array = []
var pw: Array = []
var sealed: Array = []
var disarm: Array = []
var perm_dis: Array = []
var scram: Array = []
var lockon: Array = []
## Guard per segment index, countermeasure per index.
var guard: Dictionary = {}
var cm: Dictionary = {}
var bulwark: int = 0
## Active POWERs: card proto id -> stacks.
var powers: Dictionary = {}
## Cards played this turn per kind.
var kinds: Dictionary = {}
var deck: TakeoverDeckState = TakeoverDeckState.new()
var outcome: String = ""
## "play" | "end".
var ph: String = "play"
var chain: int = 0
var chain_e: int = 0
## Boss phase (1..3).
var bp: int = 1
var rhp: int = 0
var rhp_max: int = 0
var brood_sp: int = 0
var brood_given: int = 0
## Per-turn and per-fight flags of the engine that have no field of their own yet: page name -> value.
## (S3 keeps the rarely used ones here so the state stays serializable; S4 may promote them.)
var flags: Dictionary = {}
## True while an area card's ops run (page `s.aoe`: the card has the area tag).
var aoe: bool = false
## True while draw() runs (the page's `s.drawing`: an empty pile reshuffles only then or at END TURN).
var drawing: bool = false
## SY26 (page `s.b1`): the AUTOCLAVE state, {} on every other fight (see TakeoverBoss1). `held` may be changed by a dev
## panel between END TURNs (not a move).
var b1: Dictionary = {}
## SY28 (G1b, page g1Init; only read with cfg.g1): the area payload's hit wedges (RESONANCE), the SIGNAL BOOST scrambles carried
## {wedge: turns}, HEADHUNTER paid, the credits the talents earned this fight, OVERSEER payloads used, the CHAIN RUNNER discount,
## EDGE used this turn, a CORE-signature rule acted on this hit, the payload being played, STATIC BURST's shield skip, a WRECKER
## repeat running.
var g1ag: Array = []
var g1sx: Dictionary = {}
var g1_head_done: bool = false
var g1cr: int = 0
var g1ov: int = 0
var g1cd: int = 0
var g1edge: bool = false
var g1sig: bool = false
var g1card: TakeoverCardState = null
var g1ign: bool = false
var g1wr_now: bool = false
## SY30 (G3, page `s.asU` / `s.asFree` / `s.asHit`, only with cfg.assists): the uses each bench operative has spent {oid: n}, BANKER's rider (the next
## payload costs 0), and true while a GUNNER assist's hit runs (no talent, implant, GUNNER first-hit or AP ROUNDS rule reads it as a card hit).
var as_u: Dictionary = {}
var as_free: int = 0
var as_hit: bool = false


## Number of segments the runner owns.
func owned() -> int:
	var n: int = 0
	for g in segs:
		if g.is_ours():
			n += 1
	return n


## Page `mod(a)`: a wheel index in [0, N).
static func wrap(a: int) -> int:
	return ((a % N) + N) % N


## A deep copy (the forecast runs the resolver on one).
func copy() -> TakeoverState:
	var s := TakeoverState.new()
	for p in get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var n: String = p["name"]
		var v: Variant = get(n)
		if v is Array or v is Dictionary:
			s.set(n, v.duplicate(true))
		else:
			s.set(n, v)
	s.cfg = cfg
	s.rng = rng.copy() if rng != null else null
	var sg: Array[TakeoverSegmentState] = []
	for g in segs:
		sg.append(g.copy())
	s.segs = sg
	s.deck = deck.copy()
	return s
