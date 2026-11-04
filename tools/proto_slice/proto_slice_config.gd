class_name ProtoSliceConfig
extends Resource
## Every number of slice prototype P2 (docs/design/proto/SLICE_PROTO.md): the tower starts empty and the cards are the
## slices you install. Read-only at runtime: the rules copy what they need into ProtoSliceState. One resource per fight
## (FIGHTS: fight_easy.tres = fight 1, fight_hard.tres = fight 2); tune between playtests by editing them; the solver log
## is docs/design/proto/SLICE_PROTO_TUNING.md.

## The configs the prototype offers, by name (the view's --fight=NAME, the solver's --fight=NAME). PROTO2f: three themed
## fight-2 decks (same enemy side as fight 2, another deck); PROTO2g: they are fight 2's deck choice (DECKS), and their
## old names stay as aliases.
const FIGHTS := {"easy": "res://tools/proto_slice/fight_easy.tres", "hard": "res://tools/proto_slice/fight_hard.tres",
		"hard_guns": "res://tools/proto_slice/fight_hard_guns.tres",
		"hard_shields": "res://tools/proto_slice/fight_hard_shields.tres",
		"hard_tempo": "res://tools/proto_slice/fight_hard_tempo.tres"}
## The fight order of the view's fight button (PROTO2g: fight 1 and fight 2; fight 2's deck is picked apart).
const FIGHT_ORDER: Array[String] = ["easy", "hard"]
## Fight 2's decks (PROTO2g, designer: "make each themed deck an option to choose"): deck name -> its config in FIGHTS
## (each deck keeps its own start HP). The view's deck button, --deck=NAME, the play harness and the solver use them.
const DECKS := {"main": "hard", "guns": "hard_guns", "shields": "hard_shields", "tempo": "hard_tempo"}
## The deck button's cycle order.
const DECK_ORDER: Array[String] = ["main", "guns", "shields", "tempo"]
## The deck fight 2 starts with.
const DEFAULT_DECK := "main"
## The fight played when none is named.
const DEFAULT_FIGHT := "easy"
## The base drone kind (its HP and hit are drone_hp / drone_hit).
const BASE_DRONE := "drone"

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
## Other drone kinds: kind -> {"hp": int, "hit": int}. A hit of N takes N slice HP, or costs N x breach_cost on an
## empty socket.
@export var drone_types: Dictionary = {}
## Drones of other kinds per wave: kind -> count (they replace base drones; which ones is rolled from the fight's seed).
@export var wave_mix: Dictionary = {}
## The first wave (0-based) that carries `wave_mix` drones (earlier waves are base drones only).
@export var mix_first_wave: int = 0
## Slice lifetime (lever LIFE): card kind -> END TURNs a freshly installed slice lasts (0 = until destroyed or replaced).
## A slice with 1 left expires at this END TURN, after the hits.
@export var slice_life: Dictionary = {"gun": 0, "shield": 0}
## Lever LOCK: false = a card goes only into an EMPTY socket (a slice can't be replaced; the socket frees when it breaks).
@export var replace_allowed: bool = true
## Lever HOLD: true = the card of an installed slice stays with it (out of the deck) until the slice leaves its socket
## (destroyed, replaced or expired); then the card goes to the discard.
@export var slice_holds_card: bool = false
## Buff cards (PROTO2e): card kind -> the area it picks. N > 0: N adjacent sockets clockwise from the socket picked (an
## arc; AMP 2 = a third of the tower, EXTEND 3 = half); 0: every socket (no pick); -1: no board target (it acts at
## once, e.g. CHARGE, DRAW). A kind not listed here is a slice card.
@export var buff_area: Dictionary = {"amp": 2, "extend": 3, "harden": 0, "mirror": 1, "charge": -1, "draw": -1}
## AMP: a slice in its arc has its effect (a gun's damage, a blocker's HP) times `amp_mult`, plus `amp_plus`, this END
## TURN. (x2 = mult 2 plus 0; "+1" = mult 1 plus 1.)
@export var amp_mult: int = 2
@export var amp_plus: int = 0
## EXTEND: END TURNs of lifetime added to each slice in its arc (it persists; a slice with no lifetime is unchanged).
@export var extend_life: int = 1
## HARDEN: HP added to each slice in its area for this END TURN (taken first by the hits, gone after).
@export var harden_hp: int = 1
## CHARGE (candidate): energy gained when played.
@export var charge_energy: int = 1
## DRAW (candidate): cards drawn when played.
@export var draw_cards: int = 2
## Hand floor (PROTO2f lever): the turn's hand holds at least this many slice cards when the deck has them. Drawing
## the hand, a buff drawn while the hand has no buff room left (hand_size - min_slice_cards buffs) goes to the discard
## and the next card is drawn instead. 0 = off. A DRAW card's draws are not floored.
@export var min_slice_cards: int = 0
## DECOY (PROTO2g, designer): true = a DECOY absorbs every hit on its socket this END TURN (its HP never drops) and goes
## after the hits, whatever its lifetime: an infinite shield for one turn. False = a plain slice of slice_hp HP.
@export var decoy_absorbs_all: bool = false
## Deck consistency move (PROTO2g; replaces the hand floor): "" = none; "swap" = discard a card from hand and draw one
## (costs swap_cost energy; swaps_per_turn a turn, 0 = no limit); "redraw" = discard the hand and draw as many cards
## (redraws_per_fight a fight); "keep" = mark up to keep_cards cards in hand to stay for next turn (the next hand draws up
## to hand_size around them).
@export var consistency: String = ""
## Opening hand (PROTO2g tester: an all-SHIELD first hand, every drone still OUTER, had no useful play): the first hand
## of a fight holds at least this many GUN cards when the deck has them (the last other card in hand trades places with
## the next GUN in the deck). Only the first hand; 0 = off.
@export var opening_guns: int = 0
@export var swap_cost: int = 0
@export var swaps_per_turn: int = 1
@export var redraws_per_fight: int = 1
@export var keep_cards: int = 1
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


## True when card `kind` is a buff (it changes slices or the hand; it installs nothing).
func is_buff(kind: String) -> bool:
	return buff_area.has(kind)


## The area of buff `kind` (see buff_area; 0 for a slice card).
func area_of(kind: String) -> int:
	return int(buff_area.get(kind, 0))


## The END TURNs a freshly installed slice of card `kind` lasts (0 = until destroyed or replaced).
func life_of(kind: String) -> int:
	return int(slice_life.get(kind, 0))


## The HP of a drone of kind `kind`.
func drone_hp_of(kind: String) -> int:
	if kind == BASE_DRONE or not drone_types.has(kind):
		return drone_hp
	return int((drone_types[kind] as Dictionary).get("hp", drone_hp))


## The hit of a drone of kind `kind` (slice HP it takes; x breach_cost on an empty socket).
func drone_hit_of(kind: String) -> int:
	if kind == BASE_DRONE or not drone_types.has(kind):
		return drone_hit
	return int((drone_types[kind] as Dictionary).get("hit", drone_hit))


## The config of fight `name` (FIGHTS; an unknown name gives the default fight), as loaded (read-only).
static func load_fight(name: String) -> ProtoSliceConfig:
	return load(String(FIGHTS.get(name, FIGHTS[DEFAULT_FIGHT]))) as ProtoSliceConfig


## The FIGHTS name of fight 2 with deck `deck` (DECKS; an unknown deck gives the main deck).
static func deck_fight(deck: String) -> String:
	return String(DECKS.get(deck, DECKS[DEFAULT_DECK]))


## The deck name of FIGHTS name `name` ("" when it is not a fight-2 deck, e.g. fight 1).
static func deck_of(name: String) -> String:
	for d in DECK_ORDER:
		if String(DECKS[d]) == name:
			return d
	return ""
