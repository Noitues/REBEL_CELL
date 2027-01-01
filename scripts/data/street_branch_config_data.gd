class_name StreetBranchConfigData
extends Resource
## PNB1 (NR1, designer playtest 2026-11-24): the branching netrun street. The shipped values live in
## `content/config/street_branch.tres`. Read-only at runtime. The prototype goldens (TakeoverFightConfig.proto_replay) keep
## the page's street; every other street uses these.

## Where the shipped config lives.
const CONFIG_PATH := "res://content/config/street_branch.tres"

static var _shipped: StreetBranchConfigData = null

## Rooms in the first layer (the start rooms), clamped to the street's most nodes per layer.
@export var starts: int = 3
## Most links forward from one room (Slay the Spire: 1-2).
@export var max_links: int = 2


## The shipped config (loaded once).
static func shipped() -> StreetBranchConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as StreetBranchConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if starts < 1 or starts > 4:
		errors.append("StreetBranchConfigData: starts must be 1..4")
	if max_links < 1 or max_links > 2:
		errors.append("StreetBranchConfigData: max_links must be 1..2")
	return errors
