class_name HeatThresholdData
extends Resource
## A Heat threshold (4.2): its level, kind and the sentence its banner shows. G5B2b: the raid and
## rule-modifier fields of the old game are gone (the B campaign takes its Heat effects from import_b).

## ANIM-R4 H5: names the threshold for its text's translation key
## (`HeatThresholdData.<id>.event_text`, TextDb); "heat_<level>" by convention.
@export var id: StringName = &""
@export_range(1, 100) var heat: int = 10
@export var kind: RC.ThresholdKind = RC.ThresholdKind.MINOR
## What crossing it brings, as whole sentences (the Heat banner's sub-line and tooltip).
@export_multiline var event_text: String
