class_name ProtoHybridConfig
extends Resource
## Every number of hybrid prototype P4 (docs/design/proto/HYBRID_PROTO.md): P2's slices and buff cards on P3's lane
## board (wheel on the left, waves walking in from the right, one free wheel turn a turn). One .tres per fight; fight 2
## holds its decks (deck name -> {deck_counts, start_hp}).

## The fights the prototype offers, by name (the view's --fight=NAME and its Fight button, the solver's --fight=NAME).
const FIGHTS := {"easy": "res://tools/proto_hybrid/fight_easy.tres",
		"hard": "res://tools/proto_hybrid/fight_hard.tres"}
## The fight order of the view's Fight button.
const FIGHT_ORDER: Array[String] = ["easy", "hard"]
## The fight played when none is named.
const DEFAULT_FIGHT := "easy"
## Slice cards (they install into the socket facing a lane).
const SLICE_KINDS: Array[String] = ["gun", "shield", "sweep", "repel", "decoy"]
## Buff cards (they install nothing): AMP / EXTEND / MIRROR pick a lane, HARDEN / CHARGE / DRAW have no pick.
const BUFF_KINDS: Array[String] = ["amp", "extend", "harden", "mirror", "charge", "draw"]
## Every card kind (the solver's play counts, the card order of the view).
const KINDS: Array[String] = ["gun", "shield", "sweep", "repel", "decoy", "amp", "extend", "harden", "mirror", "charge",
		"draw"]
## Slices whose effect is a shot (AMP multiplies their damage); every other slice is a blocker (AMP multiplies its HP).
const SHOOTERS: Array[String] = ["gun", "sweep"]
## The consistency moves a fight may use ("swap": once a turn discard a card and draw one; "keep": mark a card to stay
## in hand for next turn; "none").
const CONSISTENCY_KINDS: Array[String] = ["swap", "keep", "none"]

## Lanes (rows) = sockets on our wheel. Lane 0 is the top row; the top lane is next to the bottom one (it wraps).
@export var lanes: int = 6
## Columns of distance to the right of the wheel (column 1 is next to it). Enemies enter at the last column.
@export var columns: int = 6
## Player HP at the start of a fight (a deck of `decks` overrides it).
@export var start_hp: int = 20
## Cards drawn up to at the start of every turn.
@export var hand_size: int = 4
## Energy gained at the start of every turn (unspent energy is lost).
@export var energy_per_turn: int = 2
## The deck: card kind -> copies (a deck of `decks` overrides it).
@export var deck_counts: Dictionary = {"gun": 4, "shield": 4}
## Fight 2's deck picker: deck name -> {deck_counts: {kind: copies}, start_hp}. Empty = the fight has one deck.
@export var decks: Dictionary = {}
## The deck order of the view's Deck button ([] = no picker).
@export var deck_order: PackedStringArray = PackedStringArray()
## The deck played when none is named ("" = the fight's own deck_counts).
@export var default_deck: String = ""
## Energy cost per card kind.
@export var card_costs: Dictionary = {"gun": 1, "shield": 1, "sweep": 2, "repel": 1, "decoy": 1, "amp": 1,
		"extend": 1, "harden": 0, "mirror": 1, "charge": 0, "draw": 0}
## HP of a freshly installed slice, per slice kind.
@export var slice_hp: Dictionary = {"gun": 1, "shield": 2, "sweep": 1, "repel": 1, "decoy": 1}
## END TURNs a freshly installed slice works before it goes (after that END TURN's hits); EXTEND adds. The hybrid's key
## lever (PROTO4: P2 used 1, P3 had no lifetime).
@export var slice_life: int = 2
## Damage of one GUN / SWEEP shot.
@export var gun_damage: int = 1
## True: a GUN shoots every enemy of its lane (P2's rule); false: only the nearest one (P3's rule).
@export var gun_fires_all: bool = false
## HP a slice loses to one enemy reaching it.
@export var slice_hit: int = 1
## Wheel steps a turn that cost nothing (net: a step back refunds).
@export var free_rotations: int = 1
## Energy per wheel step beyond the free ones.
@export var rotate_cost: int = 1
## Columns a REPEL pushes its lane's front enemy back at END TURN (capped at the last column).
@export var repel_columns: int = 1
## Buff areas: AMP / EXTEND cover this many adjacent lanes from the picked lane down (wrapping), MIRROR 1; 0 = every
## lane (HARDEN); -1 = no board target (CHARGE, DRAW).
@export var buff_area: Dictionary = {"amp": 2, "extend": 3, "mirror": 1, "harden": 0, "charge": -1, "draw": -1}
## AMP's multiplier (a shooter's damage, a blocker's HP, this END TURN).
@export var amp_mult: int = 2
## Lifetime EXTEND adds.
@export var extend_life: int = 1
## HP HARDEN adds to every slice this END TURN (taken first by the hits).
@export var harden_hp: int = 1
## Energy CHARGE gives at once.
@export var charge_energy: int = 1
## Cards DRAW draws at once.
@export var draw_cards: int = 2
## Enemy kinds: kind -> {hp, hit (HP an empty socket costs), drift (lanes it moves down each step)}.
@export var enemy_types: Dictionary = {"walker": {"hp": 2, "hit": 3, "drift": 0}}
## The waves: enemies per wave, in order; the opening waves stand on the board at the start.
@export var wave_sizes: PackedInt32Array = PackedInt32Array([2, 2, 2, 2, 2, 2, 2, 2])
## The column the first wave starts on; the waves after it stand one column further right each, up to the last column.
@export var first_col: int = 4
## Enemy kind weights (the seed rolls each special enemy's kind).
@export var kind_weights: Dictionary = {"walker": 1}
## The first wave index a non-walker kind may appear in.
@export var special_from_wave: int = 1
## At most this many non-walker enemies in one wave.
@export var special_per_wave: int = 1
## The basic enemy kind.
@export var base_kind: String = "walker"
## The consistency move (CONSISTENCY_KINDS); the view's toggle and --consistency= override it.
@export var consistency: String = "swap"
## Swaps a turn (swap) and their energy cost.
@export var swaps_per_turn: int = 1
@export var swap_cost: int = 0
## Cards that may be marked to stay in hand (keep).
@export var keep_cards: int = 1
## The first hand holds at least this many GUN cards when the deck has them (every enemy starts far out).
@export var opening_guns: int = 1


## Loads fight `name`'s config (an unknown name loads the default fight) with deck `deck` ("" = the fight's default
## deck) and consistency move `consistency` ("" = the fight's own). A deck or consistency other than the file's makes a
## duplicate: the loaded Resource itself is never changed.
static func load_fight(name: String, deck: String = "", consistency_kind: String = "") -> ProtoHybridConfig:
	var path: String = FIGHTS.get(name, FIGHTS[DEFAULT_FIGHT])
	var cfg := load(path) as ProtoHybridConfig
	var d := deck if deck != "" else cfg.default_deck
	var c := consistency_kind if CONSISTENCY_KINDS.has(consistency_kind) else cfg.consistency
	if (d == "" or not cfg.decks.has(d)) and c == cfg.consistency:
		return cfg
	var out := cfg.duplicate(true) as ProtoHybridConfig
	if d != "" and cfg.decks.has(d):
		var spec: Dictionary = cfg.decks[d]
		out.deck_counts = (spec.get("deck_counts", cfg.deck_counts) as Dictionary).duplicate()
		out.start_hp = int(spec.get("start_hp", cfg.start_hp))
	out.consistency = c
	return out


## Energy cost of card `kind`.
func cost_of(kind: String) -> int:
	return int(card_costs.get(kind, 1))


## HP of a fresh slice of `kind`.
func hp_of(kind: String) -> int:
	return int(slice_hp.get(kind, 1))


## True for a buff card (installs nothing).
func is_buff(kind: String) -> bool:
	return BUFF_KINDS.has(kind)


## Buff `kind`'s area (lanes covered; 0 = every lane; -1 = no board target).
func area_of(kind: String) -> int:
	return int(buff_area.get(kind, -1))


## The stats of enemy `kind` ({hp, hit, drift}).
func enemy_type(kind: String) -> Dictionary:
	return enemy_types.get(kind, enemy_types.get(base_kind, {"hp": 2, "hit": 3, "drift": 0}))


## Energy the net wheel turn `steps` (this turn, signed) costs.
func rotation_cost(steps: int) -> int:
	return maxi(absi(steps) - free_rotations, 0) * rotate_cost


## The deck's start HP for deck `name` ("" or unknown = this config's).
func deck_hp(name: String) -> int:
	return int((decks.get(name, {}) as Dictionary).get("start_hp", start_hp))
