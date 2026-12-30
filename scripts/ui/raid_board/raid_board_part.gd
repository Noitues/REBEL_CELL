class_name RaidBoardPart
extends Node
## A piece of the raid board that a package adds without touching the view: join it with `RaidBoardView.join()`, override what it needs. The
## view calls down; a part answers, draws and signals up, and never changes the raid. Everything here does nothing until it is overridden.
## Its clock is `advance`: while a panel is open (`RaidBoardView.hold`) nothing is called and nothing below the view runs.

## What the board is doing, from the opening to what is kept. EVENT: the camera is down at one; DOOR: it goes to the site where a raid ends;
## CHOICE: somebody is asked to stay; ENDING: how it ended is shown; REPORT: and told; GAIN, KEEP: what it brought, what of it stays.
const CREW := &"crew"
const PLAN := &"plan"
const RUN := &"run"
const EVENT := &"event"
const DOOR := &"door"
const CHOICE := &"choice"
const ENDING := &"ending"
const REPORT := &"report"
const GAIN := &"gain"
const KEEP := &"keep"
const PHASES: Array[StringName] = [CREW, PLAN, RUN, EVENT, DOOR, CHOICE, ENDING, REPORT, GAIN, KEEP]
## What the view does by itself and a part may take over (`takes`), besides CHOICE, REPORT, GAIN and KEEP: the fire at the end of a raid.
const PYRE := &"pyre"
## And what the marks draw on the map by themselves: the roadblocks, the bars of the gates, the bridges with the cross on a street one has shut, the
## second sticker and the wire of a trap.
const WALLS := &"walls"
const GATES := &"gates"
const BRIDGES := &"bridges"
const RIGS := &"rigs"

var view: RaidBoardView


## A raid is about to be opened: the city has not been built yet, so what `model` says of it can still be changed.
func opening(_model: RaidBoardModel) -> void:
	pass


## The city stands: things for it go in with `stage.add_to_city`, their materials with `stage.add_material`.
func built(_stage: RaidBoardStage) -> void:
	pass


## The camera is `share` of the way in from the city (0 to 1), after the view has put the marks where they are by then.
func coming(_share: float) -> void:
	pass


## Frame `frame` is on the board, after `before` (empty: none); `jump`: its end state at once. An event's comes when its trap goes off.
func shown(_before: Dictionary, _frame: Dictionary, _jump: bool) -> void:
	pass


## The board is in `phase` now; `frame` is what it shows; `jump`: its end state at once.
func enter(_phase: StringName, _frame: Dictionary, _jump: bool) -> void:
	pass


## A frame after the raid (gain, gained, keep, kept) is on the board; two in a row are in one phase, so `enter` does not tell them apart.
func aftermath(_frame: Dictionary, _jump: bool) -> void:
	pass


## The camera has come to rest where `phase` has it: at the event, at the door, over the map.
func arrived(_phase: StringName) -> void:
	pass


func leave(_phase: StringName) -> void:
	pass


## Frame `now` is about to be on the board, that follows on `before`; `jump`: as it is, not as it comes.
func shows(_before: Dictionary, _now: Dictionary, _jump: bool) -> void:
	pass


## Somebody pressed while a frame played: all of it has happened.
func finishes() -> void:
	pass


## Where the models stand just now (unit id -> {unit, at: city metres, look: the way it goes, ram}), as the marks have it: a part may change it,
## and say more: flat, place (Transform3D: the whole model about the ground it stands on, in its own heights).
func stands(_units: Dictionary, _delta: float) -> void:
	pass


## How unit `u`, that frame `frame` puts out, goes to pieces down in the street, when that is not at once: {in: seconds until it does, to: how far it
## slides on meanwhile (city metres, Vector2), takes: seconds, bits: how many digits, lasts: seconds each is there, way: from the end of it (own heights, as its model is built)
## that goes first to the last}. Empty: as the marks have it.
func falls(_u: Dictionary, _frame: Dictionary) -> Dictionary:
	return {}


## Where a cue looks when it says `what`: "victim" (whom the event takes out) or "maker" (what did it): city points. `frame` is the one it is about.
func looks(_what: String, _frame: Dictionary) -> PackedVector2Array:
	return PackedVector2Array()


## What the loop of combo `combo` goes round down in the street (city points), when that is not the units that are still there.
func loop_round(_combo: Dictionary) -> PackedVector2Array:
	return PackedVector2Array()


## How the map shows unit `u` just now, where that is not as the marks have it: {at: its place (city metres), by: so far off it (px), tick: the way its
## white tick points}. Empty: as it is.
func symbol(_u: Dictionary) -> Dictionary:
	return {}


## Draws on layer `layer` of the map: &"under" over the works on the ground, &"pieces" where the roadblocks are, under sites and traps, &"over"
## over the traps, &"symbols" over the units.
func draws(_layer: StringName, _on: Control) -> void:
	pass


## Every frame that is not held.
func advance(_delta: float) -> void:
	pass


## A cue of the list that plays with `do` "part": `what` it is, and whatever else it says.
func cue(_q: Dictionary) -> void:
	pass


## In how many seconds which fact comes true (RaidBoardCues.FACTS), when this part knows better than the marks: "settled", say.
func facts() -> Dictionary:
	return {}


## Somebody pressed. True: it was for this part (it jumps to its end state); then nobody else hears of it.
func pressed() -> bool:
	return false


## Whether the view leaves `what` (CHOICE, REPORT, GAIN, KEEP, PYRE) to this part.
func takes(_what: StringName) -> bool:
	return false


## Whether NEXT may be there in `phase` yet. Later: `view.show_next()`.
func lets_next(_phase: StringName) -> bool:
	return true


## How many seconds after the raid is over the report comes (while `phase` ENDING plays); less than 0: as the look says.
func ending_seconds(_frame: Dictionary) -> float:
	return -1.0


## Where the camera goes for site `target`: {at: city point, wide: metres, to: where across the picture it stands, 0 to 1}; empty: as it is.
func door(_target: int) -> Dictionary:
	return {}
