class_name FwState
extends RefCounted
## One four-wedge fight in progress: the wheel of 12 wedges, hand / deck / energy, powers, the integrity mode and the fight's own random
## stream. Pure data (no Node); a fight copies with copy() so a forecast resolves on a copy.

const MODE_CORE: String = "core"
const MODE_BLOCK: String = "block"

var enemy_id: String = ""
var family: String = ""
var seed_value: int = 1
var rng: FwRng = null
var turn: int = 1
var rot: int = 0
var energy: int = 0
var enrage: int = 0
var outcome: String = ""
var wedges: Array[FwWedge] = []
var hand: Array[String] = []
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
## Powers in play: card id -> 1.
var powers: Dictionary = {}
var spoils: int = 0
var draw_bonus: int = 0
var reveal: bool = false
var show_next: bool = false
var recycle_card: String = ""
var anchor: bool = false
var belt_used: int = 0
var mode: String = ""
var integrity: int = 0
var integrity_shields: int = 0
var down: bool = false
var life: int = 0
## v25 (ENGINE_ORDER K): a guided fight (a `guide` enemy; the first moves are forced) and how many of its steps are done (in the digest).
var guide: bool = false
var gi: int = 0
## v26 (ENGINE_ORDER L): bench assists left by class (class -> count; in the digest) and the boss's state {ph, p3, cur, out, off} ({} = no boss).
var as_left: Dictionary = {}
var bz: Dictionary = {}
## v22 (ENGINE_ORDER I9): fight inputs for a harder fight (an elite), never change in a fight, not in the digest: every corp wedge has this much more
## health and max; enrage starts this many turns earlier. 0 = off.
var corp_hp_bonus: int = 0
var enrage_shift: int = 0
## Talents and implants (v20, ENGINE_ORDER G): the FIGHT-state perk ids held (id -> 1), this turn's counters (emptied when the wheel turns),
## this fight's counters, credits the fight earned, and how many cards cost 1 less this turn (CHAIN RUNNER).
var pk: Dictionary = {}
var tk: Dictionary = {}
var fk: Dictionary = {}
var cred: int = 0
var disc: int = 0
## GHOST POINTER: the wheel position of the extra needle that counts for your wedges only (-1 = not held).
var ghost_pos: int = -1
## Resolver scratch (set and cleared inside one SEND IT; nothing of it carries between turns): your DELAY wedges for the late step
## ([{i, info, n}]), the BREACH queue, wedges already acted this side, KILL LIST's used-this-turn flag, PREDATOR's fixed target (-2 = live).
var late: Array = []
var queue: Array[int] = []
var done: Dictionary = {}
var kill_list_used: bool = false
var pred_target: int = -2
## FUSE WIRE: the late step already ran this SEND IT.
var late_done: bool = false
## v21 (ENGINE_ORDER H, CROSSFIRE NEXUS): the wheel as it stood when SEND IT started, {"c": the corp's first ATTACK wedge, "t": {slot: what that
## wedge of yours reaches as an ATTACK}}; empty outside SEND IT (the engine's null). Not in the digest.
var sn: Dictionary = {}
## FWB8 playback trace (not copied, not in the digest, no rule reads it): when `tracing` is on, FwResolver.emit appends a copy of the
## state after each SEND IT event to `trace`.
var tracing: bool = false
var trace: Array[FwState] = []


func copy() -> FwState:
	var s := FwState.new()
	s.enemy_id = enemy_id
	s.family = family
	s.seed_value = seed_value
	s.rng = FwRng.new()
	s.rng.state = rng.state
	s.rng.step = rng.step
	s.turn = turn
	s.rot = rot
	s.energy = energy
	s.enrage = enrage
	s.outcome = outcome
	for w in wedges:
		s.wedges.append(w.copy())
	s.hand = hand.duplicate()
	s.draw_pile = draw_pile.duplicate()
	s.discard_pile = discard_pile.duplicate()
	s.powers = powers.duplicate()
	s.spoils = spoils
	s.draw_bonus = draw_bonus
	s.reveal = reveal
	s.show_next = show_next
	s.recycle_card = recycle_card
	s.anchor = anchor
	s.belt_used = belt_used
	s.mode = mode
	s.integrity = integrity
	s.integrity_shields = integrity_shields
	s.down = down
	s.life = life
	s.guide = guide
	s.gi = gi
	s.as_left = as_left.duplicate()
	s.bz = bz.duplicate(true)
	s.corp_hp_bonus = corp_hp_bonus
	s.enrage_shift = enrage_shift
	s.pk = pk.duplicate()
	s.tk = tk.duplicate()
	s.fk = fk.duplicate()
	s.cred = cred
	s.disc = disc
	s.ghost_pos = ghost_pos
	s.sn = sn.duplicate(true)
	return s


## Position on the wheel of slot `i` (the needles sit at fixed positions).
func pos(i: int, cfg: FwConfigData) -> int:
	return posmod(i + rot, cfg.wedges)


## Is slot `i` under a needle?
func pointed(i: int, cfg: FwConfigData) -> bool:
	var p: int = pos(i, cfg)
	return cfg.needles.has(p) or (ghost_pos >= 0 and wedges[i].o == "P" and p == ghost_pos)


## Wedges owned by `o` ("P" / "C").
func owned(o: String) -> int:
	var n: int = 0
	for w in wedges:
		if w.o == o:
			n += 1
	return n
