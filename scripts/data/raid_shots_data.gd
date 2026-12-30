class_name RaidShotsData
extends Resource
## One builder's sequences on the raid board: their cue lists and their own numbers, `content/config/raid_shots/<package>.tres`, art-owned. All
## of them together are what RaidBoardLookData.list() and number() know; no name stands in two of them.

## What a frame of the raid shows, in cues that hang on facts (RaidBoardCues): `on` a fact, `after` so many seconds (less than 0: before it),
## `do` something. A combo looks for a list under its name, a trap under its kind; the others take TRAP. STEP is a frame seen from the map,
## HELD one that comes while the camera is down at an event.
## look: the camera goes to `look` (event, held, trap, both, all) in `to` seconds, or `until` a fact, with an `ease` (both, in, out, line), `wide`
## metres of city across the picture and its middle `at` that place of it (0 to 1). hush: the city round `look` steps back by `by`, from
## `round` metres on, or comes back (0). spring: the trap goes off. leave: the camera goes back in `to` seconds. out: the frame has played out.
@export var lists: Dictionary[StringName, Array] = {}
## The other numbers of these sequences, by name (seconds, metres, shares), so that nobody has to touch the look of another.
@export var numbers: Dictionary[StringName, float] = {}
