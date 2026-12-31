class_name RaidBState
extends RefCounted
## One slow-burn raid as it is now (docs/design/raid_breach/RAID_RULES.md). Changed only by the rules in scripts/core/raid_b.
## Lists and tables are REPLACED, never changed in place, so that `copy()` is cheap: only the units, the hand and the
## counters belong to one state alone. Corners and streets have the numbers of `map`; -1 or "": none.

enum Phase { CREW, PLAN, RUN, STAY, DONE }

## The five traps, in the order everything is looked at in.
const TRAPS: Array[String] = ["JAM", "FOAM", "ORDERS", "FIRE", "DARK"]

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

## In hand: roadblocks, traps in all and by kind, whose they are.
var hand_blocks: int = 0
var hand_traps: int = 0
var kit: Dictionary[String, int] = {}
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

## Something was placed in this planning: posts are settled.
var touched: bool = false
## Everybody was too late, and all burns.
var safe: bool = false
var result: RaidBResult = null
## Only in a copy that looks ahead: no questions, no reports; the places of the last raid stand whatever happens.
var ghost: bool = false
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
	c.hand_blocks = hand_blocks
	c.hand_traps = hand_traps
	c.kit = kit.duplicate()
	c.bag = bag
	c.blocks = blocks
	c.traps = traps
	c.gates = gates
	c.shut = shut
	c.shut_corners = shut_corners
	c.shut_streets = shut_streets
	c.drops = drops
	c.wires = wires
	c.yard = yard
	c.twins = twins
	c.radio = radio
	c.market = market
	c.cards = cards
	c.cards_burned = cards_burned
	c.fast = fast
	c.touched = touched
	c.safe = safe
	c.result = result
	c.ghost = ghost
	c.stone = stone
	c.fields = fields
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


## Who is posted at district `d`, or "".
func posted(d: int) -> String:
	for q in crew:
		if at.get(q.sign, RaidBMap.NONE) == d:
			return q.sign
	return ""


## The one called so, or null.
func person(call_sign: String) -> RaidBPerson:
	for q in crew:
		if q.sign == call_sign:
			return q
	return null


## Whether we have an upgrade.
func has_upgrade(k: String) -> bool:
	return order.upgrades.has(k)
