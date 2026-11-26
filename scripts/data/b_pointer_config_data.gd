class_name BPointerConfigData
extends Resource
## PRP2 (CB22, designer 2026-11-26 B): what a pointer does to the segment it lands on (it fires twice). The shipped values live in
## `content/config/b_pointer_config.tres`. Read-only at runtime. The prototype goldens (TakeoverFightConfig.proto_replay)
## keep the old rule (a pointer fires the normal action once).

## Where the shipped config lives.
const CONFIG_PATH := "res://content/config/b_pointer_config.tres"

static var _shipped: BPointerConfigData = null

## PRP2 (designer 2026-11-26 option B): how many times a wedge under a pointer fires its normal action in one END TURN
## (2 = twice, two full activations; every other wedge of yours fires once). No numbers are multiplied.
@export var pointed_acts: int = 2


## The shipped config (loaded once).
static func shipped() -> BPointerConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BPointerConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if pointed_acts < 1 or pointed_acts > 4:
		errors.append("BPointerConfigData: pointed_acts must be 1..4")
	return errors
