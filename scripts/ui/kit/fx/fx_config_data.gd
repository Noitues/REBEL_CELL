class_name FxConfigData
extends Resource
## ART-FX1 (FX1a): the combat effects language (content/config/fx/fx_combat.tres): the weight tiers (FxTierData, the
## animation philosophy's caps), one FxEventData per event and the zine grain of the FX layer (shaders/kit/fx_zine_grain).
## Read-only content; FxKit reads it, nothing writes it at runtime.

const PATH := "res://content/config/fx/fx_combat.tres"

@export var tiers: Array[FxTierData] = []
## The spray grain: how much of a soft edge breaks into speckle (0 = none, 1 = all) and the speckle's size (px).
@export var grain: float = 0.0
@export var grain_px: float = 1.0
## The FX layer's z_index over its host's pieces.
@export var layer_z: int = 0
@export var events: Array[FxEventData] = []


## The tier `id`, or null.
func tier(id: StringName) -> FxTierData:
	for t in tiers:
		if t.id == id:
			return t
	return null


## The event `id`, or null.
func event(id: StringName) -> FxEventData:
	for e in events:
		if e.id == id:
			return e
	return null
