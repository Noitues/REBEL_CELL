class_name RaidBState
extends RefCounted
## One slow-burn raid as it is now (docs/design/raid_breach/RAID_RULES.md). Changed only by the rules in scripts/core/raid_b.
## Lists and tables are REPLACED, never changed in place, so that `copy()` is cheap: only the units, the hand and the
## counters belong to one state alone. Corners and streets have the numbers of `map`; -1 or "": none.

enum Phase { CREW, PLAN, RUN, STAY, DONE }

## The five traps, in the order everything is looked at in.
const TRAPS: Array[String] = RaidBData.TRAPS

## What the raid was made from; the same for all copies.
var order: RaidBOrder = null
var map: RaidBMap = null
var rules: RaidBData = null
var posts: Array[RaidBPost] = []
## Evidence at the start.
var start: int = 0

var phase: Phase = Phase.CREW
var round: int = 0
## Evidence left to burn; steps burned; steps walked; when each round begins at the latest, in steps walked.
var evidence: int = 0
var steps: int = 0
var time: int = 0
var due: PackedInt32Array = []
## The step every round ended in.
var marks: PackedInt32Array = []
## A piece of ours could have been used since the round began: only then does crossing the line end it.
var could: bool = false
var units: Array[RaidBUnit] = []

## Who is in this raid, where each is posted (call sign: district), who may not leave their post, who holds the site and with which class.
var crew: Array[RaidBPerson] = []
var at: Dictionary[String, int] = {}
var locks: Dictionary[String, int] = {}
var who: String = ""
var skill: String = ""
## What the staffed sites are: {kind: how many}.
var sites: Dictionary[String, int] = {}:
	set(v):
		sites = v
		fields = {}
## The last raid: the sites before our HQ (else empty), places that have just fallen, who stayed behind, each place's own traps and roadblocks, who has used their ability.
var goals: Array[RaidBGoal] = []
var asks: Array[RaidBAsk] = []
var stayed: Array[RaidBLeft] = []
var own: Array[Dictionary] = []
var bricks: PackedInt32Array = []
var brick_at: Dictionary[int, int] = {}
var mended: PackedStringArray = []
var gunned: PackedStringArray = []
## The round before the step a question interrupted.
var asked_round: int = 0

## Where the talents of those posted work: corners per district (RaidBArea); per talent 1 for a corner; how many minor ones, by what they add to. Somebody with talents in the raid is posted.
var areas: Dictionary[int, RaidBArea] = {}
var lines: Dictionary[String, PackedByteArray] = {}
var small: Dictionary[String, PackedInt32Array] = {}:
	set(v):
		small = v
		fields = {}
var talented: bool = false

## In hand: roadblocks, traps in all and by kind, whose they are.
var hand_blocks: int = 0
var hand_traps: int = 0
var kit: Dictionary[String, int] = {}
## Of what was bought: roadblocks and traps still in the hand, and the streets where a bought roadblock stands.
var spare_blocks: int = 0
var spare_traps: Dictionary[String, int] = {}
var hired: PackedInt32Array = []
## Credits a HAGGLER has earned; paid when the raid is over.
var haggled: int = 0
var bag: Array[RaidBPiece] = []
## In the streets.
var blocks: PackedInt32Array = []:
	set(v):
		blocks = v
		fields = {}
var traps: Array[RaidBTrap] = []
var gates: Array[RaidBGate] = []
## Streets a container or a wreck shuts.
var shut: PackedInt32Array = []:
	set(v):
		shut = v
		fields = {}
## Corners and streets shut for so many steps.
var shut_corners: Dictionary[int, int] = {}
var shut_streets: Dictionary[int, int] = {}

## Corners that still burn, are dark, held by a JAM or a REVOLVING DOOR, covered with FOAM, or sticky (FLYTRAP); trucks that plug a corner (unit, corner).
var dark: Array[RaidBZone] = []
var fires: Array[RaidBZone] = []
var jams: Array[RaidBZone] = []
var doors: Array[RaidBZone] = []
var foams: Array[RaidBZone] = []
var sticky: Array[RaidBZone] = []
var tails: Array[Vector2i] = []
## Fires that have been set off and start later (SHRAPNEL).
var fuses: Array[RaidBFuse] = []
## Bridges and overpasses used (RaidBMap.spans), containers dropped from overpasses, streets a wreck shuts, steps a boat loads faster; the run down a street beside a ONE WAY that shut it (spring, street).
var used: PackedInt32Array = []
var dropped: int = 0
var wrecks: PackedInt32Array = []
var load: int = 0
var wrong: Vector2i = Vector2i(-1, -1)
## Traps that have sprung; corners that had one from an earlier raid; the FIXER at the site has made one ready again; FOAM has sprung.
var fired: Array[RaidBTrap] = []
var old_traps: PackedInt32Array = []
var rearmed: bool = false
var foamed: bool = false
## A card was burned; traps REROUTE may still move; waves of people sent back; families that have given a piece back.
var card_played: bool = false
var rewire: int = 0
var wave: int = 0
var paid: PackedStringArray = []

## What sites, upgrades and cards still allow.
var drops: int = 1
var wires: int = 0
var yard: int = 0
var twins: int = 0
var radio: int = 0
var market: int = 0
var cards: PackedStringArray = []
var cards_burned: PackedStringArray = []
## Steps that burn double.
var fast: int = 0

## This planning, move by move, to take it back; what was placed in it. Pieces in the DMZ this raid; the held roadblock and the held trap of this round are up; stalls the MARKET threw; roadblocks moved this round.
var undo: Array[RaidBUndo] = []
var placed_blocks: PackedInt32Array = []
var placed_traps: Array[RaidBTrap] = []
var outside: int = 0
var live_block: bool = false
var live_trap: bool = false
## Traps a FOREMAN has back in hand and may lay on top this round; a trap has moved to the next corner (FIELD REFIT).
var live_hand: int = 0
var live_refit: bool = false
var thrown: PackedInt32Array = []
var moved: int = 0
## What went off, by number; the combos; what each act bought.
var springs: int = 0
var did: Array[RaidBDeed] = []
var combos: Array[RaidBCombo] = []
var plays: Array[RaidBPlay] = []
## What the last act did, in words, or null; what talents did, the newest last.
var report: RaidBReport = null
var worked: Array[RaidBWorked] = []
## Everybody was too late, and all burns.
var safe: bool = false
var result: RaidBResult = null
## What RUN has told.
var notes := RaidBNotes.new()
## Only in a copy that looks ahead: no combos are noted; the places of the last raid stand whatever happens.
var quiet: bool = false
## This raid was played before and its next move is known (`RaidBInput.replay`): no reports, nobody asks whether it is decided already, and what a play bought is only counted on demand (`RaidBPlaying.count_later`). What happens is the same.
var again: bool = false
var stone: bool = false
## The ways as the streets stand, by RaidBUnit.way_key; made anew when a roadblock, a container or a site changes.
var fields: Dictionary[int, RaidBField] = {}


## The same raid once more: nothing done to it touches this one.
func copy() -> RaidBState:
	var c := RaidBState.new()
	c.order = order
	c.map = map
	c.rules = rules
	c.posts = posts
	c.start = start
	c.phase = phase
	c.round = round
	c.evidence = evidence
	c.steps = steps
	c.time = time
	c.due = due
	c.marks = marks
	c.could = could
	for u in units:
		c.units.append(u.copy())
	c.crew = crew
	c.at = at
	c.locks = locks
	c.who = who
	c.skill = skill
	c.sites = sites
	c.goals = goals
	c.asks = asks
	c.stayed = stayed
	c.own = own
	c.bricks = bricks
	c.brick_at = brick_at
	c.mended = mended
	c.gunned = gunned
	c.asked_round = asked_round
	c.areas = areas
	c.lines = lines
	c.small = small
	c.talented = talented
	c.hand_blocks = hand_blocks
	c.hand_traps = hand_traps
	c.kit = kit.duplicate()
	c.spare_blocks = spare_blocks
	c.spare_traps = spare_traps
	c.hired = hired
	c.haggled = haggled
	c.bag = bag
	c.blocks = blocks
	c.traps = traps
	c.gates = gates
	c.shut = shut
	c.shut_corners = shut_corners
	c.shut_streets = shut_streets
	c.dark = dark
	c.fires = fires
	c.jams = jams
	c.doors = doors
	c.foams = foams
	c.sticky = sticky
	c.tails = tails
	c.fuses = fuses
	c.used = used
	c.dropped = dropped
	c.wrecks = wrecks
	c.load = load
	c.wrong = wrong
	c.fired = fired
	c.old_traps = old_traps
	c.rearmed = rearmed
	c.foamed = foamed
	c.card_played = card_played
	c.rewire = rewire
	c.wave = wave
	c.paid = paid
	c.drops = drops
	c.wires = wires
	c.yard = yard
	c.twins = twins
	c.radio = radio
	c.market = market
	c.cards = cards
	c.cards_burned = cards_burned
	c.fast = fast
	c.placed_blocks = placed_blocks
	c.placed_traps = placed_traps
	c.outside = outside
	c.live_block = live_block
	c.live_trap = live_trap
	c.live_hand = live_hand
	c.live_refit = live_refit
	c.thrown = thrown
	c.moved = moved
	c.springs = springs
	c.did = did
	c.combos = combos
	c.plays = plays
	c.report = report
	c.worked = worked
	c.safe = safe
	c.result = result
	c.notes = notes
	c.quiet = true
	c.stone = stone
	c.fields = fields
	return c


## The same as copy(), with nothing in common that anybody writes on: for another thread, which gets `streets` for its own.
func apart(streets: RaidBMap) -> RaidBState:
	var c := copy()
	c.map = streets
	c.fields = {}
	c.notes = notes.copy()
	c.at = at.duplicate()
	c.locks = locks.duplicate()
	c.bag = bag.duplicate()
	c.own = own.duplicate(true)
	return c


## This is the raid for our HQ, with sites before it.
func is_last() -> bool:
	return not goals.is_empty()


## The sites of the last raid that still stand.
func standing() -> Array[RaidBGoal]:
	return goals.filter(func(g: RaidBGoal) -> bool: return g.fell == 0)


## Whether a site they want on corner `n` still stands.
func stands_at(n: int) -> bool:
	for g in goals:
		if g.corner == n and g.fell == 0:
			return true
	return false


## How many places burn evidence: the site, or what stands of the last raid's.
func burning() -> int:
	return 1 + standing().size()


## The trap on corner `n` is another one now: RUN may tell of it anew.
func forget(n: int) -> void:
	if not quiet:
		notes.pieces.erase(RaidBNotes.key_of(RaidBUse.What.TRAP, n))


## What burns with the next step: twice as much while a card works, more in a LOADING BAY.
func burns_now() -> int:
	return (2 if fast > 0 else 1) * burning() + (RaidBCombos.number(self, "LOADING", &"n") if load > 0 else 0)


## Who is posted at district `d`, or "".
func posted(d: int) -> String:
	for q in crew:
		if at.get(q.sign, RaidBMap.NONE) == d:
			return q.sign
	return ""


## Those in the streets now.
func on_map() -> Array[RaidBUnit]:
	return units.filter(func(u: RaidBUnit) -> bool: return not u.out and u.corner >= 0)


## Those in the streets or on their way from the first entry; later units count from the moment their round begins.
func walking() -> Array[RaidBUnit]:
	return units.filter(func(u: RaidBUnit) -> bool: return not u.out and u.group <= round)


## The one called so, or null.
func person(call_sign: String) -> RaidBPerson:
	for q in crew:
		if q.sign == call_sign:
			return q
	return null


## Whether we have an upgrade.
func has_upgrade(k: String) -> bool:
	return order.upgrades.has(k)


## The rank we have of an upgrade: 0 to 3.
func rank(k: String) -> int:
	return order.upgrades.count(k)
