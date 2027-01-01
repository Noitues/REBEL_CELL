class_name RaidBProspect
extends RefCounted
## How a raid goes on if nothing more is done.

## Steps until somebody stands in the site, or in our HQ.
var eta: int = 0
## The last raid: the step each site falls in, -1 when it stands until then.
var falls: PackedInt32Array = []
## What counts: the steps until then; in the last raid the evidence that burns until then.
var value: int = 0
## Nobody gets there before all is burned.
var safe: bool = false
