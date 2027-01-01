class_name RaidBOutlook
extends RefCounted
## Everything about a raid that takes looking ahead: worked out beside the picture (RaidB.beside), taken over with RaidB.take.

enum When { START, STEP, RUN, NEVER }

## Why RUN stops; what it has told by then.
var stops: Array[RaidBStop] = []
var notes: RaidBNotes = null
## How the raid stands if nothing more is done, when each unit is there, and when all is burned.
var ahead: RaidBProspect = null
var reach: PackedInt32Array = []
var burns: int = 0
