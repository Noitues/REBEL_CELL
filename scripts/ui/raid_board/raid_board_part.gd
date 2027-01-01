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
## The yellow loop round a combo.
const LOOP := &"loop"
## When those that were sent back run off: they do not wait for the name of the combo.
const RUNS := &"runs"
## The beads that count how long who stands in the street is held.
const BEADS := &"beads"
## The crowd of a combo runs: its loop and its name go with it.
const CROWD := &"crowd"
## The dust under whoever runs back: the part leads them itself.
const STIRS := &"stirs"
## And of the hand: the small rings where what is in hand may go; what hangs at the pointer, with the sign beside a red slash; who stands at a site and
## the posts nobody has taken; the print and the spanner of a trap that can be set again. The part draws them in `draws`, posts on &"pieces".
const SLOTS := &"slots"
const HAND := &"hand"
const POSTS := &"posts"
const AGAIN := &"again"
## When those who walk set off: nobody waits for anything else.
const PACE := &"pace"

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


## The board is left: what this part shows on the last picture goes into `record`, so that it goes on from there.
func hands_over(_record: RaidOverRecord) -> void:
	pass


## The board is being left (RaidBoardView.leave_board).
func leaves_board() -> void:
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


## Where the models of frame `now` have their place (unit id -> city metres), before anything moves: a part may give them another one.
func places(_spots: Dictionary, _now: Dictionary) -> void:
	pass


## Where the models stand just now (unit id -> {unit, at: city metres, look: the way it goes, ram}), as the marks have it: a part may change it,
## and say more: flat, place (Transform3D: the whole model about the ground it stands on, in its own heights), pose (Dictionary, as RaidBoardRig reads it, over
## its act's), white (true: a hard light on it).
## Two that both have "packed" are not moved apart.
func stands(_units: Dictionary, _delta: float) -> void:
	pass


## How unit `u`, that frame `frame` puts out, goes to pieces down in the street, when that is not at once: {in: seconds until it does, to: how far it
## slides on meanwhile (city metres, Vector2), takes: seconds, bits: how many digits, lasts: seconds each is there, way: from the end of it (own heights, as its model is built)
## that goes first to the last; ring and round, when they fall in a ring: how wide (own heights), round which city point}. Empty: as the marks have it.
func falls(_u: Dictionary, _frame: Dictionary) -> Dictionary:
	return {}


## Seconds since what holds unit `u` in the frame on the board has it (less than 0: so many still to go; until then it is shown as in the frame
## before). INF: as the marks have it.
func met(_u: Dictionary) -> float:
	return INF


## Where a cue looks when it says `what`: "victim" (whom the event takes out) or "maker" (what did it): city points. `frame` is the one it is about.
func looks(_what: String, _frame: Dictionary) -> PackedVector2Array:
	return PackedVector2Array()


## Which way the camera turns for a look with "stand": 1 as it says, -1 the other way; 0: this part does not mind.
func turns() -> int:
	return 0


## How far (degrees) the camera turns from where it stands in the street for a look with "behind": those it is about show it their backs. INF: this
## part does not mind.
func behind() -> float:
	return INF


## City points a lamp post may not stand before, besides where the units are.
func keeps_clear() -> Array[Vector2]:
	return []


## What the loop of combo `combo` goes round down in the street (city points), when that is not the units that are still there.
func loop_round(_combo: Dictionary) -> PackedVector2Array:
	return PackedVector2Array()


## Whether that loop leans as those points lie, and goes round what stands on them, whole.
func loop_leans() -> bool:
	return false


## Over which city point the name of combo `combo` hangs; Vector2.INF: over the middle of its loop.
func named_over(_combo: Dictionary) -> Vector2:
	return Vector2.INF


## The city points a cue means by `look` `what`, for a word the view does not know.
func points(_what: String) -> PackedVector2Array:
	return PackedVector2Array()


## How the map shows unit `u` just now, where that is not as the marks have it: {at: its place (city metres), by: so far off it (px), tick: the way its
## white tick points, before: true while it still is as in the frame before, waits: it is still red, its orders are on their way,
## torch: the light it has in the dark (px, as long as it is)}. Empty: as it is.
func symbol(_u: Dictionary) -> Dictionary:
	return {}


## How the map shows the sticker of trap `t` just now: {by: so far off its corner (px), curl: how far its corner stands up (0 to 1), hide: true}.
## Empty: as it is.
func sticker(_t: Dictionary) -> Dictionary:
	return {}


## A click with something in hand did nothing: `target` (RaidBoardHands.aim) does not take it.
func refused(_target: Dictionary) -> void:
	pass


## What waits when frame `now` follows on `before` on the map, in seconds: {line: the red line, for what changes it; all: the whole frame, and `shown`
## with it, for what brings it about}. `shows` comes at once.
func waits(_before: Dictionary, _now: Dictionary) -> Dictionary:
	return {}


## Draws on layer `layer` of the map: &"under" over the works on the ground, &"pieces" where the roadblocks are, under sites and traps, &"over"
## over the traps, &"symbols" over the units.
func draws(_layer: StringName, _on: Control) -> void:
	pass


## When what it draws on layer `layer` is drawn anew (RaidBoardLayer): BEATS, for as long as it is there and moves by itself; SETTLES, only while something
## happens on the map (`RaidBoardMarks.stir`): for some seconds after a frame, a phase or a cue, and when the pointer or the hand does something; STILL, for a
## part that knows that nothing of its own moves just now: only when the frame, the camera or the hand is another.
func beats(_layer: StringName) -> int:
	return RaidBoardLayer.SETTLES


## Lays marks of its own in yellow grease pencil, each time the marks lay theirs.
func pencils(_call: PencilSet) -> void:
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


## Unit `id` from its feet to its head and `wide` of its height to each side (city), where it is seen now: for a loop that is to hold all of it.
func all_of(id: int, wide: float = 0.6) -> PackedVector2Array:
	var at: Vector2 = (view.marks.spots()[id] as Vector2) + (view.marks._crept.get(id, Vector2.ZERO) as Vector2) + view.stage.figures.blows.given(id)
	var eye := view.stage.figures.facing.z
	var high := view.look.body_high * view.stage.bulk
	var side := Vector2(view.stage.figures.facing.x.x, view.stage.figures.facing.x.z) * high * wide
	return PackedVector2Array([at, at - Vector2(eye.x, eye.z).normalized() * high, at - side, at + side])
