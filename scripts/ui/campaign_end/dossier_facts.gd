class_name DossierFacts
extends RefCounted
## ART-11 4D: what the corporation's audit dossier says about the Cell (ART_BIBLE v2 §4.8
## "campaign summary = the corp's audit dossier"), read from the campaign at its end. Only
## facts the game keeps (no invented days, peaks or kills): the runs, the raids, the Exploits,
## the network at closure, the Heat and the thresholds it crossed, the crew and who is still at
## large, the story the Cell uncovered and the profile's records. Pure: it reads, never writes.

## A campaign that has no such thing: the file leaves the line out.
const NOT_KEPT := -1

## The campaign was won (the corporation's file on a Cell that beat it).
var won: bool = false
## The Cell abandoned the campaign: a loss in the corporation's
## file (CASE CLOSED, DECISIONS "Abandon campaign"), told in its own words (it stood down).
var abandoned: bool = false
## What closed the campaign, in their words, when it was not simply our HQ that fell ("" = it was).
var closed_by: String = ""
## The raids one by one: [{"heat", "words"}]. Empty: only their number is known.
var raid_log: Array[Dictionary] = []
var corporation_id: StringName = &""
## The profile's campaign count (the Cell's number on the file's tab).
var cell_number: int = 0
var runs_started: int = 0
var runs_completed: int = 0
var deaths: int = 0
## Raids that got them nothing, and the others.
var raids_won: int = 0
var raids_lost: int = 0
var exploits_held: int = 0
var exploits_total: int = 0
var schematics: int = NOT_KEPT
var held: int = 0
var down: int = NOT_KEPT
var taken: int = 0
var home_now: int = 0
var home_max: int = 0
var heat: int = 0
var heat_max: int = 0
## The Heat thresholds the campaign crossed (each set a raid off), ascending, and the major
## Heat levels (the config's), the trace's rules.
var heat_marks: Array[int] = []
var heat_levels: Array[int] = []
## The crew: [{"name", "class_id", "class_name", "rank", "alive", "runs", "post"}] in roster
## order, "caught" when they were taken with our HQ and "seen" where they were seen last; `post` is the Site a living operative is stationed on ("" = in reserve).
var crew: Array[Dictionary] = []
## The operative with the most runs, living or not (ties: roster order); {} with no crew.
var most_troublesome: Dictionary = {}
## The story beats uncovered: [{"title", "text"}] (translated).
var beats: Array[Dictionary] = []
var campaigns_won: int = 0
var campaigns_lost: int = 0
var best_ice: int = -1
var next_ice: int = NOT_KEPT
var corporation_name: String = ""
## M14 FOLLOW-UP: its letterhead name ("MERIDIAN FREIGHT"), "" when it has none.
var corporation_letterhead: String = ""
var boss_name: String = ""


## Living operatives they have not caught (still at large).
func at_large() -> int:
	var n := 0
	for r in crew:
		if r["alive"] and not r.get("caught", false):
			n += 1
	return n
