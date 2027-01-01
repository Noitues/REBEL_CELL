class_name BLevelsConfigData
extends Resource
## What levels are given for in the joined game (`BLevels`; J2.12, `growth.js` LEVELS_WON, MAX_LEVEL). Hand-written, not the importer's: the prototype of
## the campaign has no such rule. Read-only at runtime.

const CONFIG_PATH := "res://content/config/b_levels_config.tres"

static var _shipped: BLevelsConfigData = null

## Levels a won netrun puts into the pool, and the highest level somebody can be given.
@export var levels_won: int = 1
@export var level_max: int = 5


## The shipped config (loaded once).
static func shipped() -> BLevelsConfigData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as BLevelsConfigData
	return _shipped


## Problems with this config, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if levels_won < 0:
		errors.append("BLevelsConfigData: levels_won must be 0 or more")
	if level_max < 1:
		errors.append("BLevelsConfigData: level_max must be 1 or more")
	return errors
