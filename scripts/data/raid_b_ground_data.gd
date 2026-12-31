class_name RaidBGroundData
extends Resource
## The numbers of the ground a slow-burn raid is fought over: districts, border, streets in play. The same as LEVERS in
## `tools/proto_web/raid_mock_slowburn13/ground.js`; tune `content/config/raid_b_ground.tres`. Lengths are metres of
## city, ways are counted in blocks (one street from corner to corner), a pair is least and most.

const CONFIG_PATH := "res://content/config/raid_b_ground.tres"

@export_group("Sites and districts")
## Metres between two sites at least: near the HQ (`near_hq`), and farther out.
@export var space: Vector2i = Vector2i(1050, 1250)
@export var near_hq: float = 1700.0
## The HQ keeps this far from the edge of the city; sites lie at most `reach` from it.
@export var edge: float = 2100.0
@export var reach: float = 3200.0
## A site is a house at most `site_near` from a corner, of a footprint between these sizes (square metres).
@export var site_near: float = 120.0
@export var site_size: Vector2 = Vector2(350, 4000)
## A block joins the site it can be reached from soonest, as long as that is nearer than this.
@export var block_far: float = 1300.0
## Blocks of the HQ's district; the most of a district we begin with; the least of one that lies beside the HQ and counts.
@export var home_blocks: Vector2i = Vector2i(5, 16)
@export var start_blocks: int = 16
@export var ring_blocks: int = 4
## Districts beside the HQ at least, and how many of them are ours from the start.
@export var ring_least: int = 4
@export var starts: int = 3
## A block lies on the river when it comes nearer to it than this. The river is felt for every `river_step` metres.
@export var water: float = 150.0
@export var river_step: float = 60.0
## How often a district with alleys is a MARKET when its turn allows.
@export_range(0.0, 1.0) var market_odds: float = 0.4
## Blocks with a corner at most so many streets from our ground are DMZ.
@export var dmz: int = 0

@export_group("The one city")
## Every campaign is played on the city of this seed, the one the game draws (orchestrator, 2026-12-31).
@export var city_seed: int = 1
## Where the tower of the corp's HQ is drawn: the rules have it there too, at the nearest corner a site could stand at.
@export var corp_at: Vector2 = Vector2(-3141, -950)

@export_group("The corp's HQ as the browser places it")
## Blocks outside of the last ground anybody can take; it stands in the farthest of so many parts of those places.
@export var corp_out: Vector2i = Vector2i(3, 5)
@export var corp_part: int = 3

@export_group("Tiers")
## Districts of tier 1 and 2 at least, of tier 3 exactly; how many of tier 1 and 2 must be within reach in that order.
@export var tier_1: int = 2
@export var tier_2: int = 3
@export var tier_3: int = 5
@export var reach_1: int = 2
@export var reach_2: int = 3
## The smallest district a run goes to; by how many blocks its way to our HQ may be off when tiers are given out.
@export var run_blocks: int = 4
@export var jitter: float = 3.0
## A city that offers too little: the next one is this many seeds on, and so many are tried.
@export var city_step: int = 1000
@export var city_tries: int = 60

@export_group("Streets of a raid")
## The way of the first group from their site to ours. They come from one of the `nearest` corp sites.
@export var way: Vector2i = Vector2i(12, 18)
@export var nearest: int = 3
## Blocks of it before and behind our border at least, and behind it when nothing else fits.
@export var outside: int = 2
@export var inside: int = 5
@export var inside_least: int = 4
## A corner is in play on a way at most so much longer than theirs.
@export var slack: int = 6
## Closed streets; they lie on a way at most `works_off` longer than the quickest.
@export var works: Vector2i = Vector2i(2, 4)
@export var works_off: int = 5
## A second way for every round: at most so much longer, at most this share of it the same streets. A street used by the first way costs `used_cost` when it is looked for, at most up to `second_most`.
@export var other_way: int = 4
@export var shared: float = 0.5
@export var used_cost: int = 3
@export var second_most: int = 60
## Gates (streets over our border): so many, on a way at most `gate_far` longer.
@export var gates: Vector2i = Vector2i(3, 5)
@export var gate_far: int = 5
## Later groups come in at most so many blocks behind the line their round begins at.
@export var join_back: int = 6
## The first round ends so many blocks inside our ground, `line_part` of the way at most; the least length of each round's line.
@export var into: int = 1
@export var line_part: float = 2.0
@export var line_of: float = 3.0
@export var line_least: Vector2i = Vector2i(4, 2)
## The part of the city a raid shows, and the room kept at its edge; corners in play lie so far apart.
@export var view: Vector2 = Vector2(2750, 2600)
@export var margin: float = 110.0
@export var apart: float = 74.0

@export_group("When nothing fits")
## Every try that fails loosens the rules a little. From which try on each gives way (`later than`), and by how much a try.
@export var wide_after: int = 6
@export var wide_every: int = 3
@export var closer_after: int = 12
@export var view_after: int = 14
@export var free_after: int = 24
@export var second_after: int = 30
@export var tries: int = 40
@export var inside_every: int = 6
@export var gate_every: int = 4
@export var shared_step: float = 0.1

@export_group("The last raid")
## The part of the city it shows, and the larger one when nothing else fits.
@export var view_last: PackedVector2Array = PackedVector2Array([Vector2(3400, 3200), Vector2(4300, 4000)])
## Blocks from the gate to the goal, for the second and the third group.
@export var last_in: Array[Vector2i] = [Vector2i(8, 12), Vector2i(9, 14)]
## Two gates lie so many blocks of `block_size` metres apart; tries make that less by at most `gate_apart_less`.
@export var gate_apart: int = 3
@export var gate_apart_less: int = 2
@export var block_size: float = 110.0
@export var works_last: Vector2i = Vector2i(3, 5)
@export var works_off_last: int = 4
@export var slack_last: int = 5
@export var inside_last: int = 4
@export var outside_last: int = 1
@export var line_least_last: Vector2i = Vector2i(4, 3)
@export var tries_last: int = 10
@export var free_after_last: int = 6
## Before anything is drawn: a corp site this much nearer or farther than `way` is worth a try, in the last raid and in any other.
@export var look: Vector2i = Vector2i(3, 11)
## Other closed streets are tried so often, and so often once they start at the corp's HQ; the seed goes on by `next_seed`.
@export var draws: Vector2i = Vector2i(2, 12)
@export var next_seed: int = 1000003

@export_group("The raid that comes next")
## The kind of the last raid, for our HQ; the seed of a raid is the campaign's times `raids_seed` plus its number.
@export var last_kind: int = 3
@export var raids_seed: int = 10
## Raids more than the Heat bar draws, and last raids that did not end it, go on by `turn_seed`; each of the latter brings so much evidence more.
@export var turn_seed: int = 100003
@export var late_evidence: int = 12
## Evidence on top of the raid's own since the campaign was joined, by kind. Cards more with a PACK RAT.
@export var wave_evidence: PackedInt32Array = PackedInt32Array([16, 26, 64, 50])
## The same as the browser has it: what its answers are compared with, and what the raids of a campaign were made of before ours differed (`RaidBStand.as_before`).
@export var wave_evidence_before: PackedInt32Array = PackedInt32Array([16, 62, 64, 50])
@export var pack_cards: int = 1

@export_group("Lasting works")
## Extra steps in RUBBLE, and those a truck spends on a STEEL GATE.
@export var rubble: int = 3
@export var steel: int = 6


## What is wrong with these numbers, by name; empty when nothing is.
func validate() -> Array[String]:
	var out: Array[String] = []
	for key: String in ["space", "home_blocks", "corp_out", "way", "works", "gates", "works_last"]:
		var v: Vector2i = get(key)
		if v.x < 0 or v.y < v.x:
			out.append("%s: the least comes before the most" % key)
	for key: String in ["reach", "site_near", "block_far", "river_step", "block_size", "line_of", "nearest", "starts", "corp_part", "wide_every", "inside_every", "gate_every", "city_step", "city_tries"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	if ring_least < starts:
		out.append("ring_least: at least as many as starts")
	if last_in.size() != 2:
		out.append("last_in: one for the second group, one for the third")
	if wave_evidence.size() != last_kind + 1 or wave_evidence_before.size() != last_kind + 1:
		out.append("wave_evidence, wave_evidence_before: one for each kind of raid")
	if view_last.is_empty():
		out.append("view_last: at least one view")
	return out
