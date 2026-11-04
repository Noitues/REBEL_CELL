class_name ProtoConfig
extends Resource
## Every number of combat prototype P1 (docs/design/proto/COMBAT_PROTO.md). Read-only at runtime: the rules copy what
## they need into ProtoState. Tune between playtests by editing proto_config.tres.
## Tuning history: docs/design/proto/COMBAT_PROTO_TUNING.md (PROTO1 iteration 1 and 2).

## Sectors around the tower (each ring has this many; the tower has this many slices).
@export var sectors: int = 6
## The tower's slices in order, clockwise from slice 0: "GUN", "SHIELD" or "" (blank).
@export var tower_layout: PackedStringArray = PackedStringArray(["GUN", "GUN", "SHIELD", "GUN", "SHIELD", ""])
## Player HP at the start of a fight.
@export var start_hp: int = 44
## Cards drawn up to at the start of every turn.
@export var hand_size: int = 4
## Energy gained at the start of every turn (unspent energy is lost).
@export var energy_per_turn: int = 2
## The deck: card kind -> copies.
@export var deck_counts: Dictionary = {"zap": 3, "shove": 2, "brace": 2}
## Energy cost per card kind.
@export var card_costs: Dictionary = {"zap": 1, "shove": 1, "brace": 1}
## Drone HP.
@export var drone_hp: int = 4
## HP a landing drone costs when the slice it faces does not block.
@export var drone_hit: int = 3
## HP a drone that lands on a blocking slice (SHIELD or Brace) still costs ("chip"). 0 = a block stops it all.
@export var shield_chip: int = 0
## Tower steps per turn that cost nothing; each further step costs `extra_turn_cost` energy.
@export var free_turns: int = 1
## Energy one tower step costs after the free ones.
@export var extra_turn_cost: int = 1
## Waves in a fight (wave 1 stands on OUTER at the start; each END TURN brings the next one).
@export var wave_count: int = 7
## Drones per wave.
@export var wave_size: int = 4
## The steps an OUTER drone may print (sectors it turns while stepping in; + is clockwise).
@export var drone_steps: PackedInt32Array = PackedInt32Array([-1, 0, 1])
## True: two drones of one wave never step into the same INNER sector (sector generation only, not a rule).
@export var distinct_landing_sectors: bool = true
## PROTO1e: true = an INNER drone hits each END TURN and STAYS until killed; false = it is gone after it lands (old rules).
@export var persist_drones: bool = true
## PROTO1e: true = one drone per INNER sector; an OUTER drone whose target INNER sector is held waits on OUTER.
@export var one_per_inner: bool = true
## Damage of one GUN slice's shot.
@export var gun_damage: int = 1
## Zap damage.
@export var zap_damage: int = 2
## Damage each of two drones takes when a Shove pushes one into the other.
@export var shove_bump_damage: int = 2

## END TURN playback: seconds per step (guns fire, INNER lands, OUTER steps in, the next wave). Skipped by a click or
## Space, and in headless runs; the board always ends in the resolved state.
@export var playback_seconds: PackedFloat32Array = PackedFloat32Array([0.4, 0.4, 0.35, 0.35])


## The cost of card `kind` (0 when unknown).
func cost_of(kind: String) -> int:
	return int(card_costs.get(kind, 0))
