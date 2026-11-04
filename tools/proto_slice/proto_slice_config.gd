class_name ProtoSliceConfig
extends Resource
## Every number of slice prototype P2 (docs/design/proto/SLICE_PROTO.md): the tower starts empty and the cards are the
## slices you install. Read-only at runtime: the rules copy what they need into ProtoSliceState. Tune between playtests by
## editing proto_slice_config.tres; the solver log is docs/design/proto/SLICE_PROTO_TUNING.md.

## Sockets on the tower = sectors on each ring. Socket i faces sector i (the tower never rotates).
@export var sectors: int = 6
## Player HP at the start of a fight.
@export var start_hp: int = 36
## Cards drawn up to at the start of every turn.
@export var hand_size: int = 3
## Energy gained at the start of every turn (unspent energy is lost).
@export var energy_per_turn: int = 2
## The deck: card kind ("gun" / "shield") -> copies.
@export var deck_counts: Dictionary = {"gun": 4, "shield": 4}
## Energy cost per card kind.
@export var card_costs: Dictionary = {"gun": 1, "shield": 1}
## HP of a freshly installed slice, by card kind (designer sketch: GUN 1, SHIELD 2).
@export var slice_hp: Dictionary = {"gun": 1, "shield": 2}
## Damage of one GUN slice's shot.
@export var gun_damage: int = 1
## True: a GUN shoots EVERY drone in its sector each END TURN (INNER first, then OUTER); false: only the nearest one.
@export var gun_fires_all: bool = false
## Drone HP.
@export var drone_hp: int = 2
## Damage an INNER drone deals to the installed slice it faces (the excess never carries over to the player).
@export var drone_hit: int = 1
## HP the player loses when an INNER drone hits an EMPTY socket.
@export var breach_cost: int = 3
## True: a drone is gone once it has hit (a slice or the player). False: it stays on INNER and hits again every END TURN
## until a gun kills it.
@export var drone_consumed: bool = true
## Waves in a fight (wave 1 stands on OUTER at the start; each END TURN brings the next one).
@export var wave_count: int = 6
## Drones per wave.
@export var wave_size: int = 4
## Lanes: the waves use only this many sectors at a time (0 = every sector). The lanes are marked on the board.
@export var lane_count: int = 0
## Every this many waves, `lane_shift` lanes are swapped for new sectors (0 = the lanes never change).
@export var lane_shift_every: int = 0
## Lanes swapped at each shift.
@export var lane_shift: int = 1
## The steps an OUTER drone may print (sectors it turns while stepping in; + is clockwise). [0] = straight in.
@export var drone_steps: PackedInt32Array = PackedInt32Array([0])
## True: two drones of one wave never step into the same INNER sector (sector generation only, not a rule).
@export var distinct_landing_sectors: bool = true
## The fight is lost when it is still going after this many turns (0 = no limit). Only matters when drones stay.
@export var turn_limit: int = 0

## END TURN playback: seconds per step (guns fire, INNER hits, OUTER steps in, the next wave). Skipped by a click or
## Space, and in headless runs; the board always ends in the resolved state.
@export var playback_seconds: PackedFloat32Array = PackedFloat32Array([0.4, 0.45, 0.35, 0.35])


## The cost of card `kind` (0 when unknown).
func cost_of(kind: String) -> int:
	return int(card_costs.get(kind, 0))


## The HP a freshly installed slice of card `kind` has.
func hp_of(kind: String) -> int:
	return int(slice_hp.get(kind, 1))
