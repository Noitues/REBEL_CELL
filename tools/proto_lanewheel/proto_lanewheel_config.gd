class_name ProtoLaneWheelConfig
extends Resource
## Every number of lane wheel prototype P3 (docs/design/proto/LANEWHEEL_PROTO.md): one .tres per fight.

## The fights the prototype offers, by name (the view's --fight=NAME and its fight button, the solver's --fight=NAME).
const FIGHTS := {"easy": "res://tools/proto_lanewheel/fight_easy.tres",
		"hard": "res://tools/proto_lanewheel/fight_hard.tres"}
## The fight order of the view's fight button.
const FIGHT_ORDER: Array[String] = ["easy", "hard"]
## The fight played when none is named.
const DEFAULT_FIGHT := "easy"
## Slice cards (they install into the socket facing a lane).
const SLICE_KINDS: Array[String] = ["gun", "shield"]
## Ability cards (they act on the incoming side at once): PUSH a lane's front enemy back, SHIFT a column one lane.
const ABILITY_KINDS: Array[String] = ["push", "shift"]

## Lanes (rows) = sockets on our wheel. Lane 0 is the top row; the top lane is adjacent to the bottom one (it wraps).
@export var lanes: int = 6
## Columns of distance to the right of the wheel (column 1 is next to it). Enemies enter at the last column.
@export var columns: int = 6
## Player HP at the start of a fight.
@export var start_hp: int = 20
## Cards drawn up to at the start of every turn.
@export var hand_size: int = 3
## Energy gained at the start of every turn (unspent energy is lost).
@export var energy_per_turn: int = 2
## The deck: card kind -> copies.
@export var deck_counts: Dictionary = {"gun": 4, "shield": 4}
## Energy cost per card kind.
@export var card_costs: Dictionary = {"gun": 1, "shield": 1, "push": 1, "shift": 1}
## HP of a freshly installed slice, per slice kind.
@export var slice_hp: Dictionary = {"gun": 1, "shield": 2}
## Damage of one GUN shot (each END TURN, at the nearest enemy of its lane).
@export var gun_damage: int = 1
## Wheel steps a turn that cost nothing (net: a step back refunds).
@export var free_rotations: int = 1
## Energy per wheel step beyond the free ones.
@export var rotate_cost: int = 1
## Columns PUSH moves its enemy back (capped at the last column).
@export var push_columns: int = 1
## Lanes SHIFT moves the enemies of its column (+1 = down, wrapping).
@export var shift_lanes: int = 1
## Enemy kinds: kind -> {hp, hit (HP an empty socket costs), drift (lanes it moves down each step)}.
@export var enemy_types: Dictionary = {"walker": {"hp": 2, "hit": 3, "drift": 0}}
## The waves: enemies per wave, in order; wave 0 is on the board at the start.
@export var wave_sizes: PackedInt32Array = PackedInt32Array([2, 2, 2, 2, 2, 2, 2, 2])
## The column the first wave starts on; the waves after it stand one column further right each, up to the last column,
## so the board opens populated (a wave a column) and the next wave enters at the last column at the first END TURN.
@export var first_col: int = 4
## Enemy kind weights per wave: kind -> weight (the seed rolls each enemy's kind).
@export var kind_weights: Dictionary = {"walker": 1}
## The first wave index a non-walker kind may appear in.
@export var special_from_wave: int = 1
## At most this many non-walker enemies in one wave.
@export var special_per_wave: int = 1
## Hand floor: every hand holds at least this many slice cards (GUN / SHIELD) when the deck and discard still have
## them; an ability drawn past the floor goes to the discard and the next card is drawn instead (0 = off).
@export var min_slice_cards: int = 0
## The basic enemy kind.
@export var base_kind: String = "walker"


## Loads fight `name`'s config (an unknown name loads the default fight).
static func load_fight(name: String) -> ProtoLaneWheelConfig:
	var path: String = FIGHTS.get(name, FIGHTS[DEFAULT_FIGHT])
	return load(path) as ProtoLaneWheelConfig


## Energy cost of card `kind`.
func cost_of(kind: String) -> int:
	return int(card_costs.get(kind, 1))


## HP of a fresh slice of `kind`.
func hp_of(kind: String) -> int:
	return int(slice_hp.get(kind, 1))


## True for an ability card (acts on the incoming side, installs nothing).
func is_ability(kind: String) -> bool:
	return ABILITY_KINDS.has(kind)


## The stats of enemy `kind` ({hp, hit, drift}).
func enemy_type(kind: String) -> Dictionary:
	return enemy_types.get(kind, enemy_types.get(base_kind, {"hp": 2, "hit": 3, "drift": 0}))


## Energy the net wheel turn `steps` (this turn, signed) costs.
func rotation_cost(steps: int) -> int:
	return maxi(absi(steps) - free_rotations, 0) * rotate_cost
