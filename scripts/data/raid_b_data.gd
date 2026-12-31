class_name RaidBData
extends Resource
## The numbers of the slow-burn raid (docs/design/raid_breach/RAID_RULES.md), as the browser build has them after version
## J2.12. An array has one entry a raid, first to last, if nothing else is said. A pair is least and most.

const CONFIG_PATH := "res://content/config/raid_b.tres"
## The five traps, in the order everything is looked at in.
const TRAPS: Array[String] = ["JAM", "FOAM", "ORDERS", "FIRE", "DARK"]

@export var classes: Array[RaidBClassData] = []
@export var combos: Array[RaidBComboData] = []
@export var talents: Array[RaidBTalentData] = []
## What a site is called: the last word by its kind, the first one of these, so that no two of a city are called the same.
@export var site_names: Dictionary[String, String] = {}
@export var site_words: Dictionary[String, PackedStringArray] = {}
## The cards, in the order they are dealt from; what cards and traps are called.
@export var cards: PackedStringArray = PackedStringArray()
@export var card_titles: Dictionary[String, String] = {}
@export var trap_titles: Dictionary[String, String] = {}
## The upgrade that makes each trap last longer or reach further, and what that is called.
@export var trap_upgrades: Dictionary[String, String] = {}
@export var upgrade_titles: Dictionary[String, String] = {}

@export_group("Evidence")
## Evidence to burn, more in a HARD raid, more for every block they walk before our border.
@export var evidence: PackedInt32Array = PackedInt32Array()
@export var hard_evidence: PackedInt32Array = PackedInt32Array()
@export var per_block: int = 2
## The last raid has its own numbers in `last_...`.
@export var last_evidence: int = 172
## Shares burned that begin the four bands; what each mark of the bar costs, in percent of `full`, from nothing burned to all of it.
@export var bands: PackedFloat64Array = PackedFloat64Array()
@export var band_cost: PackedInt32Array = PackedInt32Array()
## Health our HQ loses at most.
@export var full: PackedInt32Array = PackedInt32Array()
## Health back for a HARD raid with all burned.
@export var clean_back: int = 5
## The share of all evidence that staying behind burns, in every raid (designer 2026-12-25; the browser's raid_rules.js alone has other numbers, joined.js sets this one).
@export var stay: float = 0.1

@export_group("The column")
## Troopers of the first group; of the two later ones, in every raid but the last.
@export var troopers: PackedInt32Array = PackedInt32Array()
@export var late: PackedInt32Array = PackedInt32Array()
## Specials more (trucks and bikes), and more of them in a HARD raid.
@export var extra: PackedInt32Array = PackedInt32Array()
@export var hard_extra: PackedInt32Array = PackedInt32Array()
## Since the campaign was joined: troopers more in every group, and specials more.
@export var wave_troopers: PackedInt32Array = PackedInt32Array()
@export var wave_specials: PackedInt32Array = PackedInt32Array()
@export var last_troopers: int = 5
@export var last_late: Array[Vector2i] = []
@export var last_extra: int = 4
## Corners between one unit and the next: one of these.
@export var gaps: PackedInt32Array = PackedInt32Array()
## Steps after which the second and the third group come at the latest.
@export var clock: PackedInt32Array = PackedInt32Array()
@export var last_clock: PackedInt32Array = PackedInt32Array()
## A commander's voice reaches so many blocks.
@export var command: int = 3
## Steps a truck needs for a roadblock, more for each GARAGE of ours, and for a STEEL GATE. Steps RUBBLE takes everybody, and a GRIDLOCK.
@export var smash: int = 2
@export var parked: int = 2
@export var steel: int = 6
@export var rubble: int = 3
@export var gridlock: int = 2
## Steps a scout needs for a trap.
@export var cut: int = 3

@export_group("What we bring")
## So many of the crew bring one trap more of their own.
@export var more_traps: PackedInt32Array = PackedInt32Array()
@export var cards_dealt: int = 3
## Roadblocks a planning brings, and how many of them can be held.
@export var roadblocks: int = 2
@export var roadblocks_held: int = 3
## A SAPPER at the raided site: roadblocks more a round.
@export var holder_blocks: int = 1
## Sites with somebody there, `site_most` of a kind at most: roadblocks a round (GARAGE), traps for the DMZ a round (RADIO), thrown roadblocks a round (MARKET), containers a raid (FREIGHT), evidence a boat takes when a new group comes (HARBOR).
@export var site_most: int = 2
@export var garage: int = 1
@export var radio: int = 2
@export var market: int = 1
@export var freight: int = 1
@export var boat: int = 2
## A STEEL GATE of ours opens and shuts so often a round.
@export var gate_opens: int = 1
@export var gate_shuts: int = 1

@export_group("Placing")
## Pieces go at least so many blocks of walking from every unit; so many in the DMZ a raid, more with a HACKER at the site.
@export var ahead: int = 2
@export var outside: int = 2
@export var scavenge: int = 1
## Roadblocks everybody may move a round, a GUNNER at the site more, and how far.
@export var drives: int = 1
@export var gunner_drives: int = 1
@export var drive_far: int = 4
## A roadblock the MARKET throws holds whoever stands beside it so many steps.
@export var thrown_hold: int = 3
## About to pass a street: so many blocks before it at most; so many of them make it SLAMMED SHUT, so many at a gate GATE JAM. A piece used so many steps before another counts as part of the same play.
@export var soon: int = 4
@export var slam: int = 3
@export var crowd: int = 2
@export var chain: int = 12

@export_group("Traps")
## By kind: steps each works (FALSE ORDERS: blocks they walk back), and blocks round its corner it reaches. A POWER STATION makes them longer.
@export var trap_length: Dictionary[String, int] = {}
@export var trap_reach: Dictionary[String, int] = {}
@export var power: int = 1
## FOAM holds a truck, a JAM a bike so many times as long. The dark blinds a truck for so many steps.
@export var twice: int = 2
@export var blind: int = 2
## Nobody is sent back farther, a bike farther than the others; a truck with no roadblock behind it goes one part in so many.
@export var throw_far: int = 10
@export var throw_bike: int = 14
@export var truck_part: int = 2
## Steps a bridge stays up; units one container takes out at most; streets it looks at for a wreck; metres the FREIGHT YARD's reaches.
@export var bridge: int = 2
@export var crushed: int = 4
@export var wrecks_near: int = 8
@export var yard_reach: float = 600.0
## Cards: steps ROAD SPIKES hold, blocks FALSE ALARM sends back, steps ACCELERANT burns double, traps REROUTE moves.
@export var card_hold: int = 3
@export var card_back: int = 3
@export var card_fast: int = 5
@export var card_moves: int = 2

## Reports: steps one of them taken out counts for.
@export var out_worth: int = 15
## The same for each street that a combo makes a wall, for the order of the combos on the last sheet.
@export var wall_worth: int = 10

@export_group("Talents")
## Minor talents, by id: the kind of trap they make last longer round their owner's post, TRUCK (a truck needs longer for a roadblock) or DMZ (more pieces there); how much one of them adds, and its words.
@export var minors: Dictionary[String, String] = {}
@export var minor_more: Dictionary[String, int] = {}
@export var minor_texts: Dictionary[String, String] = {}
## Talents that work for the whole crew, wherever their owner is posted, and their words.
@export var crew_texts: Dictionary[String, String] = {}
## DEADSHOT: times as long for the first. RANGE FINDER: corners down the street, for one part in so many. CLOSE QUARTERS, WRECKER: corners down the street.
@export var deadshot: int = 3
@export var range_finder: int = 1
@export var range_part: int = 2
@export var close_quarters: int = 3
@export var wrecker: int = 3
## SHRAPNEL: steps until the fire starts, times as long. SWARM TACTICS: blocks round, every so-manieth one goes. NECROSIS: times as long. BAD WIRING: corners more down the street.
@export var fuse: int = 3
@export var fuse_times: int = 2
@export var swarm: int = 2
@export var swarm_part: int = 2
@export var necrosis: int = 3
@export var bad_wiring: int = 3
## HAGGLER: credits for every trap that springs in their streets.
@export var haggle: int = 4

@export_group("Upgrades")
## An array has one number a rank. LOOSE BARRICADES: moves more a round, how far, how long they hold whoever stands beside them. LAST MINUTE: roadblocks while we plan.
@export var loose: int = 3
@export var loose_far: int = 6
@export var loose_hold: PackedInt32Array = PackedInt32Array()
@export var minute_blocks: int = 3
## LAST MINUTE: roadblocks more a round, traps more a raid.
@export var minute_more: int = 1
@export var minute_traps: PackedInt32Array = PackedInt32Array()
## Ranks an upgrade has. Traps the family upgrades add: the first of these the crew brings. HEAVY LIFT: containers more.
@export var ranks: int = 3
@export var family_gives: Dictionary[String, PackedStringArray] = {}
@export var lift_drops: int = 1
## LONG NIGHT: blocks, steps, every so-manieth step lost. BONFIRE: blocks, steps more. REVOLVING DOOR: steps it turns, blocks it turns them back. PASS IT ON: blocks more. STICKY: steps more, and for a FLYTRAP. DOUBLE UP: traps a round. TRIPWIRES: steps until the trap is set again.
@export var night_reach: int = 6
@export var night_length: int = 10
@export var night_every: PackedInt32Array = PackedInt32Array()
@export var bonfire_reach: int = 1
@export var bonfire_length: PackedInt32Array = PackedInt32Array()
@export var door: int = 6
@export var door_back: PackedInt32Array = PackedInt32Array()
@export var pass_on: PackedInt32Array = PackedInt32Array()
@export var sticky: PackedInt32Array = PackedInt32Array()
@export var sticky_fly: int = 2
@export var twins: PackedInt32Array = PackedInt32Array()
@export var wire_cool: PackedInt32Array = PackedInt32Array()

@export_group("What RUN stops for")
## So many on one street in reach of the FREIGHT YARD; so many more than it was told before. Up to a few units a piece would do nothing for are no stop.
@export var bunch: int = 3
@export var more_units: int = 3
@export var few: int = 3
## A piece told before is told again when it costs them so many steps more. Steps to look for its next chance.
@export var better: int = 4
@export var watch_far: int = 40
## Blocks from the site: the first and the second warning.
@export var near_site: int = 4
@export var near_again: int = 3
## A moved roadblock: it makes so many units lose so many steps each, or the first one move_first. A container for a roadblock: steps the first one loses. Corners of their way that are looked at for each.
@export var round_units: int = 3
@export var round_steps: int = 8
@export var move_first: int = 6
@export var swap: int = 6
@export var look: int = 8
@export var swap_look: int = 7

@export_group("Looking ahead")
## Nobody looks farther than so many steps ahead.
@export var horizon: int = 250
## Ways kept in mind for one raid.
@export var ways_kept: int = 4000

var _by_id: Dictionary[String, RaidBComboData] = {}
var _talent_by_id: Dictionary[String, RaidBTalentData] = {}


## The class called `id`, or null.
func class_of(id: String) -> RaidBClassData:
	for c in classes:
		if c.id == id:
			return c
	return null


## The combo called `id`, or null.
func combo_of(id: String) -> RaidBComboData:
	if _by_id.is_empty():
		for c in combos:
			_by_id[c.id] = c
	return _by_id.get(id)


## Makes ready what is looked up by name, before two threads ask for it at once.
func prepare() -> void:
	combo_of("")
	talent_of("")


## The signature or major talent called `id`, or null: a minor one, or none that does anything in a raid.
func talent_of(id: String) -> RaidBTalentData:
	if _talent_by_id.is_empty():
		for t in talents:
			_talent_by_id[t.id] = t
	return _talent_by_id.get(id)


## What talent `id` does in a raid, for a page away from the board: "here" is where its owner is posted. "": nothing.
func talent_words(id: String) -> String:
	var t := talent_of(id)
	var out: String = t.text if t != null else crew_texts.get(id, "")
	if minors.has(id):
		out = String(minor_texts[minors[id]]).format({"n": minor_more[minors[id]]})
	return RegEx.create_from_string("\\bhere\\b").sub(out, "where they are posted", true)


## The number of an upgrade at this rank; at least that of rank I.
func at_rank(list: PackedInt32Array, rank: int) -> int:
	return list[clampi(rank, 1, list.size()) - 1]


## What is wrong with the numbers, in words; empty when nothing is.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if classes.is_empty():
		errors.append("raid: no classes")
	for c in classes:
		errors.append_array(c.validate())
	for c in combos:
		errors.append_array(c.validate())
	for t in talents:
		errors.append_array(t.validate())
	for k in minors:
		if not minor_more.has(minors[k]) or not minor_texts.has(minors[k]):
			errors.append("raid: minor talent %s does something without a number or words" % k)
	for k in crew_texts:
		if crew_texts[k].is_empty():
			errors.append("raid: talent %s of the whole crew has no words" % k)
	if range_part < 1 or swarm_part < 1 or fuse < 1:
		errors.append("raid: range_part, swarm_part and fuse are at least 1")
	if haggle < 0:
		errors.append("raid: haggle is paid out, never taken")
	if out_worth < 1 or wall_worth < 1:
		errors.append("raid: a unit out and a wall are worth something")
	var by_raid := {
		"evidence": evidence, "hard_evidence": hard_evidence, "full": full, "troopers": troopers, "extra": extra,
		"hard_extra": hard_extra, "wave_troopers": wave_troopers, "wave_specials": wave_specials, "more_traps": more_traps,
	}
	for k: String in by_raid:
		if by_raid[k].size() != evidence.size() or evidence.is_empty():
			errors.append("raid: %s needs one number a raid" % k)
	if band_cost.size() != bands.size() + 2:
		errors.append("raid: band_cost needs a number for each mark of the bar")
	if late.size() != 2 or last_late.size() != 2 or clock.size() != 2 or last_clock.size() != 2:
		errors.append("raid: two later groups, no more, no fewer")
	if smash < 1 or steel < 1 or rubble < 1 or gridlock < 0:
		errors.append("raid: nothing is smashed or crossed in no time")
	for k in TRAPS:
		if not trap_length.has(k) or not trap_reach.has(k) or not trap_titles.has(k) or not upgrade_titles.has(trap_upgrades.get(k, "")):
			errors.append("raid: trap %s needs a length, a reach and a name" % k)
	if gaps.is_empty() or horizon < 1:
		errors.append("raid: gaps and horizon must not be empty")
	return errors
