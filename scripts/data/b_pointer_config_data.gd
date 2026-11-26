class_name BPointerConfigData
extends Resource
## PRP1 (CB22, designer 2026-11-24 1B): what a pointer does to the segment it lands on. The shipped values live in
## `content/config/b_pointer_config.tres`. Read-only at runtime. The prototype goldens (TakeoverFightConfig.proto_replay)
## keep the old rule (a pointer fires the normal action once).

## Where the shipped config lives.
const CONFIG_PATH := "res://content/config/b_pointer_config.tres"

static var _shipped: BPointerConfigData = null

## The multiplier of a pointed segment's default empowered action: damage, heal, draw and energy amounts and status
## stacks of its fire are this many times the normal ones (2 = doubled). A protocol's own `empowered` ops replace it.
@export var empower_mult: int = 2


## The shipped config (loaded once).
static func shipped() -> BPointerConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BPointerConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if empower_mult < 1 or empower_mult > 4:
		errors.append("BPointerConfigData: empower_mult must be 1..4")
	return errors
